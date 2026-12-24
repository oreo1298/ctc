# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name BearView
extends Node3D
## The lodger. Eight parts that turn, like Bernard, and a great deal more
## coat to hide the joints in. The model is made by tools/people/bear.py.

const MODEL: String = "res://art/people/bear.glb"
## Body: (x, y, pitch); head pitch; arms, paws, thighs, feet in radians.
const POSES: Dictionary = {
	&"asleep": [Vector3(0.0, -0.5, 0.04), 0.42, -1.42, -0.12, -1.02, -0.5],
	&"stirring": [Vector3(0.0, -0.4, -0.06), -0.3, -1.2, -0.25, -0.98, -0.5],
	&"up": [Vector3(0.0, 0.0, 0.0), 0.1, 0.0, 0.0, 0.0, 0.0],
	&"sitting": [Vector3(0.12, -0.42, -0.92), 0.62, -0.25, -0.35, -0.55, 0.05],
}
## Metres of floor to one bound.
const BOUND: float = 2.7

var state: StringName = &"asleep"

var _model: Node3D
var _body: Node3D
var _head: Node3D
var _jaw: Node3D
var _limbs: Array[Node3D] = []
var _rest: Vector3
var _pose: Array = []
var _floor: float = 0.7
var _t: float = 0.0
var _gait: float = 0.0
var _speed: float = 0.0
var _was_x: float = INF
var _facing: float = -1.0
var _turned: float = 0.0
## Seconds of grumbling or roaring left.
var _voice: float = 0.0


func setup(e: Dictionary) -> void:
	var p: Vector2 = e["p"]
	position = Vector3(p.x, p.y, 0.0)
	_floor = (e["size"] as Vector2).y * 0.5
	_model = (load(MODEL) as PackedScene).instantiate()
	add_child(_model)
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for k: int in mi.mesh.get_surface_count():
			var id: String = mi.mesh.surface_get_material(k).resource_name
			mi.set_surface_override_material(k, Person.stuff(id, ""))
	_body = _model.find_child("Body")
	_rest = _body.position
	_head = _body.get_node("Head")
	_jaw = _head.get_node("Jaw")
	for what: String in ["Arm", "Thigh"]:
		for i: int in 2:
			var upper: Node3D = _body.get_node("%s%d" % [what, i])
			_limbs.append(upper)
			_limbs.append(upper.get_node("%s%d" % ["Paw" if what == "Arm" else "Foot", i]))
	_pose = (POSES[state] as Array).duplicate()
	_model.position.y = -_floor
	_shelter(1.0)


## Indoors it stays dry.
func _shelter(k: float) -> void:
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		mi.set_instance_shader_parameter(&"sheltered", k)


func on_event(e: Dictionary) -> void:
	if e["s"] == &"grumble":
		_voice = 1.5
		return
	state = e["s"]
	if state == &"stirring":
		_voice = 0.8
	elif state == &"up":
		_voice = 1.6
	elif state == &"sitting":
		_shelter(0.0)


## Where it breathes out, for steam.
func snout() -> Vector3:
	return _head.global_transform * Vector3(-0.56, -0.02, 0.0)


func show_frame(dt: float) -> void:
	_t += dt
	_voice = maxf(0.0, _voice - dt)
	var goal: Array = POSES[state]
	var k: float = 1.0 - exp(-dt * (9.0 if state == &"up" else 3.0))
	_pose[0] = (_pose[0] as Vector3).lerp(goal[0], k)
	for i: int in range(1, goal.size()):
		_pose[i] = lerpf(_pose[i], goal[i], k)
	if dt > 0.0001 and is_finite(_was_x):
		var v: float = (position.x - _was_x) / dt
		_speed = lerpf(_speed, clampf(v, -9.0, 9.0), 1.0 - exp(-dt * 12.0))
	_was_x = position.x
	if state == &"up" and absf(_speed) > 0.6:
		_facing = signf(_speed)
	elif state == &"sitting":
		_facing = -1.0
	_turned = lerpf(_turned, 0.0 if _facing < 0.0 else PI, 1.0 - exp(-dt * 9.0))
	# Sitting, it turns to the audience to ask what all that was about.
	_model.rotation.y = _turned + (0.75 if state == &"sitting" else 0.0) * _settled()
	# Its nose is further from its middle than its tail is.
	_model.position.x = 0.28 * cos(_turned)
	var run: float = clampf(absf(_speed) / 5.0, 0.0, 1.0) if state == &"up" else 0.0
	_gait += absf(_speed) * dt / BOUND * TAU
	var breath: float = sin(_t * (1.3 if state == &"asleep" else 2.6))
	var at: Vector3 = _pose[0]
	_body.position = _rest + Vector3(at.x, at.y + run * 0.14 * absf(sin(_gait * 0.5)), 0.0)
	_body.rotation.z = at.z + run * 0.13 * sin(_gait + 0.6)
	_body.scale = Vector3(1.0, 1.0 + 0.018 * breath, 1.0 + 0.02 * breath)
	var tremble: float = sin(_t * 23.0) * 0.05 * clampf(_voice, 0.0, 1.0)
	_head.rotation = Vector3(
		tremble,
		0.1 * sin(_t * 0.7) * (0.0 if state == &"asleep" else 1.0),
		_pose[1] + 0.03 * breath
	)
	_head.rotation.z -= run * 0.14 * sin(_gait + 0.6) + 0.22 * clampf(_voice, 0.0, 1.0)
	_jaw.rotation.z = 0.05 + 0.55 * clampf(_voice * 1.6, 0.0, 1.0) * (0.75 + 0.25 * sin(_t * 17.0))
	for i: int in 2:
		var lag: float = i * 0.55
		var fore: float = sin(_gait + lag)
		var hind: float = sin(_gait + lag + 2.5)
		_limbs[i * 2].rotation.z = float(_pose[2]) + run * (0.85 * fore - 0.1)
		_limbs[i * 2 + 1].rotation.z = float(_pose[3]) + run * 0.7 * maxf(0.0, cos(_gait + lag))
		_limbs[4 + i * 2].rotation.z = float(_pose[4]) + run * (0.8 * hind + 0.1)
		_limbs[5 + i * 2].rotation.z = (
			float(_pose[5]) - run * 0.5 * maxf(0.0, cos(_gait + lag + 2.5))
		)
		# Lying down, the near legs sprawl a little.
		_limbs[i * 2].rotation.x = 0.12 * (1.0 - 2.0 * i) * (1.0 if state == &"asleep" else 0.0)


func _settled() -> float:
	return clampf(1.0 - ((_pose[0] as Vector3).z - POSES[&"sitting"][0].z) / 0.9, 0.0, 1.0)
