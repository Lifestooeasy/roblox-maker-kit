"""python3 -m unittest tests.test_agent_cost   (from agent-cost). The logs are made up."""
import json
import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1]))
import agent_cost  # noqa: E402


def step(id, fresh=0, again=0, stored=0, written=0, tool=None, model="large"):
    content = [{"type": "tool_use", "name": tool, "input": {}}] if tool else []
    return {"message": {"id": id, "model": model, "content": content, "usage": {
        "input_tokens": fresh, "cache_read_input_tokens": again, "cache_creation_input_tokens": stored, "output_tokens": written}}}


def answer(letters):
    return {"message": {"role": "user", "content": [{"type": "tool_result", "content": "SECRET" + "x" * (letters - 6)}]}}


class Cost(unittest.TestCase):
    def setUp(self):
        self.box = tempfile.TemporaryDirectory()
        self.addCleanup(self.box.cleanup)
        self.root = pathlib.Path(self.box.name)

    def log(self, name, *rows, tail=""):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text("\n".join(json.dumps(row) for row in rows) + tail)
        return path

    def test_prices(self):
        one = agent_cost.chat(self.log("game/a.jsonl", step("1", fresh=100, again=1000, stored=80, written=20)))
        self.assertEqual(dict(one["cost"]), {"fresh": 100, "read again": 100, "stored": 100, "written": 100})
        self.assertEqual(one["most"], 1180)

    def test_a_step_in_two_lines_counts_once(self):
        one = agent_cost.chat(self.log("game/a.jsonl", step("1", fresh=10), step("1", fresh=10, tool="Edit"), step("2", fresh=30)))
        self.assertEqual((one["steps"], one["sum"], one["before change"]), (2, 40, 10))

    def test_bands_and_limit(self):
        self.log("game/big.jsonl", step("1", again=500_000))
        self.log("game/s/subagents/agent-x.jsonl", step("1", again=100_000))
        chats = agent_cost.collect(self.root)
        text = agent_cost.report(chats, limit=200_000)
        self.assertIn(" 83 %  over 400k", text)
        self.assertIn("1 chats carried more than 200k; they took 83 %", text)
        self.assertEqual([one["helper"] for one in chats], [False, True])

    def test_only_the_project_and_the_days_asked_for(self):
        self.log("game/a.jsonl", step("1", fresh=1))
        path = self.log("other/b.jsonl", step("1", fresh=1))
        self.assertEqual(len(agent_cost.collect(self.root, "game")), 1)
        self.assertEqual(len(agent_cost.collect(self.root, now=path.stat().st_mtime + 8 * 86400)), 0)

    def test_half_a_line_at_the_end_and_nothing_said_is_printed(self):
        path = self.log("game/a.jsonl", step("1", fresh=5), answer(20_000), answer(5_000), tail='\n{"message": {"id"')
        text = agent_cost.report([agent_cost.chat(path)])
        self.assertIn("50 % of the answers, 80 % of the letters", text)
        self.assertNotIn("SECRET", text)

    def test_no_logs_is_not_a_success(self):
        self.assertEqual(agent_cost.main(["--root", str(self.root)]), 1)


if __name__ == "__main__":
    unittest.main()
