# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Extract a skeleton and a set of clips from a KayKit character (CC0).

    blender -b --factory-startup -P tools/models/moves.py -- IN.glb OUT.glb

Only the armature and the named actions are kept: the puppets are ours.
"""
import sys

import bpy

KEEP = """Idle Unarmed_Idle Cheer Hit_A Hit_B Lie_Down Lie_Idle Lie_StandUp Sit_Chair_Down
Sit_Chair_Idle Sit_Chair_StandUp Sit_Floor_Down Sit_Floor_Idle Sit_Floor_StandUp Running_A Running_B
Walking_A Walking_C Interact Jump_Start Jump_Idle Jump_Land Jump_Full_Short Throw Death_A Death_B Death_A_Pose
Death_B_Pose Block Blocking Block_Hit Dodge_Backward Dodge_Left Dodge_Right PickUp Use_Item Spellcasting
Spellcast_Raise Spellcast_Long Running_Strafe_Left 2H_Melee_Idle T-Pose""".split()

src, out = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=src)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for o in list(bpy.data.objects):
    if o.type == "MESH":
        bpy.data.objects.remove(o, do_unlink=True)
if arm.animation_data:
    for t in list(arm.animation_data.nla_tracks):
        arm.animation_data.nla_tracks.remove(t)
    arm.animation_data.action = None
for a in list(bpy.data.actions):
    if a.name.split(".")[0] not in KEEP:
        bpy.data.actions.remove(a)
for a in bpy.data.actions:
    t = arm.animation_data.nla_tracks.new()
    t.name = a.name
    t.strips.new(a.name, 1, a)
print("clips:", sorted(a.name for a in bpy.data.actions))
for b in arm.data.bones:
    m = arm.matrix_world @ b.matrix_local
    print("bone", b.name, b.parent.name if b.parent else "-", [round(v, 3) for v in m.translation])
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=True,
                          export_animation_mode="NLA_TRACKS", export_optimize_animation_size=True,
                          export_yup=True)
