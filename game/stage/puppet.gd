# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Puppet
extends Node3D
## A jointed wooden puppet: rigid, painted pieces on a shared skeleton
## (docs/DESIGN.md §2.4). The clips move the limbs; the face is ours.
##
## Pieces are modelled in rest pose, 2 m tall, facing +z, arms straight out.

## mood: brow height, brow tilt (+ = angry), lids open 0-1, mouth open 0-1
const MOODS: Dictionary = {
	&"calm": [0.0, 0.0, 0.86, 0.08],
	&"smug": [0.02, 0.22, 0.52, 0.06],
	&"alert": [0.03, -0.12, 1.15, 0.22],
	&"panic": [0.035, -0.42, 1.35, 1.0],
	&"hurt": [-0.02, 0.45, 0.1, 0.7],
	&"joy": [0.025, -0.15, 0.7, 0.85],
	&"angry": [-0.035, 0.55, 0.8, 0.45],
	&"sleep": [0.0, -0.1, 0.0, 0.12],
	&"beaten": [0.02, -0.55, 0.45, 0.1],
}

const MOVES: PackedScene = preload("res://art/puppet/moves.glb")
const TALL: float = 2.0
const NECK: float = 1.24

var look: String = ""
var skeleton: Skeleton3D
var player: AnimationPlayer
## What the eyes follow, in world space; Vector3.INF = nothing.
var gaze: Vector3 = Vector3.INF

var _rig: Node3D
var _head: Node3D
var _pupils: Array[Node3D] = []
var _lids: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _mouth: Node3D
var _teeth: Node3D
var _mounts: Dictionary[String, Node3D] = {}
var _mood: StringName = &"calm"
var _face: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 1.0])
var _blink: float = 1.0
var _talk: float = 0.0
var _clip: String = ""
var _rng := RandomNumberGenerator.new()
var _eye_z: float = 0.3
var _eye_y: float = 0.4
var _bob: float = 0.0
## A smaller head and eyes for the darker looks.
var _grim: bool = false


func setup(which: String, seed_value: int) -> void:
	look = which
	_rng.seed = seed_value
	_rig = MOVES.instantiate()
	add_child(_rig)
	skeleton = _rig.find_children("*", "Skeleton3D", true, false)[0]
	player = _rig.find_children("*", "AnimationPlayer", true, false)[0]
	player.playback_default_blend_time = 0.18
	for c: String in player.get_animation_list():
		if (
			c.contains("Idle")
			or c.begins_with("Running")
			or c.begins_with("Walking")
			or c in ["Cheer", "Blocking", "Spellcasting"]
		):
			player.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	PuppetLooks.build(self, which)
	_grim = Data.look.get("cast", "") == "grim"
	if _grim:
		_make_grim()
	set_mood(&"calm")
	play("Idle")
	player.advance(_rng.randf() * 1.5)


## Nearer to people than to toys: head, eyes and hands in proportion, longer
## in the leg.
func _make_grim() -> void:
	for p: Node3D in _pupils:
		(p.get_parent() as Node3D).scale = Vector3.ONE * 0.68
	for b: Node3D in _brows:
		b.scale = Vector3(0.95, 1.1, 1.0)
	_rig.scale = Vector3(0.96, 1.1, 0.96)
	_shrink()


## The clips do not animate scale, so this only has to win over their resets.
func _shrink() -> void:
	skeleton.set_bone_pose_scale(skeleton.find_bone("head"), Vector3.ONE * 0.74)
	for h: String in ["hand.l", "hand.r"]:
		skeleton.set_bone_pose_scale(skeleton.find_bone(h), Vector3.ONE * 0.8)


# ----------------------------------------------------------------- build ---
## Fix a piece, modelled in rest pose, to a bone.
func piece(bone: String, b: Bundle) -> MeshInstance3D:
	var mi: MeshInstance3D = b.instance()
	mount(bone).add_child(mi)
	return mi


## A node on `bone` whose origin is the origin of the rest pose.
func mount(bone: String) -> Node3D:
	if _mounts.has(bone):
		return _mounts[bone]
	var at := BoneAttachment3D.new()
	skeleton.add_child(at)
	at.bone_name = bone
	var n := Node3D.new()
	n.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse()
	at.add_child(n)
	_mounts[bone] = n
	return n


