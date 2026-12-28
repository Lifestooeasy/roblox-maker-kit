#!/usr/bin/env python3
"""Checks questions.json before the owner sees it: python3 check.py [folder]. Exit 1 and one line for each fault."""
import json
import re
import sys
from pathlib import Path

MOST = 20  # more questions than this and the answers get careless
NO_PICK = ("money", "setting")  # spending, and settings of their account: the owner decides alone
PRICED = re.compile(r"(?:\$|€|£)\s?\d|\b\d[\d,.]*\s?(?:robux|r\$|dollars?|euros?)\b", re.I)


def faults(folder):
    folder = Path(folder).resolve()
    try:
        data = json.loads((folder / "questions.json").read_text())
        questions = data["questions"]
    except (OSError, ValueError, KeyError, TypeError) as why:
        return [f"questions.json cannot be read: {why}"]
    found, ids = [], set()
    if len(questions) > MOST:
        found.append(f"{len(questions)} questions: group them, at most {MOST}")
    for q in questions:
        qid = q.get("id", "")
        if not re.fullmatch(r"[a-z0-9_-]{1,40}", qid):
            found.append(f"'{qid}': an id is small letters, digits, - and _")
        if qid in ids:
            found.append(f"'{qid}': the id is there twice")
        ids.add(qid)
        if not q.get("ask"):
            found.append(f"'{qid}': nothing is asked")
        options = q.get("options", [])
        if len(options) == 1 or len(options) > 5:
            found.append(f"'{qid}': two to five options, or none for a free answer")
        if len(set(options)) != len(options):
            found.append(f"'{qid}': an option is there twice")
        pick, about = q.get("pick"), q.get("about")
        if pick is not None and pick not in options:
            found.append(f"'{qid}': my pick '{pick}' is not one of the options")
        if about in NO_PICK and pick is not None:
            found.append(f"'{qid}': a question about {about} never gets a pick")
        text = " ".join([q.get("ask", ""), q.get("why", ""), *options])
        if pick is not None and about not in NO_PICK and PRICED.search(text):
            found.append(f"'{qid}': it names an amount and has a pick: mark it \"about\": \"money\" and take the pick away")
        for media in q.get("media", []):
            file = (folder / media.get("file", "")).resolve()
            if not file.is_file() or not file.is_relative_to(folder):
                found.append(f"'{qid}': there is no file '{media.get('file')}'")
            elif not media.get("caption"):
                found.append(f"'{qid}': '{media['file']}' has no caption")
    return found


if __name__ == "__main__":
    found = faults(sys.argv[1] if len(sys.argv) > 1 else Path(__file__).parent / "page")
    print("\n".join(found + [f"{len(found)} faults"]))
    sys.exit(1 if found else 0)
