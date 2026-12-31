#!/usr/bin/env python3
"""Where the tokens of your Claude Code chats went. Reads the logs on this computer, asks no model, sends nothing.

  python3 agent_cost.py                      every project, the last 7 days
  python3 agent_cost.py --project my-game    only projects whose folder has this in its name
  python3 agent_cost.py --days 1 --top 10 --limit 200000

It prints numbers, never what was said. The size of a cost is "weighted tokens": each kind counted by its price against
fresh input (= 1). The weights are the common ones; check them on the price page and change WEIGHT if they have moved.
"""
import argparse
import collections
import json
import pathlib
import sys
import time

WEIGHT = {"fresh": 1.0, "read again": 0.1, "stored": 1.25, "written": 5.0}
BANDS = ((100_000, "under 100k"), (200_000, "100k to 200k"), (400_000, "200k to 400k"), (float("inf"), "over 400k"))
BIG = 12_000  # letters: an answer longer than this is worth cutting


def lines(path):
    with open(path, encoding="utf-8", errors="replace") as file:
        for line in file:
            try:
                got = json.loads(line)
            except ValueError:
                continue  # the last line of a chat that is still running may be half written
            if isinstance(got, dict) and isinstance(got.get("message"), dict):
                yield got["message"]


def length(content):
    if isinstance(content, str):
        return len(content)
    return sum(len(part.get("text", "")) for part in content or [] if isinstance(part, dict))


def chat(path):
    """One log: its cost by kind, by how much was carried and by model."""
    one = {"path": path, "helper": "subagents" in path.parts or path.name.startswith("agent-"), "steps": 0, "most": 0,
           "first": 0, "before change": None, "cost": collections.Counter(), "band": collections.Counter(),
           "model": collections.Counter(), "answers": [0, 0], "letters": [0, 0]}
    seen = set()
    for message in lines(path):
        content = message.get("content")
        for part in content if isinstance(content, list) else []:
            if isinstance(part, dict) and part.get("type") == "tool_result":
                size = length(part.get("content"))
                one["answers"][size > BIG] += 1
                one["letters"][size > BIG] += size
        usage = message.get("usage")
        if usage and message.get("id") not in seen:  # one step lies in several lines, each with the same numbers
            seen.add(message.get("id"))
            took = {"fresh": usage.get("input_tokens") or 0, "read again": usage.get("cache_read_input_tokens") or 0,
                    "stored": usage.get("cache_creation_input_tokens") or 0, "written": usage.get("output_tokens") or 0}
            carried = took["fresh"] + took["read again"] + took["stored"]
            cost = {kind: n * WEIGHT[kind] for kind, n in took.items()}
            one["steps"] += 1
            one["first"] = one["first"] or carried
            one["most"] = max(one["most"], carried)
            one["cost"].update(cost)
            one["band"][next(name for top, name in BANDS if carried < top)] += sum(cost.values())
            one["model"][message.get("model") or "?"] += sum(cost.values())
        for part in content if isinstance(content, list) else []:
            if isinstance(part, dict) and part.get("type") == "tool_use" and part.get("name") in ("Edit", "Write"):
                if one["before change"] is None:
                    one["before change"] = one["most"]
    one["sum"] = sum(one["cost"].values())
    return one


def collect(root, project="", days=7.0, now=None):
    after = (now or time.time()) - days * 86400
    found = []
    for path in sorted(pathlib.Path(root).expanduser().rglob("*.jsonl")):
        if project.lower() in str(path.relative_to(pathlib.Path(root).expanduser())).lower() and path.stat().st_mtime >= after:
            one = chat(path)
            if one["steps"]:
                found.append(one)
    return found


def share(part, whole):
    return f"{100 * part / whole:3.0f} %" if whole else "  - "


def report(chats, top=10, limit=0):
    if not chats:
        return "no chats found: is the folder right, and are the days enough?"
    whole = sum(one["sum"] for one in chats)
    helpers = [one for one in chats if one["helper"]]
    out = [f"{len(chats)} chats, {len(helpers)} of them helpers, {sum(one['steps'] for one in chats)} steps, "
           f"{whole / 1e6:.2f} million weighted tokens", ""]
    out.append(f"{share(sum(one['sum'] for one in helpers), whole)}  helpers (the rest: chats you type into)")
    for title, key in (("What was paid for", "cost"), ("How much was carried at that step", "band"), ("Model", "model")):
        total = collections.Counter()
        for one in chats:
            total.update(one[key])
        order = [name for _, name in BANDS if name in total] if key == "band" else [name for name, _ in total.most_common()]
        out += ["", title] + [f"  {share(total[name], whole)}  {name}" for name in order]
    small, big = (sum(one["letters"][i] for one in chats) for i in (0, 1))
    n_small, n_big = (sum(one["answers"][i] for one in chats) for i in (0, 1))
    out += ["", f"Long answers (over {BIG} letters): {share(n_big, n_small + n_big).strip()} of the answers, "
                f"{share(big, small + big).strip()} of the letters"]
    looked = sorted(one["before change"] for one in helpers if one["before change"])
    if looked:
        out.append(f"Carried by the middle helper at its first change: {looked[len(looked) // 2] // 1000}k")
    dear = sorted(chats, key=lambda one: -one["sum"])[:top]
    out += ["", f"The dearest {len(dear)}: {share(sum(one['sum'] for one in dear), whole).strip()} of everything",
            "    share  steps  at start  at most  chat"]
    for one in dear:
        out.append(f"    {share(one['sum'], whole)}  {one['steps']:5d}  {one['first'] // 1000:7d}k {one['most'] // 1000:7d}k  "
                   f"{'helper ' if one['helper'] else ''}{one['path'].stem[:20]}")
    if limit:
        over = [one for one in chats if one["most"] > limit]
        out += ["", f"{len(over)} chats carried more than {limit // 1000}k; they took {share(sum(one['sum'] for one in over), whole).strip()} of everything"]
    return "\n".join(out)


def main(argv=None):
    ask = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ask.add_argument("--root", default="~/.claude/projects")
    ask.add_argument("--project", default="")
    ask.add_argument("--days", type=float, default=7)
    ask.add_argument("--top", type=int, default=10)
    ask.add_argument("--limit", type=int, default=0, help="also say what the chats over this size took")
    args = ask.parse_args(argv)
    chats = collect(args.root, args.project, args.days)
    print(report(chats, args.top, args.limit))
    return 0 if chats else 1


if __name__ == "__main__":
    sys.exit(main())
