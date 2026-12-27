#!/usr/bin/env python3
"""Give a low-poly mesh new UVs and the colours of the dense original. No GPU, no Blender.
Needs: numpy, trimesh, scipy, networkx, pillow, xatlas.

    python bake.py raw_textured.glb lowpoly.ply out.glb [--tex 1024]

For each pixel of the new texture it finds the 3D point on the low-poly, takes the nearest point of the
dense surface and copies its colour. It also turns faces so that they all point outward.
"""
from __future__ import annotations

import argparse

import numpy as np
import trimesh
import xatlas
from PIL import Image
from scipy import ndimage
from scipy.spatial import cKDTree

PAD = 8  # pixels of colour around each UV island, so that mipmaps do not pull in black


def fix_winding(V: np.ndarray, F: np.ndarray) -> np.ndarray:
    """Roblox hides the back of a face: a face turned the wrong way looks like a hole."""
    _, first, inv = np.unique(np.round(V, 5), axis=0, return_index=True, return_inverse=True)
    WF = inv.reshape(-1)[F]
    m = trimesh.Trimesh(V[first], WF, process=False)
    trimesh.repair.fix_normals(m, multibody=True)
    NF = np.asarray(m.faces)
    same = np.zeros(len(NF), bool)
    for k in range(3):
        same |= (NF == np.roll(WF, k, axis=1)).all(1)
    return np.where(same[:, None], F, F[:, [0, 2, 1]])


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("raw")
    ap.add_argument("lowpoly")
    ap.add_argument("out")
    ap.add_argument("--tex", type=int, default=1024)
    a = ap.parse_args()

    raw = trimesh.load(a.raw, force="mesh", process=False)
    low = trimesh.load(a.lowpoly, force="mesh", process=False)

    # dense coloured samples of the original
    rng = np.random.default_rng(0)
    n = max(2_000_000, a.tex * a.tex * 4)
    pick = rng.choice(len(raw.faces), size=n, p=raw.area_faces / raw.area_faces.sum())
    r1, r2 = np.sqrt(rng.random(n)), rng.random(n)
    bary = np.stack([1 - r1, r1 * (1 - r2), r1 * r2], 1)
    points = (bary[:, :, None] * raw.triangles[pick]).sum(1)
    vis = raw.visual
    tex = getattr(vis.material, "baseColorTexture", None) if hasattr(vis, "material") else None
    if tex is not None and getattr(vis, "uv", None) is not None:
        img = np.asarray(tex.convert("RGB"))
        uv = (bary[:, :, None] * np.asarray(vis.uv)[raw.faces[pick]]).sum(1) % 1.0
        x = (uv[:, 0] * (img.shape[1] - 1)).astype(int)
        y = ((1 - uv[:, 1]) * (img.shape[0] - 1)).astype(int)
        colours = img[y, x]
    else:
        colours = np.asarray(vis.to_color().vertex_colors)[raw.faces[pick][:, 0], :3]

    V = np.asarray(low.vertices, float)
    F = fix_winding(V, np.asarray(low.faces))
    vmap, idx, uv = xatlas.parametrize(V, F)
    V, F, uv = V[vmap], idx.astype(np.int64), uv.astype(float)

    # which 3D point does each texture pixel stand for
    size = a.tex
    pos = np.zeros((size, size, 3))
    mask = np.zeros((size, size), bool)
    px = np.stack([uv[:, 0], 1 - uv[:, 1]], 1) * (size - 1)
    for tri in F:
        p = px[tri]
        x0, y0 = np.clip(np.floor(p.min(0)).astype(int) - 1, 0, size - 1)
        x1, y1 = np.clip(np.ceil(p.max(0)).astype(int) + 1, 0, size - 1)
        e1, e2 = p[1] - p[0], p[2] - p[0]
        den = e1[0] * e2[1] - e2[0] * e1[1]
        if abs(den) < 1e-12:
            continue
        xs, ys = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        d = np.stack([xs.ravel(), ys.ravel()], 1)
        r = d - p[0]
        b1 = (r[:, 0] * e2[1] - e2[0] * r[:, 1]) / den
        b2 = (e1[0] * r[:, 1] - r[:, 0] * e1[1]) / den
        b = np.stack([1 - b1 - b2, b1, b2], 1)
        ok = (b >= -0.03).all(1)
        if not ok.any():
            continue
        b = np.clip(b[ok], 0, 1)
        b /= b.sum(1, keepdims=True)
        pos[d[ok, 1], d[ok, 0]] = b @ V[tri]
        mask[d[ok, 1], d[ok, 0]] = True

    out = np.zeros((size, size, 3), np.uint8)
    out[mask] = colours[cKDTree(points).query(pos[mask], workers=-1)[1]]
    # grow the islands outward by PAD pixels
    dist, near = ndimage.distance_transform_edt(~mask, return_indices=True)
    grow = (~mask) & (dist <= PAD)
    out[grow] = out[near[0][grow], near[1][grow]]

    material = trimesh.visual.material.PBRMaterial(
        baseColorTexture=Image.fromarray(out), metallicFactor=0.0, roughnessFactor=0.9)
    trimesh.Trimesh(V, F, process=False,
                    visual=trimesh.visual.TextureVisuals(uv=uv, material=material)).export(a.out)
    print(f"{a.out}: {len(F)} triangles, texture {size}x{size}")


if __name__ == "__main__":
    main()
