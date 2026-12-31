#!/usr/bin/env python3
"""Runs your Luau specs side by side, slowest first, and leaves out those for which nothing has changed since they passed.

  python3 fast_tests.py FOLDER               what has changed (the others count as passed)
  python3 fast_tests.py FOLDER shop saves    only specs with one of these words in their path; always run
  python3 fast_tests.py FOLDER --all         every spec: before you publish
  python3 fast_tests.py FOLDER --why         only say what would run, and which file is the reason

A spec is `*.spec.luau` and is started in its own folder with `lune run NAME`; if yours are started by a runner:
  python3 fast_tests.py code --here --command "lune run tests/run {spec}"      from FOLDER, {spec} is the path from there
It has to print "N passed" and end with exit code 0; none passed counts as a failure. What a spec goes by: itself, every file it requires (and what those require),
every file or folder named in a string of the spec, and `-- needs: PATH` lines. `-- always` in a spec: never left out.
"""
import argparse
import concurrent.futures
import hashlib
import json
import pathlib
import re
import subprocess
import sys
import time

REQUIRE = re.compile(r"""require\(\s*["']([^"']+)["']\s*\)""")
STRING = re.compile(r"""["'`]([\w@./ -]{2,120})["'`]""")
NEEDS = re.compile(r"^--\s*needs:\s*(.+?)\s*$", re.M)
ALWAYS = re.compile(r"^--\s*always\b", re.M)
PASSED = re.compile(r"(\d+) passed")
SKIP = {".git", "build", "node_modules", "__pycache__"}


def module(base, name):
    """The file behind require("./name"), seen from the file `base`."""
    if name.startswith("@self/"):
        start = base.parent / name[6:]
    elif name.startswith("./") or name.startswith("../"):
        start = (base.parent.parent if base.stem == "init" else base.parent) / name
    else:
        return None  # @lune/... and names from .luaurc
    for path in (start, start.with_name(start.name + ".luau"), start.with_name(start.name + ".lua"), start / "init.luau"):
        if path.is_file():
            return path.resolve()
    return None


def goes_by(spec, root, command=()):
    """Every file this spec depends on, as far as its text says so."""
    found, open_ = set(), [spec.resolve()]
    open_ += [got for got in (module(root / "x", "./" + word) for word in command if "{" not in word) if got]  # the runner itself
    while open_:
        path = open_.pop()
        if path in found:
            continue
        found.add(path)
        if path.suffix not in (".luau", ".lua"):
            continue
        text = path.read_text(encoding="utf-8", errors="replace")
        open_ += [got for got in (module(path, name) for name in REQUIRE.findall(text)) if got]
        named = NEEDS.findall(text) + (STRING.findall(text) if path == spec.resolve() else [])
        for name in named:
            for start in (spec.parent, root):
                there = start / name
                if there.is_file():
                    open_.append(there.resolve())
                elif there.is_dir() and there.resolve() not in (spec.parent.resolve(), root.resolve()) and name.strip("./"):
                    open_ += [f.resolve() for f in there.rglob("*") if f.is_file() and not SKIP & set(f.parts)]
    for folder in (root, *spec.resolve().parents):  # another version of the tools can give another answer
        for name in ("rokit.toml", ".luaurc"):
            if (folder / name).is_file():
                found.add((folder / name).resolve())
    return found


def stamp(files, root):
    out = {}
    for path in files:
        try:
            key = str(path.relative_to(root.resolve()))
        except ValueError:
            key = "outside/" + path.name + "/" + hashlib.sha1(str(path).encode()).hexdigest()[:8]
        out[key] = hashlib.sha1(path.read_bytes()).hexdigest()
    return out


def store(root):
    got = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=root, capture_output=True, text=True)
    return pathlib.Path(got.stdout.strip()) / "fast-tests.json" if got.returncode == 0 else root / ".fast-tests.json"


def run(spec, root, command, here=False):
    before, start = stamp(goes_by(spec, root, command), root), time.time()
    words = [word.replace("{name}", spec.name.removesuffix(".luau")).replace("{spec}", str(spec.relative_to(root))) for word in command]
    got = subprocess.run(words, cwd=root if here else spec.parent, capture_output=True, text=True)
    counts = PASSED.findall(got.stdout)
    passed = int(counts[-1]) if counts else 0
    good = got.returncode == 0 and passed > 0
    steady = before == stamp(goes_by(spec, root, command), root)  # somebody saved a file meanwhile: it proves nothing about the new one
    return {"good": good, "passed": passed, "seconds": time.time() - start, "files": before if steady else None,
            "said": (got.stdout + got.stderr).strip()}


def main(argv=None):
    ask = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ask.add_argument("folder")
    ask.add_argument("words", nargs="*")
    ask.add_argument("--all", action="store_true")
    ask.add_argument("--why", action="store_true")
    ask.add_argument("--jobs", type=int, default=3)
    ask.add_argument("--command", default="lune run {name}")
    ask.add_argument("--here", action="store_true", help="start the command in FOLDER, not beside the spec")
    args = ask.parse_args(argv)
    command = args.command.split()
    root, begin = pathlib.Path(args.folder).resolve(), time.time()
    specs = [p for p in sorted(root.rglob("*.spec.luau")) if not SKIP & set(p.relative_to(root).parts)]
    if args.words:
        specs = [p for p in specs if any(word in str(p.relative_to(root)) for word in args.words)]
    if not specs:
        print("no specs found")
        return 1
    place = store(root)
    try:
        records = json.loads(place.read_text())
    except (OSError, ValueError):
        records = {}
    name = {spec: (root.name + "/" + str(spec.relative_to(root))) for spec in specs}
    todo, stand = [], 0
    for spec in specs:
        last, now = records.get(name[spec]), stamp(goes_by(spec, root, command), root)
        always = ALWAYS.search(spec.read_text(encoding="utf-8", errors="replace"))
        if last and last["files"] == now and not (args.all or args.words or always):
            stand += last["passed"]
            continue
        todo.append(spec)
        if args.why:
            old = last["files"] if last else {}
            other = [key for key in sorted(set(old) | set(now)) if old.get(key) != now.get(key)]
            print(f"{name[spec]}: " + ("asked for" if not other else "has never passed here" if not last else ", ".join(other[:4])))
    left = len(specs) - len(todo)
    if args.why:
        print(f"{len(todo)} would run, {left} stand")
        return 0
    todo.sort(key=lambda spec: -records.get(name[spec], {"seconds": 1e9})["seconds"])  # a new one first: it may be the longest
    passed, bad, work = 0, 0, 0.0
    with concurrent.futures.ThreadPoolExecutor(max(1, args.jobs)) as pool:
        jobs = {pool.submit(run, spec, root, command, args.here): spec for spec in todo}
        for job in concurrent.futures.as_completed(jobs):
            spec, got = jobs[job], job.result()
            passed, work = passed + got["passed"], work + got["seconds"]
            if got["good"] and got["files"]:
                records[name[spec]] = {"files": got["files"], "passed": got["passed"], "seconds": got["seconds"]}
            elif not got["good"]:
                bad += 1
                records.pop(name[spec], None)
                print(f"FAIL {name[spec]}" + ("" if got["passed"] else " (nothing passed)"))
                print("\n".join("  " + line[:200] for line in got["said"].splitlines()[-12:]))
    place.write_text(json.dumps(records))
    print(f"{passed + stand} passed ({stand} of them stand from an earlier run: {left} specs), {bad} specs failed, "
          f"{time.time() - begin:.1f} s, one after the other {work:.1f} s")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
