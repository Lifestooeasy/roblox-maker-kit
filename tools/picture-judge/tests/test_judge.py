"""judge.py logic without any model: contract parsing, scoring, control gate, batching, JSON extraction."""
import json, os, sys, tempfile, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))
import judge  # noqa: E402
from PIL import Image  # noqa: E402


def make_fixture():
    d = tempfile.mkdtemp()
    imgs = []
    for i, col in enumerate([(200, 40, 40), (40, 200, 40), (40, 40, 200)]):
        p = os.path.join(d, "shot%d.png" % i)
        Image.new("RGB", (640, 360), col).save(p)
        imgs.append(p)
    c = os.path.join(d, "c.md")
    with open(c, "w") as f:
        f.write("# title\n1. A red panel fills the screen.\nnot a line\n2. Text reads PLAY.\n")
    return d, imgs, c


class FakeBackend:
    """Answers PASS for every line of every non-blank image, FAIL for blank controls (unless broken=True)."""
    def __init__(self, broken=False, drop_line=None):
        self.broken, self.drop_line, self.calls = broken, drop_line, []

    def __call__(self, items, model, max_edge):
        self.calls.append([it["id"] for it in items])
        imgs = []
        for k, it in enumerate(items, 1):
            blank = it["id"].startswith("control:blank")
            lines = [{"n": n, "pass": (not blank) or self.broken, "why": "x"} for n, _ in it["lines"] if n != self.drop_line]
            imgs.append({"image": k, "lines": lines})
        return {"images": imgs}, {"cost_usd": 0.001}


class Judge(unittest.TestCase):
    def setUp(self):
        self.d, self.imgs, self.c = make_fixture()

    def run_with(self, fake, extra=()):
        judge.call_cli = fake
        args = []
        for p in self.imgs:
            args += ["--shot", p, self.c]
        return judge.main(args + ["--out", os.path.join(self.d, "v.json"), "--seed", "1"] + list(extra))

    def test_contract_parse(self):
        self.assertEqual([n for n, _ in judge.parse_contract(self.c)], [1, 2])

    def test_all_pass_one_call_with_control(self):
        fake = FakeBackend()
        self.assertEqual(self.run_with(fake), 0)
        self.assertEqual(len(fake.calls), 1)  # 3 shots + control in ONE call
        self.assertEqual(sum(1 for i in fake.calls[0] if i.startswith("control:")), 1)
        v = json.load(open(os.path.join(self.d, "v.json")))
        self.assertTrue(v["controls_ok"])

    def test_broken_judge_caught_by_control(self):
        # a judge that passes everything (e.g. ignores the image) must be rejected
        self.assertEqual(self.run_with(FakeBackend(broken=True)), 2)

    def test_missing_line_is_fail(self):
        self.assertEqual(self.run_with(FakeBackend(drop_line=2)), 1)

    def test_batching(self):
        fake = FakeBackend()
        self.assertEqual(self.run_with(fake, ["--batch", "2"]), 0)
        self.assertEqual(len(fake.calls), 3)  # 1 real + 1 control per call
        self.assertTrue(all(any(i.startswith("control:") for i in c) for c in fake.calls))

    def test_extract_json_with_prose_and_escapes(self):
        t = 'Sure! {"images":[{"image":1,"lines":[{"n":1,"pass":true,"why":"a \\"quoted\\" {brace}"}]}]} done'
        self.assertEqual(judge.extract_json(t)["images"][0]["lines"][0]["why"], 'a "quoted" {brace}')

    def test_prep_image_downscales(self):
        p = os.path.join(self.d, "big.png")
        Image.new("RGB", (1920, 1080), (1, 2, 3)).save(p)
        _, _, size = judge.prep_image(p, 1280)
        self.assertEqual(size, (1280, 720))


if __name__ == "__main__":
    unittest.main()
