# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Everything the people share: two bodies with the same topology, their joints and skin weights.

    blender -b --factory-startup -P tools/people/base.py -- BUNDLE.blend OUT.npz

BUNDLE.blend is Blender Studio's Human Base Meshes v1.4.1 (Dan Ulrich, CC0).
"""
import sys
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import rig  # noqa: E402

src, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene
M, F = "GEO-body_male_realistic", "GEO-body_female_realistic"
with bpy.data.libraries.load(src) as (a, b):
    b.objects = [n + e for n in (M, F) for e in ("", ".eye.L", ".eye.R")]
for o in b.objects:
    S.collection.objects.link(o)


def limit(o):
    """The cage's vertices where the subdivided surface has them."""
    for m in o.modifiers:
        m.levels = 1
    dg = bpy.context.evaluated_depsgraph_get()
    me = bpy.data.meshes.new_from_object(o.evaluated_get(dg))
    co = np.zeros(len(me.vertices) * 3, "f4")
    me.vertices.foreach_get("co", co)
    return co.reshape(-1, 3)[: len(o.data.vertices)].copy()


def eye(o, body):
    co = np.zeros(len(o.data.vertices) * 3, "f4")
    o.data.vertices.foreach_get("co", co)
    m = np.array(body.matrix_world.inverted() @ o.matrix_world)
    return co.reshape(-1, 3) @ m[:3, :3].T + m[:3, 3]


male, female = bpy.data.objects[M], bpy.data.objects[F]
bpy.context.view_layer.update()
D = {"male": limit(male), "female": limit(female)}
me = male.data
lv = np.zeros(len(me.loops), "i4"); me.loops.foreach_get("vertex_index", lv)
start = np.zeros(len(me.polygons), "i4"); me.polygons.foreach_get("loop_start", start)
count = np.zeros(len(me.polygons), "i4"); me.polygons.foreach_get("loop_total", count)
# Triangles are kept as quads that name their last corner twice.
assert set(count) <= {3, 4}
corner = start[:, None] + np.minimum(np.arange(4)[None], count[:, None] - 1)
D["quad"] = lv[corner]
uv = np.zeros(len(me.loops) * 2, "f4"); me.uv_layers[0].data.foreach_get("uv", uv)
D["uv"] = uv.reshape(-1, 2)[corner]
fs = np.zeros(len(me.polygons), "i4"); me.attributes[".sculpt_face_set"].data.foreach_get("value", fs)
D["fs"] = fs
lv2 = np.zeros(len(female.data.loops), "i4"); female.data.loops.foreach_get("vertex_index", lv2)
print("SAME TOPOLOGY", (lv == lv2).all())
for s, o in (("male", male), ("female", female)):
    for e in "LR":
        ob = bpy.data.objects[o.name + ".eye." + e]
        D[f"{s}_eye_{e}"] = eye(ob, o)
q = np.zeros(len(ob.data.loops), "i4"); ob.data.loops.foreach_get("vertex_index", q)
D["eye_loops"] = q
D["eye_count"] = np.array([p.loop_total for p in ob.data.polygons])

# ------------------------------------------------------------------ joints ---
Q, C = D["quad"], D["male"]
sets = {}
for f, vs in zip(fs, Q):
    sets.setdefault(int(f), set()).update(int(v) for v in vs)
ring = lambda a, b: np.array(sorted(sets[a] & sets[b]))
J = {}                       # name -> vertex indices whose centre is the joint
J["wrist"] = ring(12, 9)
J["elbow"] = ring(21, 12)
J["knee"] = ring(24, 15)
J["ankle"] = ring(15, 14)
J["ball"] = ring(14, 25)
for n, f in {"thumb": (80, 81, 82, 83), "index": (76, 77, 78, 79), "middle": (72, 73, 74, 75), "ring": (68, 69, 70, 71), "pinky": (64, 65, 66, 67)}.items():
    J[n + "0"] = ring(9, f[0])
    J[n + "1"] = ring(f[0], f[1])
    J[n + "2"] = ring(f[1], f[2])
    J[n + "3"] = np.array(sorted(sets[f[3]]))
J["neckring"] = ring(17, 1)
for k, v in J.items():
    D["J_" + k] = v

# ----------------------------------------------------------------- weights ---
# Blender's heat diffusion, once, on the canonical man in the pose he stands in.
P = rig.joints(D, C)
arm = bpy.data.objects.new("rig", bpy.data.armatures.new("rig")); S.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT")
tail = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head", "head": "crown", "clavicle_l": "upperarm_l", "clavicle_r": "upperarm_r"}
for n, (par, child) in rig.BONES.items():
    e = arm.data.edit_bones.new(n); e.head = P[n]; e.tail = P[child or tail[n]]
    if par: e.parent = arm.data.edit_bones[par]
bpy.ops.object.mode_set(mode="OBJECT")
me = bpy.data.meshes.new("man"); me.from_pydata(C.tolist(), [], [list(dict.fromkeys(q)) for q in D["quad"].tolist()]); me.update()
man = bpy.data.objects.new("man", me); S.collection.objects.link(man)
bpy.ops.object.select_all(action="DESELECT"); man.select_set(True); arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
W = np.zeros((len(C), len(rig.NAMES)), "f4"); at = {g.index: rig.NAMES.index(g.name) for g in man.vertex_groups}
for v in me.vertices:
    for g in v.groups: W[v.index, at[g.group]] = g.weight
lost = W.sum(1) < 1e-4
print("WEIGHTS lost", lost.sum(), "of", len(W))
if lost.any():
    good = np.where(~lost)[0]
    for i in np.where(lost)[0]: W[i] = W[good[((C[good] - C[i]) ** 2).sum(1).argmin()]]
# The face belongs to the head and to nothing else.
face = np.clip((C[:, 2] - 1.455 - np.clip(C[:, 1] + .06, -.06, .06) * .3) / .03, 0, 1) * (abs(C[:, 0]) < .12)
W *= (1 - face)[:, None]; W[:, rig.NAMES.index("head")] += face
D["weights"] = W / W.sum(1, keepdims=True)
np.savez_compressed(out, **D)