## Eyes, brows and mouth. `at` is the middle of the face, `w` half the
## distance between the eyes, `size` the eye radius.
func face(at: Vector3, w: float, size: float, brow: Color, bushy: float, lid: Color) -> void:
	_head = mount("head")
	_eye_y = at.y
	_eye_z = at.z
	for s: float in [-1.0, 1.0]:
		var white := Bundle.new()
		white.on("glaze", Color(1.0, 0.98, 0.93), 0.0).lump(
			Vector3.ZERO, Vector3(size, size * 1.15, size * 0.75), 14
		)
		var eye := Node3D.new()
		eye.position = Vector3(s * w, at.y, at.z)
		_head.add_child(eye)
		eye.add_child(white.instance())
		var pb := Bundle.new()
		pb.on("glaze", Color(0.07, 0.05, 0.05), 0.0).lump(
			Vector3(0, 0, size * 0.62), Vector3(size * 0.44, size * 0.5, size * 0.26), 12
		)
		pb.on("glaze", Color(1.6, 1.6, 1.6), 0.0).lump(
			Vector3(-size * 0.14, size * 0.18, size * 0.84), Vector3.ONE * size * 0.12, 7
		)
		var pupil: MeshInstance3D = pb.instance()
		eye.add_child(pupil)
		_pupils.append(pupil)
		var lb := Bundle.new()
		lb.on("skin", lid, 0.0).lump(
			Vector3.ZERO, Vector3(size * 1.12, size * 1.25, size * 0.98), 12
		)
		var l: MeshInstance3D = lb.instance()
		eye.add_child(l)
		_lids.append(l)
		var bb := Bundle.new()
		var bk: MeshKit = bb.on("hair", brow, 0.03)
		bk.tube(
			PackedVector3Array(
				[
					Vector3(-size * 1.15, -size * 0.18, 0),
					Vector3(-size * 0.3, size * 0.16, size * 0.12),
					Vector3(size * 0.45, size * 0.14, size * 0.12),
					Vector3(size * 1.2, -size * 0.2, -size * 0.1)
				]
			),
			size * bushy,
			7,
			0.75
		)
		var bn: MeshInstance3D = bb.instance()
		bn.position = Vector3(s * w, at.y + size * 1.35, at.z + size * 0.55)
		_head.add_child(bn)
		_brows.append(bn)


func mouth(at: Vector3, w: float) -> void:
	_mouth = Node3D.new()
	_mouth.position = at
	mount("head").add_child(_mouth)
	var b := Bundle.new()
	b.on("glaze", Color(0.2, 0.04, 0.05), 0.0).lump(Vector3.ZERO, Vector3(w, w * 0.85, 0.035), 12)
	b.on("glaze", Color(0.8, 0.28, 0.28), 0.0).lump(
		Vector3(0, -w * 0.45, 0.022), Vector3(w * 0.6, w * 0.32, 0.025), 9
	)
	_mouth.add_child(b.instance())


# ---------------------------------------------------------------- acting ---
func play(clip: String, speed: float = 1.0, blend: float = 0.18, from_start: bool = false) -> void:
	if clip == _clip and not from_start:
		player.speed_scale = speed
		return
	_clip = clip
	player.play(clip, blend)
	if from_start:
		player.seek(0.0)
	player.speed_scale = speed


func clip_name() -> String:
	return _clip


func clip_done() -> bool:
	return not player.is_playing()


func set_mood(m: StringName) -> void:
	_mood = m


func mood() -> StringName:
	return _mood


## Flap the mouth for `seconds`.
func talk(seconds: float) -> void:
	_talk = maxf(_talk, seconds)


func show_frame(dt: float) -> void:
	player.advance(dt)
	if _grim:
		_shrink()
	_bob += dt
	_blink -= dt
	if _blink < -0.12:
		_blink = _rng.randf_range(1.2, 4.5)
	_talk = maxf(0.0, _talk - dt)
	var want: Array = MOODS[_mood]
	var k: float = 1.0 - exp(-dt * 16.0)
	for i: int in 4:
		_face[i] = lerpf(_face[i], float(want[i]), k)
	var open: float = _face[2] if _blink > 0.0 or _mood == &"panic" else minf(_face[2], 0.05)
	for i: int in _lids.size():
		var s: float = i * 2.0 - 1.0
		# The lid is a cap that swings back over the eye.
		_lids[i].position = Vector3(
			0.0,
			lerpf(0.0, _eye_size() * 1.5, clampf(open, 0.0, 1.3)),
			lerpf(0.0, -_eye_size() * 0.9, clampf(open, 0.0, 1.3))
		)
		var tremble: float = sin(_bob * 47.0 + i) * 0.006 if _mood == &"panic" else 0.0
		_brows[i].position.y = _eye_y + _eye_size() * 1.3 + _face[0] + tremble
		_brows[i].rotation.z = -s * _face[1]
		_look(i)
	if _mouth != null:
		var m: float = _face[3]
		if _talk > 0.0:
			m = 0.35 + 0.6 * absf(sin(_bob * 17.0) * sin(_bob * 7.3 + 1.0))
		_mouth.scale = Vector3(lerpf(1.05, 0.82, m), clampf(m, 0.07, 1.2), 1.0)


func _eye_size() -> float:
	return absf(_pupils[0].get_parent().position.x) * 0.9 if not _pupils.is_empty() else 0.1


func _look(i: int) -> void:
	var p: Node3D = _pupils[i]
	var want := Vector3.ZERO
	if gaze != Vector3.INF and is_inside_tree():
		var to: Vector3 = (
			(_head.global_transform.affine_inverse() * gaze) - Vector3(0.0, _eye_y, _eye_z)
		)
		var d: Vector3 = to.normalized()
		want = Vector3(
			clampf(-d.y * 0.6, -0.4, 0.4), clampf(atan2(d.x, maxf(0.15, d.z)), -0.62, 0.62), 0.0
		)
	else:
		want = Vector3(0.05 * sin(_bob * 0.7), 0.35 * sin(_bob * 0.43 + _bob * 0.1), 0.0)
	p.rotation = p.rotation.lerp(want, 0.3)
	var small: float = 0.7 if _mood == &"panic" else 1.0
	p.scale = Vector3.ONE * small
	p.position = p.basis.z.normalized() * (1.0 - small) * _eye_size() * 0.75
