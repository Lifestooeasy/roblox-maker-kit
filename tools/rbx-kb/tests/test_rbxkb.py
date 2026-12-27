"""Plain unittest suite for rbxkb. Run: python3 -m unittest discover -s tests -v
Builds a small fixture corpus (with deliberately broken inputs) in a temp dir; never touches the real index."""
import contextlib
import importlib.machinery
import importlib.util
import io
import json
import os
import shutil
import tempfile
import unittest

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
_l = importlib.machinery.SourceFileLoader("rbxkb", os.path.join(REPO, "bin", "rbxkb"))
_s = importlib.util.spec_from_loader("rbxkb", _l)
rbxkb = importlib.util.module_from_spec(_s)
_l.exec_module(rbxkb)

UISTROKE = """\
# generated
name: UIStroke
type: class
memory_category: Instances
summary: |
  Applies an outline to text or a UI border.
description: |
  `Class.UIStroke` applies an outline. Thickness is measured in pixels by default.
code_samples: []
inherits:
  - UIComponent
descendants: []
tags: []
deprecation_message: ''
properties:
  - name: UIStroke.Thickness
    summary: |
      Determines the stroke's thickness.
    description: |
      Measured in pixels (default) or scaled relative to the parent, depending on
      `Class.UIStroke.StrokeSizingMode|StrokeSizingMode`. Tweening this on text is expensive.
    type: float
    tags: []
    deprecation_message: ''
    security:
      read: None
      write: None
    thread_safety: ReadSafe
  - name: UIStroke.OldMode
    summary: |
      A removed thing.
    description: |
      Do not use.
    type: int
    tags:
      - Deprecated
    deprecation_message: 'Use ApplyStrokeMode instead.'
    security:
      read: None
      write: None
    thread_safety: ReadSafe
methods: []
events: []
callbacks: []
"""
UICOMPONENT = """\
name: UIComponent
type: class
summary: |
  Base for UI modifiers.
description: |
  Base class.
inherits:
  - Instance
tags:
  - NotCreatable
deprecation_message: ''
properties:
  - name: UIComponent.Sentinel
    summary: |
      Inherited-member probe.
    description: |
      Used by the inheritance test.
    type: int
    tags: []
    deprecation_message: ''
methods: []
events: []
"""
MSSM = """\
name: MemoryStoreSortedMap
type: class
summary: |
  A sorted map of keys to values in memory stores.
description: |
  Items expire after the expiration you give. Sorted by key or sort key.
inherits:
  - Instance
tags: []
deprecation_message: ''
properties: []
methods:
  - name: MemoryStoreSortedMap:GetAsync
    summary: |
      Retrieves the value of a key.
    description: |
      Retrieves the value of a key.
    parameters:
      - name: key
        type: string
        default:
        summary: |
          Key.
    returns:
      - type: Tuple
        summary: |
          Two values.
    tags:
      - Yields
    deprecation_message: ''
    security: None
    thread_safety: Unsafe
events: []
"""
ENUM = """\
name: ApplyStrokeMode
type: enum
summary: |
  Where to apply the stroke.
description: |
  Used by UIStroke.
tags: []
deprecation_message: ''
items:
  - name: Contextual
    summary: |
      Text.
    value: 0
    tags: []
    deprecation_message: ''
  - name: Border
    summary: |
      Border.
    value: 1
    tags: []
    deprecation_message: ''
"""
BIGCLASS = "name: BigThing\ntype: class\nsummary: |\n  Huge.\ndescription: |\n  Huge.\ninherits: []\ntags: []\ndeprecation_message: ''\nproperties:\n" + "".join(
    "  - name: BigThing.Prop%d\n    summary: |\n      %s\n    description: |\n      d\n    type: int\n    tags: []\n    deprecation_message: ''\n"
    % (i, "This property does a long winding thing with many words in its summary text here and there " * 2)
    for i in range(120)) + "methods: []\nevents: []\n"
RICH = """\
---
title: Rich text markup
description: Style strings.
---

Intro paragraph about rich text with `Class.TextLabel|TextLabel`.

## Enable rich text

Set **RichText** to true.

```lua
-- this comment line below must not become a heading
# not a heading either
title.RichText = true
```

## Supported tags

Use <b>bold</b> via the stroke tag and gradient tag.

### Stroke tag

A stroke tag outlines text.

## Escapes

Use &lt; to escape.
"""
STROKE_MD = "---\ntitle: Appearance modifiers\n---\n\n## Applying strokes\n\nUIStroke thickness scaling with resolution: use StrokeSizingMode.\n"
WIKI = "# Wiki page\n\n## Safe areas\n\nNotch insets and ScreenGui safe area handling for phones.\n"
NOTE = "# My note\n\n## Widgets\n\nShop window note.\n"
BAD_YAML = "name: Broken\ntype: class\nsummary: 'unterminated\nproperties:\n\t- bad\n"


