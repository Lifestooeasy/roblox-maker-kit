#!/usr/bin/env python3
"""Looks for faults in your table of translations. Plain Python, no packages. Changes nothing.

  python3 check_words.py Words.csv                        every row for itself
  python3 check_words.py Words.csv --source src           also: rows for texts that are no longer in the code
  python3 check_words.py Words.csv --source src --also made.txt      made.txt: texts that your code puts together (one a line)
  python3 check_words.py Words.csv --shown texts.txt      also: texts that players saw and that have no row (one text a line)

The table is Roblox's own: Key,Context,Example,Source,es,pt,...
Words in the column Context that this check reads:   room 14 = so many letters fit there     keep = the text is put together in the code, do not look for it
Exit 1 when something is wrong, 2 when it could not look.
"""
import argparse
import csv
import pathlib
import re
import sys
import unicodedata

FIXED = ["Key", "Context", "Example", "Source"]
LONGER, LEAST = 1.5, 12  # a translation may be so many times as long as the English; and short words may always have so many letters
SLOT = re.compile(r"\{\w+\}")  # {1} or {name}
WORDS = {"twice": "2", "double": "2", "one": "1", "once": "1", "a": "1", "an": "1", "half": "50"}  # "twice as fast" may become "2x"


def width(text):
    """Letters, without the {1}. Chinese, Japanese and Korean ones are twice as wide."""
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in SLOT.sub("", text) if not unicodedata.combining(c))


def numbers(text):
    """12,500 and 12 500 and 12.500 are the same number."""
    text = SLOT.sub(" ", text)
    return sorted(re.sub(r"[.,\s\u00a0\u202f]", "", n) for n in re.findall(r"\d{1,3}(?:[.,\s\u00a0\u202f]\d{3})+(?!\d)|\d+(?:[.,]\d+)?", text))


def mixed(text):
    """A Latin letter inside a Cyrillic word: nobody sees it, and no search finds the word."""
    return any(re.search(r"[A-Za-z]", w) and re.search(r"[\u0400-\u04ff]", w) for w in re.findall(r"\w+", SLOT.sub(" ", text)))


def pattern(source):
    return re.compile("(.+)".join(re.escape(piece) for piece in SLOT.split(source)), re.S)


def read(path):
    """(languages, rows). A row: {"line", "cells", "Source", "Context", code: text}"""
    with open(path, encoding="utf-8-sig", newline="") as f:
        table = csv.reader(f)
        head = next(table, [])
        if "Source" not in head:
            raise ValueError("no column Source")
        rows = [{"line": table.line_num, "cells": len(cells), **dict(zip(head, cells))} for cells in table if any(cells)]
    return [h for h in head if h not in FIXED], rows, len(head)


def faults(codes, rows, cells):
    out, seen = [], {}
    for row in rows:
        source, context = row["Source"], row.get("Context", "")

        def bad(what):
            out.append(f"line {row['line']}: {what}: {source!r}")
        if source in seen:
            bad(f"the same text as in line {seen[source]}")
        seen.setdefault(source, row["line"])
        if row["cells"] != cells:
            bad(f"{row['cells']} cells instead of {cells} (a comma in a text needs quotes round it)")
            continue
        room = re.search(r"\broom (\d+)", context)
        most = int(room.group(1)) if room else max(LEAST, width(source) * LONGER)
        if room and width(source) > most:
            bad(f"the English itself has {width(source)} letters, room for {most}")
        for code in codes:
            to = row[code]
            if not to.strip():
                bad(f"{code} is missing")
                continue
            if sorted(SLOT.findall(to)) != sorted(SLOT.findall(source)):
                bad(f"{code} has other parameters: {to!r}")
            if width(to) > most:
                bad(f"{code} has {width(to)} letters, room for {int(most)}: {to!r}")
            if to != to.strip() and source == source.strip():
                bad(f"{code} begins or ends with a space")
            if mixed(to):
                bad(f"{code} has a Latin letter in a Cyrillic word: {to!r}")
            want, got = numbers(source), numbers(to)
            free = [WORDS[w] for w in re.findall(r"[a-z]+", source.lower()) if w in WORDS]
            lost = [n for n in set(want) if want.count(n) > got.count(n)]
            more = [n for n in set(got) if got.count(n) > want.count(n) + free.count(n)]
            if lost or more:
                bad(f"{code} says other numbers{' (without ' + ', '.join(lost) + ')' if lost else ''}{' (' + ', '.join(more) + ' is not in the English)' if more else ''}: {to!r}")
        if SLOT.search(source):
            if not re.search(r"[^\W\d_]{2}", SLOT.sub(" ", source)):
                bad("this row takes every text")
            else:
                for other in rows:
                    got = other is not row and pattern(source).fullmatch(SLOT.sub("7", other["Source"]))
                    if got and re.search(r"[^\W\d_]{2}", " ".join(got.groups())):
                        bad(f"it also takes the text of line {other['line']} ({other['Source']!r}); which of the two is used is not sure")
    return out


