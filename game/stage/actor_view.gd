# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ActorView
extends Node3D
## Somebody in the castle: watches the shot come in, panics, celebrates a
## miss, is flung about, and ends up in the front meadow with a white flag.

## (view, line id): something worth a voice and a subtitle.
signal says(who: ActorView, what: StringName)

const MEADOW_Z: float = 3.1

var eid: int = -1
var kind: String = "royal"
var actor_name: String = ""
var look: String = ""
var role: String = "stand"
var height: float = 1.6
var out: bool = false
var puppet: Puppet
var goat: GoatView
## Where the shot is, or INF.
var threat: Vector3 = Vector3.INF
var seat: int = 0

var _face_y: float = -0.7
var _state: StringName = &"calm"
var _act: float = 0.0
var _act_mood: StringName = &""
var _bob: float = 0.0
var _door: Node3D = null
var _backing: Backing
var _dash: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _spin: Vector3 = Vector3.ZERO
var _landed: float = -1.0
var _flag: Node3D
var _extra: Array[Node3D] = []
var _goal_x: float = 0.0
var _hurried: bool = false


func setup(e: Dictionary, backing: Backing) -> void:
	eid = int(e["id"])
	kind = str(e["kind"])
	actor_name = str(e["name"])
	look = str(e["look"])
	role = str(e["role"])
	height = float(e["height"])
	_backing = backing
	var p: Vector2 = e["p"]
	position = Vector3(p.x, p.y + height * 0.5, 0.0)
	if bool(e["flip"]):
		_face_y = -0.9
	if kind == "goat":
		goat = GoatView.new()
		add_child(goat)
		goat.setup(Vector2(1.25, height))
		goat.position.y = -height * 0.5
		return
	puppet = Puppet.new()
	add_child(puppet)
	puppet.setup(look, eid)
	puppet.scale = Vector3.ONE * _stature() / Puppet.TALL
	_props()
	_rest_pose()


func _stature() -> float:
	return {"wendel": 1.78, "hortensia": 1.62, "pumble": 1.5}.get(look, 1.62)


## What they were doing before we came along.
func _rest_pose() -> void:
	if puppet == null:
		return
	puppet.position = Vector3(0.0, -height * 0.5, 0.0)
	puppet.rotation = Vector3(0.0, _face_y, 0.0)
	match role:
		"sleep":
			puppet.play("Lie_Idle")
			# On his side, so that the nose points at the audience.
			puppet.rotation = Vector3(0.0, PI * 0.5, 1.05)
			puppet.position = Vector3(0.24, -height * 0.5 + 0.06, 0.06)
			puppet.set_mood(&"sleep")
		"bathe":
			puppet.play("Sit_Floor_Idle", 0.7)
			puppet.position.y = -height * 0.5 - 0.5
			puppet.position.z = -0.1
			puppet.rotation.y = -0.55
			puppet.set_mood(&"calm")
		"fish":
			puppet.play("Idle", 0.8)
			puppet.rotation.y = 0.95
		"guard":
			puppet.play("Idle")
		_:
			puppet.play("Idle")
			puppet.set_mood(&"smug" if kind == "royal" else &"calm")


func _props() -> void:
	match role:
		"feast":
			var b := Bundle.new()
			Props.goblet(b, Vector3(0.84, 1.03, 0.03))
			_extra.append(puppet.piece("hand.l", b))
		"guard":
			var b := Bundle.new()
			b.on("wood").tube(
				PackedVector3Array([Vector3(-0.84, 0.0 + 1.1, -1.05), Vector3(-0.84, 1.1, 1.25)]),
				0.022,
				7
			)
			b.on("steel").lump(Vector3(-0.84, 1.1, 1.36), Vector3(0.05, 0.02, 0.17), 8)
			_extra.append(puppet.piece("hand.r", b))
		"fish":
			var b := Bundle.new()
			b.on("wood").tube(
				PackedVector3Array(
					[Vector3(-0.84, 1.06, -0.3), Vector3(-0.84, 1.3, 1.0), Vector3(-0.84, 1.3, 2.1)]
				),
				0.022,
				7,
				0.4
			)
			b.on("rope").tube(
				PackedVector3Array([Vector3(-0.84, 1.3, 2.1), Vector3(-0.84, -0.6, 2.2)]), 0.006, 4
			)
			b.on("linen", Props.CRIMSON).lump(Vector3(-0.84, -0.62, 2.2), Vector3.ONE * 0.05, 8)
			_extra.append(puppet.piece("hand.r", b))
		"sleep":
			# The blanket belongs to the bed's owner, not the bed.
			var b := Bundle.new()
			b.on("linen", Color(0.45, 0.17, 0.4), 0.0).lump(
				Vector3(0.42, -0.02, 0.1), Vector3(0.62, 0.34, 0.54), 18, 0.7
			)
			b.on("linen", Color(0.95, 0.9, 0.8), 0.0).lump(
				Vector3(-0.16, 0.03, 0.12), Vector3(0.1, 0.29, 0.54), 14, 0.65
			)
			for k: int in 6:
				b.on("gold", Color.WHITE, 0.0).lump(
					Vector3(0.16 + 0.26 * (k % 3), 0.14 - 0.17 * (k / 3), 0.585 + 0.035 * (k / 3)),
					Vector3(0.04, 0.04, 0.02),
					6
				)
			var mi: MeshInstance3D = b.instance()
			mi.position.y = -height * 0.5 + 0.22
			add_child(mi)
			_extra.append(mi)


