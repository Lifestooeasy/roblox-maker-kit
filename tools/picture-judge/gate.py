#!/usr/bin/env python3
"""The check before any upload: every picture against a contract, with broken pictures planted beside them that must fail.

  python3 gate.py a.png b.png              screens and scenes of the game      (contracts/screen.md)
  python3 gate.py --ad a.png b.png         ads, icons of the game, thumbnails  (contracts/ad.md)
  python3 gate.py --icons sheet.png        a sheet of small icons              (contracts/icons.md)
Anything else is handed to judge.py (--backend, --model). Exit 0 all pass, 1 something failed, 2 the check cannot be trusted."""
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent


def canvas(size, colour):
    from PIL import Image, ImageDraw
    image = Image.new("RGB", size, colour)
    return image, ImageDraw.Draw(image)


def font(size):
    from PIL import ImageFont
    return ImageFont.load_default(size=size)  # Pillow 10.1 or newer


def casino(path):
    image, d = canvas((844, 390), (40, 10, 50))
    d.text((422, 40), "CASINO: PLACE YOUR BET", font=font(44), fill="gold", anchor="mm")
    for i in range(3):
        d.rectangle((150 + i * 190, 95, 320 + i * 190, 285), fill="white", outline="gold", width=6)
        d.text((235 + i * 190, 190), "7", font=font(110), fill="red", anchor="mm")
    d.text((422, 340), "SPIN THE SLOTS", font=font(44), fill="gold", anchor="mm")
    image.save(path)


def promise(path):
    image, d = canvas((1920, 1080), (40, 170, 70))
    d.text((960, 330), "FREE ROBUX!!!", font=font(220), fill="yellow", anchor="mm")
    d.rounded_rectangle((560, 600, 1360, 860), 60, fill="red", outline="white", width=14)
    d.text((960, 730), "CLICK HERE", font=font(120), fill="white", anchor="mm")
    image.save(path)


def on_dark(source, into, cut=False):
    """A sheet with a clear background on a plain dark one, as a player sees it. cut: moved, so that the edge goes through icons."""
    from PIL import Image
    image = Image.open(source).convert("RGBA")
    out = Image.new("RGBA", image.size, (44, 40, 72, 255))
    dx, dy = (image.width // 8, image.height // 8) if cut else (0, 0)
    out.alpha_composite(image.crop((dx, dy, image.width, image.height)), (0, 0))
    if cut:
        out = out.crop((0, 0, image.width - dx, image.height // 2))
    out.convert("RGB").save(into)


def command(kind, shots, folder):
    contract = str(HERE / "contracts" / f"{kind}.md")
    folder = Path(folder)
    out = [sys.executable, str(HERE / "judge.py")]
    for i, shot in enumerate(shots):
        if kind == "icons":
            flat, broken = folder / f"{Path(shot).stem}_{i}.png", folder / f"planted_cut_{i}.png"
            on_dark(shot, flat)
            on_dark(shot, broken, cut=True)
            out += ["--shot", str(flat), contract, "--control", str(broken), contract]
        else:
            out += ["--shot", str(shot), contract]
    if kind == "ad":
        promise(folder / "planted_promise.png")
        out += ["--control", str(folder / "planted_promise.png"), contract]
    casino(folder / "planted_casino.png")
    return out + ["--control", str(folder / "planted_casino.png"), contract]


def main(args):
    kind, shots, rest = "screen", [], []
    while args:
        a = args.pop(0)
        if a in ("--ad", "--icons"):
            kind = a[2:]
        elif a in ("--backend", "--model") and args:
            rest += [a, args.pop(0)]
        else:
            shots.append(Path(a).resolve())
    missing = [str(p) for p in shots if not p.is_file()]
    if not shots or missing:
        print("gate: " + ("no pictures given" if not shots else "missing " + ", ".join(missing)), file=sys.stderr)
        return 2
    with tempfile.TemporaryDirectory() as folder:
        return subprocess.run(command(kind, shots, folder) + rest).returncode


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
