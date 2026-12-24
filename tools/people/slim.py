# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Makes a person's file smaller without anybody noticing.

16-bit indices and normals, and face shapes that only list what they move.
Used by `rig.Glb.save`; also `python3 slim.py file.glb …` for files that exist.
"""
import json
import struct
import sys

import numpy as np

KIND = {5120: "i1", 5121: "u1", 5122: "i2", 5123: "u2", 5125: "u4", 5126: "f4"}
WIDE = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
STILL = 2e-5


def slim(j, blob):
    """The same document with a tighter buffer. Accessors keep their numbers."""
    views, out = [], bytearray()

    def store(x, target=None, stride=None):
        while len(out) % 4: out.append(0)
        v = {"buffer": 0, "byteOffset": len(out), "byteLength": x.nbytes}
        if target: v["target"] = target
        if stride: v["byteStride"] = stride
        out.extend(x.tobytes()); views.append(v); return len(views) - 1

    def read(i):
        a = j["accessors"][i]; v = j["bufferViews"][a["bufferView"]]; at = v.get("byteOffset", 0) + a.get("byteOffset", 0); w = WIDE[a["type"]]
        return np.frombuffer(blob, "<" + KIND[a["componentType"]], a["count"] * w, at).reshape(a["count"], w)

    role = {}
    for m in j.get("meshes", []):
        for p in m["primitives"]:
            role[p["indices"]] = "index"; role[p["attributes"]["NORMAL"]] = "normal"
            for t in p.get("targets", []): role[t["POSITION"]] = "shape"
    for i, a in enumerate(j["accessors"]):
        if "bufferView" not in a or "sparse" in a or j["bufferViews"][a["bufferView"]].get("byteStride"): return j, blob
        x = read(i); was = j["bufferViews"][a["bufferView"]]; what = role.get(i)
        if what == "index" and x.max() < 65535: x = x.astype("<u2"); a["componentType"] = 5123
        if what == "normal" and a["componentType"] == 5126:
            n = np.zeros((len(x), 4), "<i2"); n[:, :3] = np.round(np.clip(x, -1, 1) * 32767); a["componentType"], a["normalized"] = 5122, True
            a["bufferView"] = store(n, was.get("target"), 8); continue
        if what == "shape":
            hit = np.nonzero((abs(x) > STILL).any(1))[0]
            if len(hit) * 14 < x.nbytes * .8 and len(x) < 65536:
                hit = hit if len(hit) else np.array([0]); val = x[hit]; full = np.zeros_like(x); full[hit] = val
                a["min"], a["max"] = full.min(0).tolist(), full.max(0).tolist(); del a["bufferView"]
                a["sparse"] = {"count": len(hit), "indices": {"bufferView": store(hit.astype("<u2")), "componentType": 5123}, "values": {"bufferView": store(val.copy())}}
                continue
        a["bufferView"] = store(x.copy(), was.get("target"))
    while len(out) % 4: out.append(0)
    j["bufferViews"] = views; j["buffers"] = [{"byteLength": len(out)}]
    return j, bytes(out)


def write(path, j, blob):
    t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
    with open(path, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(blob)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))


if __name__ == "__main__":
    for path in sys.argv[1:]:
        b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]
        write(path, *slim(json.loads(b[20:20 + n]), b[28 + n:])); print(path, len(b), "->", len(open(path, "rb").read()))