class Base(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.mkdtemp(prefix="rbxkb-test-")
        t = cls.tmp

        def w(rel, text, mode="w"):
            p = os.path.join(t, rel)
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, mode, **({} if "b" in mode else {"encoding": "utf-8"})) as f:
                f.write(text)
            return p
        cls.w = staticmethod(w)
        w("docs/ui/rich-text.md", RICH)
        w("docs/ui/appearance.md", STROKE_MD)
        w("api/classes/UIStroke.yaml", UISTROKE)
        w("api/classes/UIComponent.yaml", UICOMPONENT)
        w("api/classes/MemoryStoreSortedMap.yaml", MSSM)
        w("api/classes/BigThing.yaml", BIGCLASS)
        w("api/enums/ApplyStrokeMode.yaml", ENUM)
        w("wiki/wiki.md", WIKI)
        w("notes/note.md", NOTE)
        # --- deliberately broken inputs ---
        cls.bad_yaml = w("api/classes/Broken.yaml", BAD_YAML)
        cls.bad_md = w("wiki/binary.md", b"# ok\n\xff\xfe\x00bad bytes \x80\n", "wb")
        cls.unreadable = None
        if hasattr(os, "geteuid") and os.geteuid() != 0:
            cls.unreadable = w("wiki/locked.md", "# locked\n\nsecret\n")
            os.chmod(cls.unreadable, 0)
        cfg = {"db": os.path.join(t, "db", "index.db"), "manifest": os.path.join(t, "none.json"),
               "catalogue_out": os.path.join(t, "cat", "gui-parts.md"),
               "sources": [
                   {"id": "docs", "kind": "md", "root": os.path.join(t, "docs"), "label": "fx-docs"},
                   {"id": "api", "kind": "api", "root": os.path.join(t, "api"), "label": "fx-api"},
                   {"id": "wiki", "kind": "md", "root": os.path.join(t, "wiki"), "label": "fx-wiki"},
                   {"id": "notes", "kind": "md", "root": os.path.join(t, "notes"), "label": "fx-notes"},
                   {"id": "gui", "kind": "md", "root": os.path.join(t, "no-such-dir"), "label": "fx-missing"}]}
        cls.cfgpath = os.path.join(t, "cfg.json")
        with open(cls.cfgpath, "w") as f:
            json.dump(cfg, f)
        cls.index_out = cls.run_cli(["index"])[1]

    @classmethod
    def tearDownClass(cls):
        if cls.unreadable:
            os.chmod(cls.unreadable, 0o600)
        shutil.rmtree(cls.tmp, ignore_errors=True)

    @classmethod
    def run_cli(cls, argv):
        buf = io.StringIO()
        with contextlib.redirect_stdout(buf):
            rc = rbxkb.main(["--config", cls.cfgpath] + argv)
        return rc, buf.getvalue()

    def words(self, s):
        return len(s.split())


class YamlReader(unittest.TestCase):
    def test_subset(self):
        d = rbxkb.load_yaml("a: 1\nb: 'it''s'\nc: |\n  line1\n  line2\nd:\n  - x: 1\n    y: [] \n  - z\ne: ''\nf: -\n")
        self.assertEqual(d["a"], 1)
        self.assertEqual(d["b"], "it's")
        self.assertEqual(d["c"], "line1\nline2\n")
        self.assertEqual(d["d"], [{"x": 1, "y": []}, "z"])
        self.assertEqual(d["e"], "")
        self.assertEqual(d["f"], "-")

    def test_malformed_inputs_raise(self):
        for bad in ["a: 'unterminated\n", "a: 1\n\tb: 2\n", "a: 1\n  b: 2\n", "a: [1, 2]\n", "a: 1\na: 2\n",
                    "- x\nkey: v\n"]:
            with self.assertRaises(rbxkb.YamlError, msg=bad):
                rbxkb.load_yaml(bad)


