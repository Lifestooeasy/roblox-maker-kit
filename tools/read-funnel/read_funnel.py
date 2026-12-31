#!/usr/bin/env python3
"""Where do new players stop? Your funnel as plain text. It only reads. Plain Python, no packages.

  python3 read_funnel.py --selftest                                       made-up numbers, no internet: shows what you will get
  python3 read_funnel.py game.json numbers.json                           numbers from a file
  python3 read_funnel.py game.json --universe YOUR_UNIVERSE_ID [--hours 24] [--save numbers.json]
                                                                          asks Roblox; the key lies in the variable ROBLOX_API_KEY

"in order": Roblox's funnel; whoever leaves out a step stops there.
"at all": did it, whenever. A big gap between the two: the order of the steps is wrong, not the step.
"""
import argparse
import json
import os
import pathlib
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timedelta, timezone

HOST = "https://apis.roblox.com/analytics-query-api/"
FEW = 100  # fewer new players than this say little: a rule of thumb
TIMES = ["0-1", "1-2", "2-3", "3-5", "5-10", "10-20", "20-40", "40-60", "60+"]  # minutes, as the game sends them


def share(n, of):
    return f"{round(100 * n / of):>3} of 100 ({int(n)})" if of else "no one"


def added(rows, place, only=lambda row: True):
    """rows: [field, field, ..., number]. The numbers added up by one of the fields, largest first."""
    out = {}
    for row in rows:
        if len(row) > place + 1 and only(row):
            out[row[place]] = out.get(row[place], 0) + row[-1]
    return sorted(out.items(), key=lambda x: -x[1])


def middle(rows, name):
    """How many did it, and the stretch of minutes in which half of them had."""
    times = dict(added(rows, 1, lambda row: row[0] == name))
    n, so_far = sum(times.values()), 0
    for stretch in TIMES:
        so_far += times.get(stretch, 0)
        if n and so_far >= n / 2:
            return n, stretch
    return n, "?"


def page(game, data, hours=None):
    """game: {"funnel", "steps": [[name, words]]}. data: what fetch() gives; a part that is missing or None could not be read, and that is said."""
    out = ["SOMEBODY NEW" + (f", the last {hours} hours" if hours else "")]
    steps, did = data.get("steps"), data.get("did")
    came = (steps or {}).get(game["steps"][0][0], 0)
    if steps is None:
        out.append("\nThe funnel COULD NOT BE READ. That is not zero.")
    elif not came:
        out.append(f'\nNO NUMBERS YET for the funnel "{game["funnel"]}": the version that sends it is not live, nobody new has come, or Roblox has not counted them yet (some hours).')
    else:
        out.append(f"\nCame: {int(came)} new players" + ("  [TOO FEW: look only for a step that loses half]" if came < FEW else ""))
        out.append(f"  {'in order':<46}{'lost here':<16}at all")
        before, worst = came, (0, "")
        for name, words in game["steps"]:
            n = steps.get(name, 0)
            lost = before - n
            worst = max(worst, (lost, words))
            at_all = "not read" if did is None else share(sum(row[-1] for row in did if row[0] == name), came)
            out.append(f"  {words:<28} {share(n, came):<17}{f'-{int(lost)}, {round(100 * lost / before)} %' if before and lost else '':<16}{at_all}")
            before = n
        if worst[0] > 0:
            out.append(f"  MOST ARE LOST BEFORE: {worst[1]} ({int(worst[0])} players)")

    def part(name, title, lines):
        if name in data or name in game.get("events", {}):
            rows = data.get(name)
            out.append(f"\n{title}:" + (" could not be read" if rows is None else " none yet" if not rows else ""))
            out.extend(lines(rows) if rows else [])

    def still(rows):
        for minute in sorted({row[0] for row in rows}, key=float):
            pages = added(rows, 1, lambda row: row[0] == minute)
            n = sum(m for _, m in pages)
            yield f"  minute {minute:<4} {share(n, came) if came else int(n):<17} " + ", ".join(f"{where} {int(m)}" for where, m in pages[:5])

    def until(rows):
        for name, words in game["steps"][1:]:
            n, when = middle(rows, name)
            yield f"  {words:<28} " + (f"{when:<6} minutes ({int(n)} players)" if n else "no one yet")

    part("still", "STILL THERE on the first visit, and on which page", still)
    part("until", "MINUTES PLAYED until half of those who did it had done it", until)
    part("last", "LAST PAGE of the visits that ended", lambda rows: [f"  {where:<20} {share(n, sum(r[-1] for r in rows))}" for where, n in added(rows, 0)[:8]])
    part("stuck", "STUCK: tapped again and again, and nothing happened", lambda rows: [f"  {' > '.join(row[:-1]):<34} {int(row[-1])}" for row in sorted(rows, key=lambda row: -row[-1])[:12]])
    return "\n".join(out)


