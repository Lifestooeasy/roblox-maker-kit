#!/usr/bin/env python3
"""Compare a low-poly mesh with the dense mesh it came from: did it lose or gain shape?

    python compare_shapes.py raw.glb lowpoly.glb

Generated meshes are rarely watertight, so plain "volume" lies. Everything here uses dense surface samples
in one shared frame (the raw mesh's bounds), so bloat and scale changes show.

  volume_ratio         filled voxel volume low/raw          (above 1 bloat, below 1 shrink)
  silhouette_iou_min   worst of 12 view outlines            (a lost part shows from some side)
  raw_to_lp_p99        raw surface far from the low-poly    (MISSING shape), share of the bbox diagonal
  lp_to_raw_p99        low-poly surface far from raw        (EXTRA shape: webs, spikes)
  normal_consistency   do the faces point the same way      (the number that follows visible quality best)

It does not check face winding (check_mesh.py and a render with backface culling do).
Thresholds were set on about ten animals and props in one of our projects. Treat them as a start.
"""
from __future__ import annotations

import numpy as np
import trimesh
from scipy import ndimage
from scipy.spatial import cKDTree
from scipy.spatial.transform import Rotation

SAMPLES = 200_000
VOX = 64
SIL = 96
# thresholds (shares of the raw bbox diagonal, or ratios)
VOLUME_OK = (0.85, 1.15)
SILHOUETTE_OK = 0.85
DIST_P99_OK = 0.02
FAR = 0.01            # 1% of the diagonal: about the radius of a tusk on a 3,000-triangle animal


def _samples(mesh: trimesh.Trimesh, n: int = SAMPLES, seed: int = 0) -> tuple[np.ndarray, np.ndarray]:
    pts, fi = trimesh.sample.sample_surface(mesh, n, seed=seed)
    return np.asarray(pts, np.float64), np.asarray(mesh.face_normals)[fi]


def _vox(pts: np.ndarray, lo: np.ndarray, pitch: float) -> np.ndarray:
    return np.clip(np.floor((pts - lo) / pitch).astype(int), 0, VOX - 1)


def _shell(pts: np.ndarray, lo: np.ndarray, pitch: float) -> np.ndarray:
    idx = _vox(pts, lo, pitch)
    grid = np.zeros((VOX, VOX, VOX), bool)
    grid[idx[:, 0], idx[:, 1], idx[:, 2]] = True
    return ndimage.binary_closing(grid, iterations=1)       # seal shell gaps smaller than a voxel


def _filled(pts: np.ndarray, lo: np.ndarray, pitch: float) -> np.ndarray:
    return ndimage.binary_fill_holes(_shell(pts, lo, pitch))


def _views() -> list[np.ndarray]:
    dirs = [(0, 0), (90, 0), (180, 0), (270, 0), (0, 90), (0, -90), (45, 30), (135, 30), (225, 30), (315, 30), (45, -30), (225, -30)]
    return [Rotation.from_euler("yx", [a, e], degrees=True).as_matrix() for a, e in dirs]


def _silhouette(pts: np.ndarray, R: np.ndarray, center: np.ndarray, radius: float) -> np.ndarray:
    p = (pts - center) @ R.T
    ij = np.floor((p[:, :2] / (2 * radius) + 0.5) * SIL).astype(int)
    ij = ij[(ij >= 0).all(1) & (ij < SIL).all(1)]
    img = np.zeros((SIL, SIL), bool)
    img[ij[:, 1], ij[:, 0]] = True
    return ndimage.binary_fill_holes(ndimage.binary_closing(img, iterations=1))


