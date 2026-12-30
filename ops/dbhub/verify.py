"""Exercise the same operator and STDIO paths on a fresh isolated cluster."""
import fcntl
import json
import time
import os
import secrets
import subprocess
import tempfile
from pathlib import Path


def denied(action):
    try:
        action()
    except (RuntimeError, subprocess.CalledProcessError, BlockingIOError):
        return
    raise AssertionError("unexpected access")


def verify(factory):
    project = "rpverify" + secrets.token_hex(10)
    # Use the same Docker-shared filesystem as the operator profiles.
    from control import STATE, validate_host
    STATE.parent.mkdir(mode=0o700, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="dbhub test ", dir=STATE.parent) as directory:
        stack = factory(project, Path(directory))
        stack.check_empty()
        try:
            os.environ["DOCKER_HOST"] = "tcp://invalid:2375"
            try:
                denied(validate_host)
            finally:
                del os.environ["DOCKER_HOST"]
            stack.start()
            with (stack.dir / "lock").open("a") as lock:
                fcntl.flock(lock, fcntl.LOCK_EX)
                denied(lambda: stack.manage("setup"))
            stack.sql("CREATE DATABASE decoy")
            stack.sql("CREATE ROLE agent_dev_ro")
            denied(lambda: stack.manage("setup"))
            stack.sql("DROP ROLE agent_dev_ro")
            stack.manage("setup")
            enrollment = stack.state.read_bytes()
            wrong = json.loads(enrollment)
            wrong["root"] += "-other"
            stack.state.write_text(json.dumps(wrong))
            denied(lambda: stack.manage("setup"))
            stack.state.write_bytes(enrollment)
            original = (stack.dir / "agent_dev_ro").read_bytes()
            stack.compose("restart", "db")
            stack.start()
            stack.manage("doctor")
            stack.sql("CREATE TABLE public.dbhub_canary(value text); "
                      "INSERT INTO public.dbhub_canary VALUES ('synthetic-private-432')", stack.dev)
            stack.manage("setup")
            assert stack.sql("SELECT count(*) FROM public.dbhub_canary", stack.dev) == "1"
            assert json.loads(original)["password"] == json.loads((stack.dir / "agent_dev_ro").read_bytes())["password"]
            for role, db in stack.roles.items():
                with stack.session(role) as client:
                    assert client.call("initialize", {
                        "protocolVersion": "2025-11-25", "capabilities": {"elicitation":{"form":{}}},
                        "clientInfo": {"name": "verify", "version": "1"}
                    })["serverInfo"]["name"] == "routeprint"
                    client.notify("notifications/initialized")
                    check_isolation(stack)
                    tools = client.call("tools/list", {})["tools"]
                    assert {tool["name"] for tool in tools} == set(stack.tools(role))
                    if role.endswith("_ro"):
                        reads(stack, client, db)
                    else:
                        assert {tool["name"] for tool in tools} == {"preview_changes", "apply_changes"}
                        writes(stack, client, db)
            lifecycle(stack)
        finally:
            stack.cleanup()


def check_isolation(stack):
    from control import run
    container, = stack.objects("container", "dbhub")
    state = json.loads(run("inspect", container))[0]
    host = state["HostConfig"]
    assert state["Config"]["User"] == f"{os.getuid()}:{os.getgid()}"
    assert host["ReadonlyRootfs"] and not host["Privileged"] and "ALL" in host["CapDrop"]
    assert not host["PortBindings"] and not host["CapAdd"]
    assert set(state["NetworkSettings"]["Networks"]) == {stack.network}
    assert all(not mount["RW"] for mount in state["Mounts"] if mount["Type"] != "tmpfs")


