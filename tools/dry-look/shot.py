#!/usr/bin/env python3
"""PNG pictures (and moving WebP clips) of the pages look.luau made, with a headless Chrome.

  python3 shot.py build/look            every page listed in build/look/made.json
  CHROME=/path/to/chrome python3 shot.py build/look
A PNG needs Chrome, Edge or Chromium. A clip needs Pillow as well (pip install pillow); without it open the HTML page, which plays."""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

PLACES = [os.environ.get("CHROME"), "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
          shutil.which("google-chrome"), shutil.which("chromium"), shutil.which("msedge"),
          r"C:\Program Files\Google\Chrome\Application\chrome.exe", r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"]


def browser():
    found = next((p for p in PLACES if p and Path(p).exists()), None)
    if not found:
        sys.exit("No Chrome found. Set CHROME to its path, or open the HTML pages yourself.")
    return found


def shot(chrome, page, png, w, h, frame):
    with tempfile.TemporaryDirectory() as profile:
        subprocess.run([chrome, "--headless=new", "--hide-scrollbars", "--mute-audio", "--no-first-run", f"--user-data-dir={profile}",
                        f"--window-size={w},{h}", "--force-device-scale-factor=2", "--virtual-time-budget=5000",
                        f"--screenshot={png}", f"{page.as_uri()}?shot&frame={frame}"], capture_output=True, timeout=120, check=True)


def main(folder):
    folder = Path(folder).resolve()
    chrome = browser()
    for one in json.loads((folder / "made.json").read_text()):
        page = folder / Path(one["html"]).name
        if one["frames"] == 1:
            shot(chrome, page, page.with_suffix(".png"), one["w"], one["h"], 0)
            print(page.with_suffix(".png"))
            continue
        try:
            from PIL import Image
        except ImportError:
            print(f"{page.name}: no Pillow, so no clip file; open the page")
            continue
        with tempfile.TemporaryDirectory() as frames:
            pictures = []
            for n in range(one["frames"]):
                png = Path(frames) / f"{n:04}.png"
                shot(chrome, page, png, one["w"], one["h"], n)
                pictures.append(Image.open(png).convert("RGB").resize((one["w"], one["h"])))
            clip = page.with_suffix(".webp")
            pictures[0].save(clip, save_all=True, append_images=pictures[1:], duration=round(1000 / one["fps"]), loop=0, quality=80)
            print(clip)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/look")
