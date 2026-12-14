'use strict';
const { strict: check } = require('node:assert');
const { parse } = require('libpg-query');
const { randomUUID } = require('node:crypto');

const functions = new Set(('count min max avg sum lower upper length coalesce ' +
  'st_x st_y st_dwithin st_distance st_makepoint st_setsrid st_astext').split(' '));
const nodes = new Set(('SelectStmt ResTarget ColumnRef String A_Const A_Star A_Expr SortBy ' +
  'RangeVar JoinExpr BoolExpr NullTest BooleanTest FuncCall TypeCast CoalesceExpr List').split(' '));

// Parse with PostgreSQL 18 itself. Unknown nodes (including subcommands,
// table functions, WITH, locking clauses and INTO) are denied by default.
async function selectOnly(sql, columns) {
  check(typeof sql === 'string' && sql.length <= 2048 && !/[;\0\\]|--|\/\*/.test(sql));
  const { stmts } = await parse(sql);
  check(stmts.length === 1 && stmts[0].stmt.SelectStmt);
  function walk(node) {
    if (!node || typeof node !== 'object') return;
    if (node.RangeVar) {
      const t = node.RangeVar;
      check(!t.catalogname && (!t.schemaname || t.schemaname === 'public') &&
        Object.hasOwn(columns,t.relname));
    }
    if (node.FuncCall) {
      const fn = node.FuncCall.funcname;
      check(fn.length === 1 && functions.has(fn[0].String.sval));
    }
    if (node.A_Expr) {
      const op = node.A_Expr.name;
      check(op.length === 1 && ['=','<>','<','>','<=','>=','~~','~~*','+','-','/'].includes(op[0].String.sval));
    }
    if (node.TypeCast) {
      const names = node.TypeCast.typeName.names;
      check(names.length === 1 && ['geometry','geography','text'].includes(names[0].String.sval));
    }
    if (node.SortBy) check(!node.SortBy.useOp);
    for (const [key, child] of Object.entries(node)) {
      if (/^[A-Z]/.test(key)) check(nodes.has(key));
      walk(child);
    }
  }
  walk(stmts[0].stmt);
  return 'SELECT * FROM (' + sql + ') AS bounded LIMIT 100';
}

const text = {type:'string'};
const schema = properties => ({type:'object', properties, required:Object.keys(properties), additionalProperties:false});

function readers(add, cfg, hub) {
  for (const {name, description, inputSchema} of hub.tools) {
    const tool = name === 'catalog_metadata' ? 'search_objects' : name;
    add(tool, description, inputSchema.properties || {}, async args => {
      if (name === 'catalog_metadata') check(typeof args.table === 'string' && Object.hasOwn(cfg.columns, args.table));
      if (name === 'airport_lookup') check(typeof args.code === 'string' && /^[a-z0-9]{3,4}$/i.test(args.code));
      if (name === 'execute_sql' || name === 'explain_sql') args.sql = await selectOnly(args.sql, cfg.columns);
      return hub.call(name, args);
    });
  }
  add('table_ddl', 'Checked-in table definition.', {table:text}, ({table}) => {
    check(typeof table === 'string' && Object.hasOwn(cfg.ddl, table));
    return cfg.ddl[table];
  });
}

exports.create = function(cfg, db, hub) {
  const tools = Object.create(null);
  function add(name, description, properties, run, write=false) {
    tools[name] = {schema:{name,description:cfg.db + ': ' + description, inputSchema:schema(properties),
      annotations:{readOnlyHint:!write,destructiveHint:write,openWorldHint:false}},run(args, confirm) {
        check.deepEqual(Object.keys(args).sort(), Object.keys(properties).sort());
        return run(args, confirm);
      }};
  }
  if (hub) readers(add,cfg,hub);
  else writers(add,cfg,db);
  return tools;
};

