# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Person
extends Node3D
## Somebody of flesh, wool and iron (docs/DESIGN.md §2.4): a skinned figure
## with a face. The clips move the body; the face, the eyes and whatever the
## hands are holding are ours. Built by tools/people.

## mood: how far each muscle of the face is pulled, 0 to 1.
const MOODS: Dictionary = {
	&"calm": {"frown": 0.15},
	&"smug": {"smile": 0.55, "squint": 0.55, "brow_up": 0.25},
	&"poised": {"smile": 0.35, "brow_up": 0.3, "wide": 0.45},
	&"alert": {"brow_up": 0.7, "wide": 0.6, "jaw": 0.14},
	&"panic": {"brow_up": 0.5, "brow_sad": 0.9, "wide": 1.0, "jaw": 0.95, "frown": 0.35},
	&"hurt": {"brow_down": 1.0, "squint": 1.0, "blink": 0.75, "frown": 0.4, "jaw": 0.45},
	&"joy": {"smile": 1.0, "squint": 0.45, "brow_up": 0.45, "jaw": 0.55},
	&"angry": {"brow_down": 1.0, "squint": 0.3, "frown": 0.75, "jaw": 0.18},
	&"sleep": {"blink": 1.0, "jaw": 0.16},
	&"beaten": {"brow_sad": 1.0, "frown": 0.8, "blink": 0.35},
}

const FOLDER: String = "res://art/people/"
## Everybody is also on this layer, so that a light can be for them alone.
const LIMELIT: int = 2
const FINGERS: PackedStringArray = ["index", "middle", "ring", "pinky"]
## [picture, repeats per metre, roughness, metal, relief, sheen, contrast]
const STUFF: Dictionary = {
	"linen": ["linen", 3.0, 0.9, 0.0, 1.8, 0.1, 1.3],
	"wool": ["wool", 3.0, 0.95, 0.0, 2.2, 0.2, 1.2],
	"velvet": ["velvet", 2.0, 0.85, 0.0, 1.6, 0.45, 0.9],
	"leather": ["leather", 4.0, 0.55, 0.0, 1.3, 0.0, 0.8],
	"mail": ["mail", 16.0, 0.42, 0.85, 1.4, 0.0, 1.0],
	"steel": ["res://art/scans/iron", 3.0, 0.38, 0.95, 0.5, 0.0, 0.35],
	"bronze": ["res://art/scans/iron", 3.0, 0.4, 0.95, 0.5, 0.0, 0.35, Color(0.62, 0.45, 0.28)],
	"gold": ["res://art/scans/iron", 3.0, 0.3, 1.0, 0.4, 0.0, 0.2, Color(1.0, 0.76, 0.36)],
	"iron": ["res://art/scans/iron", 3.0, 0.5, 0.9, 0.5, 0.0, 0.5],
	"wood": ["res://art/scans/wood", 3.0, 0.7, 0.0, 0.6, 0.0, 0.8],
	"straw": ["res://art/scans/thatch", 2.2, 0.9, 0.0, 1.4, 0.0, 0.9],
}

static var _materials: Dictionary = {}
static var _dressed_for: String = "?"

var look: String = ""
var skeleton: Skeleton3D
var player: AnimationPlayer
## What the eyes follow, in world space; Vector3.INF = nothing.
var gaze: Vector3 = Vector3.INF
## How tall they are, in metres, before anyone scales them.
var tall: float = 1.7

var _face: MeshInstance3D
var _shapes: Dictionary[StringName, int] = {}
var _pull: Dictionary[StringName, float] = {}
var _eyes: PackedInt32Array = []
var _head: int = -1
var _mood: StringName = &"calm"
var _blink: float = 1.0
var _talk: float = 0.0
var _clip: String = ""
var _time: float = 0.0
var _glance := Vector2.ZERO
var _turn := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _grips: Dictionary[String, Node3D] = {}
## Held things that stay upright whatever the hand does: a full goblet.
var _steady: Array[Node3D] = []
## Bone index -> its curled pose, for hands that hold something.
var _curled: Dictionary[int, Quaternion] = {}


