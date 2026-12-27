#!/usr/bin/env python3
"""Batched Studio capture: one command runs a whole shot list over the Studio MCP server, with zero LLM tokens.

    python3 kit/shots.py shots.json [--dry-run] [--studio NAME] [--out DIR]

For each shot it (1) puts Studio in the right device / play state, grouping shots so each device switch and
play start happens once, (2) runs optional setup steps (Luau, mouse, keyboard), (3) frames the subject from its
bounding box and re-measures it with the engine, (4) runs the numeric GUI probe, (5) captures the screen to a
file (plus a crop of one GUI element if asked). It writes <out>/manifest.json and prints one line per shot.
Exit 0 all shots ok, 1 some shot failed a numeric check, 2 setup/connection error.

Shot list (JSON):
{
  "studio": "demo.rbxl",                 # name substring or id; optional if exactly one Studio is connected
  "out": "out/r1",                      # relative to the shot file
  "setup": [{"datamodel": "Edit", "code": "..."}],          # once, before any shot
  "teardown": [{"datamodel": "Edit", "code": "..."}],       # always run at the end (after play is stopped)
  "shots": [{
     "id": "house-top",                 # file name stem
     "device": "iphone_16_pro",         # optional; Edit-only API, so play is stopped around device switches
     "orientation": "LandscapeLeft",    # optional, phone/tablet devices only (ignored for desktop); checked by viewport size
     "play": false,                     # true -> shot taken in a running playtest (Client datamodel)
     "before": [{"datamodel": "Client", "code": "..."}, {"mouse": [...user_mouse_input actions...]},
                {"keys": [...user_keyboard_input actions...]}, {"sleep": 0.5}],
     "frame": {"target": "Workspace.House", "view": "front|back|left|right|top|threequarter|iso|[x,y,z]",
               "ortho": false, "fovDeg": 70, "padding": 0.08},
     "probe": {"root": "LocalPlayer.PlayerGui", "touch": true, "crop": "LocalPlayer.PlayerGui.Main.House"},
     "capture": true,                   # false -> numbers only
     "captureIfFramingFails": false,
     "contract": "contracts/house.md",  # passed through to the manifest for judge.py
     "control": false                   # true = deliberately broken shot that the judge must FAIL
  }]
}
"""
import argparse, io, json, os, re, sys, time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import luau_ops  # noqa: E402
from mcp_client import MCPClient, MCPError  # noqa: E402


DESKTOP_PREFIXES = ("hd_", "fhd", "uhd", "4k", "desktop", "laptop", "macbook", "monitor", "console", "tv", "xbox", "playstation")


def is_mobile(device):
    """Orientation exists only on phone/tablet devices; Studio errors on SetOrientationAsync for desktop ones."""
    return bool(device) and device != "none" and not str(device).lower().startswith(DESKTOP_PREFIXES)


def orientation_error(orientation, viewport):
    """None if the viewport matches the requested orientation, else a message. No silent fallback."""
    if not viewport or len(viewport) < 2:
        return "orientation %s: no viewport size reported, cannot verify" % orientation
    w, h = viewport[0], viewport[1]
    if orientation.startswith("Portrait") and w > h:
        return "orientation %s requested but the viewport is landscape (%sx%s)" % (orientation, w, h)
    if orientation.startswith("Landscape") and h > w:
        return "orientation %s requested but the viewport is portrait (%sx%s)" % (orientation, w, h)
    return None