# ---------- the code ----------
LUAU = re.compile(r"--\[(=*)\[.*?\]\1\]|--[^\n]*|\"((?:\\.|[^\"\\\n])*)\"|'((?:\\.|[^'\\\n])*)'|`((?:\\.|[^`\\])*)`|\[(=*)\[(.*?)\]\5\]", re.S)


def texts(code):
    """Every text in quotes in a piece of Luau, comments left out. What is put in later ({name}, %d) becomes {}."""
    for got in LUAU.finditer(code):
        plain = next((g for g in (got[2], got[3], got[6]) if g is not None), None)
        if plain is not None:
            yield re.sub(r"%[-+ #0-9.]*[dsfgxi]", "{}", plain.replace('\\"', '"').replace("\\'", "'").replace("\\n", "\n"))
        elif got[4] is not None:
            out, deep, inner = "", 0, ""
            for c in got[4]:  # `Need {n} more`: the braces may hold code with texts of its own
                if c == "{":
                    deep += 1
                    out += "{" if deep == 1 else ""
                elif c == "}" and deep:
                    deep -= 1
                    out += "}" if deep == 0 else ""
                    inner += "\n"
                elif deep:
                    inner += c
                else:
                    out += c
            yield out.replace('\\"', '"').replace("\\n", "\n")
            yield from texts(inner)


def dead(rows, folder, also=()):
    """Rows whose text no longer stands in the code. A text that is put together counts when its parts are there."""
    known, loose, weak, all_text = {t.casefold() for t in also}, [], [], []
    for file in sorted([*pathlib.Path(folder).rglob("*.luau"), *pathlib.Path(folder).rglob("*.lua")]):
        for text in texts(file.read_text(encoding="utf-8", errors="replace")):
            text = text.casefold()
            known.add(text)
            all_text.append(text)
            if "{}" in text and text != "{}":  # `Need {n}` may hold anything, `{what} {n}` only what the code knows
                strong = len(re.findall(r"[^\W\d_]", text.replace("{}", ""))) >= 3
                (loose if strong else weak).append(re.compile("(.*)".join(map(re.escape, text.split("{}"))), re.S))
    if not known:
        raise ValueError(f"no Luau with texts in {folder}")
    glued, out = "\0".join(all_text), []

    def there(piece):
        return piece in known or re.fullmatch(r"[\d.,: ]*", piece) is not None

    def made(source):
        return any(there(source[:i]) and there(source[i:]) for i in range(1, len(source))) or any(got and all(map(there, got.groups())) for got in (one.fullmatch(source) for one in weak))
    for row in rows:
        source = SLOT.sub("{}", row["Source"]).casefold()
        if source in known or re.search(r"\bkeep\b", row.get("Context", "")) or any(one.fullmatch(source) for one in loose) or made(source):
            continue
        pieces = [p for p in source.split("{}") if re.search(r"[^\W\d_]{2}", p)]
        if "{}" in source and pieces and all(p in glued for p in pieces):  # "Need " .. n .. " more"
            continue
        out.append(f"line {row['line']}: no longer in the code: {row['Source']!r}")
    return out


def unknown(rows, shown):
    """Texts that were on the screen and have no row. Numbers count as one text: "Need 5" and "Need 7"."""
    exact, loose, out = {r["Source"] for r in rows}, [pattern(r["Source"]) for r in rows if SLOT.search(r["Source"])], {}
    for text in shown:
        if re.search(r"[^\W\d_]{2}", text) and text not in exact and not any(p.fullmatch(text) for p in loose):
            out.setdefault(re.sub(r"\d[\d.,:]*", "#", text), text)
    return [f"no row: {text!r}" for text in out.values()]


def main(words):
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("table")
    p.add_argument("--source")
    p.add_argument("--also")
    p.add_argument("--shown")
    a = p.parse_args(words)
    try:
        codes, rows, cells = read(a.table)
        found = faults(codes, rows, cells)
        lines = {name: pathlib.Path(name).read_text(encoding="utf-8").splitlines() for name in (a.also, a.shown) if name}
        found += dead(rows, a.source, lines.get(a.also, ())) if a.source else []
        found += unknown(rows, lines[a.shown]) if a.shown else []
    except (OSError, ValueError) as wrong:
        print(f"could not look: {wrong}", file=sys.stderr)
        return 2
    print("\n".join(found) if found else f"fine: {len(rows)} texts in {len(codes)} languages ({', '.join(codes)})")
    return 1 if found else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