def reads(stack, client, db):
    stack.sql("INSERT INTO countries(code,name,continent_code) "
              "SELECT 'sample-'||i,'Country','EU' FROM generate_series(1,111) i;"
              "INSERT INTO users(primary_email) VALUES ('synthetic-private-432@example.invalid');"
              "INSERT INTO active_storage_blobs(key,filename,service_name,byte_size,created_at) "
              "VALUES ('synthetic-private-432','synthetic-private-432','test',1,now())", db)
    rows = json.loads(client.tool("execute_sql", {"sql": "SELECT code FROM countries"}))["result"]
    assert len(rows) == 100
    stack.sql("UPDATE countries SET name=repeat('x',20000) WHERE code='sample-1'", db)
    client.tool("execute_sql", {"sql":"SELECT name FROM countries WHERE code='sample-1'"}, error=True)
    for table in ("users","user_sessions","active_storage_blobs","travel_segments","solid_queue_jobs"):
        client.tool("search_objects", {"table":table}, error=True)
        client.tool("execute_sql", {"sql":"SELECT * FROM " + table}, error=True)
    with subprocess.Popen(["docker", *stack.base, "exec", "-T", "-u", "postgres", "db",
                           "psql", "-XAtq", "-U", "postgres", "-d", db],
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True) as lock:
        lock.stdin.write("BEGIN; LOCK TABLE airports IN ACCESS EXCLUSIVE MODE; SELECT 1;\n")
        lock.stdin.flush()
        assert lock.stdout.readline().strip() == "1"
        started = time.monotonic()
        client.tool("execute_sql", {"sql":"SELECT iata_code FROM airports"}, error=True)
        assert 0.8 < time.monotonic() - started < 5
        lock.stdin.close()
    started = time.monotonic()
    client.tool("execute_sql", {"sql":"SELECT count(*) FROM countries a CROSS JOIN countries b "
                "CROSS JOIN countries c CROSS JOIN countries d CROSS JOIN countries e"}, error=True)
    assert 4 < time.monotonic() - started < 9
    for sql in ("SELECT * FROM users", "SELECT value FROM dbhub_canary",
                "SELECT params FROM import_runs", "SELECT pg_sleep(7)",
                "SELECT 1; DELETE FROM place_names", "SELECT * FROM pg_stat_activity",
                "SELECT pg_read_file('pg_hba.conf')", "SELECT set_config('role','postgres',false)",
                "SELECT 1 FROM airports JOIN users ON true", "EXPLAIN ANALYZE SELECT 1"):
        client.tool("execute_sql", {"sql": sql}, error=True)
    for name in ("catalog_counts", "missing_zones", "import_status", "grouped_failures"):
        assert db in client.tool(name, {})
    assert "iata_code" in client.tool("search_objects", {"table": "airports"})
    assert "structure.sql" in client.tool("table_ddl", {"table": "airports"})
    assert db in client.tool("airport_lookup", {"code": "SVO"})
    client.tool("airport_lookup", {"code": "SVO' OR true"}, error=True)
    client.tool("search_objects", {"table": "pg_roles"}, error=True)
    client.tool("preview_changes", {}, error=True)
    client.tool("execute_sql", {"sql": "SELECT 1; SELECT 2"}, error=True)
    sql = "SELECT ST_X(location::geometry) FROM places"
    assert db in client.tool("explain_sql", {"sql": sql})
    assert db in client.tool("execute_sql", {"sql": "SELECT count(*) FROM airports"})


def writes(stack, client, db):
    client.tool("execute_sql", {"sql": "DELETE FROM users"}, error=True)
    client.tool("apply_changes", {}, error=True)
    key = "dbdb0000-0000-4000-8000-000000000001"
    stack.sql(f"INSERT INTO places(id,kind,name,country_id,location) "
              f"SELECT '{key}','airport','DBHub fixture',id,'POINT(0 0)' FROM countries WHERE code='sample-2'", db)
    row = dict(place_id=key, locale="ru", name="DBHub: One", operation="insert")
    def preview(*changes):
        request = dict(changes=changes, count=len(changes))
        return json.loads(client.tool("preview_changes", request))["result"]
    first = preview(row)
    client.tool("apply_changes", dict(first, changes=[dict(row, name="DBHub: Other")]), error=True)
    first = preview(row)
    client.tool("apply_changes", dict(first, count=2), error=True)
    assert stack.sql("SELECT count(*) FROM place_names", db) == "0"
    for old in ("preview_sql", "insert_fixture", "update_fixture"):
        client.tool(old, {}, error=True)
    if db.endswith("test"):
        for bad in (dict(row, name="unsafe"), dict(row, place_id="00000000-0000-0000-0000-000000000000")):
            client.tool("preview_changes", dict(count=1,changes=[bad]), error=True)
    client.approve = False
    client.tool("apply_changes", preview(row), error=True)
    assert client.prompts == 1
    assert stack.sql("SELECT count(*) FROM place_names", db) == "0"
    client.approve = True
    if db.endswith("test"):
        # A concurrent Rails suite holds this shared lock for its lifetime.
        with subprocess.Popen(["docker", *stack.base, "exec", "-T", "-u", "postgres", "db",
                               "psql", "-XAtq", "-v", "ON_ERROR_STOP=1", "-U", "postgres", "-d", db],
                              stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True) as lock:
            lock.stdin.write("SELECT pg_try_advisory_lock_shared(730041);\n")
            lock.stdin.flush()
            assert lock.stdout.readline().strip() == "t"
            client.tool("apply_changes", preview(row), error=True)
            assert stack.sql("SELECT count(*) FROM place_names", db) == "0"
            lock.stdin.close()
    current = preview(row)
    client.tool("apply_changes", current)
    client.tool("apply_changes", current, error=True)
    update = dict(row,operation="update",name="DBHub: Two")
    stale = preview(update)
    stack.sql("UPDATE place_names SET updated_at=clock_timestamp() WHERE locale='ru'", db)
    client.tool("apply_changes", stale, error=True)
    assert stack.sql("SELECT name FROM place_names WHERE locale='ru'", db) == "DBHub: One"
    batch = preview(update, update)
    client.tool("apply_changes", batch, error=True)
    assert stack.sql("SELECT name FROM place_names WHERE locale='ru'", db) == "DBHub: One"
    client.tool("apply_changes", preview(update))
    client.tool("apply_changes", preview(dict(row,operation="delete",name="")))


