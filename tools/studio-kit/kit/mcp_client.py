"""Minimal stdio MCP client (no dependencies) for driving Roblox Studio's MCP server from a script.

Why: every Studio action made by an LLM costs one model turn that re-reads the whole context, and every
screen_capture drops a ~1.7k-token image into that context. A script talking MCP directly costs zero tokens.
"""
import base64, json, os, subprocess, threading, queue, time

STUDIO_MCP = "/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP"


class MCPError(RuntimeError):
    pass


class MCPClient:
    def __init__(self, cmd=None, env=None, timeout=120):
        self.cmd = cmd or [os.environ.get("STUDIO_MCP_CMD", STUDIO_MCP)]
        self.timeout = timeout
        self.proc = subprocess.Popen(self.cmd, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                     stderr=subprocess.DEVNULL, env=env, bufsize=0)
        self._id = 0
        self._q = queue.Queue()
        threading.Thread(target=self._reader, daemon=True).start()
        self.server_info = self.request("initialize", {
            "protocolVersion": "2025-06-18", "capabilities": {},
            "clientInfo": {"name": "studio-kit", "version": "0.1"}})
        self.notify("notifications/initialized", {})

    def _reader(self):
        for line in self.proc.stdout:
            line = line.strip()
            if not line:
                continue
            try:
                self._q.put(json.loads(line))
            except ValueError:
                pass
        self._q.put(None)

    def _send(self, obj):
        self.proc.stdin.write((json.dumps(obj) + "\n").encode())
        self.proc.stdin.flush()

    def notify(self, method, params):
        self._send({"jsonrpc": "2.0", "method": method, "params": params})

    def request(self, method, params, timeout=None):
        self._id += 1
        rid = self._id
        self._send({"jsonrpc": "2.0", "id": rid, "method": method, "params": params})
        deadline = time.time() + (timeout or self.timeout)
        while True:
            left = deadline - time.time()
            if left <= 0:
                raise MCPError("timeout waiting for %s" % method)
            try:
                msg = self._q.get(timeout=left)
            except queue.Empty:
                raise MCPError("timeout waiting for %s" % method)
            if msg is None:
                raise MCPError("server exited during %s" % method)
            if msg.get("id") == rid and ("result" in msg or "error" in msg):
                if "error" in msg:
                    raise MCPError(json.dumps(msg["error"])[:500])
                return msg["result"]
            if "method" in msg and "id" in msg:  # server->client request (ping, roots, ...): answer empty
                self._send({"jsonrpc": "2.0", "id": msg["id"], "result": {}})

    def tools(self):
        return [t["name"] for t in self.request("tools/list", {}).get("tools", [])]

    def call(self, name, args, timeout=None):
        """Returns (texts, images[(mime, bytes)], is_error)."""
        r = self.request("tools/call", {"name": name, "arguments": args}, timeout)
        texts, images = [], []
        for c in r.get("content", []):
            if c.get("type") == "text":
                texts.append(c.get("text", ""))
            elif c.get("type") == "image":
                images.append((c.get("mimeType", "image/png"), base64.b64decode(c.get("data", ""))))
        return texts, images, bool(r.get("isError"))

    def close(self):
        try:
            self.proc.stdin.close()
            self.proc.terminate()
            self.proc.wait(5)
        except Exception:
            self.proc.kill()