// The writer never forwards caller SQL to DBHub. The only possible statements
// are these parameterized forms, with one affected row per explicit key.
const statements = {
  insert: 'INSERT INTO place_names(place_id,locale,name) VALUES ($1,$2,$3) RETURNING id',
  update: 'UPDATE place_names SET name=$3, updated_at=clock_timestamp() WHERE place_id=$1 AND locale=$2 AND id=$4 AND updated_at=$5 RETURNING id',
  delete: 'DELETE FROM place_names WHERE place_id=$1 AND locale=$2 AND id=$3 AND updated_at=$4 RETURNING id'
};
const keyFields = {place_id:text,locale:{enum:['en','ru'],type:'string'},name:text};
const fields = {...keyFields,operation:{type:'string',enum:Object.keys(statements)}};
const scope = {changes:{type:'array',items:schema(fields),minItems:1,maxItems:10},count:{type:'integer',minimum:1,maximum:10}};
const testPlace = 'dbdb0000-0000-4000-8000-000000000001';

function writers(add,cfg,db) {
  const test = cfg.role === 'agent_test_rw';
  let pending;
  async function inspect(row) {
    check.deepEqual(Object.keys(row).sort(),Object.keys(fields).sort());
    const {operation,place_id,locale,name} = row;
    check(typeof operation === 'string' && Object.hasOwn(statements,operation));
    check(typeof place_id === 'string' && /^[a-f0-9]{8}(-[a-f0-9]{4}){3}-[a-f0-9]{12}$/.test(place_id));
    check(['en','ru'].includes(locale) && typeof name === 'string');
    if (operation === 'delete') check(name === '');
    else check(name.length <= 120 && name.trim() && name === name.trim().replace(/\s+/gu,' ') && !/\p{C}/u.test(name));
    const place = (await db.query('SELECT name FROM places WHERE id=$1',[place_id])).rows[0];
    check(place);
    const current = (await db.query('SELECT id,name,updated_at::text AS version FROM place_names WHERE place_id=$1 AND locale=$2',
      [place_id,locale])).rows[0] || null;
    check((operation === 'insert') === !current);
    if (test) {
      check(place_id === testPlace && place.name === 'DBHub fixture');
      check(!current || current.name.startsWith('DBHub: '));
      check(operation === 'delete' || /^DBHub: [A-Za-z0-9 _-]{1,60}$/.test(name));
    }
    return current;
  }

  async function apply(changes,expected) {
    await db.query('BEGIN');
    try {
      if (test) check((await db.query('SELECT pg_try_advisory_xact_lock(730041) AS free')).rows[0].free);
      const ids = [];
      for (const [i,row] of changes.entries()) {
        const before = await inspect(row);
        check.deepEqual(before,expected[i]);
        const values = [row.place_id,row.locale];
        if (row.operation !== 'delete') values.push(row.name);
        if (before) values.push(before.id,before.version);
        const result = await db.query(statements[row.operation],values);
        check(result.rowCount === 1);
        ids.push(result.rows[0].id);
      }
      await db.query('COMMIT');
      return {affected:ids.length,ids};
    } catch (e) {
      await db.query('ROLLBACK');
      throw e;
    }
  }

  add('preview_changes', 'Preview 1–10 place names. For delete pass an empty name.', scope,
    async ({changes,count}) => {
      pending = null;
      check(Array.isArray(changes) && changes.length === count && count > 0 && count <= 10);
      const before = [];
      for (const row of changes) before.push(await inspect(row));
      const result = {database:cfg.db,changes,count,before,nonce:randomUUID()};
      pending = {result,expires:Date.now()+120000};
      return result;
    });

  add('apply_changes','Confirm this exact single-use place_names transaction after operator review. Never retry.',
    {...scope,database:text,nonce:text,before:{type:'array',items:{anyOf:[{type:'null'},schema({id:text,name:text,version:text})]}}},
    async (args, confirm) => {
      const previous = pending;
      pending = null;
      check(previous && Date.now() < previous.expires);
      check.deepEqual(args,previous.result);
      await confirm(args);
      check(Date.now() < previous.expires);
      return apply(args.changes,args.before);
    },true);
}