def lifecycle(stack):
    reader = stack.dir / "agent_dev_ro"
    old = reader.read_bytes()
    stack.sql("ALTER TABLE airports ADD COLUMN new_private_field text", stack.dev)
    denied(lambda: stack.manage("doctor"))
    stack.manage("sync")
    assert stack.sql("SELECT has_column_privilege('agent_dev_ro','airports','new_private_field','SELECT')",
                     stack.dev) == "f"
    args, env = stack.command("agent_dev_ro")
    with subprocess.Popen(args, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                          stderr=subprocess.DEVNULL, text=True) as live:
        from control import Client
        connected = Client(live)
        connected.call("initialize", dict(protocolVersion="2025-03-26", capabilities={},
                                         clientInfo=dict(name="stale", version="1")))
        connected.notify("notifications/initialized")
        stack.sql("ALTER TABLE airports DROP COLUMN new_private_field", stack.dev)
        connected.tool("catalog_counts", {}, error=True)
        reader.unlink()
        denied(lambda: stack.manage("sync"))
        live.wait(timeout=15)
        assert not stack.sql("SELECT 1 FROM pg_stat_activity WHERE usename='agent_dev_ro'")
    # Simulate interruption after credential replacement, before activation.
    verify_access = stack.verify_access
    def interrupt():
        raise RuntimeError("interrupted rotation")
    stack.verify_access = interrupt
    denied(lambda: stack.manage("rotate"))
    assert not stack.sql("SELECT 1 FROM pg_roles WHERE rolname LIKE 'agent_%' AND rolcanlogin")
    stack.verify_access = verify_access
    stack.manage("rotate")
    assert json.loads(reader.read_bytes())['password'] != json.loads(old)['password']
    current = reader.read_bytes()
    previous = json.loads(current)
    previous["password"] = json.loads(old)["password"]
    reader.write_text(json.dumps(previous))
    try:
        denied(lambda: stack.verify_role("agent_dev_ro"))
    finally:
        reader.write_bytes(current)
    stack.manage("disable")
    stack.manage("doctor")
    denied(lambda: stack.manage("sync"))
    stack.manage("setup")
    queue = stack.dev + "_queue"
    stack.sql("INSERT INTO solid_queue_jobs(queue_name,class_name,arguments,created_at,updated_at) "
              "VALUES ('default','Check','synthetic-private-432',now(),now())", queue)
    denied(lambda: stack.manage("rebuild-dev"))
    stack.sql("UPDATE solid_queue_jobs SET finished_at=now()", queue)
    stack.manage("setup")
    stack.manage("rebuild-dev")
    assert stack.sql("SELECT count(*) FROM solid_queue_jobs", queue) == "1"
    assert stack.sql("SELECT count(*) FROM countries", "routeprint_test") == "111"
    assert stack.sql("SELECT count(*) FROM countries", stack.dev) == "0"
    stack.compose("run", "--rm", "-T", "--no-deps", "-e", "RAILS_ENV=test", "web",
                  "bin/rails", "db:test:prepare", timeout=240)
    denied(lambda: stack.manage("doctor"))
    stack.manage("sync")
    logs = stack.compose("logs", "db")
    assert "synthetic-private-432" not in logs
    assert all(json.loads((stack.dir / role).read_text())["password"] not in logs for role in stack.roles)
    stack.manage("disable")