class MdChunker(unittest.TestCase):
    def test_sections_and_fence(self):
        title, ch = rbxkb.md_chunks(RICH, "x")
        self.assertEqual(title, "Rich text markup")
        heads = [c["heading"] for c in ch]
        self.assertIn("Enable rich text", heads)
        self.assertIn("Supported tags > Stroke tag", heads)
        self.assertFalse(any("not a heading" in h for h in heads), heads)
        enable = [c for c in ch if c["heading"] == "Enable rich text"][0]
        self.assertIn("not a heading either", enable["text"])  # kept as code text
        self.assertEqual(enable["anchor"], "enable-rich-text")
        tags = [c for c in ch if c["heading"] == "Supported tags"][0]
        self.assertNotIn("<b>", tags["text"])

    def test_long_section_split(self):
        body = "\n\n".join("para %d " % i + "word " * 60 for i in range(12))
        _, ch = rbxkb.md_chunks("## Big\n\n" + body, "t")
        self.assertGreater(len(ch), 2)
        self.assertTrue(all(len(c["text"].split()) < 400 for c in ch))


class IndexTests(Base):
    def test_counts_and_broken_inputs_reported(self):
        out = self.index_out
        self.assertIn("ERROR skipped", out)
        self.assertIn("Broken.yaml", out)       # malformed YAML reported
        self.assertIn("binary.md", out)         # undecodable file reported
        self.assertIn("WARNING source root missing", out)
        if self.unreadable:
            self.assertIn("locked.md", out)     # unreadable file reported
        rc, st = self.run_cli(["stats"])
        self.assertIn("api", st)
        self.assertIn("ERROR", st)
        # the good files were still indexed despite the broken ones
        rc, js = self.run_cli(["search", "UIStroke", "--json"])
        self.assertEqual(json.loads(js)["hits"][0]["title"], "UIStroke")

    def test_incremental(self):
        rc, out = self.run_cli(["index"])
        self.assertIn("indexed 0, unchanged", out)
        p = self.w("notes/extra.md", "# Extra\n\n## Zed\n\nunique-token-xylophone here\n")
        rc, out = self.run_cli(["index"])
        self.assertIn("indexed 1,", out)
        rc, js = self.run_cli(["search", "xylophone", "--json", "--source", "notes"])
        self.assertEqual(len(json.loads(js)["hits"]), 1)
        os.remove(p)
        rc, out = self.run_cli(["index"])
        self.assertIn("removed 1", out)
        rc, js = self.run_cli(["search", "xylophone", "--json"])
        self.assertEqual(rc, 1)


class SearchTests(Base):
    def hits(self, q, *extra):
        rc, js = self.run_cli(["search", q, "--json"] + list(extra))
        return json.loads(js)["hits"] if rc == 0 else []

    def test_class_name_ranks_first(self):
        h = self.hits("UIStroke")
        self.assertEqual((h[0]["source"], h[0]["kind"], h[0]["title"]), ("api", "class", "UIStroke"))
        h = self.hits("uistroke thickness")
        self.assertEqual(h[0]["title"], "UIStroke")  # class first even with extra words

    def test_member_after_class_and_concatenated_name(self):
        h = self.hits("sorted map expiration")
        self.assertEqual(h[0]["title"], "MemoryStoreSortedMap")

    def test_natural_language_finds_doc_section(self):
        h = self.hits("thickness scaling with resolution", "--source", "docs")
        self.assertEqual(h[0]["title"], "Appearance modifiers")
        self.assertEqual(h[0]["anchor"], "applying-strokes")

    def test_source_filter(self):
        h = self.hits("safe area notch")
        self.assertTrue(any(x["source"] == "wiki" for x in h))
        self.assertTrue(all(x["source"] == "wiki" for x in self.hits("safe area notch", "--source", "wiki")))
        self.assertEqual(self.hits("safe area notch", "--source", "api"), [])

    def test_snippet_length(self):
        for x in self.hits("pixels thickness property summary words", "-n", "10"):
            self.assertLessEqual(self.words(x["snippet"]), 60)

    def test_deprecated_flag_surfaces(self):
        h = self.hits("OldMode")
        self.assertIn("deprecated", h[0]["flags"])

    def test_no_results_nonzero(self):
        rc, out = self.run_cli(["search", "zzzqqqnotaword"])
        self.assertEqual(rc, 1)
        self.assertIn("No results", out)

    def test_default_output_capped(self):
        for i in range(30):
            self.w("notes/many%d.md" % i, "# Many %d\n\n## Section\n\n%s\n" % (i, "manyword " + "filler " * 80))
        self.run_cli(["index"])
        rc, out = self.run_cli(["search", "manyword", "-n", "30"])
        self.assertLessEqual(self.words(out), 440, out)
        self.assertIn("capped", out)
        rc, out = self.run_cli(["search", "manyword"])  # default -n 5
        self.assertLessEqual(self.words(out), 400)
        for i in range(30):
            os.remove(os.path.join(self.tmp, "notes", "many%d.md" % i))
        self.run_cli(["index"])