# ---------------------------------------------------------------- events ---
func on_state(e: Dictionary) -> void:
	var s: StringName = e["s"]
	if s == &"out":
		_go_out(e)
		return
	match s:
		&"falling":
			_perform("Jump_Idle", &"panic", 9.0)
			says.emit(self, &"fall")
		&"down":
			_perform("Hit_B", &"hurt", 9.0)
		&"calm":
			_act = 0.0
			_leave_door()
			if _state == &"hidden":
				says.emit(self, &"boo")
				_perform("Cheer", &"smug", 1.5)
			else:
				_settle()
		&"shout":
			_perform("Interact", &"panic", 1.2)
			says.emit(self, &"leave")
		&"dash":
			_hurried = true
			_door = _backing.door_near(position.x, position.y - height * 0.5)
			_dash = 0.0
			puppet.play("Running_A", 1.7)
			puppet.set_mood(&"panic")
		&"hidden":
			visible = false
	_state = s


func on_hurt() -> void:
	if goat != null:
		goat.bleat()
		says.emit(self, &"baa")
		return
	_perform("Hit_A", &"hurt", 0.7)
	says.emit(self, &"ouch")


func on_fired() -> void:
	if out or _state != &"calm" and _state != &"":
		return
	if puppet != null:
		puppet.set_mood(&"alert" if role != "sleep" else &"sleep")


## The shot has come to nothing (or not). `hit` = something was damaged.
func on_shot_over(hit: bool) -> void:
	threat = Vector3.INF
	if goat != null:
		goat.mood = &"calm"
		return
	if out or _state in [&"shout", &"dash", &"hidden", &"falling", &"down"]:
		return
	if role == "sleep":
		return
	if hit:
		_perform("Interact", &"angry", 1.4)
		if randf() < 0.4:
			says.emit(self, &"shaken")
	else:
		_perform("Cheer", &"joy", 1.9)
		if randf() < 0.55:
			says.emit(self, &"taunt")


func _perform(clip: String, mood: StringName, seconds: float) -> void:
	if puppet == null or out:
		return
	_act = seconds
	_act_mood = mood
	puppet.play(clip, 1.0, 0.12, true)
	puppet.set_mood(mood)
	if role == "sleep" and not _extra.is_empty() and _extra[0].visible:
		_wake()


func _wake() -> void:
	role = "stand"
	puppet.position = Vector3(0.0, -height * 0.5, 0.0)
	puppet.rotation = Vector3(0.0, _face_y, 0.0)


func _settle() -> void:
	if puppet != null and not out:
		_rest_pose()


func _leave_door() -> void:
	visible = true
	_hurried = false
	if puppet != null:
		puppet.position.z = 0.0
		puppet.rotation.y = _face_y


