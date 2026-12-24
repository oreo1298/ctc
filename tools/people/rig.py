# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The skeleton everybody shares, and a small glTF writer.

Axes here are Blender's (x to the figure's left, -y to the front, z up)
until something is written; `up()` turns them into glTF's.
"""
import json
import struct

import numpy as np

SIDES = ("l", "r")
FINGERS = ("thumb", "index", "middle", "ring", "pinky")
# bone: (parent, the bone it points at)
BONES = {"pelvis": (None, None), "spine_01": ("pelvis", None), "spine_02": ("spine_01", None), "spine_03": ("spine_02", None), "neck_01": ("spine_03", None), "head": ("neck_01", None)}
for s in SIDES:
    BONES |= {f"clavicle_{s}": ("spine_03", None), f"upperarm_{s}": (f"clavicle_{s}", f"lowerarm_{s}"), f"lowerarm_{s}": (f"upperarm_{s}", f"hand_{s}"), f"hand_{s}": (f"lowerarm_{s}", f"middle_01_{s}")}
    for f in FINGERS:
        for i in (1, 2, 3):
            BONES[f"{f}_0{i}_{s}"] = (f"hand_{s}" if i == 1 else f"{f}_0{i - 1}_{s}", f"{f}_0{i + 1}_{s}")
    BONES |= {f"thigh_{s}": ("pelvis", f"calf_{s}"), f"calf_{s}": (f"thigh_{s}", f"foot_{s}"), f"foot_{s}": (f"calf_{s}", f"ball_{s}"), f"ball_{s}": (f"foot_{s}", f"toe_{s}")}
NAMES = list(BONES)

# Where the joints are in the canonical man; rings of the mesh give the rest.
MIDDLE = {"pelvis": (0, .012, .90), "spine_01": (0, .02, .985), "spine_02": (0, .022, 1.085), "spine_03": (0, .026, 1.215), "neck_01": (0, .022, 1.392), "head": (0, -.016, 1.492), "crown": (0, -.04, 1.684)}
SIDE = {"clavicle": (.02, -.045, 1.366), "upperarm": (.160, .012, 1.360), "thigh": (.086, .0, .880), "toe": (.262, -.112, .012)}
RINGS = {"lowerarm": "elbow", "hand": "wrist", "calf": "knee", "foot": "ankle", "ball": "ball"}


def joints(base, co):
    """Joint positions of a body `co` that shares the canonical topology."""
    man = base["male"]
    P = {k: np.array(v, float) for k, v in MIDDLE.items()} | {f"{k}_l": np.array(v, float) for k, v in SIDE.items()}
    for b, ring in RINGS.items():
        P[b + "_l"] = man[base["J_" + ring]].mean(0).astype(float)
    P["foot_l"] = P["foot_l"] + (0, -.004, .012)
    for f in FINGERS:
        for i in range(4):
            P[f"{f}_0{i + 1}_l"] = man[base[f"J_{f}{i}"]].mean(0).astype(float)
        a, c = P[f"{f}_01_l"], P[f"{f}_02_l"]
        # The knuckle sits behind the web between the fingers.
        P[f"{f}_01_l"] = a + (a - c) / np.linalg.norm(a - c) * (.006 if f == "thumb" else .017)
    for k in [k for k in P if k.endswith("_l")]:
        P[k[:-1] + "r"] = P[k] * (-1, 1, 1)
    move = co - man
    out = {}
    for k, p in P.items():
        tight = any(k.startswith(f) for f in FINGERS)
        w = np.exp(-((man - p) ** 2).sum(1) / (2 * (.012 if tight else .07) ** 2))
        out[k] = p + (move * w[:, None]).sum(0) / w.sum()
    return out


# ------------------------------------------------------------------ frames ---
def up(p):
    p = np.asarray(p, float)
    return np.stack([p[..., 0], p[..., 2], -p[..., 1]], -1)


def matrix(q):
    x, y, z, w = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


def quat(m):
    t = np.trace(m)
    if t > 0:
        s = np.sqrt(t + 1) * 2; q = [(m[2, 1] - m[1, 2]) / s, (m[0, 2] - m[2, 0]) / s, (m[1, 0] - m[0, 1]) / s, s / 4]
    else:
        i = int(np.argmax(np.diag(m))); j, k = (i + 1) % 3, (i + 2) % 3
        s = np.sqrt(max(0, 1 + m[i, i] - m[j, j] - m[k, k])) * 2; q = [0, 0, 0, (m[k, j] - m[j, k]) / s]
        q[i], q[j], q[k] = s / 4, (m[j, i] + m[i, j]) / s, (m[k, i] + m[i, k]) / s
    return np.array(q) / np.linalg.norm(q)


def between(a, b):
    """The smallest turn that takes direction a to direction b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v = np.cross(a, b); K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + a @ b)


