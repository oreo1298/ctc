# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name StorkView
extends Node3D
## She followed Cousin Roswitha home. She is nine metres from tip to tip, she
## has mistaken a siege for a hatching season, and she is a very good mother.
## The model is made by tools/people/stork.py. What she catches and when she
## has had enough is the simulation's (sim/roost.gd).

const MODEL: String = "res://art/people/stork.glb"
## Forward lean of neck, nape and head, in radians; the head's is absolute.
const POSES: Dictionary = {
	&"rest": Vector3(0.62, -0.62, 0.98),
	&"alert": Vector3(0.18, -0.1, 0.12),
	&"look": Vector3(0.95, 0.75, 1.5),
	&"clatter": Vector3(-0.3, -0.75, -1.15),
	&"flight": Vector3(1.22, 1.38, 0.08),
}
## Metres from her to a shot at which she gets up.
const NOTICES: float = 17.0
const NECK_AT := Vector2(-0.98, 0.34)
const NECK: float = 0.78
const NAPE: float = 0.76
const TIP := Vector2(-1.5, -0.12)

var home: Vector3 = Vector3.ZERO
var reach: float = 7.0
var above: float = 0.0
var gone: bool = false

var _body: Node3D
var _neck: Node3D
var _nape: Node3D
var _head: Node3D
var _jaw: Node3D
var _wings: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _folds: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _bend := Vector3(0.62, -0.62, 0.98)
var _open: float = 0.0
var _beat: float = 0.0
var _t: float = 0.0
## Where she was when she took it, seconds since, seconds it takes.
var _from: Vector3 = Vector3.INF
var _since: float = 0.0
var _takes: float = 1.0
var _load: Node3D
var _clatter: float = 0.0
var _peer: float = 0.0
var _away: float = -1.0
var _turn: float = 0.0
var _tilt: float = 0.0


func setup(rule: Dictionary) -> void:
	var at: Vector2 = Units.vec2(rule["at"])
	home = Vector3(at.x, at.y - 0.42, 0.1)
	reach = float(rule["reach"])
	above = float(rule["above"])
	position = home
	var m: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for k: int in mi.mesh.get_surface_count():
			var id: String = mi.mesh.surface_get_material(k).resource_name
			mi.set_surface_override_material(k, Person.stuff(id, ""))
		mi.layers |= Person.LIMELIT
	_body = m.find_child("Body")
	_neck = _body.get_node("Neck")
	_nape = _neck.get_node("Nape")
	_head = _nape.get_node("Head")
	_jaw = _head.get_node("Jaw")
	for i: int in 2:
		_wings.append(_body.get_node("Wing%d" % i))
		_hands.append(_wings[i].get_node("Hand%d" % i))
		_folds.append(_body.get_node("Fold%d" % i))
		_legs.append(_body.get_node("Leg%d" % i))


## Out of the air. The stage has already taken the shot away.
func snatch(e: Dictionary) -> void:
	var p: Vector2 = e["p"]
	_bend = POSES[&"flight"]
	_open = 1.0
	_from = Vector3(p.x, p.y, 0.0) - _tip()
	position = _from
	_since = 0.0
	_takes = float(e["ticks"]) / Units.TICKS_PER_SECOND
	_drop_it()
	_load = ShotView.model(str(e["ammo"]), float(e["r"]))
	add_child(_load)


func laid() -> void:
	_from = Vector3.INF
	_drop_it()
	position = home
	_peer = 1.3
	_clatter = 2.6


func creak() -> void:
	_peer = 2.2


func leave() -> void:
	if _away < 0.0:
		_away = 0.0
		_from = Vector3.INF
		_drop_it()


## Whether she is flapping, for the sound of it.
func airborne() -> bool:
	return _open > 0.5 and not gone


func _drop_it() -> void:
	if _load != null:
		_load.queue_free()
		_load = null


## The tip of her bill, from the middle of her.
func _tip() -> Vector3:
	var at: Vector2 = NECK_AT
	at += Vector2(-sin(_bend.x), cos(_bend.x)) * NECK
	at += Vector2(-sin(_bend.y), cos(_bend.y)) * NAPE
	return Vector3(at.x, at.y, 0.0) + Vector3(TIP.x, TIP.y, 0.0).rotated(Vector3(0, 0, 1), _bend.z)