class ShowTests(Base):
    def test_show_section_only(self):
        p = os.path.join(self.tmp, "docs", "ui", "rich-text.md")
        rc, out = self.run_cli(["show", p, "--section", "Enable rich text"])
        self.assertIn("Set **RichText** to true", out)
        self.assertIn("title.RichText = true", out)
        self.assertNotIn("Supported tags", out.replace("Outline", ""))
        self.assertNotIn("Use <b>bold</b>", out)

    def test_show_section_includes_subsections(self):
        p = os.path.join(self.tmp, "docs", "ui", "rich-text.md")
        rc, out = self.run_cli(["show", p, "--section", "Supported tags"])
        self.assertIn("A stroke tag outlines text", out)
        self.assertNotIn("Use &lt; to escape", out)

    def test_show_by_id_and_max_lines(self):
        rc, js = self.run_cli(["search", "stroke tag outlines", "--json", "--source", "docs"])
        h = json.loads(js)["hits"][0]
        rc, out = self.run_cli(["show", str(h["id"])])
        self.assertIn("outlines text", out)
        rc, out = self.run_cli(["show", os.path.join(self.tmp, "docs", "ui", "rich-text.md"),
                                "--section", "Enable rich text", "--max-lines", "2"])
        self.assertIn("more lines", out)

    def test_show_without_section_is_outline_not_file(self):
        rc, out = self.run_cli(["show", os.path.join(self.tmp, "docs", "ui", "rich-text.md")])
        self.assertIn("Outline", out)
        self.assertNotIn("title.RichText = true", out)

    def test_unknown_section_lists_headings(self):
        rc, out = self.run_cli(["show", os.path.join(self.tmp, "docs", "ui", "rich-text.md"), "--section", "Nope"])
        self.assertIn("No heading matching", out)
        self.assertIn("Escapes", out)


class ApiTests(Base):
    def test_overview_and_member(self):
        rc, out = self.run_cli(["api", "uistroke"])
        self.assertIn("UIStroke  (class, inherits UIComponent > Instance)", out)
        self.assertIn("Thickness: float", out)
        self.assertIn("DEPRECATED", out)
        rc, out = self.run_cli(["api", "UIStroke", "Thickness"])
        self.assertIn("expensive", out)
        self.assertIn("Type: float", out)
        rc, out = self.run_cli(["api", "UIStroke", "OldMode"])
        self.assertIn("DEPRECATED: Use ApplyStrokeMode instead.", out)

    def test_inherited_member_found(self):
        rc, out = self.run_cli(["api", "UIStroke", "Sentinel"])
        self.assertIn("inherited by UIStroke", out)

    def test_method_signature_and_tags(self):
        rc, out = self.run_cli(["api", "MemoryStoreSortedMap", "GetAsync"])
        self.assertIn("GetAsync(key: string) -> Tuple", out)
        self.assertIn("thread:Unsafe", out)

    def test_enum_items(self):
        rc, out = self.run_cli(["api", "ApplyStrokeMode"])
        self.assertIn("Contextual = 0", out)

    def test_unknown_name_suggests(self):
        rc, out = self.run_cli(["api", "UIStrok"])
        self.assertEqual(rc, 1)
        self.assertIn("UIStroke", out)

    def test_big_class_output_capped(self):
        rc, out = self.run_cli(["api", "BigThing"])
        self.assertLessEqual(self.words(out), 430, self.words(out))
        rc, full = self.run_cli(["api", "BigThing", "--full"])
        self.assertGreater(self.words(full), 1000)


class CatalogueTests(Base):
    def test_generate_and_broken_class_reported(self):
        out = os.path.join(self.tmp, "cat", "x.md")
        n, warns = rbxkb.generate_catalogue(os.path.join(self.tmp, "api"), out, {"commit": "abcdef123456"})
        with open(out, encoding="utf-8") as f:
            text = f.read()
        self.assertIn("GENERATED", text)
        self.assertIn("## UIStroke", text)
        self.assertIn("Thickness: float", text)
        self.assertIn("Deprecated members: OldMode", text)
        self.assertTrue(any("Broken.yaml" in w for w in warns), warns)   # broken input reported, run completed
        self.assertTrue(any("key member" in w for w in warns))           # curated names missing from YAML are flagged


if __name__ == "__main__":
    unittest.main()