class Driver:
    def __init__(self, client, studio_id, log):
        self.c, self.sid, self.log = client, studio_id, log
        self.calls = 0
        self.playing = False
        self.play_uncertain = False  # a start request was sent but not confirmed: Play may be running, stop it on exit
        self.device = None
        self.device_touched = False  # the kit asked for device simulation: it must stop it on exit
        self.device_viewport = None
        self.orient_applied = None   # viewport after the orientation was applied in the current Play session
        self.orig_cam = None

    def tool(self, name, args, timeout=None):
        self.calls += 1
        a = dict(args)
        a["studio_id"] = self.sid
        return self.c.call(name, a, timeout)

    def luau(self, datamodel, op, args=None):
        texts, _, err = self.tool("execute_luau", {"datamodel_type": datamodel, "code": luau_ops.chunk(op, args)})
        raw = "\n".join(texts).strip()
        if err:
            return {"ok": False, "err": raw[:500]}
        # execute_luau may wrap the return value in prose; take the outermost JSON object
        s, e = raw.find("{"), raw.rfind("}")
        try:
            return json.loads(raw[s:e + 1]) if s >= 0 else {"ok": False, "err": "no JSON: " + raw[:200]}
        except ValueError:
            return {"ok": False, "err": "bad JSON: " + raw[:200]}

    def sync_initial_state(self):
        """Studio may already be playing (e.g. an earlier aborted run): stop Play first instead of erroring."""
        texts, _, err = self.tool("get_studio_state", {})
        m = re.search(r"Current Studio Mode:\s*(\w+)", " ".join(texts))
        if not err and m and m.group(1).lower() != "edit":
            self.log("Studio is in %s mode at start; stopping Play first" % m.group(1))
            self.playing = True
            self.set_play(False)

    def set_play(self, want):
        if want == self.playing:
            return
        self.orient_applied = None  # Studio resets the simulated orientation whenever Play starts or stops
        if want:
            self.play_uncertain = True
        texts, _, err = self.tool("start_stop_play", {"is_start": want})
        if err:
            raise MCPError("start_stop_play failed: " + " ".join(texts)[:300])
        self.playing = want
        if not want:
            self.play_uncertain = False
        if want:  # wait until the client is up and the local player has a PlayerGui
            for _ in range(40):
                r = self.luau("Client", ("code", "local p=game:GetService('Players').LocalPlayer\n"
                                                 "return p ~= nil and p:FindFirstChildOfClass('PlayerGui') ~= nil and game:IsLoaded()"))
                if r.get("ok") and r.get("result") is True:
                    return
                time.sleep(0.5)
            raise MCPError("client did not become ready after start_stop_play")
        time.sleep(0.5)

    def set_device(self, device, orientation=None):
        if not is_mobile(device):
            orientation = None  # SetOrientationAsync errors on desktop devices
        if device is None or (device, orientation) == self.device:
            return
        self.set_play(False)
        self.device_touched = True
        self.orient_applied = None
        args = {"device": device}
        if orientation:
            args["orientation"] = orientation
        r = self.luau("Edit", "device", args)
        if not r.get("ok"):
            raise MCPError("device %s: %s" % (device, r.get("err")))
        self.device = (device, orientation)
        self.device_viewport = r.get("viewport")

    def check_orientation(self, shot):
        """Make a mobile shot's orientation real and verify it by viewport size. Returns an error string or None.
        Play resets the orientation to landscape, so in Play it is set again from a Client-datamodel step."""
        ori = shot.get("orientation")
        if not ori or not is_mobile(shot.get("device")):
            return None
        if shot.get("play"):
            if self.orient_applied is None:
                r = self.luau("Client", "set_orientation", {"orientation": ori})
                if not r.get("ok"):
                    return "orientation %s in Play: %s" % (ori, r.get("err"))
                self.orient_applied = r.get("viewport") or []
            vp = self.orient_applied
        else:
            vp = self.device_viewport
        return orientation_error(ori, vp)

    def stop_device(self):
        r = self.luau("Edit", "device", {"device": "none"})
        if not r.get("ok"):
            raise MCPError("stop device simulation: %s" % r.get("err"))
        self.device, self.device_touched = None, False

    def cleanup(self, teardown):
        """Every exit path: stop Play if the kit started it, restore the camera, stop device simulation, run teardown.
        Each step is tried even if an earlier one failed."""
        def step(label, fn):
            try:
                fn()
            except Exception as e:  # noqa: BLE001 - cleanup must not stop at the first failure
                print("WARNING: cleanup %s failed: %s" % (label, e), file=sys.stderr)
        if self.playing or self.play_uncertain:
            def stop_play():
                self.playing = True  # force the stop call even if our bookkeeping lost track
                self.set_play(False)
            step("stop play", stop_play)
        if self.orig_cam:
            step("restore camera", lambda: self.luau("Edit", "restore_camera", self.orig_cam))
        if self.device_touched:
            step("stop device simulation", self.stop_device)
        for t in teardown:
            def run_td(t=t):
                r = self.luau(t.get("datamodel", "Edit"), ("code", t["code"]))
                if not r.get("ok"):
                    print("WARNING: teardown step failed: %s" % r.get("err"), file=sys.stderr)
            step("teardown", run_td)


