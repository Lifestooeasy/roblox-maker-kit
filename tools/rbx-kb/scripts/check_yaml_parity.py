#!/usr/bin/env python3
"""Check rbxkb's minimal YAML reader against PyYAML on every API reference file.

Needs PyYAML, which is NOT installed system-wide; run through uv:
    uv run --with pyyaml python scripts/check_yaml_parity.py [--self-test]
--self-test feeds a deliberately mismatching pair and must report a difference.
"""
import glob, importlib.machinery, importlib.util, os, sys
import yaml

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
loader = importlib.machinery.SourceFileLoader("rbxkb", os.path.join(REPO, "bin", "rbxkb"))
spec = importlib.util.spec_from_loader("rbxkb", loader)
rbxkb = importlib.util.module_from_spec(spec)
loader.exec_module(rbxkb)


def diff(a, b, path="$"):
    if type(a) is not type(b) and not (isinstance(a, (int, float)) and isinstance(b, (int, float))):
        return "%s: type %s vs %s (%r vs %r)" % (path, type(a).__name__, type(b).__name__, str(a)[:40], str(b)[:40])
    if isinstance(a, dict):
        if list(a) != list(b):
            return "%s: keys %s vs %s" % (path, list(a)[:6], list(b)[:6])
        for k in a:
            d = diff(a[k], b[k], path + "." + str(k))
            if d:
                return d
    elif isinstance(a, list):
        if len(a) != len(b):
            return "%s: len %d vs %d" % (path, len(a), len(b))
        for i, (x, y) in enumerate(zip(a, b)):
            d = diff(x, y, "%s[%d]" % (path, i))
            if d:
                return d
    elif a != b:
        return "%s: %r vs %r" % (path, str(a)[:60], str(b)[:60])
    return None


def main():
    if "--self-test" in sys.argv:
        d = diff({"a": "x\n"}, {"a": "x"})
        print("self-test (deliberately different inputs) ->", "DETECTED: " + d if d else "MISSED")
        return 0 if d else 1
    root = os.path.join(REPO, "sources", "creator-docs", "content", "en-us", "reference", "engine")
    files = sorted(glob.glob(root + "/**/*.yaml", recursive=True))
    bad = 0
    for f in files:
        text = open(f, encoding="utf-8").read()
        want = yaml.load(text, Loader=yaml.CSafeLoader if hasattr(yaml, "CSafeLoader") else yaml.SafeLoader)
        try:
            got = rbxkb.load_yaml(text)
        except Exception as e:
            print("PARSE FAIL", os.path.relpath(f, root), e)
            bad += 1
            continue
        d = diff(got, want)
        if d:
            bad += 1
            if bad <= 15:
                print("MISMATCH", os.path.relpath(f, root), d)
    print("%d files, %d mismatches" % (len(files), bad))
    return 1 if bad else 0


sys.exit(main())
