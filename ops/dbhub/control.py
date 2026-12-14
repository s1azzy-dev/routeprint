#!/usr/bin/env python3
"""Local-only Docker orchestration. No application or database client on the host."""
import contextlib
import fcntl
import hashlib
import ipaddress
import json
import os
from pathlib import Path
import re
import secrets
import select
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
from verify import verify

MANIFEST = json.loads((HERE / "columns.json").read_text())
DATABASES = {"dev": "routeprint_development", "test": "routeprint_test"}
ROLES = {"agent_" + env + "_" + mode: db for env, db in DATABASES.items()
         for mode in ("ro", "rw")}
NAMES = ",".join("'" + role + "'" for role in ROLES)
IMAGE = re.search(r"image: (\S+)", (HERE / "compose.yml").read_text())[1]
BASE = ROOT / "docker-compose.yml"
DB_IMAGE = re.search(r"image: (\S+)", BASE.read_text())[1]
STATE = Path.home() / ".routeprint-dbhub" / hashlib.sha256(bytes(ROOT)).hexdigest()[:20]
CHECK = (HERE / "signature.sql").read_text()
HINT = "DBHub unavailable. Check make dbhub-doctor; run make dbhub-setup or dbhub-sync."


def require(ok, message="unsafe or unexpected target"):
    if not ok:
        raise RuntimeError(message)


def digest(value):
    return hashlib.sha256(value.encode()).hexdigest()


def write(path, data):
    tmp = path.with_suffix("." + secrets.token_hex(8))
    with tmp.open("x") as f:
        f.write(json.dumps(data))
    tmp.replace(path)


def load(path):
    require(not path.is_symlink() and path.is_file(), "missing state or credential; use dbhub-rotate")
    stat = path.stat()
    require(stat.st_uid == os.getuid() and stat.st_mode & 0o077 == 0)
    return json.loads(path.read_text())


def run(*args, data="", env=None, timeout=120):
    result = subprocess.run(["docker", *args], input=data, capture_output=True,
                            text=True, timeout=timeout, env=env, check=True)
    return result.stdout.strip()


def validate_host():
    require(not any(k.startswith(("COMPOSE_", "DBHUB_", "DB_", "PGSERVICE")) or
                    k in ("DOCKER_HOST", "DOCKER_CONTEXT", "DATABASE_URL", "RAILS_ENV",
                          "RACK_ENV", "DOCKER_CONFIG", "PGHOST") for k in os.environ),
            "unset Docker, Compose and database overrides")
    require(run("context", "inspect", "--format", "{{.Endpoints.docker.Host}}").startswith("unix://"))
    require(os.getuid() != 0 and not (ROOT / ".env").exists())
    require(not any((ROOT / name).exists() for name in
                    ("docker-compose.override.yml", "docker-compose.override.yaml", "compose.override.yml")))
    require(ROOT == Path.cwd() and not STATE.parent.is_symlink())


class Client:
    def __init__(self, process):
        self.p = process
        self.seq = 0
        self.approve = None
        self.prompts = 0

    def notify(self, method, params=None):
        msg = dict(jsonrpc="2.0", method=method, params=params or {})
        if method != "notifications/initialized":
            msg["id"] = self.seq
        self.p.stdin.write(json.dumps(msg) + "\n")
        self.p.stdin.flush()

    def call(self, method, params):
        self.seq += 1
        self.notify(method, params)
        require(select.select([self.p.stdout], [], [], 35)[0], "STDIO timeout")
        line = self.p.stdout.readline()
        require(line and "synthetic-private-432" not in line, "STDIO closed or privacy check failed")
        result = json.loads(line)
        if result.get("method") == "elicitation/create":
            require(method == "tools/call" and params["name"] == "apply_changes" and self.approve is not None)
            require(json.loads(result["params"]["message"].split("\n", 1)[1]) == params["arguments"])
            self.prompts += 1
            reply = dict(action="accept", content=dict(confirm=True)) if self.approve else dict(action="cancel")
            self.p.stdin.write(json.dumps(dict(jsonrpc="2.0", id=result["id"], result=reply)) + "\n")
            self.p.stdin.flush()
            require(select.select([self.p.stdout], [], [], 20)[0], "approval timeout")
            result = json.loads(self.p.stdout.readline())
        require(result.get("id") == self.seq and "result" in result, "unexpected MCP response")
        return result["result"]

    def tool(self, name, args, error=False):
        result = self.call("tools/call", {"name": name, "arguments": args})
        require(bool(result.get("isError")) == error, "unexpected tool outcome: " + name)
        return result["content"][0]["text"]


