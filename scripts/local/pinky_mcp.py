#!/usr/bin/env python3
"""Drive Pinky's MCP server from a terminal.

Pinky's MCP server is stdio JSON-RPC; `pinkyctl mcp` forwards to the running
app over a unix socket. This script does the same handshake an agent does,
so you can script a task without an agent in the loop.

Usage:
  ./pinky_mcp.py steps steps.json      run a list of steps in one session
  ./pinky_mcp.py call <tool> '<json>'  one tool call (connect first yourself)
  ./pinky_mcp.py tools                 print the tool list

Steps file: a JSON array, for example

  [
    {"tool": "phone_connect", "args": {"task": "open Clock"}},
    {"tool": "phone_observe", "args": {}},
    {"tool": "phone_launch", "args": {"app": "com.apple.mobiletimer"}},
    {"tool": "phone_release", "args": {"outcome": "done", "summary": "opened Clock"}}
  ]

If Pinky answers `approval_pending` (a card on the iPhone or in the app),
the call is repeated once with the approval_id it returned, waiting for the
person. `read_only: true` on phone_connect makes every action that would
ask be refused instead, so a scripted read cannot turn into a change.

The MCP session ends when this process does, and Pinky releases the phone
then, as with any agent that disconnects.
"""

import json
import os
import select
import subprocess
import sys

APP_BINARIES = [
    "/Applications/Pinky.app/Contents/MacOS/Pinky",
    os.path.expanduser("~/Applications/Pinky.app/Contents/MacOS/Pinky"),
]


def pinky_command():
    """pinkyctl from the PATH, else the app's own executable."""
    from shutil import which

    exe = which("pinkyctl")
    if exe:
        return [exe]
    for p in APP_BINARIES:
        if os.path.exists(p):
            return [p]
    raise SystemExit("pinkyctl not found: install Pinky, or pass its path")


class Session:
    def __init__(self):
        self.p = subprocess.Popen(
            pinky_command() + ["mcp"],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            stderr=subprocess.PIPE, text=True, bufsize=1,
        )
        self._id = 0
        self.call("initialize", {
            "protocolVersion": "2025-06-18", "capabilities": {},
            "clientInfo": {"name": "pinky-mcp-cli", "version": "1"},
        })
        self._notify("notifications/initialized")

    def _send(self, obj):
        self.p.stdin.write(json.dumps(obj) + "\n")
        self.p.stdin.flush()

    def _notify(self, method):
        self._send({"jsonrpc": "2.0", "method": method})

    def _recv(self, timeout):
        r, _, _ = select.select([self.p.stdout], [], [], timeout)
        if not r:
            return None
        line = self.p.stdout.readline()
        if not line:
            return None
        try:
            return json.loads(line)
        except json.JSONDecodeError:
            return {"raw": line}

    def call(self, tool, args=None, timeout=120):
        self._id += 1
        mid = self._id
        self._send({"jsonrpc": "2.0", "id": mid, "method": "tools/call",
                    "params": {"name": tool, "arguments": args or {}}})
        resp = self._recv(timeout)
        text = _text(resp)
        if "approval_pending" in text:
            aid = _approval_id(text)
            if aid:
                print(f"  (approval pending: {aid})", file=sys.stderr, flush=True)
                args = dict(args or {})
                args["approval_id"] = aid
                self._id += 1
                mid = self._id
                self._send({"jsonrpc": "2.0", "id": mid, "method": "tools/call",
                            "params": {"name": tool, "arguments": args}})
                resp = self._recv(timeout)
                text = _text(resp)
        return text

    def tools(self):
        self._id += 1
        self._send({"jsonrpc": "2.0", "id": self._id, "method": "tools/list"})
        return self._recv(20)

    def close(self):
        try:
            self.p.terminate()
            self.p.wait(timeout=5)
        except Exception:
            self.p.kill()


def _text(resp):
    if resp is None:
        return ""
    if "error" in resp:
        return "ERROR " + json.dumps(resp["error"], ensure_ascii=False)
    return (resp.get("result", {}).get("content") or [{}])[0].get("text") or ""


def _approval_id(text):
    try:
        return json.loads(text[text.index("{"):]).get("approval_id")
    except Exception:
        return None


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    mode = argv[1]
    s = Session()
    try:
        if mode == "tools":
            r = s.tools()
            tools = (r or {}).get("result", {}).get("tools", [])
            for t in tools:
                print(t.get("name"))
            return 0
        if mode == "call":
            tool = argv[2]
            args = json.loads(argv[3]) if len(argv) > 3 else {}
            print(s.call(tool, args))
            return 0
        if mode == "steps":
            steps = json.load(open(argv[2], encoding="utf-8"))
            for i, step in enumerate(steps, 1):
                print(f"--- {i}. {step['tool']} ---", flush=True)
                print(s.call(step["tool"], step.get("args") or {})[:4000], flush=True)
            return 0
        print(__doc__)
        return 2
    finally:
        s.close()


if __name__ == "__main__":
    sys.exit(main(sys.argv))