func setup(which: String, seed_value: int) -> void:
	look = which
	_rng.seed = seed_value
	_time = _rng.randf() * 20.0
	var file: String = which
	if which == "knight":
		file = "knight_" + ["a", "b", "c"][absi(seed_value) % 3]
	if not ResourceLoader.exists(FOLDER + file + ".glb"):
		# Somebody from a castle that is newer than its cast.
		file = "wendel"
	var rig: Node3D = (load(FOLDER + file + ".glb") as PackedScene).instantiate()
	add_child(rig)
	skeleton = rig.find_children("*", "Skeleton3D", true, false)[0]
	for n: Node in [rig] + rig.find_children("*", "Node3D", true, false):
		var extra: Dictionary = n.get_meta(&"extras", {})
		if extra.has("motion_scale"):
			skeleton.motion_scale = float(extra["motion_scale"])
			tall = float(extra.get("tall", tall))
	for mi: MeshInstance3D in rig.find_children("*", "MeshInstance3D", true, false):
		mi.layers |= LIMELIT
		for s: int in mi.mesh.get_surface_count():
			var id: String = mi.mesh.surface_get_material(s).resource_name
			mi.set_surface_override_material(s, stuff(id, file))
		if mi.get_blend_shape_count() > 0:
			_face = mi
			for i: int in mi.get_blend_shape_count():
				_shapes[(mi.mesh as ArrayMesh).get_blend_shape_name(i)] = i
	if part("Hat") != null:
		wear("Crown", false)
	player = AnimationPlayer.new()
	rig.add_child(player)
	player.root_node = player.get_path_to(rig)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.playback_default_blend_time = 0.22
	player.add_animation_library(&"", moves())
	_head = skeleton.find_bone("head")
	_eyes = [skeleton.find_bone("eye_l"), skeleton.find_bone("eye_r")]
	play("idle-a")
	player.advance(_rng.randf() * 3.0)


# ------------------------------------------------------------------ shared ---
static func moves() -> AnimationLibrary:
	if _materials.has("moves"):
		return _materials["moves"]
	var from: Node = (load(FOLDER + "moves.glb") as PackedScene).instantiate()
	var p: AnimationPlayer = from.find_children("*", "AnimationPlayer", true, false)[0]
	var lib: AnimationLibrary = p.get_animation_library(&"")
	for c: StringName in lib.get_animation_list():
		var once: bool = false
		for w: String in ["hit-", "throw", "victory", "salute", "interact", "jump-", "greeting"]:
			once = once or String(c).contains(w)
		lib.get_animation(c).loop_mode = Animation.LOOP_NONE if once else Animation.LOOP_LINEAR
	from.free()
	_materials["moves"] = lib
	return lib


static func stuff(id: String, who: String) -> Material:
	if _dressed_for != Data.look_id:
		_dressed_for = Data.look_id
		var keep: AnimationLibrary = _materials.get("moves")
		_materials.clear()
		if keep != null:
			_materials["moves"] = keep
	var key: String = id + who if id == "skin" else id
	if _materials.has(key):
		return _materials[key]
	var m := ShaderMaterial.new()
	match id:
		"eye":
			m.shader = preload("res://stage/shaders/eye.gdshader")
		"hair":
			m.shader = preload("res://stage/shaders/hair.gdshader")
			m.set_shader_parameter("strands", load(FOLDER + "cloth/hair.webp"))
		"skin":
			_weave(m, FOLDER + who + "_skin", [who, 0.0, 0.52, 0.0, 1.0, 0.0, 1.0])
			m.set_shader_parameter("flesh", 1.0)
		"teeth", "gem":
			var plain := StandardMaterial3D.new()
			plain.vertex_color_use_as_albedo = true
			plain.vertex_color_is_srgb = true
			plain.cull_mode = BaseMaterial3D.CULL_DISABLED
			plain.roughness = 0.25 if id == "teeth" else 0.06
			_materials[key] = plain
			return plain
		_:
			var s: Array = STUFF.get(id, STUFF["wool"])
			var picture: String = str(s[0])
			if s.size() > 7:
				m.set_shader_parameter("base", s[7])
			_weave(m, picture if picture.contains("/") else FOLDER + "cloth/" + picture, s)
	for k: String in ["wet", "snow", "grime"]:
		m.set_shader_parameter(k, float(Data.look.get(k, 0.0)))
	_materials[key] = m
	return m