func show_frame(dt: float, shot: Vector3) -> void:
	if gone:
		return
	_t += dt
	_clatter = maxf(0.0, _clatter - dt)
	_peer = maxf(0.0, _peer - dt)
	var want: Vector3 = POSES[&"rest"]
	var wide: float = 0.0
	if _away >= 0.0:
		_leaving(dt)
		want = POSES[&"flight"]
		wide = 1.0
	elif _from.is_finite():
		# Home with it, and down.
		_since += dt
		var k: float = clampf(_since / _takes, 0.0, 1.0)
		var there: Vector3 = _from.lerp(home, smoothstep(0.0, 1.0, k))
		there.y += sin(k * PI) * 1.1
		position = there
		want = POSES[&"flight"].lerp(POSES[&"look"], smoothstep(0.62, 1.0, k))
		wide = 1.0
	else:
		wide = _go_for(shot, dt)
		if wide > 0.0:
			want = POSES[&"alert"].lerp(POSES[&"flight"], wide)
		elif _peer > 0.0:
			want = POSES[&"look"]
		elif _clatter > 0.0:
			want = POSES[&"clatter"]
		elif fmod(_t, 13.0) > 8.5:
			want = POSES[&"alert"]
	_bend = _bend.lerp(want, 1.0 - exp(-dt * (16.0 if wide > 0.3 else 4.0)))
	_open = move_toward(_open, wide, dt * (5.5 if wide > _open else 2.4))
	_pose(dt)
	if _load != null:
		_load.position = _tip() + Vector3(0.0, -0.05, 0.0)


## Anything that comes over is hers. How far she has got up: 0 to 1.
func _go_for(shot: Vector3, dt: float) -> float:
	var nest: Vector3 = home + Vector3(0.0, 0.42, 0.0)
	var k: float = 0.0
	if shot.is_finite() and shot.x < home.x + 3.0 and shot.y > above - 1.0:
		k = smoothstep(NOTICES, reach + 0.4, shot.distance_to(nest))
	var goal: Vector3 = home
	if k > 0.0:
		var way: Vector3 = (shot - nest).limit_length(reach)
		goal = home.lerp(nest + way - _tip(), k * k)
	position = position.lerp(goal, 1.0 - exp(-dt * (22.0 if k > 0.0 else 3.0)))
	return k


## To somewhere quieter.
func _leaving(dt: float) -> void:
	_away += dt
	var up: float = minf(_away * 3.4, 7.0)
	position += Vector3(minf(_away * 5.0, 12.0), up, -minf(_away, 3.0) * 1.2) * dt
	_turn = lerpf(_turn, PI * 0.92, 1.0 - exp(-dt * 2.4))
	if _away > 7.0:
		gone = true
		visible = false


func _pose(dt: float) -> void:
	_beat += dt * (9.5 if _from.is_finite() or _away >= 0.0 else 12.0)
	var flap: float = sin(_beat) * _open
	var breath: float = sin(_t * 1.7)
	_tilt = lerpf(_tilt, 0.12 * _open, 1.0 - exp(-dt * 6.0))
	_body.rotation = Vector3(0.0, _turn, _tilt)
	_body.position.y = -0.16 * flap * _open
	_body.scale = Vector3(1.0, 1.0 + 0.012 * breath, 1.0 + 0.016 * breath)
	_neck.rotation.z = _bend.x - _tilt + 0.03 * breath * (1.0 - _open)
	_nape.rotation.z = _bend.y - _bend.x
	_head.rotation.z = _bend.z - _bend.y
	# With nothing in the air she keeps an eye on the audience.
	var glance: float = sin(_t * 0.43) * sin(_t * 0.27 + 1.0) * (1.0 - _open)
	_head.rotation.y = glance * (0.9 if _peer <= 0.0 else 0.15)
	var chatter: float = 0.5 + 0.5 * sin(_t * 62.0)
	_jaw.rotation.z = 0.02 + 0.17 * chatter * clampf(_clatter * 3.0, 0.0, 1.0) * float(_peer <= 0.0)
	if _load != null:
		_jaw.rotation.z = 0.2
	for i: int in 2:
		var s: float = 1.0 - 2.0 * i
		var shut: float = 1.0 - _open
		_folds[i].visible = _open < 0.42
		_wings[i].visible = _open > 0.04
		_wings[i].scale = Vector3.ONE * lerpf(0.55, 1.0, _open)
		_wings[i].rotation = Vector3(
			-s * (0.28 + 0.72 * flap) * _open, s * shut * 1.35, 0.1 * cos(_beat) * _open
		)
		_hands[i].rotation = Vector3(-s * 0.62 * sin(_beat - 0.9) * _open, -s * shut * 2.3, 0.0)
		_legs[i].visible = _open > 0.3
		_legs[i].rotation.z = -0.5 * (1.0 - _open) + 0.05 * sin(_beat - 0.5 + i)
