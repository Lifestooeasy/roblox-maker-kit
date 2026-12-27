"""Build self-contained execute_luau chunks: prelude + Frame + Checks modules + ARGS + one op body."""
import json, os

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "luau")


def _read(rel):
    with open(os.path.join(ROOT, rel), encoding="utf-8") as f:
        return f.read()


def _module(name, rel):
    body = _read(rel).replace("--!strict", "")
    return "local %s = (function()\n%s\nend)()\n" % (name, body)


def long_string(s):
    level = 1
    while ("]" + "=" * level + "]") in s:
        level += 1
    eq = "=" * level
    return "[%s[%s]%s]" % (eq, s, eq)


def chunk(op, args=None, marker=None):
    """op: file stem in luau/ops (camera, restore_camera, device, gui_probe) or ('code', '<luau returning anything>')."""
    head = "-- studio-kit op=%s%s\n" % (op if isinstance(op, str) else "code", " id=" + marker if marker else "")
    parts = [head, _read("prelude.luau"), _module("Frame", "frame.luau"), _module("Checks", "gui_checks.luau"),
             "local ARGS = HttpService:JSONDecode(%s)\n" % long_string(json.dumps(args or {}))]
    if isinstance(op, tuple):
        # user code: wrapped so whatever it returns is JSON-encoded; errors come back as {ok=false, err}
        parts.append("local ok, res = pcall(function()\n%s\nend)\n"
                     "if not ok then return HttpService:JSONEncode({ok=false, err=tostring(res)}) end\n"
                     "local okE, enc = pcall(function() return HttpService:JSONEncode({ok=true, result=res}) end)\n"
                     "return if okE then enc else HttpService:JSONEncode({ok=true, result=tostring(res)})\n" % op[1])
    else:
        parts.append("return (function()\n%s\nend)()\n" % _read("ops/%s.luau" % op))
    return "".join(parts)
