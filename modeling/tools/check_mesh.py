#!/usr/bin/env python3
"""Numbers for a mesh before it goes into Roblox. Needs: numpy, trimesh, scipy, networkx.

    python check_mesh.py model.glb [--max-tris 20000]      exit 0 pass, 1 fail
    python check_mesh.py --selftest                        proves the check can fail
"""
from __future__ import annotations

import argparse
import collections
import json
import sys

import numpy as np
import trimesh


def metrics(mesh: trimesh.Trimesh) -> dict:
    V, F = np.asarray(mesh.vertices, float), np.asarray(mesh.faces)
    # weld corners that sit at the same place (UV seams split them)
    _, inv = np.unique(np.round(V, 5), axis=0, return_inverse=True)
    WF = inv.reshape(-1)[F]
    directed, undirected = collections.Counter(), collections.Counter()
    for a, b, c in WF:
        for e in ((a, b), (b, c), (c, a)):
            directed[e] += 1
            undirected[tuple(sorted(e))] += 1
    welded = trimesh.Trimesh(vertices=np.zeros((WF.max() + 1, 3)), faces=WF, process=False)
    parts = trimesh.graph.connected_components(welded.face_adjacency, nodes=np.arange(len(WF)))
    return {
        "tris": int(len(F)),
        "parts": int(len(parts)),
        "open_edges": sum(1 for n in undirected.values() if n == 1),
        "edges_shared_by_3_or_more": sum(1 for n in undirected.values() if n > 2),
        # an edge walked twice in the same direction: one of its two faces is turned inside out
        "winding_errors": sum(1 for n in directed.values() if n > 1),
        "size_xyz": [round(float(x), 4) for x in np.ptp(V, axis=0)],
    }


def failures(m: dict, max_tris: int) -> list[str]:
    why = []
    if m["tris"] > max_tris:
        why.append(f"tris {m['tris']} > {max_tris}")
    for key in ("open_edges", "edges_shared_by_3_or_more", "winding_errors"):
        if m[key]:
            why.append(f"{key} = {m[key]}")
    return why


def selftest() -> None:
    good = trimesh.creation.box()
    assert failures(metrics(good), 20000) == [], "a clean box must pass"
    hole = trimesh.Trimesh(good.vertices, good.faces[1:], process=False)
    assert any("open_edges" in w for w in failures(metrics(hole), 20000)), "a missing face must fail"
    faces = good.faces.copy()
    faces[0] = faces[0][::-1]
    turned = trimesh.Trimesh(good.vertices, faces, process=False)
    assert any("winding" in w for w in failures(metrics(turned), 20000)), "a turned face must fail"
    assert any("tris" in w for w in failures(metrics(good), 6)), "over budget must fail"
    print("selftest ok")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("mesh", nargs="?")
    ap.add_argument("--max-tris", type=int, default=20000)
    ap.add_argument("--selftest", action="store_true")
    a = ap.parse_args()
    if a.selftest:
        selftest()
        sys.exit(0)
    if not a.mesh:
        ap.error("give a mesh file or --selftest")
    m = metrics(trimesh.load(a.mesh, force="mesh", process=False))
    why = failures(m, a.max_tris)
    print(json.dumps({**m, "verdict": "fail" if why else "pass", "why": why}, indent=2))
    sys.exit(1 if why else 0)
