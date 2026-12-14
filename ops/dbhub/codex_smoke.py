"""Local Codex App Server smoke test. No model turn or application records."""
import json
import os
import signal
import subprocess
from pathlib import Path

signal.alarm(150)
roles = ["agent_dev_ro", "agent_test_ro", "agent_dev_rw", "agent_test_rw"]
config = Path(".codex/config.toml").read_text()


def request(method, **params):
    print(json.dumps(dict(id=1, method=method, params=params)), file=server.stdin, flush=True)
    for line in server.stdout:
        reply = json.loads(line)
        if "method" in reply:
            if "id" in reply:
                raise RuntimeError("Unexpected client approval or authentication request")
            continue
        if reply.get("id") == 1:
            if "error" in reply:
                raise RuntimeError(method + " failed: " + str(reply["error"]["code"]))
            return reply["result"]
    raise RuntimeError("Codex disconnected")


with subprocess.Popen(["codex", "app-server"], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                      stderr=subprocess.DEVNULL, text=True) as server:
    try:
        request("initialize", clientInfo={"name":"routeprint_check","version":"1"},
                capabilities={"experimentalApi":True})
        print('{"method":"initialized"}', file=server.stdin, flush=True)
        thread = request("thread/start", cwd=os.getcwd(), ephemeral=True)["thread"]["id"]
        for role in roles:
            status = request("mcpServerStatus/list", threadId=thread, serverName=role)
            tools = status["data"][0]["tools"]
            section = config.split("[mcp_servers." + role + "]\n")[1]
            expected = json.loads(section.split("enabled_tools = ")[1].splitlines()[0])
            assert sorted(tools) == sorted(expected)
            if role.endswith("ro"):
                for _ in range(2):
                    result = request("mcpServer/tool/call", threadId=thread, server=role,
                                     tool="catalog_counts", arguments={})
                    assert not result.get("isError")
                    data = json.loads(result["content"][0]["text"])
                    assert data["database"] == ("routeprint_test" if "test" in role else "routeprint_development")
            print(role, "discovered", len(tools), "tools", flush=True)
    finally:
        server.terminate()
