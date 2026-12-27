#!/usr/bin/env python3
"""PostToolUse hook for mcp__Roblox_Studio__screen_capture: save the image to a file and replace the tool
output with a one-line text pointer, so the screenshot never enters the (expensive) model's context.

Opt out per call: capture_id starting with "show:" passes the image through unchanged.
Files go to $STUDIO_KIT_SHOT_DIR (default ~/.cache/studio-kit/shots/<session_id>/<capture_id>.<ext>).
Never blocks: on any error it prints nothing and exits 0, so Claude sees the original output.
"""
import base64, json, os, re, struct, sys


def image_blocks(resp):
    """Yield (mime, b64) from an MCP or Anthropic-style content array, or a dict wrapping one."""
    if isinstance(resp, dict):
        resp = resp.get("content", resp.get("result", []))
    if isinstance(resp, str):
        try:
            resp = json.loads(resp)
        except ValueError:
            return
    if not isinstance(resp, list):
        return
    for b in resp:
        if not isinstance(b, dict) or b.get("type") != "image":
            continue
        if "data" in b:
            yield b.get("mimeType") or b.get("mime_type") or "image/jpeg", b["data"]
        elif isinstance(b.get("source"), dict) and b["source"].get("data"):
            yield b["source"].get("media_type", "image/jpeg"), b["source"]["data"]


def size_of(data):
    if data[:8] == b"\x89PNG\r\n\x1a\n":
        return struct.unpack(">II", data[16:24])
    i = 2
    while i < len(data) - 9:  # JPEG SOFn scan
        if data[i] != 0xFF:
            i += 1
            continue
        m = data[i + 1]
        if m in (0xC0, 0xC1, 0xC2):
            h, w = struct.unpack(">HH", data[i + 5:i + 9])
            return w, h
        i += 2 + struct.unpack(">H", data[i + 2:i + 4])[0]
    return None


def main():
    try:
        ev = json.load(sys.stdin)
        cid = str((ev.get("tool_input") or {}).get("capture_id") or "capture")
        if cid.startswith("show:"):
            return 0
        blocks = list(image_blocks(ev.get("tool_response")))
        if not blocks:
            return 0
        d = os.environ.get("STUDIO_KIT_SHOT_DIR") or os.path.join(
            os.path.expanduser("~/.cache/studio-kit/shots"), re.sub(r"[^\w.-]", "_", ev.get("session_id", "nosession")))
        os.makedirs(d, exist_ok=True)
        lines = []
        for i, (mime, b64) in enumerate(blocks):
            data = base64.b64decode(b64)
            stem = re.sub(r"[^\w.-]", "_", cid) + ("" if i == 0 else "_%d" % i)
            ext = ".png" if "png" in mime else ".jpg"
            path, n = os.path.join(d, stem + ext), 2
            while os.path.exists(path):  # retakes keep their predecessors
                path, n = os.path.join(d, "%s-%d%s" % (stem, n, ext)), n + 1
            with open(path, "wb") as f:
                f.write(data)
            wh = size_of(data)
            lines.append("%s (%s, %d KB)" % (path, "%dx%d" % wh if wh else "?", len(data) // 1024))
        text = ("Screenshot saved, not shown to you (studio-kit offload hook): " + "; ".join(lines) +
                ". Check it with picture-judge/judge.py --shot <path> <contract>, or re-capture with capture_id 'show:<id>' "
                "if you truly must look.")
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PostToolUse",
                                                 "updatedMCPToolOutput": [{"type": "text", "text": text}]}}))
    except Exception:
        return 0
    return 0


if __name__ == "__main__":
    sys.exit(main())
