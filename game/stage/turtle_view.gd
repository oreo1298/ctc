# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TurtleView
extends Node3D
## The island's own opinion: a head that comes out to look, goes in when
## knocked upon, and is otherwise on its way to the cabbages. It hangs from
## the shell. The model is made by tools/people/turtle.py.

const MODEL: String = "res://art/people/turtle.glb"
## Metres the head draws back.
const IN: float = 3.9
const STRIDES: float = 3.0

var _model: Node3D
var _neck: Node3D
var _head: Node3D
var _jaw: Node3D
var _tail: Node3D
var _lids: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _rest: Array[Vector3] = []
var _home: Vector3
var _t: float = 0.0
var _hidden: float = 0.0
var _stay_in: float = 0.0
var _walk: float = 0.0
var _step: float = -1.0
var _step_time: float = 1.0
var _blink: float = 3.0
var _chew: float = 0.0


## `size` of the shell.
func setup(size: Vector2) -> void:
	_model = (load(MODEL) as PackedScene).instantiate()
	add_child(_model)
	_model.position = Vector3(-size.x * 0.5 + 0.9, -size.y * 0.5 + 0.5, 0.0)
	for mi: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		for k: int in mi.mesh.get_surface_count():
			var id: String = mi.mesh.surface_get_material(k).resource_name
			mi.set_surface_override_material(k, Person.stuff(id, ""))
	_neck = _model.find_child("Neck")
	_home = _neck.position
	_head = _neck.get_node("Head")
	_jaw = _head.get_node("Jaw")
	_tail = _model.find_child("Tail")
	for i: int in 2:
		_lids.append(_head.get_node("Lid%d" % i))
	for i: int in 4:
		_legs.append(_model.find_child("Leg%d" % i))
		_rest.append(_legs[i].position)


## Somebody has knocked.
func duck() -> void:
	_stay_in = 2.2


func walk(seconds: float) -> void:
	_step = 0.0
	_step_time = seconds


## Where the breath comes out.
func snout() -> Vector3:
	return _head.global_transform * Vector3(-1.7, 0.1, 0.0)


func show_frame(dt: float) -> void:
	_t += dt
	_stay_in -= dt
	var want: float = 1.0 if _stay_in > 0.0 else 0.0
	# In like a shot, out like a turtle.
	_hidden = move_toward(_hidden, want, dt * (7.0 if want > 0.5 else 0.5))
	var pace: float = 0.0
	if _step >= 0.0:
		_step += dt / _step_time
		pace = smoothstep(0.0, 0.12, _step) * (1.0 - smoothstep(0.86, 1.0, _step))
		if _step >= 1.0:
			_step = -1.0
	_walk += dt / _step_time * STRIDES * TAU * pace
	var away: float = smoothstep(0.0, 1.0, _hidden)
	var out: float = 1.0 - away
	var reach: float = 0.35 * pace
	_neck.position = _home + Vector3(IN * away - reach, -0.75 * away - 0.12 * pace, 0.0)
	_neck.rotation.z = (
		0.14 * away + 0.12 * pace + 0.035 * sin(_t * 0.7) * out + 0.07 * sin(_walk) * pace
	)
	_neck.rotation.y = 0.11 * sin(_t * 0.23) * out * (1.0 - pace)
	_head.rotation.z = (
		-0.05 - 0.25 * away - 0.10 * sin(_walk + 0.7) * pace + 0.05 * sin(_t * 0.43 + 1.0) * out
	)
	# It looks round now and then, at whoever is watching.
	var glance: float = smoothstep(0.55, 0.85, sin(_t * 0.31)) * out * (1.0 - pace)
	_head.rotation.y = 0.55 * glance + 0.1 * sin(_t * 0.37)
	_blink -= dt
	if _blink < -0.5:
		_blink = randf_range(2.5, 7.0)
	var shut: float = maxf(sin(clampf(-_blink / 0.5, 0.0, 1.0) * PI), smoothstep(0.02, 0.3, away))
	for l: Node3D in _lids:
		# Half shut at the best of times.
		l.rotation.z = lerpf(-0.35, 0.95, shut)
	_chew = fmod(_t, 13.0)
	var munch: float = 0.0
	if _chew > 8.0 and pace < 0.1:
		munch = (0.5 - 0.5 * cos((_chew - 8.0) * 3.6)) * out
	_jaw.rotation.z = 0.03 + 0.16 * munch + 0.05 * pace * (1.0 + sin(_walk * 2.0))
	_tail.rotation.y = 0.2 * sin(_t * 0.5) + 0.3 * sin(_walk) * pace
	for i: int in 4:
		var ph: float = _walk * 0.5 + [0.0, PI, PI, 0.0][i]
		_legs[i].rotation.z = 0.34 * sin(ph) * pace
		_legs[i].position = _rest[i] + Vector3(0.0, 0.3 * maxf(0.0, cos(ph)) * pace, 0.0)