class Stack:
    roles = ROLES
    dev = DATABASES["dev"]

    def __init__(self, project=None, directory=STATE):
        self.isolated = project is not None
        self.project = project or re.sub("[^a-z0-9_-]", "", ROOT.name.lower()).lstrip("_-")
        require(self.project and (self.isolated or not ROOT.name.startswith("-")))
        self.dir = directory
        self.state = directory / "installation.json"
        self.base = ["compose", "--env-file", "/dev/null", "-p", self.project, "-f", str(BASE)]
        if self.isolated:
            self.base += ["-f", str(HERE / "isolated.yml")]
        self.volume = self.project + "_postgres_data"
        self.network = self.project + "_inspection"
        self.container = self.project + "-db-1"

    def compose(self, *args, **opts):
        return run(*self.base, *args, **opts)

    def objects(self, kind, service=None):
        args = [kind, "ls", "-q", "--filter", "label=com.docker.compose.project=" + self.project]
        if kind == "container":
            args += ["-a"]
        if service:
            args += ["--filter", "label=com.docker.compose.service=" + service]
        return run(*args).split()

    def check_empty(self):
        require(self.isolated)
        for kind in ("container", "volume", "network"):
            require(not self.objects(kind))
        require(not run("volume", "ls", "-q", "--filter", "name=^" + self.project + "_"))
        require(not run("network", "ls", "-q", "--filter", "name=^" + self.project + "_"))

    def cleanup(self):
        require(self.isolated and re.fullmatch("rpverify[a-f0-9]{20}", self.project))
        self.compose("down", "-v", "--rmi", "local", "--remove-orphans", "--timeout", "4")

    def preflight(self, start=False):
        config = json.loads(self.compose("config", "--format", "json"))
        db = config["services"]["db"]
        require(config["name"] == self.project and db["image"] == DB_IMAGE)
        require(db["environment"]["POSTGRES_DB"] == "postgres" and
                db["environment"]["POSTGRES_USER"] == "postgres")
        require(config["volumes"]["postgres_data"]["name"] == self.volume)
        require(db["volumes"][0]["source"] == "postgres_data")
        require(not db.get("ports") if self.isolated else
                [(p.get("host_ip"), p["published"], p["target"]) for p in db["ports"]]
                == [("127.0.0.1", "5433", 5432)])
        for service in ("web", "jobs"):
            env = config["services"][service]["environment"]
            require(env["DB_HOST"] == "db" and env["DB_PORT"] == "5432" and
                    env["RAILS_ENV"] == "development" and
                    not any(k in env for k in ("DATABASE_URL", "DB_NAME", "DB_QUEUE_NAME")))
        if run("volume", "ls", "-q", "--filter", "name=^" + self.volume + "$"):
            vol = json.loads(run("volume", "inspect", self.volume))[0]
            require(vol["Labels"]["com.docker.compose.project"] == self.project and
                    vol["Labels"]["com.docker.compose.volume"] == "postgres_data" and
                    vol["Driver"] == "local" and not vol.get("Options"))
            if self.state.exists():
                require(load(self.state)["volume"] == vol["CreatedAt"])
            elif not self.objects("container", "db"):
                raise RuntimeError("unenrolled volume without checkout provenance")
        else:
            require(start and not self.state.exists())
        for ident in self.objects("container", "db"):
            obj = json.loads(run("inspect", ident))[0]
            labels = obj["Config"]["Labels"]
            require(labels["com.docker.compose.project.working_dir"] == str(ROOT) and
                    obj["Config"]["Image"] == DB_IMAGE and obj["Name"] == "/" + self.container and
                    any(m.get("Name") == self.volume and m["Destination"] == "/var/lib/postgresql"
                        for m in obj["Mounts"]))

    def start(self):
        self.preflight(True)
        self.compose("up", "--wait", "--wait-timeout", "90", "-d", "db", timeout=240)
        self.preflight()

    def subnet(self):
        network = json.loads(run("network", "inspect", self.network))[0]
        require(network["Internal"] and network["Labels"]["com.docker.compose.project"] == self.project)
        subnet = ipaddress.ip_network(network["IPAM"]["Config"][0]["Subnet"])
        require(subnet.is_private and subnet.version == 4 and subnet.prefixlen >= 16)
        obj = json.loads(run("inspect", self.container))[0]
        require(obj["State"]["Health"]["Status"] == "healthy")
        self.address = obj["NetworkSettings"]["Networks"][self.network]["IPAddress"]
        require(ipaddress.ip_address(self.address) in subnet)
        return str(subnet)

    def sql(self, stmt, db="postgres"):
        return self.compose("exec", "-T", "-u", "postgres", "db", "psql", "-XqAt",
                            "-v", "ON_ERROR_STOP=1", "-U", "postgres", "-d", db,
                            data="SET lock_timeout='2s'; SET statement_timeout='15s';\n" + stmt)

    def hba(self, content=None):
        command = 'cat "$PGDATA/pg_hba.conf"'
        if content is not None:
            command = ('umask 077; cat > "$PGDATA/pg_hba.routeprint" && '
                       'mv "$PGDATA/pg_hba.routeprint" "$PGDATA/pg_hba.conf"')
        result = self.compose("exec", "-T", "-u", "postgres", "db", "sh", "-ec",
                              command, data=content or "")
        if content is not None:
            require(self.sql("SELECT pg_reload_conf(); SELECT count(*) FROM pg_hba_file_rules "
                             "WHERE error IS NOT NULL") == "t\n0", "HBA reload failed")
        return result + "\n"

    def identify(self):
        identity = self.sql("SELECT system_identifier FROM pg_control_system()")
        require(identity.isdigit())
        known = [*DATABASES.values(), *(db + "_queue" for db in DATABASES.values())]
        names = ",".join("'" + db + "'" for db in known)
        require(not self.sql(f"SELECT 1 FROM pg_database WHERE (datname IN ({names}) AND "
                             "pg_get_userbyid(datdba)<>'postgres') OR datname LIKE '%production%'"))
        roles = self.sql(f"SELECT rolname,oid FROM pg_roles WHERE rolname IN ({NAMES}) ORDER BY 1")
        if self.state.exists():
            state = load(self.state)
            require(state["cluster"] == identity and state["root"] == str(ROOT))
            require(roles == state["roles"], "role collision or changed identity")
            require(digest(self.hba()) in state["hba_hashes"], "HBA edited outside setup")
            return state
        require(not roles, "reserved roles already exist")
        hba = self.hba()
        volume = json.loads(run("volume", "inspect", self.volume))[0]["CreatedAt"]
        return dict(cluster=identity, root=str(ROOT), volume=volume, roles="", enabled=False,
                    original=hba, hba_hashes=[digest(hba)], temp={}, credentials=False, acl={})

    def save(self):
        write(self.state, self.meta)

    def close(self):
        if self.meta["roles"]:
            self.sql("BEGIN;" + "".join(f"ALTER ROLE {r} NOLOGIN;" for r in ROLES) +
                     f"COMMIT; SELECT pg_terminate_backend(pid,3000) FROM pg_stat_activity "
                     f"WHERE usename IN ({NAMES})")
        for container in self.objects("container", "dbhub"):
            if run("inspect", "-f", "{{.State.Running}}", container) == "true":
                run("stop", "-t", "2", container)

    def replace_hba(self, content):
        self.meta["hba_hashes"] = [digest(self.hba()), digest(content)]
        self.save()
        self.hba(content)
        self.meta["hba_hashes"] = [digest(content)]
        self.save()

    def prepare(self, rebuild=False):
        if rebuild:
            print("Recreating routeprint_development only. All primary development records will be lost.", flush=True)
            require(not any(self.compose("ps", "-q", svc) for svc in ("web", "jobs")),
                    "stop web and jobs before rebuild")
            require(not self.sql("SELECT 1 FROM solid_queue_jobs WHERE finished_at IS NULL LIMIT 1",
                                 self.dev + "_queue"), "pending jobs")
            require(not self.sql("SELECT 1 FROM pg_stat_activity WHERE datname IN "
                                 "('routeprint_development','routeprint_development_queue') "
                                 "AND backend_type='client backend'"), "development in use")
        if not run("image", "ls", "-q", self.project + "-web"):
            self.compose("build", "web", timeout=1200)
        tasks = [("development", "db:drop:primary db:create:primary db:schema:load:primary")] if rebuild else [
            ("development", "db:prepare"), ("test", "db:prepare")]
        for env, task in tasks:
            self.compose("run", "--rm", "-T", "--no-deps", "-e", "RAILS_ENV=" + env,
                         "-e", "DISABLE_SPRING=1",
                         "web", "bin/rails", *task.split(), timeout=300)


    def provision(self, rotate):
        subnet = self.subnet()
        if not self.meta["roles"]:
            self.sql("BEGIN;" + "".join(f"CREATE ROLE {role} NOLOGIN;" for role in ROLES) + "COMMIT;")
            self.meta["roles"] = self.sql(f"SELECT rolname,oid FROM pg_roles WHERE rolname IN ({NAMES}) ORDER BY 1")
            self.save()
        require(not self.sql(f"""SELECT 1 FROM pg_roles r WHERE rolname IN ({NAMES}) AND
              (rolsuper OR rolcreaterole OR rolcreatedb OR rolreplication OR rolbypassrls OR
              EXISTS (SELECT FROM pg_auth_members WHERE member=r.oid OR roleid=r.oid) OR
              EXISTS (SELECT FROM pg_shdepend WHERE refclassid='pg_authid'::regclass
              AND refobjid=r.oid AND deptype='o'))"""), "unexpected ownership or membership")
        rules = ""
        for role, db in ROLES.items():
            rules += (f"local all {role} reject\nhost {db} {role} {subnet} scram-sha-256\n"
                      f"host all {role} all reject\nhost replication {role} all reject\n")
        # The inspection subnet has no path to a general-purpose login.
        rules += f"host all all {subnet} reject\nhost replication all {subnet} reject\n"
        self.replace_hba(rules + self.meta["original"])
        for db in DATABASES.values():
            if db not in self.meta["temp"]:
                self.meta["acl"][db] = self.sql("SELECT coalesce(datacl::text,'default') FROM pg_database "
                                                 "WHERE datname=current_database()", db)
                self.meta["temp"][db] = self.sql(
                    "SELECT EXISTS(SELECT FROM pg_database d, "
                    "aclexplode(coalesce(datacl,acldefault('d',datdba))) a "
                    "WHERE datname=current_database() AND grantee=0 AND privilege_type='TEMPORARY')", db) == "t"
                self.save()
            grants = [f"REVOKE TEMP ON DATABASE {db} FROM PUBLIC;"]
            for role, target in ROLES.items():
                grants += [f"REVOKE ALL ON DATABASE {db} FROM {role};",
                           f"REVOKE ALL ON SCHEMA public FROM {role};",
                           f"REVOKE ALL ON ALL TABLES IN SCHEMA public FROM {role};",
                           f"REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM {role};",
                           f"REVOKE ALL ON ALL ROUTINES IN SCHEMA public FROM {role};"]
                if db != target:
                    continue
                grants.append(f"GRANT CONNECT ON DATABASE {db} TO {role};")
                tables = MANIFEST if role.endswith("_ro") else {"place_names": MANIFEST["place_names"],
                                                                 "places": "id kind name"}
                for table, columns in tables.items():
                    grants.append(f"GRANT SELECT ({','.join(columns.split())}) ON public.{table} TO {role};")
                if role.endswith("_rw"):
                    grants.append(f"GRANT INSERT(place_id,locale,name), UPDATE(name,updated_at), "
                                  f"DELETE ON public.place_names TO {role};")
            self.sql("BEGIN;\n" + "\n".join(grants) + "\nCOMMIT;", db)
            self.meta.setdefault("managed_acl", {})[db] = self.sql(
                "SELECT datacl FROM pg_database WHERE datname=current_database()", db)
            self.save()
        passwords = {}
        for role in ROLES:
            path = self.dir / role
            password = (secrets.token_hex(32) if rotate or not self.meta["credentials"]
                        else load(path)["password"])
            require(re.fullmatch("[0-9a-f]{64}", password))
            settings = (HERE / "role.sql").read_text().replace("@role@", role).replace(
                "@readonly@", "on" if role.endswith("_ro") else "off")
            self.sql(settings + "\n\\password " + role + "\n" + password + "\n" + password + "\n")
            passwords[role] = password
        self.sql("BEGIN;" + "".join(f"ALTER ROLE {role} LOGIN;" for role in ROLES) + "COMMIT;")
        for role, db in ROLES.items():
            path = self.dir / role
            check = CHECK.replace("@role@", role)
            expected = self.sql(check, db)
            require(re.fullmatch("[a-f0-9]{32}", expected), "unsafe privileges: " + role)
            ddl = {}
            for file in ("structure.sql", "queue_structure.sql"):
                for name, body in re.findall(r"CREATE TABLE public\.(\w+) \(\n(.*?)\n\);",
                                             (ROOT / "db" / file).read_text(), re.S):
                    if name in MANIFEST or name == "solid_queue_jobs":
                        ddl[name] = dict(source="db/" + file, ddl=f"CREATE TABLE public.{name} (\n{body}\n);")
            # Keep the mounted file stable on repeated setup. Publish a complete
            # endpoint atomically only when credentials or policy change.
            endpoint = dict(password=passwords[role], role=role, db=db, check=check,
                            expected=expected, host=self.address, columns=MANIFEST, ddl=ddl)
            if rotate or not self.meta["credentials"] or load(path) != endpoint:
                write(path, endpoint)
        self.meta["credentials"] = True
        self.meta["policy"] = self.policy()
        self.save()

    def policy(self):
        files = [HERE / name for name in ("launch", "control.py", "guard.cjs", "policy.cjs", "reads.toml",
                                          "compose.yml", "signature.sql", "role.sql", "columns.json")]
        return digest("".join(p.read_text() for p in files + [BASE, ROOT / ".codex/config.toml",
                                                              ROOT / ".codex/rules/dbhub.rules",
                                                              ROOT / "db/structure.sql", ROOT / "db/queue_structure.sql"]))

    def tools(self, role):
        section = (ROOT / ".codex/config.toml").read_text().split("[mcp_servers." + role + "]\n")[1]
        return json.loads(re.search(r"enabled_tools = (.+)", section)[1])

    def command(self, role, probe=False):
        path = self.dir / role
        cfg = load(path)
        require(cfg["role"] == role and cfg["db"] == ROLES[role] and cfg["host"] == self.address)
        env = dict(os.environ, DBHUB_ENDPOINT=str(path), DBHUB_UID=str(os.getuid()), DBHUB_GID=str(os.getgid()))
        args = ["docker", *self.base, "-f", str(HERE / "compose.yml"), "run", "--rm", "-T",
                "--no-deps", "--pull", "never", "dbhub"]
        if probe:
            args.append("probe")
        return args, env

    @contextlib.contextmanager
    def session(self, role, probe=False):
        args, env = self.command(role, probe)
        with subprocess.Popen(args, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE if probe else subprocess.DEVNULL, text=True) as proc:
            try:
                yield Client(proc)
            finally:
                proc.stdin.close()
                if proc.wait(timeout=15):
                    reason = next((line for line in (proc.stderr.read().splitlines() if probe else []) if
                                   re.fullmatch(r"probe agent_(dev|test)_r[ow] [A-Z0-9_]+ [0-9]+", line)), None)
                    raise RuntimeError(reason or f"{role} STDIO exit {proc.returncode}")

    def verify_access(self):
        self.subnet()
        require(digest(self.hba()) in self.meta["hba_hashes"], "unexpected HBA")
        require(self.meta["policy"] == self.policy(), "tool policy changed; run make dbhub-sync")
        # Do not race one-off Compose container creation against teardown.
        for role in ROLES:
            self.verify_role(role)

    def verify_role(self, role):
        db = ROLES[role]
        with self.session(role, probe=True) as client:
            info = client.call("initialize", dict(protocolVersion="2025-03-26", capabilities={},
                                                 clientInfo=dict(name="doctor", version="1")))
            require(info["serverInfo"]["version"] == "2-verified", "permission check: " + role)
            client.notify("notifications/initialized")
            names = [tool["name"] for tool in client.call("tools/list", {})["tools"]]
            require(sorted(names) == sorted(self.tools(role)), "unexpected tool list")
            if role.endswith("_ro"):
                require(db in client.tool("catalog_counts", {}))
        print(role, db, "verified", flush=True)

    def manage(self, action):
        if action == "doctor" and not self.state.exists():
            print("DBHub disabled. Run make dbhub-setup.")
            return
        self.dir.mkdir(mode=0o700, parents=True, exist_ok=True)
        require(not self.dir.is_symlink() and self.dir.stat().st_uid == os.getuid()
                and self.dir.stat().st_mode & 0o077 == 0)
        with (self.dir / "lock").open("a") as lock:
            fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)
            print("Checking", action, flush=True)
            if action == "setup":
                self.start()
            else:
                self.preflight()
            self.meta = self.identify()
            if action == "doctor":
                if self.meta["enabled"]:
                    self.verify_access()
                else:
                    print("DBHub disabled. Run make dbhub-setup.")
                return
            require(action in ("setup", "disable") or self.meta.get("installed"), "setup required")
            require(not self.sql("SELECT 1 FROM pg_locks WHERE locktype='advisory' AND objid=730041"),
                    "RSpec active")
            if action == "rebuild-dev":
                require(self.meta["enabled"] and self.meta["policy"] == self.policy(), "healthy setup required")
            self.meta["enabled"] = False
            self.save()
            self.close()
            if action == "disable":
                for db, acl in self.meta.get("managed_acl", {}).items():
                    require(acl == self.sql("SELECT datacl FROM pg_database WHERE datname=current_database()", db),
                            "database ACL changed; review before rollback")
                for db, restore in self.meta["temp"].items():
                    for role in ROLES:
                        self.sql(f"REVOKE ALL ON DATABASE {db} FROM {role}", db)
                    if restore:
                        self.sql(f"GRANT TEMP ON DATABASE {db} TO PUBLIC", db)
                self.replace_hba(self.meta["original"])
                for role in ROLES:
                    (self.dir / role).unlink(missing_ok=True)
                self.meta.update(installed=False, credentials=False, temp={}, acl={}, managed_acl={})
                self.save()
                return
            if action in ("setup", "rebuild-dev"):
                if subprocess.call(["docker", "image", "inspect", IMAGE], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL):
                    run("pull", IMAGE, timeout=600)
                self.prepare(action == "rebuild-dev")
            try:
                self.provision(action == "rotate")
                self.verify_access()
            except BaseException:
                self.close()
                raise
            self.meta.update(enabled=True, installed=True)
            self.save()

    def launch(self, role):
        require(role in ROLES and self.state.exists(), HINT)
        self.meta = load(self.state)
        require(self.meta["enabled"] and self.meta["policy"] == self.policy(), HINT)
        self.preflight()
        self.subnet()
        args, env = self.command(role)
        # Docker diagnostics are not an audit format. Keep only the guard's
        # fixed metadata fields, never client text or daemon output.
        with subprocess.Popen(args, env=env, stderr=subprocess.PIPE, text=True) as proc:
            for line in proc.stderr:
                try:
                    record = json.loads(line)
                    if (record["database"] != ROLES[role] or record["tool"] not in self.tools(role) or
                            type(record["ok"]) is not bool or
                            not all(type(record[k]) is int for k in ("time", "ms", "rows"))):
                        continue
                    safe = {k: record[k] for k in ("database", "tool", "time", "ms", "ok", "rows")}
                    with (self.dir / "audit.jsonl").open("a+") as audit:
                        fcntl.flock(audit, fcntl.LOCK_EX)
                        if audit.tell() > 262144:
                            audit.truncate(0)
                        audit.write(json.dumps(safe) + "\n")
                        audit.flush()
                except (ValueError, KeyError, TypeError):
                    continue
            require(proc.wait() == 0, HINT)


if __name__ == "__main__":
    os.umask(0o077)
    try:
        if sys.argv[1:2] == ["launch"]:
            require(len(sys.argv) == 3 and STATE.is_dir(), HINT)
            validate_host()
            Stack().launch(sys.argv[2])
        else:
            require(len(sys.argv) == 2 and sys.argv[1] in
                    ("setup", "verify", "doctor", "sync", "disable", "rotate", "rebuild-dev"))
            validate_host()
            if sys.argv[1] == "verify":
                verify(Stack)
                print("DBHub verification passed")
            else:
                Stack().manage(sys.argv[1])
    except Exception as exc:
        frames = []
        tb = exc.__traceback__
        while tb:
            frames.append(str(tb.tb_lineno))
            tb = tb.tb_next
        print(str(exc) if isinstance(exc, RuntimeError) else type(exc).__name__ + " at " + "/".join(frames),
              HINT, file=sys.stderr)
        sys.exit(1)
