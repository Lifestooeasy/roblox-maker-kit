"""Offline tests for the hooks."""
import base64, io, json, os, subprocess, sys, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
HOOKS = os.path.join(os.path.dirname(HERE), "hooks")
from PIL import Image  # noqa: E402


def run(hook, payload, env=None):
    r = subprocess.run([sys.executable, os.path.join(HOOKS, hook)], input=payload if isinstance(payload, str) else json.dumps(payload),
                       capture_output=True, text=True, timeout=30,
                       env=dict({k: v for k, v in os.environ.items() if not k.startswith("STUDIO_KIT_CTX")}, **(env or {})))
    return r.returncode, (json.loads(r.stdout) if r.stdout.strip() else None)


def jpeg_b64(w=320, h=180):
    b = io.BytesIO()
    Image.new("RGB", (w, h), (10, 20, 30)).save(b, "JPEG")
    return base64.b64encode(b.getvalue()).decode()


class Offload(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp()
        self.env = {"STUDIO_KIT_SHOT_DIR": self.d}

    def ev(self, resp, cid="hud-se"):
        return {"session_id": "s1", "hook_event_name": "PostToolUse", "tool_name": "mcp__Roblox_Studio__screen_capture",
                "tool_input": {"capture_id": cid, "studio_id": "x"}, "tool_response": resp}

    def test_mcp_shape_replaced_and_saved(self):
        rc, out = run("screenshot_offload.py", self.ev([{"type": "image", "data": jpeg_b64(), "mimeType": "image/jpeg"}]), self.env)
        self.assertEqual(rc, 0)
        repl = out["hookSpecificOutput"]["updatedMCPToolOutput"]
        self.assertEqual(repl[0]["type"], "text")
        self.assertIn("320x180", repl[0]["text"])
        self.assertTrue(os.path.exists(os.path.join(self.d, "hud-se.jpg")))

    def test_anthropic_shape_and_retake_kept(self):
        resp = [{"type": "image", "source": {"type": "base64", "media_type": "image/jpeg", "data": jpeg_b64()}}]
        run("screenshot_offload.py", self.ev(resp), self.env)
        rc, out = run("screenshot_offload.py", self.ev(resp), self.env)
        self.assertIn("hud-se-2.jpg", out["hookSpecificOutput"]["updatedMCPToolOutput"][0]["text"])

    def test_show_prefix_passes_through(self):
        rc, out = run("screenshot_offload.py", self.ev([{"type": "image", "data": jpeg_b64()}], cid="show:x"), self.env)
        self.assertIsNone(out)

    def test_text_only_and_garbage_pass_through(self):
        self.assertIsNone(run("screenshot_offload.py", self.ev([{"type": "text", "text": "error"}]), self.env)[1])
        rc, out = run("screenshot_offload.py", "not json{", self.env)  # BROKEN input: never blocks, never crashes
        self.assertEqual((rc, out), (0, None))


class ContextWatch(unittest.TestCase):
    def transcript(self, ctx):
        p = os.path.join(tempfile.mkdtemp(), "t.jsonl")
        with open(p, "w") as f:
            f.write(json.dumps({"type": "user", "message": {"content": "hi"}}) + "\n")
            f.write(json.dumps({"type": "assistant", "message": {"usage": {"input_tokens": 5, "cache_read_input_tokens": ctx - 1005,
                                                                            "cache_creation_input_tokens": 1000}}}) + "\n")
        return p

    def test_below_threshold_silent(self):
        _, out = run("context_watch.py", {"session_id": "cw1", "transcript_path": self.transcript(50_000)})
        self.assertIsNone(out)

    def test_warns_once(self):
        sid = "cw-%d" % os.getpid()
        ev = {"session_id": sid, "transcript_path": self.transcript(150_000)}
        _, out = run("context_watch.py", ev)
        self.assertIn("150k", out["hookSpecificOutput"]["additionalContext"])
        _, again = run("context_watch.py", ev)
        self.assertIsNone(again)
        os.remove(os.path.join(tempfile.gettempdir(), "studio-kit-ctx-%s.json" % sid))

    def test_stop_threshold_blocks(self):
        _, out = run("context_watch.py", {"session_id": "cw3", "transcript_path": self.transcript(300_000)},
                     {"STUDIO_KIT_CTX_STOP": "250000"})
        self.assertEqual(out["decision"], "block")

    def test_missing_transcript_is_silent(self):
        self.assertEqual(run("context_watch.py", {"session_id": "cw4", "transcript_path": "/nope"}), (0, None))


if __name__ == "__main__":
    unittest.main()