def compare(raw: trimesh.Trimesh, lp: trimesh.Trimesh) -> dict:
    (pr, nr), (pl, nl) = _samples(raw), _samples(lp, seed=1)
    lo_r, hi_r = raw.bounds
    diag = float(np.linalg.norm(hi_r - lo_r))

    # volume on a grid covering both meshes (bloat must not be clipped away)
    lo = np.minimum(lo_r, lp.bounds[0]) - 1e-6
    hi = np.maximum(hi_r, lp.bounds[1]) + 1e-6
    pitch = float((hi - lo).max()) / (VOX - 2)
    lo = lo - pitch
    g_raw, g_lp = _filled(pr, lo, pitch), _filled(pl, lo, pitch)
    v_raw, v_lp = int(g_raw.sum()), int(g_lp.sum())
    # An open raw mesh does not fill: its "volume" is only its shell and the ratio blows up. So volume is
    # judged only when filling added real interior (at least 1.3 times the shell).
    raw_fill_ok = v_raw >= 1.3 * int(_shell(pr, lo, pitch).sum())

    # Raw surface buried inside the low-poly cannot be seen (generators leave inner shells), so it is not scored.
    core = ndimage.binary_erosion(g_lp, iterations=2)
    vi = _vox(pr, lo, pitch)
    visible = ~core[vi[:, 0], vi[:, 1], vi[:, 2]]
    pr_all = pr
    pr, nr = pr[visible], nr[visible]

    # surface distances both ways
    d_missing, near_lp = cKDTree(pl).query(pr, workers=-1)   # raw point -> nearest lp point
    d_extra, _ = cKDTree(pr_all).query(pl, workers=-1)      # extra = far from ANY raw surface, buried or not
    worst = pr[d_missing >= np.quantile(d_missing, 0.995)]
    # UNSIGNED normal consistency (|cos|, winding-blind): collapsed thin parts (trunk fused into a slab, tusks
    # into shards) keep their volume but point their faces the wrong way.
    cos = np.abs(np.einsum("ij,ij->i", nr, nl[near_lp]))
    far = d_missing > FAR * diag

    # silhouettes in a fixed frame (raw bounding sphere) from 12 directions
    center = (lo_r + hi_r) / 2
    radius = float(np.linalg.norm(np.concatenate([pr_all, pl]) - center, axis=1).max()) * 1.05
    ious = []
    for R in _views():
        a, b = _silhouette(pr_all, R, center, radius), _silhouette(pl, R, center, radius)
        ious.append(float((a & b).sum() / max(1, (a | b).sum())))

    r = {
        "volume_ratio": round(v_lp / max(1, v_raw), 3),
        "raw_fill_ok": bool(raw_fill_ok),
        "raw_hidden_frac": round(float(1 - visible.mean()), 4),   # raw surface buried inside the lp (not scored)
        "silhouette_iou_min": round(min(ious), 3),
        "silhouette_iou_mean": round(float(np.mean(ious)), 3),
        "raw_to_lp_p99": round(float(np.quantile(d_missing, 0.99)) / diag, 4),
        "raw_to_lp_max": round(float(d_missing.max()) / diag, 4),
        "lp_to_raw_p99": round(float(np.quantile(d_extra, 0.99)) / diag, 4),
        "lp_to_raw_max": round(float(d_extra.max()) / diag, 4),
        "worst_missing_at": np.round(worst.mean(0), 3).tolist(),
        "normal_consistency": round(float(cos.mean()), 3),
        "normal_bad_frac": round(float((cos < 0.5).mean()), 4),     # raw surface whose lp normal is >60° off
        "far_frac": round(float(far.mean()), 4),                     # raw surface > FAR*diag from the lp
    }
    flags = []
    # Low-poly often seals crevices without any visible change, so volume counts only when a surface number agrees.
    moved = max(r["raw_to_lp_p99"], r["lp_to_raw_p99"]) > DIST_P99_OK / 2
    if raw_fill_ok and moved and not VOLUME_OK[0] <= r["volume_ratio"] <= VOLUME_OK[1]:
        flags.append("volume")
    if r["silhouette_iou_min"] < SILHOUETTE_OK:
        flags.append("silhouette")
    if r["raw_to_lp_p99"] > DIST_P99_OK:
        flags.append("missing_geometry")
    if r["lp_to_raw_p99"] > DIST_P99_OK:
        flags.append("extra_geometry")
    r["flags"] = flags
    r["verdict"] = "ok" if not flags else "review"
    return r


def compare_files(raw_path: str, lp_path: str) -> dict:
    load = lambda p: trimesh.load(p, force="mesh", process=False)  # noqa: E731
    return compare(load(raw_path), load(lp_path))


if __name__ == "__main__":
    import json
    import sys
    result = compare_files(sys.argv[1], sys.argv[2])
    print(json.dumps(result, indent=2))
    sys.exit(0 if result["verdict"] == "ok" else 1)
