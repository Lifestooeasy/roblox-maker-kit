#!/usr/bin/env python3
"""Makes sheets, maps and the contact sheet from the single icons in png/<style>/.

  python3 icons/tools/build.py           writes sheets/ and contact.jpg
  python3 icons/tools/build.py --check   holds every map against its sheet and its single pictures
Needs Pillow."""
import json
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
CELL, SIDE = 256, 1024  # Roblox scales pictures above 1024 down


def styles(root=ROOT):
    return {d.name: sorted(d.glob("*.png")) for d in sorted((root / "png").iterdir()) if d.is_dir()}


def layout(names):
    """name -> (sheet number from 1, x, y)."""
    n = SIDE // CELL
    return {name: (i // (n * n) + 1, i % n * CELL, i // n % n * CELL) for i, name in enumerate(names)}


def build(root=ROOT):
    (root / "sheets").mkdir(exist_ok=True)
    for style, files in styles(root).items():
        at = layout([f.stem for f in files])
        sheets = {}
        for f in files:
            number, x, y = at[f.stem]
            sheets.setdefault(number, Image.new("RGBA", (SIDE, SIDE))).paste(Image.open(f).convert("RGBA"), (x, y))
        for number, im in sheets.items():
            im.save(root / "sheets" / f"{style}-{number}.png", optimize=True)
        entries = {k: {"sheet": v[0], "x": v[1], "y": v[2], "w": CELL, "h": CELL} for k, v in at.items()}
        data = {"sheets": [f"{style}-{n}.png" for n in sorted(sheets)], "icons": entries}
        (root / "sheets" / f"{style}.json").write_text(json.dumps(data, indent=1) + "\n")
        lines = [f"-- {style}: upload {', '.join(data['sheets'])} and write their ids here", "return {", "\tSHEETS = {"]
        lines += ['\t\t"rbxassetid://YOUR_IMAGE_ID",' for _ in sheets]
        lines += ["\t},", "\tICONS = { -- sheet, x, y, width, height"]
        lines += [f'\t\t["{k}"] = {{ {v[0]}, {v[1]}, {v[2]}, {CELL}, {CELL} }},' for k, v in at.items()]
        lines += ["\t},", "}", ""]
        (root / "sheets" / f"{style}.luau").write_text("\n".join(lines))


def contact(root=ROOT):
    cols, cell, label = 10, 128, 18
    rows = []
    for style, files in styles(root).items():
        rows.append((style, None))
        rows += [(style, files[i:i + cols]) for i in range(0, len(files), cols)]
    height = sum(30 if r is None else cell + label for _, r in rows)
    out = Image.new("RGB", (cols * cell, height), (232, 236, 245))
    d = ImageDraw.Draw(out)
    y = 0
    for style, files in rows:
        if files is None:
            d.text((8, y + 8), style.upper(), fill=(20, 22, 60), font_size=16)
            y += 30
            continue
        for i, f in enumerate(files):
            im = Image.open(f).convert("RGBA").resize((cell - 8, cell - 8), Image.LANCZOS)
            out.paste(im, (i * cell + 4, y), im)
            d.text((i * cell + cell // 2, y + cell - 4), f.stem, fill=(20, 22, 60), anchor="mt", font_size=12)
        y += cell + label
    out.save(root / "contact.jpg", quality=85)


def check(root=ROOT):
    """Every problem as a line of text."""
    bad = []
    for style, files in styles(root).items():
        path = root / "sheets" / f"{style}.json"
        if not path.exists():
            bad.append(f"{style}: no map")
            continue
        data = json.loads(path.read_text())
        if set(data["icons"]) != {f.stem for f in files}:
            bad.append(f"{style}: the map and png/ name different icons")
            continue
        for f in files:
            e = data["icons"][f.stem]
            sheet = Image.open(root / "sheets" / f"{style}-{e['sheet']}.png").convert("RGBA")
            cut = sheet.crop((e["x"], e["y"], e["x"] + e["w"], e["y"] + e["h"]))
            one = Image.open(f).convert("RGBA")
            if one.size != cut.size or ImageChops.difference(one, cut).getbbox(alpha_only=False):
                bad.append(f"{style}/{f.stem}: the cell is not the picture")
            elif one.getchannel("A").getextrema()[0] != 0:
                bad.append(f"{style}/{f.stem}: no clear ground")
    return bad


if __name__ == "__main__":
    if "--check" in sys.argv:
        problems = check()
        print("\n".join(problems) or "all maps fit their sheets")
        sys.exit(1 if problems else 0)
    build()
    contact()
    print({s: len(f) for s, f in styles().items()})