static func _weave(m: ShaderMaterial, picture: String, s: Array) -> void:
	m.shader = preload("res://stage/shaders/person.gdshader")
	var tex: Texture2D = load(picture + ".webp")
	m.set_shader_parameter("paint", tex)
	m.set_shader_parameter("relief", load(picture + "_n.webp"))
	var names: PackedStringArray = ["scale", "rough", "metal", "depth", "sheen", "contrast"]
	for i: int in names.size():
		m.set_shader_parameter(names[i], float(s[i + 1]))
	if float(s[1]) > 0.0:
		var im: Image = tex.get_image()
		im.decompress()
		im.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
		m.set_shader_parameter(
			"mean", maxf(0.02, im.get_pixel(0, 0).srgb_to_linear().get_luminance())
		)


# ------------------------------------------------------------------- hands ---
## Put something in a hand ("l" or "r") and close the fingers round it. The
## thing is modelled with the grip at the origin: +y leaves the fist on the
## thumb's side, +z points away from the palm. A `steady` thing keeps +y up
## and +z ahead while its owner stands or sits still.
func hold(side: String, b: Bundle, steady: bool = false) -> MeshInstance3D:
	var mi: MeshInstance3D = b.instance()
	mi.layers |= LIMELIT
	grip(side).add_child(mi)
	if steady:
		_steady.append(mi)
	return mi


## The hat or the crown, if they have one.
func part(which: String) -> MeshInstance3D:
	return skeleton.get_node_or_null(which) as MeshInstance3D


func wear(which: String, on: bool) -> void:
	var p: MeshInstance3D = part(which)
	if p != null:
		p.visible = on


## Where the mouth is, more or less, for speech bubbles and voices.
func mouth() -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(_head).origin


func grip(side: String) -> Node3D:
	if _grips.has(side):
		return _grips[side]
	var rest := func(n: String) -> Transform3D:
		return skeleton.get_bone_global_rest(skeleton.find_bone("%s_%s" % [n, side]))
	var hand: Transform3D = rest.call("hand")
	var index: Vector3 = rest.call("index_01").origin
	var pinky: Vector3 = rest.call("pinky_01").origin
	var y: Vector3 = (index - pinky).normalized()
	var out: Vector3 = ((index + pinky) * 0.5 - hand.origin).normalized()
	# Away from the palm: the side the thumb is on.
	var z: Vector3 = out.cross(y).normalized()
	var thumb: Vector3 = rest.call("thumb_02").origin - hand.origin
	if z.dot(thumb) < 0.0:
		z = -z
	var at: Vector3 = (index + pinky) * 0.5 - out * 0.004 + z * 0.026
	var axis: Vector3 = out.cross(z).normalized()
	for f: String in FINGERS:
		for i: int in 3:
			_curl("%s_0%d_%s" % [f, i + 1, side], axis, [1.05, 1.35, 0.8][i])
	_curl("thumb_01_" + side, out, 0.35 * signf(out.dot(z.cross(y))) * -1.0)
	_curl("thumb_02_" + side, axis, 0.45)
	_curl("thumb_03_" + side, axis, 0.55)
	var joint := BoneAttachment3D.new()
	skeleton.add_child(joint)
	joint.bone_name = "hand_" + side
	var n := Node3D.new()
	n.transform = hand.affine_inverse() * Transform3D(Basis(y.cross(z), y, z), at)
	joint.add_child(n)
	_grips[side] = n
	return n


func _curl(bone: String, axis: Vector3, angle: float) -> void:
	var i: int = skeleton.find_bone(bone)
	var r: Quaternion = skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var turn := Quaternion(axis, angle)
	_curled[i] = (
		skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * (r.inverse() * turn * r)
	)


# ------------------------------------------------------------------- acting ---
func play(clip: String, speed: float = 1.0, blend: float = 0.22, from_start: bool = false) -> void:
	if clip == _clip and not from_start:
		player.speed_scale = speed
		return
	_clip = clip
	player.play(clip, blend)
	if from_start:
		player.seek(0.0)
	player.speed_scale = speed


## Take up the pose at once, `k` (0-1) of the way through the movement.
func snap(k: float = 0.0) -> void:
	player.play(_clip, 0.0)
	player.seek(k * player.current_animation_length, true)