# ---------------------------------------------------------------- the end ---
func _go_out(e: Dictionary) -> void:
	out = true
	visible = true
	_landed = -1.0
	for n: Node3D in _extra:
		n.visible = false
	var v: Vector2 = e.get("v", Vector2.ZERO)
	var by: StringName = e.get("by", &"")
	var p: Vector2 = e.get("p", Vector2(position.x, position.y))
	position = Vector3(p.x, p.y, position.z)
	var ground: float = Diorama.MEADOW_Y - 0.1
	# Tossed clear of the ruins, over the edge and into the front meadow.
	var up: float = clampf(5.6 + absf(v.y) * 0.2, 5.6, 9.0)
	var fall: float = position.y - ground
	var time: float = (up + sqrt(up * up + 2.0 * 9.8 * maxf(0.1, fall))) / 9.8
	_goal_x = clampf(position.x + clampf(v.x, -4.0, 4.0) * 0.6, position.x - 4.0, position.x + 4.0)
	_vel = Vector3(
		(_goal_x - position.x) / time, up, (MEADOW_Z + 0.5 * (seat % 2) - position.z) / time
	)
	_spin = Vector3(2.0, 1.2, (-1.0 if v.x >= 0.0 else 1.0) * 5.5)
	if puppet != null:
		puppet.position = Vector3(0, -_stature() * 0.5, 0)
		puppet.play("Jump_Idle", 1.6)
		puppet.set_mood(&"panic")
	if goat != null:
		goat.free_from_cage()
		goat.mood = &"panic"
	match by:
		&"water":
			says.emit(self, &"splash")
		&"surrender":
			says.emit(self, &"yield")
		_:
			says.emit(self, &"beaten")


func _fly(dt: float) -> void:
	if _landed >= 0.0:
		_landed += dt
		if puppet != null and _landed > 0.5 and _flag == null:
			_flag = _white_flag()
			puppet.set_mood(&"beaten")
		return
	_vel.y -= 9.8 * dt
	position += _vel * dt
	rotation += _spin * dt
	if position.y < Diorama.MEADOW_Y + 0.35 and _vel.y < 0.0:
		_landed = 0.0
		position.y = Diorama.MEADOW_Y - 0.15
		rotation = Vector3.ZERO
		if puppet != null:
			puppet.position = Vector3.ZERO
			puppet.rotation = Vector3(0.0, -0.25, 0.0)
			puppet.play("Sit_Floor_Idle", 0.8, 0.08)
			puppet.set_mood(&"hurt")
		if goat != null:
			goat.position = Vector3.ZERO
			goat.mood = &"calm"
		says.emit(self, &"landed")


func _white_flag() -> Node3D:
	var b := Bundle.new()
	b.on("wood").tube(
		PackedVector3Array([Vector3(0.82, 1.1, -0.15), Vector3(0.82, 1.1, 0.95)]), 0.018, 6
	)
	b.on("linen", Color(1.0, 0.99, 0.95), 0.0).slab(
		MeshKit.rect(0.84, 1.1, 1.38, 1.45), 0.9, 0.92, 0.005, true
	)
	return puppet.piece("hand.l", b)


# ----------------------------------------------------------------- frame ---
func show_frame(dt: float) -> void:
	_bob += dt
	if out:
		_fly(dt)
	if goat != null:
		if threat != Vector3.INF and position.distance_to(threat) < 9.0:
			goat.mood = &"panic"
		goat.show_frame(dt)
		return
	puppet.gaze = threat
	if not out:
		if _act > 0.0:
			_act -= dt
			if _act <= 0.0 and _state in [&"calm", &"", &"shout"]:
				_settle()
		elif threat != Vector3.INF and _state != &"dash":
			_watch()
		if _state == &"dash" and _door != null:
			_run_to_door(dt)
		if role == "bathe":
			puppet.position.y = -height * 0.5 - 0.5 + sin(_bob * 1.7) * 0.015
		if role == "sleep" and not _extra.is_empty():
			_extra[0].scale.y = 1.0 + 0.07 * sin(_bob * 1.9)
	puppet.show_frame(dt)


func _watch() -> void:
	var d: float = Vector2(threat.x - position.x, threat.y - position.y).length()
	if role == "sleep":
		return
	if d < 7.5:
		puppet.set_mood(&"panic")
		if role != "bathe":
			puppet.play("Blocking" if d < 4.0 else "Cheer", 1.7)
	elif d < 24.0:
		puppet.set_mood(&"alert")


func _run_to_door(dt: float) -> void:
	_dash += dt
	var k: float = clampf(_dash / 0.36, 0.0, 1.0)
	_door.rotation.y = lerpf(0.0, -1.9, clampf(_dash / 0.14, 0.0, 1.0))
	var target := Vector3(_door.position.x + 0.48 - position.x, puppet.position.y, Backing.Z - 0.3)
	puppet.position = Vector3(target.x * k, puppet.position.y, target.z * k)
	puppet.rotation.y = lerp_angle(_face_y, PI, minf(1.0, k * 2.5))