def order_shots(shots):
    """Group by (device, play) in first-appearance order so each switch happens once; keeps order within a group."""
    groups, keys = {}, []
    for s in shots:
        k = (s.get("device"), s.get("orientation"), bool(s.get("play")))
        if k not in groups:
            groups[k] = []
            keys.append(k)
        groups[k].append(s)
    # edit-mode groups for one device before its play-mode group
    return [s for k in keys for s in groups[k]]


def crop_image(data, rect, viewport, path):
    from PIL import Image
    im = Image.open(io.BytesIO(data))
    sx = im.width / float(viewport[0])
    sy = im.height / float(viewport[1])
    if abs(sx - sy) / max(sx, sy) > 0.03:
        return None, "aspect mismatch image %dx%d vs viewport %sx%s; crop skipped" % (im.width, im.height, viewport[0], viewport[1])
    x, y, w, h = rect
    box = (max(0, int(x * sx)), max(0, int(y * sy)), min(im.width, int((x + w) * sx)), min(im.height, int((y + h) * sy)))
    if box[2] - box[0] < 16 or box[3] - box[1] < 16:
        return None, "crop too small"
    im.crop(box).save(path)
    return path, None


def run_shot(d, shot, out_dir):
    rec = {"id": shot["id"], "status": "ok", "notes": []}
    play = bool(shot.get("play"))
    dm = "Client" if play else "Edit"
    d.set_device(shot.get("device"), shot.get("orientation"))
    d.set_play(play)
    ori_err = d.check_orientation(shot)
    if ori_err:
        rec["status"] = "orientation_failed"
        rec["notes"].append(ori_err)
        return rec
    for step in shot.get("before", []):
        if "code" in step:
            r = d.luau(step.get("datamodel", dm), ("code", step["code"]))
            if not r.get("ok"):
                rec["status"] = "setup_failed"
                rec["notes"].append("before: " + str(r.get("err"))[:300])
                return rec
            if r.get("result") is not None:  # a step may return numbers; keep them so probes can be recorded
                rec.setdefault("before_results", []).append(r["result"])
        elif "mouse" in step:
            texts, _, err = d.tool("user_mouse_input", {"datamodel_type": step.get("datamodel", "Client"), "actions": step["mouse"]})
            if err:
                rec["status"] = "setup_failed"
                rec["notes"].append("mouse: " + " ".join(texts)[:300])
                return rec
        elif "keys" in step:
            texts, _, err = d.tool("user_keyboard_input", {"datamodel_type": step.get("datamodel", "Client"), "actions": step["keys"]})
            if err:
                rec["status"] = "setup_failed"
                rec["notes"].append("keys: " + " ".join(texts)[:300])
                return rec
        elif "sleep" in step:
            time.sleep(float(step["sleep"]))
    if shot.get("frame"):
        args = dict(shot["frame"])
        args["client"] = play
        r = d.luau(dm, "camera", args)
        rec["frame"] = {k: r.get(k) for k in ("ok", "err", "viewport", "eye", "lookAt", "fovDeg", "distance", "measured")}
        if r.get("orig") and d.orig_cam is None and not play:
            d.orig_cam = r["orig"]
        if not r.get("ok"):
            rec["status"] = "framing_failed"
            if not shot.get("captureIfFramingFails"):
                return rec
        time.sleep(float(shot.get("settle", 0.3)))
    probe = None
    if shot.get("probe") is not None:
        probe = d.luau(dm, "gui_probe", shot["probe"] or {})
        rec["probe"] = probe
        if not probe.get("ok"):
            rec["status"] = "probe_failed" if rec["status"] == "ok" else rec["status"]
    if shot.get("capture", True):
        texts, images, err = d.tool("screen_capture", {"capture_id": shot["id"]})
        if err or not images:
            rec["status"] = "capture_failed"
            rec["notes"].append(" ".join(texts)[:300])
            return rec
        mime, data = images[0]
        ext = ".png" if "png" in mime else ".jpg"
        path = os.path.join(out_dir, shot["id"] + ext)
        with open(path, "wb") as f:
            f.write(data)
        rec["image"] = path
        try:
            from PIL import Image
            rec["image_size"] = list(Image.open(io.BytesIO(data)).size)
        except Exception:
            pass
        if probe and probe.get("crop") and probe.get("viewport"):
            cpath, why = crop_image(data, probe["crop"], probe["viewport"], os.path.join(out_dir, shot["id"] + ".crop.png"))
            if cpath:
                rec["crop_image"] = cpath
            else:
                rec["notes"].append(why)
    if shot.get("contract"):
        rec["contract"] = shot["contract"]
    if shot.get("control"):
        rec["control"] = True  # deliberately broken shot (e.g. key element hidden): the judge must FAIL it
    return rec


