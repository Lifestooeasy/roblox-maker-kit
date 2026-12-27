#!/usr/bin/env python3
"""Mock Roblox Studio MCP server (stdio JSON-RPC) for testing kit/shots.py and hooks without Studio.
Logs every tools/call to $MOCK_LOG as JSON lines. Behaviour keyed off the studio-kit op header in the Luau."""
import base64, io, json, os, re, sys

state = {"playing": bool(os.environ.get("MOCK_START_PLAYING")), "device": None, "orientation": "LandscapeRight"}
LOG = os.environ.get("MOCK_LOG")
VIEWPORTS = {"iphone_7": [667, 375], "iphone_13": [844, 390], "iphone_16_pro": [874, 402], "hd_1080": [1920, 1080], None: [1280, 720]}


def png(w, h):
    from PIL import Image, ImageDraw
    im = Image.new("RGB", (w, h), (40, 120, 200))
    ImageDraw.Draw(im).rectangle([w // 4, h // 4, 3 * w // 4, 3 * h // 4], fill=(250, 200, 40))
    b = io.BytesIO()
    im.save(b, "PNG")
    return base64.b64encode(b.getvalue()).decode()


def args_of(code):
    m = re.search(r"JSONDecode\(\[(=+)\[(.*?)\]\1\]\)", code, re.S)
    return json.loads(m.group(2)) if m else {}


def text(s, err=False):
    return {"content": [{"type": "text", "text": s if isinstance(s, str) else json.dumps(s)}], "isError": err}


def viewport():
    w, h = VIEWPORTS.get(state["device"], [1280, 720])
    mobile = state["device"] is not None and not state["device"].startswith("hd_")
    if mobile and state["orientation"].startswith("Portrait"):
        return [min(w, h), max(w, h)]
    return [max(w, h), min(w, h)] if mobile else [w, h]


def call(name, a):
    vp = viewport()
    if name == "list_roblox_studios":
        return text({"studios": [] if os.environ.get("MOCK_NO_STUDIO") else [{"id": "mock-1", "name": "demo.rbxl"}]})
    if name == "start_stop_play":
        if a.get("is_start") and os.environ.get("MOCK_START_FAILS"):
            state["playing"] = True  # Studio started but reported an error
            return text("start failed", True)
        state["playing"] = bool(a.get("is_start"))
        state["orientation"] = "LandscapeRight"  # Studio resets the simulated orientation when Play starts/stops
        return text("Game Started" if state["playing"] else "Game Stopped")
    if name == "execute_luau":
        code, dm = a["code"], a["datamodel_type"]
        if dm in ("Client", "Server") and not state["playing"]:
            return text("DataModel %s is not available" % dm, True)
        if dm == "Edit" and state["playing"] and "op=device" in code:
            return text("SetDeviceAsync cannot be called during play", True)
        op = re.search(r"studio-kit op=(\w+)", code).group(1)
        args = args_of(code)
        if op == "device":
            if args["device"] == "none":
                state["device"], state["orientation"] = None, "LandscapeRight"
                return text({"ok": True, "viewport": viewport()})
            if args["device"] not in VIEWPORTS:
                return text("unknown device " + args["device"], True)
            if args.get("orientation") and args["device"].startswith("hd_"):
                return text("orientation can only be set on mobile devices", True)
            state["device"] = args["device"]
            state["orientation"] = args.get("orientation") or "LandscapeRight"
            return text({"ok": True, "viewport": viewport()})
        if op == "set_orientation":
            if not os.environ.get("MOCK_ORIENT_BROKEN"):  # broken mode: Studio ignores the request, stays landscape
                state["orientation"] = args["orientation"]
            return text({"ok": True, "orientation": args["orientation"], "viewport": viewport()})
        if op == "camera":
            t = args.get("target", "")
            if "Missing" in t:
                return text({"ok": False, "err": "target not found: " + t})
            inframe = "TooBig" not in t
            return text({"ok": inframe, "orig": {"cf": [0, 10, 10, 1, 0, 0, 0, 1, 0, 0, 0, 1], "fov": 70, "type": "Fixed"},
                         "viewport": vp, "measured": {"inFrame": inframe, "fill": 0.42, "marginPx": 30 if inframe else -12,
                                                      "bounds": [100, 50, 600, 330]}})
        if op == "gui_probe":
            broken = "Broken" in (args.get("root") or "")
            res = {"ok": not broken, "issueCount": 2 if broken else 0, "counts": {"overlap_buttons": 2} if broken else {},
                   "issues": [], "viewport": vp, "consoleErrors": []}
            if args.get("crop"):
                res["crop"] = [vp[0] * 0.25, vp[1] * 0.25, vp[0] * 0.5, vp[1] * 0.5]
            return text(res)
        if op == "restore_camera":
            return text({"ok": True})
        if op == "code":
            if "error(" in code.split("local ok, res = pcall(function()")[-1].split("end)")[0]:
                return text({"ok": False, "err": "user error"})
            if "IsLoaded" in code:
                return text({"ok": True, "result": True})
            if "qa-result" in code:
                return text({"ok": True, "result": "qa-result"})
            return text({"ok": True, "result": None})
        return text("unknown op", True)
    if name == "screen_capture":
        return {"content": [{"type": "image", "mimeType": "image/png", "data": png(*vp)}], "isError": False}
    if name in ("user_mouse_input", "user_keyboard_input"):
        return text("Success")
    if name == "get_studio_state":
        return text("- Current Studio Mode: %s" % ("Play" if state["playing"] else "Edit"))
    return text("unknown tool " + name, True)


TOOLS = ["list_roblox_studios", "start_stop_play", "execute_luau", "screen_capture", "user_mouse_input",
         "user_keyboard_input", "get_studio_state"]

for line in sys.stdin:
    msg = json.loads(line)
    mid = msg.get("id")
    meth = msg.get("method")
    if mid is None:
        continue
    if meth == "initialize":
        res = {"protocolVersion": "2025-06-18", "capabilities": {"tools": {}}, "serverInfo": {"name": "mock-studio", "version": "0"}}
    elif meth == "tools/list":
        res = {"tools": [{"name": t, "description": t, "inputSchema": {"type": "object", "properties": {}}} for t in TOOLS]}
    elif meth == "tools/call":
        p = msg["params"]
        if LOG:
            with open(LOG, "a") as f:
                code = p["arguments"].get("code", "")
                m = re.search(r"studio-kit op=(\w+)", code)
                f.write(json.dumps({"tool": p["name"], "args": {k: (v if k != "code" else v[:60]) for k, v in p["arguments"].items()},
                                    "op": m.group(1) if m else None, "opargs": args_of(code) if m else None,
                                    "dm": p["arguments"].get("datamodel_type")}) + "\n")
        res = call(p["name"], p.get("arguments", {}))
    else:
        res = {}
    sys.stdout.write(json.dumps({"jsonrpc": "2.0", "id": mid, "result": res}) + "\n")
    sys.stdout.flush()
