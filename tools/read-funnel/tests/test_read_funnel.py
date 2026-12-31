import json
import pathlib
import unittest

import read_funnel as rf

HERE = pathlib.Path(rf.__file__).parent
GAME = json.loads((HERE / "game.example.json").read_text())
DATA = json.loads((HERE / "numbers.example.json").read_text())


def flat(text):
    return " ".join(text.split())


class Page(unittest.TestCase):
    def test_the_step_that_loses_most_is_named(self):
        text = flat(rf.page(GAME, DATA, 24))
        for want in ("came 100 of 100 (200)", "first reward opened 45 of 100 (90) -90, 50 % 46 of 100 (92)", "MOST ARE LOST BEFORE: first reward opened (90 players)",
                     "first house stands 40 of 100 (80) -10, 11 % 65 of 100 (130)", "minute 1 80 of 100 (160) round 120, home 40", "first house stands 2-3 minutes (130 players)", "shop > Buy 31", "reward 51 of 100 (95)"):
            self.assertIn(want, text)
        self.assertNotIn("TOO FEW", text)

    def test_minutes_are_in_order(self):
        text = rf.page(GAME, DATA)
        self.assertLess(text.index("minute 3 "), text.index("minute 10 "))

    def test_nothing_came_and_not_read_are_two_things(self):
        none = rf.page(GAME, {"steps": {}, "did": []})
        self.assertIn("NO NUMBERS YET", none)
        self.assertNotIn("of 100", none)
        lost = rf.page(GAME, {"steps": None, "did": None})
        self.assertIn("COULD NOT BE READ", lost)
        self.assertNotIn("NO NUMBERS YET", lost)
        half = rf.page(GAME, {"steps": {"joined": 10}, "did": None})
        self.assertIn("not read", half)
        self.assertIn("TOO FEW", half)


class Fetch(unittest.TestCase):
    def server(self, broken=()):
        """A made-up Roblox: busy the first time, and slow with the event Still."""
        self.asked = []

        def send(method, path, body):
            self.asked.append((method, path, body))
            if len(self.asked) == 1:
                return 429, {"error": {"message": "slow down"}}
            if method == "GET":
                return 200, {"done": True, "response": {"values": [self.row(["1", "home"], 7)]}}
            what = body["filter"][0]["values"][0]
            if what in broken:
                return 403, {"error": {"message": "no"}}
            if what == "first1":
                return 200, {"done": True, "response": {"values": [self.row(["1"], 50), self.row(["2 play"], 40), self.row(["99"], 3)]}}
            if what == "Still":
                return 202, {"done": False, "path": "v1/universes/1/operations/metrics/abc"}
            return 200, {"done": True, "response": {"values": [self.row(["play"], 41)]}}
        return send

    @staticmethod
    def row(fields, n):
        return {"breakdowns": [{"value": f} for f in fields], "dataPoints": [{"value": n}]}

    def test_busy_and_slow_answers_are_waited_for(self):
        waits = []
        data = rf.fetch(GAME, "1", 24, self.server(), wait=waits.append)
        self.assertEqual(data["steps"], {"joined": 50, "play": 40})
        self.assertEqual(data["still"], [["1", "home", 7]])
        self.assertEqual(data["did"], [["play", 41]])
        self.assertEqual(waits, [4, 1.5])

    def test_a_refusal_is_no_zero(self):
        said = []
        data = rf.fetch(GAME, "1", 24, self.server(broken=("first1", "Did")), wait=lambda s: None, say=said.append)
        self.assertIsNone(data["steps"])
        self.assertIsNone(data["did"])
        self.assertEqual(len(said), 2)
        self.assertIn("COULD NOT BE READ", rf.page(GAME, data))


if __name__ == "__main__":
    unittest.main()
