"""kit/shots.py against the mock Studio MCP server: call budget, grouping, framing gate, crops, exit codes."""
import json, os, subprocess, sys, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
MOCK = "%s %s" % (sys.executable, os.path.join(HERE, "mock_studio.py"))


def run(spec, env_extra=None):
    d = tempfile.mkdtemp()
    sf = os.path.join(d, "shots.json")
    with open(sf, "w") as f:
        json.dump(spec, f)
    log = os.path.join(d, "calls.jsonl")
    env = dict(os.environ, MOCK_LOG=log, **(env_extra or {}))
    r = subprocess.run([sys.executable, os.path.join(ROOT, "kit", "shots.py"), sf, "--mcp-cmd", MOCK],
                       capture_output=True, text=True, env=env, timeout=120)
    calls = []
    if os.path.exists(log):
        with open(log) as f:
            calls = [json.loads(l) for l in f]
    man = os.path.join(d, spec.get("out", "out"), "manifest.json")
    manifest = None
    if os.path.exists(man):
        with open(man) as f:
            manifest = json.load(f)
    return r, calls, manifest


SPEC = {"studio": "demo", "out": "out", "shots": [
    {"id": "house-front", "frame": {"target": "Workspace.House", "view": "front"}},
    {"id": "menu-se", "device": "iphone_7", "play": True, "probe": {"touch": True, "crop": "LocalPlayer.PlayerGui.Main.Menu"},
     "before": [{"code": "workspace:SetAttribute('x', 1)"}, {"mouse": [{"action": "moveTo", "x": 1, "y": 1}]}], "contract": "c.md"},
    {"id": "house-top", "frame": {"target": "Workspace.House", "view": "top", "ortho": True}},
    {"id": "menu-pro", "device": "iphone_16_pro", "play": True, "probe": {}},
    {"id": "shop-se", "device": "iphone_7", "play": True, "probe": {}},
]}


def ops(calls, op):
    return [c for c in calls if c.get("op") == op]


def device_state_after(calls):
    """Last device op wins: 'none' means simulation was stopped."""
    d = ops(calls, "device")
    return d[-1]["opargs"]["device"] if d else None