func clip_name() -> String:
	return _clip


func clip_done() -> bool:
	return not player.is_playing()


func set_mood(m: StringName) -> void:
	_mood = m


func mood() -> StringName:
	return _mood


## Move the mouth as if speaking, for `seconds`.
func talk(seconds: float) -> void:
	_talk = maxf(_talk, seconds)


## How far one muscle of the face is pulled just now.
func pull(shape: StringName) -> float:
	return _pull.get(shape, 0.0)


func show_frame(dt: float) -> void:
	player.advance(dt)
	_time += dt
	_talk = maxf(0.0, _talk - dt)
	for b: int in _curled:
		skeleton.set_bone_pose_rotation(b, _curled[b])
	if not _steady.is_empty() and is_inside_tree():
		var still: bool = (
			_clip.contains("idle") or _clip.begins_with("sit") or _clip.begins_with("fish")
		)
		for n: Node3D in _steady:
			if still:
				# Worked out from the pose: the joint itself follows a frame later.
				var joint := n.get_parent().get_parent() as BoneAttachment3D
				var hand: Transform3D = skeleton.get_bone_global_pose(
					skeleton.find_bone(joint.bone_name)
				)
				var fist: Basis = (
					skeleton.global_basis * hand.basis * (n.get_parent() as Node3D).basis
				)
				n.basis = fist.inverse() * global_basis
			else:
				n.basis = Basis.IDENTITY
	_look(dt)
	_blink -= dt
	if _blink < -0.13:
		_blink = _rng.randf_range(0.5, 1.2) if _mood == &"panic" else _rng.randf_range(1.4, 5.0)
	var want: Dictionary = MOODS[_mood]
	var k: float = 1.0 - exp(-dt * 13.0)
	for s: StringName in _shapes:
		var goal: float = want.get(String(s), 0.0)
		if _talk > 0.0:
			# Syllables: the jaw, and the lips closing on some of them.
			var beat: float = absf(sin(_time * 11.0) * sin(_time * 6.1 + 1.0))
			if s == &"jaw":
				goal = 0.12 + 0.75 * beat
			elif s == &"pucker":
				goal = 0.7 * maxf(0.0, sin(_time * 4.3))
		_pull[s] = lerpf(_pull.get(s, 0.0), goal, minf(1.0, k * (2.5 if _talk > 0.0 else 1.0)))
		var v: float = _pull[s]
		if s == &"blink" and _blink < 0.0 and _mood != &"panic":
			v = maxf(v, sin(clampf(-_blink / 0.13, 0.0, 1.0) * PI))
		elif s == &"jaw" and _mood == &"panic":
			v += 0.06 * sin(_time * 43.0)
		_face.set_blend_shape_value(_shapes[s], v)


## Eyes first, then the head follows part of the way.
func _look(dt: float) -> void:
	var want := Vector2.ZERO
	var head: Transform3D = skeleton.global_transform * skeleton.get_bone_global_pose(_head)
	var rest: Basis = skeleton.get_bone_global_rest(_head).basis
	if _mood == &"sleep":
		pass
	elif gaze != Vector3.INF and is_inside_tree():
		# Which way the target is, as the unturned head sees it.
		var d: Vector3 = (rest * (head.basis.inverse() * (gaze - head.origin))).normalized()
		want = Vector2(atan2(d.x, maxf(0.05, d.z)), asin(clampf(d.y, -1.0, 1.0)))
	else:
		if fmod(_time, 2.3) < dt:
			_glance = Vector2(_rng.randf_range(-0.35, 0.35), _rng.randf_range(-0.12, 0.08))
		want = _glance
	_turn = _turn.lerp(want, 1.0 - exp(-dt * (22.0 if gaze != Vector3.INF else 30.0)))
	var eye := Vector2(clampf(_turn.x, -0.55, 0.55), clampf(_turn.y, -0.35, 0.3))
	for i: int in _eyes:
		var r: Quaternion = skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
		var q := Quaternion(Vector3.UP, eye.x) * Quaternion(Vector3.RIGHT, -eye.y)
		skeleton.set_bone_pose_rotation(
			i, skeleton.get_bone_rest(i).basis.get_rotation_quaternion() * (r.inverse() * q * r)
		)
