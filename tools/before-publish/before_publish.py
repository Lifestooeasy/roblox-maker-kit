#!/usr/bin/env python3
"""The last look before a version goes out. Publishes nothing: it says yes or no.

  python3 before_publish.py --file build/game.rbxl --tests build/run.txt [--least 300]
          [--never "TestTools *= *true"] [--must "SAVE_VERSION *= *4"] [--source src] [--live "live-*"]

--tests   the output of the whole test run; its last count has to read "N passed ... 0 failed" (or "0 specs failed")
--least   fewer passed than this is a no: tests that vanish are not green
--never   a pattern that no file under --source may hold; --must: one that has to be there. Both may be given several times
--live    how you tag what is live. The newest one has to be inside this version, or the update throws work away
"""
import argparse
import pathlib
import re
import subprocess
import sys

COUNT = re.compile(r"(\d+) passed.*?(\d+) (?:specs )?failed")


def git(folder, *words):
    got = subprocess.run(["git", *words], cwd=folder, capture_output=True, text=True)
    return got.returncode, got.stdout.strip()


def look(folder, file, tests, least=1, never=(), must=(), source="src", live="live-*"):
    """Every reason against publishing, as sentences. An empty list is a yes."""
    folder, no = pathlib.Path(folder), []
    code, stamp = git(folder, "log", "-1", "--format=%ct")
    if code:
        return ["this folder is not a git repository with a commit"]
    made = int(stamp)
    if git(folder, "status", "--porcelain", "--untracked-files=no")[1]:
        no.append("there are changes that are not committed: what goes out would be in no commit")
    dated = [row.split(" ", 1) for row in git(folder, "for-each-ref", "refs/tags/" + live, "--format=%(creatordate:unix) %(refname:short)")[1].splitlines()]
    newest = max((int(when) for when, _ in dated), default=0)
    tags = [name for when, name in dated if int(when) == newest]  # two in the same second: both have to be in it
    if not tags:
        if live != "none":
            no.append(f"no tag {live}: tag the version that is live, or give --live none for the very first one")
    for tag in tags:
        if git(folder, "merge-base", "--is-ancestor", tag, "HEAD")[0]:
            no.append(f"{tag} is live, and this version does not contain it: publishing would throw away what lies between")
    for what, path in (("the place file", folder / file), ("the test run", folder / tests)):
        if not path.is_file():
            no.append(f"{what} {path.name} is not there")
        elif path.stat().st_mtime < made:
            no.append(f"{what} {path.name} is older than the last commit: make it again")
    if (folder / tests).is_file():
        counts = COUNT.findall((folder / tests).read_text(encoding="utf-8", errors="replace"))
        if not counts:
            no.append("the test run has no line with 'N passed, 0 failed': it did not come to its end")
        elif int(counts[-1][1]):
            no.append(f"{counts[-1][1]} failed in the test run")
        elif int(counts[-1][0]) < least:
            no.append(f"only {counts[-1][0]} passed, at least {least} are expected: where are the others?")
    files = [p for p in sorted((folder / source).rglob("*")) if p.suffix in (".luau", ".lua", ".json")]
    if not files:
        no.append(f"nothing to look through in {source}")
    texts = {p: p.read_text(encoding="utf-8", errors="replace") for p in files}
    for pattern in never:
        no += [f"{p.relative_to(folder)} holds {pattern!r}" for p, text in texts.items() if re.search(pattern, text)]
    no += [f"{pattern!r} is nowhere in {source}" for pattern in must if not any(re.search(pattern, text) for text in texts.values())]
    return no


def main(argv=None):
    ask = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ask.add_argument("--file", required=True)
    ask.add_argument("--tests", required=True)
    ask.add_argument("--least", type=int, default=1)
    ask.add_argument("--never", action="append", default=[])
    ask.add_argument("--must", action="append", default=[])
    ask.add_argument("--source", default="src")
    ask.add_argument("--live", default="live-*")
    args = vars(ask.parse_args(argv))
    no = look(".", **args)
    for one in no:
        print("NO  " + one)
    commit = git(".", "rev-parse", "--short", "HEAD")[1]
    print(f"{len(no)} reasons against it" if no else f"yes: {commit} may go out. After publishing: git tag live-{commit}")
    return 1 if no else 0


if __name__ == "__main__":
    sys.exit(main())
