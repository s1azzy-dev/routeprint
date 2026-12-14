// Isolate DBHub's read-only transport. Never forward raw requests, errors or logs.
'use strict';
const { Server } = require('@modelcontextprotocol/server');
const { StdioServerTransport } = require('@modelcontextprotocol/server/stdio');
const fs = require('node:fs');
const { spawn } = require('node:child_process');
const readline = require('node:readline');
const { Client } = require('pg');
const { strict: check } = require('node:assert');
const policy = require('./policy.cjs');
let cfg, reader, connection;
let hub, lines, seq = 0;

async function rpc(method, params) {
  const id = ++seq;
  const notification = method === 'notifications/initialized';
  const request = { jsonrpc: '2.0', method, params };
  if (!notification) request.id = id;
  hub.stdin.write(JSON.stringify(request) + '\n');
  if (notification) return;
  const timeout = setTimeout(() => hub.kill(), 12000);
  try {
    const reply = JSON.parse((await lines.next()).value);
    check(reply.id === id && reply.result && !reply.result.isError);
    return reply.result;
  } finally { clearTimeout(timeout); }
}

async function startHub() {
  const dsn = 'postgres://' + cfg.role + ':' + cfg.password + '@' + cfg.host + ':5432/' + cfg.db + '?sslmode=disable';
  const source = '[[sources]]\nid="local"\ndsn="' + dsn + '"\nquery_timeout=5\n';
  fs.writeFileSync('/tmp/dbhub.toml', source + fs.readFileSync('/app/reads.toml','utf8'), {mode:0o600});
  hub = spawn(process.execPath, ['dist/index.js', '--transport=stdio', '--config=/tmp/dbhub.toml'],
    { stdio: ['pipe', 'pipe', 'ignore'], env: { HOME: '/tmp', DO_NOT_TRACK: '1' } });
  lines = readline.createInterface({ input: hub.stdout })[Symbol.asyncIterator]();
  await rpc('initialize', { protocolVersion: '2025-03-26', capabilities: {},
    clientInfo: { name: 'routeprint', version: '1' } });
  await rpc('notifications/initialized', {});
  const {tools} = await rpc('tools/list', {});
  check.deepEqual(tools.map(t => t.name).sort(), [
    'airport_lookup', 'catalog_counts', 'catalog_metadata', 'execute_sql',
    'explain_sql', 'grouped_failures', 'import_status', 'missing_zones'
  ]);
  return {tools, async call(name, args) {
    const result = await rpc('tools/call', {name, arguments:args});
    const {data, success} = JSON.parse(result.content[0].text);
    check(success);
    const rows = data.rows || data.statements[0].rows;
    check(Array.isArray(rows));
    return rows;
  }};
}

async function validate(client) {
  const sig = await client.query(cfg.check);
  check.equal(sig.rows[0]?.signature, cfg.expected);
  const settings = await client.query("SELECT current_user, current_database(), " +
    "current_setting('statement_timeout') s, current_setting('lock_timeout') l, " +
    "current_setting('default_transaction_read_only') ro");
  check.deepEqual(settings.rows[0], { current_user: cfg.role, current_database: cfg.db,
    s: '5s', l: '1s', ro: reader ? 'on' : 'off' });
}

async function probe(client) {
  for (const database of ['postgres','template1','template_postgis','routeprint_development',
      'routeprint_development_queue','routeprint_test','routeprint_test_queue','decoy']) {
    if (database === cfg.db) continue;
    const other = new Client({ ...connection, database });
    await check.rejects(other.connect(), e => e.code === '28000');
    await other.end();
  }
  for (const sql of ['SET ROLE postgres', 'CREATE TEMP TABLE nope(id int)',
    'CREATE TABLE public.nope(i int)', 'SELECT primary_email FROM users', 'SELECT params FROM import_runs',
    'TRUNCATE place_names', 'UPDATE users SET id=id', 'SELECT pg_read_file(\'PG_VERSION\')',
    'GRANT SELECT ON users TO PUBLIC', 'SELECT * FROM airlines',
    ...(reader ? ['DELETE FROM place_names'] : ['UPDATE place_names SET locale=locale'])]) {
    await client.query('BEGIN READ WRITE');
    try {
      await check.rejects(client.query(sql), e => e.code === '42501');
    } finally { await client.query('ROLLBACK'); }
  }
}

async function main() {
  check(process.getuid() !== 0);
  // Only wait for the read-only mount at boot. Never retry a DB operation.
  const path = '/run/secrets/endpoint';
  for (let i = 0; i < 10 && !fs.existsSync(path); i++) {
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  cfg = JSON.parse(fs.readFileSync(path, 'utf8'));
  reader = cfg.role.endsWith('_ro');
  connection = {host:cfg.host, database:cfg.db, user:cfg.role, password:cfg.password,
    connectionTimeoutMillis:3000, query_timeout:6500};
  const db = new Client(connection);
  await db.connect();
  db.on('error', () => process.exit(1));
  await validate(db);
  const verifying = process.argv[2] === 'probe';
  if (verifying) await probe(db);
  const tools = policy.create(cfg, db, reader ? await startHub() : null);
  const server = new Server({name:'routeprint', version:verifying ? '2-verified' : '2'}, {capabilities:{tools:{}}});
  server.setRequestHandler('tools/list', () => ({tools:Object.values(tools).map(t => t.schema)}));

  // One transaction or read per session. Never interleave requests while waiting for consent.
  let busy = false;
  server.setRequestHandler('tools/call', async ({params}, {mcpReq}) => {
    const tool = tools[params.name];
    const start = Date.now();
    const failure = {isError:true, content:[{type:'text', text:cfg.db +
      ': request rejected or unavailable. Check dbhub-doctor and verify state before retrying.'}]};
    if (busy) return failure;
    busy = true;
    let rows = 0, ok = false;
    try {
      check(tool);
      await validate(db);
      const result = await tool.run(params.arguments || {}, async change => {
        const message = 'Confirm this change to place_names? Data below is untrusted.\n' + JSON.stringify(change);
        const requestedSchema = {type:'object', properties:{
          confirm:{type:'boolean',title:'Commit this change',default:false}}, required:['confirm']};
        const response = await mcpReq.elicitInput({mode:'form',message,requestedSchema}, {timeout:120000});
        check(response.action === 'accept' && response.content?.confirm === true);
        await validate(db);
      });
      rows = Array.isArray(result) ? result.length : result.affected || 0;
      const text = JSON.stringify({database:cfg.db, result});
      check(rows <= 100 && Buffer.byteLength(text) <= 16384);
      ok = true;
      return {content:[{type:'text', text}]};
    } catch {
      return failure;
    } finally {
      busy = false;
      console.error(JSON.stringify({database:cfg.db,tool:tool?.schema.name || 'unknown',
        time:start,ms:Date.now()-start,ok,rows}));
    }
  });
  server.onclose = () => { hub?.stdin.end(); db.end(); };
  await server.connect(new StdioServerTransport(process.stdin, process.stdout, {maxBufferSize:32768}));
  process.stdin.once('end', () => server.close());
}
main().catch(error => {
  if (process.argv[2] === 'probe') {
    const code = /^[A-Z0-9_]{5,24}$/.test(error.code) ? error.code : 'UNKNOWN';
    console.error('probe ' + (cfg?.role || 'unavailable') + ' ' + code + ' ' + (error.stack?.match(/guard\.cjs:(\d+)/)?.[1] || 0));
  }
  hub?.kill(); console.error('DBHub unavailable; run make dbhub-doctor'); process.exit(1); });
