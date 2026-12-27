#!/usr/bin/env python3
"""PostToolBatch hook: warn the model (and the user) when the session context passes size thresholds.

Every tool call re-reads the whole context, so a 300k-token session pays ~3x per call what a 100k one does.
Reads the newest assistant `usage` from the transcript (input + cache read + cache write = context size).
  STUDIO_KIT_CTX_WARN  (default 120000): one-time nudge to finish the step and hand off
  STUDIO_KIT_CTX_STOP  (default off, e.g. 250000): stop the agentic loop before the next model call
State per session in $TMPDIR/studio-kit-ctx-<session>.json so each threshold fires once.
"""
import json, os, re, sys, tempfile


def last_context_tokens(path, max_bytes=2_000_000):
    try:
        with open(path, "rb") as f:
            f.seek(0, 2)
            size = f.tell()
            f.seek(max(0, size - max_bytes))
            tail = f.read().decode("utf-8", "replace").splitlines()
    except OSError:
        return None
    for line in reversed(tail):
        if '"usage"' not in line or '"assistant"' not in line:
            continue
        try:
            d = json.loads(line)
        except ValueError:
            continue
        if d.get("type") == "assistant" and not d.get("isSidechain"):
            u = (d.get("message") or {}).get("usage") or {}
            return (u.get("input_tokens") or 0) + (u.get("cache_read_input_tokens") or 0) + (u.get("cache_creation_input_tokens") or 0)
    return None


def main():
    try:
        ev = json.load(sys.stdin)
    except ValueError:
        return 0
    ctx = last_context_tokens(ev.get("transcript_path") or "")
    if not ctx:
        return 0
    warn = int(os.environ.get("STUDIO_KIT_CTX_WARN", "120000"))
    stop = int(os.environ.get("STUDIO_KIT_CTX_STOP", "0"))
    sid = re.sub(r"[^\w-]", "_", ev.get("session_id", "x"))
    sf = os.path.join(tempfile.gettempdir(), "studio-kit-ctx-%s.json" % sid)
    try:
        with open(sf) as f:
            st = json.load(f)
    except (OSError, ValueError):
        st = {}
    out = None
    if stop and ctx >= stop:
        out = {"decision": "block", "reason": "studio-kit: context is %dk tokens (stop at %dk). Write a handoff note "
               "(what is done, what is next, file paths) and end; a fresh session continues." % (ctx // 1000, stop // 1000)}
    elif ctx >= warn and not st.get("warned"):
        st["warned"] = ctx
        msg = ("studio-kit: this session's context is now %dk tokens; every further call re-reads all of it. "
               "Finish the current step, write a short handoff (done / next / paths), and stop so the next step "
               "starts in a fresh session." % (ctx // 1000))
        out = {"systemMessage": msg, "hookSpecificOutput": {"hookEventName": "PostToolBatch", "additionalContext": msg}}
    if out:
        with open(sf, "w") as f:
            json.dump(st, f)
        print(json.dumps(out))
    return 0


if __name__ == "__main__":
    sys.exit(main())
