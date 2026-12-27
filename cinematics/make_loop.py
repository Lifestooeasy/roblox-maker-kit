#!/usr/bin/env python3
"""Make a small chiptune loop as a WAV file. Needs only Python 3. License: MIT.

    python3 make_loop.py            writes loop.wav (8 bars), then prints length and peak
    python3 make_loop.py out.wav    writes to another name

Change MELODY, BASS and BPM. A note is a name with an octave ("C5", "F#4") or "-" for a rest.
Each note lasts one eighth; a bar is 8 eighths. The file is exactly a whole number of bars, so it loops.
"""
import math, struct, sys, wave

RATE = 44100
BPM = 110
MELODY = """
C5 -  E5 -  G5 -  E5 -    A4 -  C5 -  E5 -  C5 -
F4 -  A4 -  C5 -  A4 -    G4 -  B4 -  D5 -  B4 -
C5 -  E5 -  G5 -  C6 -    A5 -  G5 -  E5 -  C5 -
F5 -  E5 -  D5 -  C5 -    D5 -  -  -  G4 -  -  -
"""
BASS = """
C3 -  -  -  C3 -  -  -    A2 -  -  -  A2 -  -  -
F2 -  -  -  F2 -  -  -    G2 -  -  -  G2 -  -  -
C3 -  -  -  C3 -  -  -    A2 -  -  -  A2 -  -  -
F2 -  -  -  F2 -  -  -    G2 -  -  -  G2 -  -  -
"""
STEPS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def freq(name):
    step = STEPS[name[0]] + (1 if "#" in name else 0)
    midi = 12 * (int(name[-1]) + 1) + step
    return 440.0 * 2 ** ((midi - 69) / 12)


def square(phase):
    return 1.0 if phase % 1 < 0.25 else -0.33  # a thin "8-bit" tone without a constant offset


def triangle(phase):
    return 4 * abs(phase % 1 - 0.5) - 1


def add(mix, text, wave_fn, level):
    notes = text.split()
    size = len(mix) // len(notes)
    fade = int(RATE * 0.005)  # 5 ms in and out, so no note clicks
    for i, name in enumerate(notes):
        if name == "-":
            continue
        f = freq(name)
        for n in range(size):
            envelope = min(1.0, n / fade, (size - n) / fade) * (1 - 0.6 * n / size)
            mix[i * size + n] += level * envelope * wave_fn(f * n / RATE)


def render():
    eighths = len(MELODY.split())
    if eighths % 8 or len(BASS.split()) != eighths:
        sys.exit("MELODY and BASS need the same number of notes, in whole bars of 8")
    per_eighth = round(RATE * 60 / BPM / 2)
    mix = [0.0] * (per_eighth * eighths)
    add(mix, MELODY, square, 0.25)
    add(mix, BASS, triangle, 0.35)
    return mix


def main(path="loop.wav"):
    mix = render()
    peak = max(abs(v) for v in mix)
    if peak >= 1:
        sys.exit("too loud: lower the levels in render()")
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in mix))
    print(f"{path}: {len(mix) / RATE:.2f} s, peak {20 * math.log10(peak):.1f} dBFS")


if __name__ == "__main__":
    main(*sys.argv[1:])
