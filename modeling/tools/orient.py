#!/usr/bin/env python3
"""Stand a mesh upright, turn its face forward, set its height, put its feet on the ground.
Result frame: Y up, front is -Z (the way a Roblox part's LookVector points), bottom at y=0, centred.
Needs: numpy, trimesh, pillow.

You know how the file lies (the axis that is up, and the axis the face looks along):
    python orient.py in.glb out.glb --up +z --front -y --height 5
You have the picture the mesh was made from (transparent background) and want the turn found:
    python orient.py in.glb out.glb --match side.png --view left --height 5
--view says what the picture shows: front, left (side view, face to the left) or right.
--yaw 180 turns the result round, if it arrives in Studio looking backwards.
Without --out-anyway an unclear match writes nothing and exits with 1.
"""
from __future__ import annotations

import argparse
import itertools
import math
import sys

import numpy as np
import trimesh
from PIL import Image, ImageDraw

AXES = {f"{s}{a}": (1 if s == "+" else -1) * np.eye(3)[i] for s in "+-" for i, a in enumerate("xyz")}
SIZE = 128
# picture right and picture up, in the result frame (Y up, front -Z)
VIEWS = {"front": ((-1, 0, 0), (0, 1, 0)), "left": ((0, 0, 1), (0, 1, 0)), "right": ((0, 0, -1), (0, 1, 0))}


def rotation(up: str, front: str) -> np.ndarray:
    """3x3 matrix that takes the input's `up` to +Y and its `front` to -Z."""
    u, f = AXES[up], AXES[front]
    if abs(u @ f) > 0.5:
        raise ValueError("--up and --front must be different axes")
    source = np.array([np.cross(f, u), u, -f])  # rows: right, up, back
    return source  # source @ v gives (right, up, back) = (x, y, z)


def all_rotations():
    for up, front in itertools.product(AXES, AXES):
        if up[1] != front[1]:
            yield up, front, rotation(up, front)


def fit(mask: Image.Image) -> np.ndarray:
    """Crop to the shape and centre it on a square, keeping its proportions."""
    box = mask.getbbox()
    if box is None:
        raise ValueError("empty silhouette")
    crop = mask.crop(box)
    k = SIZE / max(crop.size)
    crop = crop.resize((max(1, round(crop.width * k)), max(1, round(crop.height * k))))
    out = Image.new("L", (SIZE, SIZE), 0)
    out.paste(crop, ((SIZE - crop.width) // 2, (SIZE - crop.height) // 2))
    return np.asarray(out) > 127


def silhouette(vertices: np.ndarray, faces: np.ndarray, view: str) -> np.ndarray:
    right, up = (np.array(a, float) for a in VIEWS[view])
    pts = np.stack([vertices @ right, -(vertices @ up)], axis=1)
    pts -= pts.min(axis=0)
    pts *= 511 / max(pts.max(), 1e-9)
    img = Image.new("L", (512, 512), 0)
    draw = ImageDraw.Draw(img)
    for tri in pts[faces]:
        draw.polygon([tuple(p) for p in tri], fill=255)
    return fit(img)


def picture_mask(path: str) -> np.ndarray:
    img = Image.open(path).convert("RGBA")
    alpha = img.getchannel("A").point(lambda a: 255 if a > 127 else 0)
    if alpha.getextrema()[0] == 255:
        raise ValueError(f"{path} has no transparent background: cut the figure out first")
    return fit(alpha)


def best_turn(vertices, faces, target, view):
    """(score, up, front, matrix) of the best turn, and the score of the best different-looking one."""
    scored = []
    for up, front, R in all_rotations():
        mask = silhouette(vertices @ R.T, faces, view)
        iou = (mask & target).sum() / (mask | target).sum()
        scored.append((float(iou), up, front, R))
    scored.sort(key=lambda s: -s[0])
    return scored[0], scored[1][0]


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("input")
    ap.add_argument("output")
    ap.add_argument("--up", choices=AXES, default="+y")
    ap.add_argument("--front", choices=AXES, default="-z")
    ap.add_argument("--match", help="picture with a transparent background")
    ap.add_argument("--view", choices=VIEWS, default="front")
    ap.add_argument("--margin", type=float, default=0.03, help="how far the best turn must beat the next")
    ap.add_argument("--out-anyway", action="store_true")
    ap.add_argument("--height", type=float, help="height of the result, in studs")
    ap.add_argument("--yaw", type=float, default=0.0)
    a = ap.parse_args()

    scene = trimesh.load(a.input, force="scene")
    mesh = scene.to_geometry() if hasattr(scene, "to_geometry") else scene.dump(concatenate=True)
    vertices, faces = np.asarray(mesh.vertices, float), np.asarray(mesh.faces)

    code = 0
    if a.match:
        (score, up, front, R), second = best_turn(vertices, faces, picture_mask(a.match), a.view)
        clear = score - second >= a.margin and score >= 0.6
        print(f"match: --up {up} --front {front}  score {score:.3f}  next best {second:.3f}  "
              f"{'clear' if clear else 'NOT CLEAR'}")
        if not clear:
            print("Round or symmetric shape, or the wrong picture. Look yourself and give --up and --front.")
            code = 1
            if not a.out_anyway:
                return code
    else:
        R = rotation(a.up, a.front)

    c, s = math.cos(math.radians(a.yaw)), math.sin(math.radians(a.yaw))
    M = np.eye(4)
    M[:3, :3] = np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]]) @ R
    turned = vertices @ M[:3, :3].T
    lo, hi = turned.min(axis=0), turned.max(axis=0)
    k = a.height / (hi[1] - lo[1]) if a.height else 1.0
    M[:3, :3] *= k
    M[:3, 3] = -k * np.array([(lo[0] + hi[0]) / 2, lo[1], (lo[2] + hi[2]) / 2])
    scene.apply_transform(M)
    scene.export(a.output)

    size = (hi - lo) * k
    print(f"wrote {a.output}: width {size[0]:.2f}  height {size[1]:.2f}  depth {size[2]:.2f}  tris {len(faces)}")
    if len(faces) > 20000:
        print("WARNING: over 20,000 triangles, Roblox's limit for one mesh. Decimate first.")
    return code


if __name__ == "__main__":
    sys.exit(main())