def frame(a, b):
    a = a / np.linalg.norm(a); b = b - a * (a @ b); b = b / np.linalg.norm(b)
    return np.stack([a, b, np.cross(a, b)], 1)


def skeleton(rest, J):
    """Rest and bind frames in glTF axes for joints `J`.

    `rest` is the clips' own skeleton. Its directions are kept, so its clips
    fit; the lengths are the body's. The skin is bound in the pose the body
    was modelled in: that is what `bind` is.
    """
    P = {k: up(v) for k, v in J.items()}
    R0 = {b: matrix(rest[b]["q"]) for b in NAMES}; p0 = {k: np.array(v["p"]) for k, v in rest.items()}
    D = {}
    for b, (_, child) in BONES.items():
        s = b[-1]
        if child is None:
            D[b] = np.eye(3)
        elif b.startswith("hand"):
            side = (f"index_01_{s}", f"pinky_01_{s}")
            D[b] = frame(P[child] - P[b], P[side[1]] - P[side[0]]) @ frame(p0[child] - p0[b], p0[side[1]] - p0[side[0]]).T
        else:
            D[b] = between(p0[child] - p0[b], P[child] - P[b])
    bind, local, glob = {}, {}, {}
    for b, (par, _) in BONES.items():
        bind[b] = np.eye(4); bind[b][:3, :3] = D[b] @ R0[b]; bind[b][:3, 3] = P[b]
        m = np.eye(4)
        if par:
            m[:3, :3] = R0[par].T @ R0[b]; m[:3, 3] = bind[par][:3, :3].T @ (P[b] - P[par])
            glob[b] = glob[par] @ m
        else:
            m[:3, :3] = R0[b]; m[:3, 3] = P[b]; glob[b] = m
        local[b] = m
    # Straight legs reach further down than the modelled stance.
    sole = min(glob["foot_l"][1, 3] - P["foot_l"][1], glob["foot_r"][1, 3] - P["foot_r"][1])
    local["pelvis"][1, 3] -= sole
    return local, bind, local["pelvis"][1, 3] / p0["pelvis"][1]


# -------------------------------------------------------------------- glTF ---
class Glb:
    def __init__(self):
        self.bin = bytearray(); self.j = {"asset": {"version": "2.0", "generator": "Siegefall tools/people"}, "scene": 0, "scenes": [{"nodes": [0]}], "nodes": [], "meshes": [], "skins": [], "materials": [], "accessors": [], "bufferViews": [], "animations": []}

    def add(self, x, kind, target=None, norm=False, bounds=False):
        x = np.ascontiguousarray(x); ct = {"f4": 5126, "u4": 5125, "u2": 5123, "u1": 5121, "i2": 5122, "i1": 5120}[x.dtype.str[1:]]
        while len(self.bin) % 4: self.bin.append(0)
        v = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": x.nbytes}
        if target: v["target"] = target
        self.bin += x.tobytes(); self.j["bufferViews"].append(v)
        a = {"bufferView": len(self.j["bufferViews"]) - 1, "componentType": ct, "count": len(x), "type": kind}
        if norm: a["normalized"] = True
        if bounds: a["min"], a["max"] = np.atleast_1d(x.min(0)).tolist(), np.atleast_1d(x.max(0)).tolist()
        self.j["accessors"].append(a)
        return len(self.j["accessors"]) - 1

    def bones(self, local, extra=()):
        """Armature > bones. Returns name -> node index."""
        N = self.j["nodes"]; N.append({"name": "Armature", "children": []}); at = {}
        for b, m, par in [(b, local[b], BONES[b][0]) for b in NAMES] + list(extra):
            at[b] = len(N)
            N.append({"name": b, "translation": m[:3, 3].tolist(), "rotation": quat(m[:3, :3]).tolist()})
            N[at[par] if par else 0].setdefault("children", []).append(at[b])
        return at

    def save(self, path):
        j = {k: v for k, v in self.j.items() if v != []}
        while len(self.bin) % 4: self.bin.append(0)
        j["buffers"] = [{"byteLength": len(self.bin)}]
        t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
        with open(path, "wb") as f:
            f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(self.bin)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(self.bin), b"BIN\0") + bytes(self.bin))