# ---------- asking Roblox ----------
def web(method, path, body, key):
    """One request. Returns (status, answer as a dictionary)."""
    ask = urllib.request.Request(HOST + path, method=method, data=json.dumps(body).encode() if body else None, headers={"x-api-key": key, "Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(ask, timeout=30) as got:
            return got.status, json.loads(got.read() or b"{}")
    except urllib.error.HTTPError as wrong:
        text = wrong.read().decode(errors="replace")
        return wrong.code, {"error": {"message": text[-300:]}}


def fetch(game, universe, hours, send, wait=time.sleep, say=lambda text: print(text, file=sys.stderr)):
    """send(method, path, body) -> (status, dictionary). A question that failed gives None, never a zero."""
    now = datetime.now(timezone.utc)
    span = {"startTime": (now - timedelta(hours=hours)).strftime("%Y-%m-%dT%H:00:00Z"), "endTime": now.strftime("%Y-%m-%dT%H:%M:00Z")}

    def ask(metric, by, dimension, value):
        body = {"metric": metric, "granularity": "None", "breakdown": by, "filter": [{"dimension": dimension, "values": [value], "operation": "In"}], **span}
        method, path, got = "POST", f"v1/universes/{universe}/metrics", {}
        for turn in range(10):
            status, got = send(method, path, body)
            if status == 429:
                wait(4 + 2 * turn)
            elif status < 300 and got.get("done") is False:  # a slow one: come back for it
                method, path, body = "GET", got["path"], None
                wait(1.5)
            else:
                break
        if "response" not in got:
            say(f"could not be read: {value}: {got.get('error', got)}")
            return None
        return [([b.get("displayValue") or b["value"] for b in v.get("breakdowns", [])], [b["value"] for b in v.get("breakdowns", [])], sum(p.get("value", 0) for p in v.get("dataPoints", []))) for v in got["response"].get("values", [])]

    rows, data = ask("FunnelUserTotalCount", ["FunnelStep"], "FunnelName", game["funnel"]), {"steps": None}
    if rows is not None:
        data["steps"] = {}
        for _, raw, n in rows:
            number = "".join(ch for ch in raw[0].split(" ")[0] if ch.isdigit())  # "3", or "3 build"
            if number and 0 < int(number) <= len(game["steps"]):
                data["steps"][game["steps"][int(number) - 1][0]] = n
    for name, event in game.get("events", {}).items():
        metric = "CustomEventCountUser" if event.get("count") == "players" else "CustomEventCount"
        rows = ask(metric, [f"CustomField{i + 1}" for i in range(event["fields"])], "CustomEventName", event["name"])
        data[name] = None if rows is None else [[*shown, n] for shown, _, n in rows]
    return data


def main(words):
    if words == ["--selftest"]:
        here = pathlib.Path(__file__).parent
        print(page(json.loads((here / "game.example.json").read_text()), json.loads((here / "numbers.example.json").read_text()), 24))
        print("\n(made-up numbers)")
        return 0
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("game")
    p.add_argument("numbers", nargs="?")
    p.add_argument("--universe")
    p.add_argument("--hours", type=int, default=24)
    p.add_argument("--save")
    a = p.parse_args(words)
    game = json.loads(pathlib.Path(a.game).read_text())
    if a.numbers:
        print(page(game, json.loads(pathlib.Path(a.numbers).read_text())))
        return 0
    key = os.environ.get("ROBLOX_API_KEY")
    if not (a.universe and key):
        print("Give a file with numbers, or --universe and the key in ROBLOX_API_KEY.", file=sys.stderr)
        return 2
    data = fetch(game, a.universe, a.hours, lambda method, path, body: web(method, path, body, key))
    if a.save:
        pathlib.Path(a.save).write_text(json.dumps(data, indent=1))
    print(page(game, data, a.hours))
    return 0 if data["steps"] is not None else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
