# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Turn the chosen Mesh2Motion clips (CC0) into one small library.

    node tools/people/decode.mjs ANIMATIONS_DIR CLIPS.json name name …
    python3 -I tools/people/clips.py SKELETON_CLIP.glb.json CLIPS.json SKELETON.json moves.glb
"""
import json
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import rig  # noqa: E402

nodes, clips, skel, out = sys.argv[1:]
N = json.load(open(nodes)); clips = json.load(open(clips))
par = {c: i for i, n in enumerate(N) for c in n.get("children", [])}


def world(i):
    n = N[i]; m = np.eye(4); m[:3, :3] = rig.matrix(n.get("rotation", [0, 0, 0, 1])); m[:3, 3] = n.get("translation", [0, 0, 0])
    return world(par[i]) @ m if i in par else m


W = {n["name"]: world(i) for i, n in enumerate(N) if "name" in n}
rest = {}
for k, m in W.items():
    k = {"ball_leaf_l": "toe_l", "ball_leaf_r": "toe_r", "head_leaf": "crown"}.get(k, k.replace("_leaf", ""))
    rest[k] = {"p": m[:3, 3].tolist(), "q": rig.quat(m[:3, :3]).tolist()}
json.dump(rest, open(skel, "w"))
root = W["root"]
G = rig.Glb()
R = {b: rig.matrix(rest[b]["q"]) for b in rig.NAMES}
local = {}
for b, (p, _) in rig.BONES.items():
    m = np.eye(4); m[:3, :3] = R[p].T @ R[b] if p else R[b]
    m[:3, 3] = R[p].T @ (np.array(rest[b]["p"]) - rest[p]["p"]) if p else rest[b]["p"]
    local[b] = m
at = G.bones(local)


def thin(t, v, tol):
    """Drop the keys a straight line would give anyway."""
    keep = [0]; i = 0
    while i < len(t) - 1:
        j = i + 1
        while j + 1 < len(t) and j - i < 12:
            k = np.arange(i + 1, j + 1); a = ((t[k] - t[i]) / (t[j + 1] - t[i]))[:, None]
            if np.abs(v[i] * (1 - a) + v[j + 1] * a - v[k]).max() > tol: break
            j += 1
        keep.append(j); i = j
    return np.array(keep)


for name, ch in clips.items():
    A = {"name": name, "channels": [], "samplers": []}
    end = max(c["t"][-1] for c in ch.values())
    for b in rig.NAMES:
        for path in ("rotation", "translation"):
            if path == "translation" and b != "pelvis": continue
            c = ch.get(f"{b}|{path}")
            if c is None: continue
            t, v = np.array(c["t"], "f4"), np.array(c["v"], float)
            if b == "pelvis":
                # The clips hang the pelvis on a root that stands on end.
                v = np.array([rig.quat(root[:3, :3] @ rig.matrix(q)) for q in v]) if path == "rotation" else v @ root[:3, :3].T + root[:3, 3]
            if path == "rotation":
                for i in range(1, len(v)):
                    if v[i] @ v[i - 1] < 0: v[i] = -v[i]
            if len(t) > 1 and np.ptp(v, 0).max() < 2e-3: t, v = t[:1], v[:1]
            if len(t) > 1:
                k = thin(t, v, 1.5e-3); t, v = t[k], v[k]
            elif name != "x": t, v = np.array([0, end], "f4"), np.repeat(v[:1], 2, 0)
            o = G.add((v * 32767).round().astype("i2"), "VEC4", norm=True) if path == "rotation" else G.add(v.astype("f4"), "VEC3")
            A["samplers"].append({"input": G.add(t.astype("f4"), "SCALAR", bounds=True), "output": o, "interpolation": "LINEAR"})
            A["channels"].append({"sampler": len(A["samplers"]) - 1, "target": {"node": at[b], "path": path}})
    G.j["animations"].append(A)
# A skeleton only becomes one when something is skinned to it.
tri = G.add(np.zeros((3, 3), "f4"), "VEC3", 34962, bounds=True); jn = G.add(np.zeros((3, 4), "u1"), "VEC4", 34962); w = G.add(np.tile(np.array([1, 0, 0, 0], "f4"), (3, 1)), "VEC4", 34962)
ibm = np.stack([np.linalg.inv(W[b]).T for b in rig.NAMES]).astype("f4").reshape(-1, 16)
G.j["skins"] = [{"joints": [at[b] for b in rig.NAMES], "inverseBindMatrices": G.add(ibm, "MAT4"), "skeleton": at["pelvis"]}]
G.j["meshes"] = [{"name": "Nothing", "primitives": [{"attributes": {"POSITION": tri, "JOINTS_0": jn, "WEIGHTS_0": w}}]}]
G.j["nodes"][0]["children"].append(len(G.j["nodes"])); G.j["nodes"].append({"name": "Nothing", "mesh": 0, "skin": 0})
G.save(out)
print("clips", len(clips), Path(out).stat().st_size)