def summary_line(r):
    bits = ["%-24s %-15s" % (r["id"], r["status"])]
    m = (r.get("frame") or {}).get("measured") or {}
    if m:
        bits.append("frame fill=%s margin=%spx inFrame=%s" % (m.get("fill"), m.get("marginPx"), m.get("inFrame")))
    p = r.get("probe")
    if p:
        bits.append("probe issues=%s %s errs=%d" % (p.get("issueCount"), json.dumps(p.get("counts") or {}, separators=(",", ":")),
                                                   len(p.get("consoleErrors") or [])))
    if r.get("image"):
        bits.append(os.path.basename(r["image"]))
    return "  ".join(bits)


def pick_studio(client, want):
    texts, _, err = client.call("list_roblox_studios", {})
    studios = json.loads("".join(texts) or "{}").get("studios", []) if not err else []
    if not studios:
        raise MCPError("no Studio connected (open the place and enable the MCP server in Assistant settings)")
    if want:
        hits = [s for s in studios if s["id"] == want or (s.get("name") or "").find(want) >= 0]
    else:
        hits = studios
    if len(hits) != 1:
        raise MCPError("need exactly one Studio match for %r, got %s" % (want, json.dumps(studios)))
    return hits[0]["id"], hits[0].get("name")


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("shotfile")
    ap.add_argument("--studio")
    ap.add_argument("--out")
    ap.add_argument("--dry-run", action="store_true", help="print the planned order and MCP call budget; no Studio")
    ap.add_argument("--mcp-cmd", help="override the MCP server command (tests use a mock)")
    a = ap.parse_args(argv)
    with open(a.shotfile) as f:
        spec = json.load(f)
    base = os.path.dirname(os.path.abspath(a.shotfile))
    out_dir = os.path.join(base, a.out or spec.get("out", "out"))
    shots = order_shots(spec["shots"])
    ids = [s["id"] for s in shots]
    if len(set(ids)) != len(ids):
        print("ERROR: duplicate shot ids", file=sys.stderr)
        return 2
    if a.dry_run:
        for s in shots:
            print("%-24s device=%s play=%s frame=%s probe=%s" % (s["id"], s.get("device"), bool(s.get("play")),
                                                                 bool(s.get("frame")), s.get("probe") is not None))
        return 0
    os.makedirs(out_dir, exist_ok=True)
    t0 = time.time()
    client = MCPClient(cmd=a.mcp_cmd.split() if a.mcp_cmd else None, timeout=180)
    results, rc, d = [], 0, None
    try:
        sid, sname = pick_studio(client, a.studio or spec.get("studio"))
        d = Driver(client, sid, print)
        d.sync_initial_state()
        for step in spec.get("setup", []):
            r = d.luau(step.get("datamodel", "Edit"), ("code", step["code"]))
            if not r.get("ok"):
                raise MCPError("setup failed: %s" % r.get("err"))
        for s in shots:
            r = run_shot(d, s, out_dir)
            results.append(r)
            print(summary_line(r), flush=True)
            if r["status"] != "ok":
                rc = 1
    except MCPError as e:
        print("ERROR: %s" % e, file=sys.stderr)
        rc = 2
    finally:
        if d is not None:
            d.cleanup(spec.get("teardown", []))
        client.close()
    manifest = {"studio": locals().get("sname"), "shots": results, "mcp_calls": d.calls if d is not None else 0,
                "seconds": round(time.time() - t0, 1), "out": out_dir}
    with open(os.path.join(out_dir, "manifest.json"), "w") as f:
        json.dump(manifest, f, indent=1)
    print("manifest: %s  shots=%d  mcp_calls=%d  %.1fs" % (os.path.join(out_dir, "manifest.json"), len(results),
                                                          manifest["mcp_calls"], manifest["seconds"]))
    return rc


if __name__ == "__main__":
    sys.exit(main())