class Shots(unittest.TestCase):
    def test_happy_path_budget_and_grouping(self):
        r, calls, man = run(SPEC)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        tools = [c["tool"] for c in calls]
        self.assertEqual(tools.count("screen_capture"), 5)
        # grouping: iphone_7 shots run together -> one device switch per distinct device
        devs = [c for c in calls if c["op"] == "device" and c["opargs"]["device"] != "none"]
        self.assertEqual(len(devs), 2)
        self.assertEqual(ops(calls, "device")[-1]["opargs"]["device"], "none")  # device simulation stopped at the end
        starts = [c for c in calls if c["tool"] == "start_stop_play" and c["args"]["is_start"]]
        self.assertEqual(len(starts), 2)
        order = [s["id"] for s in man["shots"]]
        self.assertEqual(order, ["house-front", "house-top", "menu-se", "shop-se", "menu-pro"])
        self.assertTrue(os.path.exists(man["shots"][2]["crop_image"]))
        self.assertTrue(all(os.path.exists(s["image"]) for s in man["shots"]))
        self.assertEqual(man["shots"][2]["contract"], "c.md")
        # whole run = 1 list + MCP calls in manifest; per shot well under the old 4.7 Studio calls + 6.8 model turns
        self.assertLessEqual(man["mcp_calls"], 30)
        # camera restored at the end
        self.assertIn("op=restore_camera", calls[-1]["args"].get("code", "") + calls[-2]["args"].get("code", ""))
        print("\nhappy path: %d MCP calls for %d shots, 0 model turns" % (man["mcp_calls"], len(order)))

    def test_broken_framing_skips_capture(self):
        spec = {"out": "o", "shots": [{"id": "big", "frame": {"target": "Workspace.TooBig"}},
                                      {"id": "gone", "frame": {"target": "Workspace.Missing"}}]}
        r, calls, man = run(spec)
        self.assertEqual(r.returncode, 1)
        self.assertEqual([s["status"] for s in man["shots"]], ["framing_failed", "framing_failed"])
        self.assertNotIn("screen_capture", [c["tool"] for c in calls])

    def test_broken_probe_flags_shot(self):
        r, calls, man = run({"out": "o", "shots": [{"id": "bad", "probe": {"root": "LocalPlayer.PlayerGui.Broken"}}]})
        self.assertEqual(r.returncode, 1)
        self.assertEqual(man["shots"][0]["status"], "probe_failed")
        self.assertIn("overlap_buttons", r.stdout)

    def test_failing_setup_step(self):
        r, calls, man = run({"out": "o", "shots": [{"id": "s", "before": [{"code": "error('boom')"}]}]})
        self.assertEqual(man["shots"][0]["status"], "setup_failed")
        self.assertNotIn("screen_capture", [c["tool"] for c in calls])

    def test_before_step_result_is_recorded_in_manifest(self):
        r, calls, man = run({"out": "o", "shots": [{"id": "s", "before": [{"code": "return 'qa-result'"}, {"code": "local x = 1"}]}]})
        self.assertEqual(man["shots"][0]["before_results"], ["qa-result"])  # the step that returns nothing adds nothing

    def test_teardown_runs_even_after_failure(self):
        spec = {"out": "o", "setup": [{"code": "workspace:SetAttribute('k', 1)"}],
                "teardown": [{"code": "workspace:SetAttribute('k', nil) -- TEARDOWN"}],
                "shots": [{"id": "big", "play": True, "frame": {"target": "Workspace.TooBig"}}]}
        r, calls, man = run(spec)
        self.assertEqual(r.returncode, 1)
        tail = [c["tool"] for c in calls[-2:]]
        self.assertEqual(tail, ["start_stop_play", "execute_luau"])  # play stopped, then teardown

    def test_no_studio_is_error(self):
        r, calls, man = run(SPEC, {"MOCK_NO_STUDIO": "1"})
        self.assertEqual(r.returncode, 2)
        self.assertIn("no Studio connected", r.stderr)

    def test_duplicate_ids_rejected(self):
        r, calls, man = run({"out": "o", "shots": [{"id": "a"}, {"id": "a"}]})
        self.assertEqual(r.returncode, 2)

    # --- fix 1: desktop devices never get SetOrientationAsync -------------------------------------------------
    def test_desktop_device_gets_no_orientation(self):
        spec = {"out": "o", "shots": [{"id": "d", "device": "hd_1080", "orientation": "LandscapeLeft"}]}
        r, calls, man = run(spec)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        dev = ops(calls, "device")[0]
        self.assertNotIn("orientation", dev["opargs"])
        self.assertEqual(man["shots"][0]["status"], "ok")

    def test_phone_device_keeps_orientation(self):
        r, calls, man = run({"out": "o", "shots": [{"id": "p", "device": "iphone_13", "orientation": "Portrait"}]})
        self.assertEqual(ops(calls, "device")[0]["opargs"].get("orientation"), "Portrait")

    # --- fix 2: portrait survives Play, verified by viewport -----------------------------------------------------
    def test_portrait_in_play_is_set_from_client_and_verified(self):
        spec = {"out": "o", "shots": [{"id": "pp", "device": "iphone_13", "orientation": "Portrait", "play": True},
                                      {"id": "pp2", "device": "iphone_13", "orientation": "Portrait", "play": True}]}
        r, calls, man = run(spec)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        so = ops(calls, "set_orientation")
        self.assertEqual(len(so), 1)  # once per Play session, not per shot
        self.assertEqual((so[0]["dm"], so[0]["opargs"]["orientation"]), ("Client", "Portrait"))
        tools = [c["tool"] for c in calls]
        self.assertLess(tools.index("start_stop_play"), calls.index(so[0]))
        for s in man["shots"]:
            self.assertEqual(s["image_size"], [390, 844])  # portrait image, not the silent landscape one

    def test_portrait_edit_mode_verified(self):
        r, calls, man = run({"out": "o", "shots": [{"id": "pe", "device": "iphone_13", "orientation": "Portrait"}]})
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual(man["shots"][0]["image_size"], [390, 844])
        self.assertEqual(ops(calls, "set_orientation"), [])

    def test_broken_landscape_viewport_for_portrait_shot_fails(self):
        spec = {"out": "o", "shots": [{"id": "pp", "device": "iphone_13", "orientation": "Portrait", "play": True}]}
        r, calls, man = run(spec, {"MOCK_ORIENT_BROKEN": "1"})  # Studio ignores the Client-side request
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertEqual(man["shots"][0]["status"], "orientation_failed")
        self.assertIn("landscape", man["shots"][0]["notes"][0])
        self.assertNotIn("screen_capture", [c["tool"] for c in calls])

    def test_orientation_error_helper(self):
        sys.path.insert(0, os.path.join(ROOT, "kit"))
        import shots
        self.assertIsNone(shots.orientation_error("Portrait", [390, 844]))
        self.assertIn("landscape", shots.orientation_error("Portrait", [844, 390]))
        self.assertIn("portrait", shots.orientation_error("LandscapeLeft", [390, 844]))
        self.assertIn("no viewport", shots.orientation_error("Portrait", None))
        self.assertFalse(shots.is_mobile("hd_1080"))
        self.assertTrue(shots.is_mobile("iphone_13"))

    # --- fix 3: teardown on every exit path; already-playing start ---------------------------------------------
    def test_device_simulation_stopped_after_mid_run_failure(self):
        spec = {"out": "o", "shots": [{"id": "a", "device": "iphone_7", "play": True},
                                      {"id": "b", "device": "bogus_device"}]}
        r, calls, man = run(spec)
        self.assertEqual(r.returncode, 2)
        self.assertIn("bogus_device", r.stderr)
        self.assertEqual(device_state_after(calls), "none")

    def test_play_stopped_if_start_request_fails(self):
        # the start request errors but Studio may have started anyway: the kit must still send a stop
        spec = {"out": "o", "shots": [{"id": "a", "device": "iphone_7", "play": True}]}
        r, calls, man = run(spec, {"MOCK_START_FAILS": "1"})
        self.assertEqual(r.returncode, 2)
        plays = [c["args"]["is_start"] for c in calls if c["tool"] == "start_stop_play"]
        self.assertEqual(plays, [True, False])
        self.assertEqual(device_state_after(calls), "none")

    def test_already_playing_is_stopped_first(self):
        spec = {"out": "o", "shots": [{"id": "a", "device": "iphone_7"}]}
        r, calls, man = run(spec, {"MOCK_START_PLAYING": "1"})
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        first = [c for c in calls if c["tool"] in ("start_stop_play", "execute_luau")][0]
        self.assertEqual((first["tool"], first["args"].get("is_start")), ("start_stop_play", False))

    def test_already_playing_and_setup_fails_still_stops_play(self):
        spec = {"out": "o", "setup": [{"code": "error('boom')"}], "shots": [{"id": "a"}]}
        r, calls, man = run(spec, {"MOCK_START_PLAYING": "1"})
        self.assertEqual(r.returncode, 2)
        self.assertIn("setup failed", r.stderr)
        stops = [c for c in calls if c["tool"] == "start_stop_play" and not c["args"]["is_start"]]
        self.assertEqual(len(stops), 1)  # stopped once up front; not left running, not stopped twice


if __name__ == "__main__":
    unittest.main()
