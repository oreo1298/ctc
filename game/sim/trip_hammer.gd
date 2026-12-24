# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TripHammer
extends RefCounted
## A hammer the size of a cow that comes down every few seconds, has done so
## for forty years, and does not look first. The anvil stops it. Without the
## anvil it is the floor's turn, then the floor below that, and after that it
## shakes the house to pieces from the cellar up.

## How hard it comes down, m/s², and share of a round it takes going up.
const FALL: float = 26.0
const RISE: float = 0.62
## A bed this far (px) from where it was put is no bed.
const ASTRAY: float = 45.0
## What everything near the foot of the shaft loses when it strikes bottom.
const SHAKE: float = 0.16
const SHAKE_REACH: float = 520.0
## Somebody who falls this soon after a blow (ticks) can thank the hammer.
const LATELY: int = 150

var part: SimPart = null
## Beds it has gone through.
var depth: int = 0
var strokes: int = 0
var last_blow: int = -10000

var _sim: Simulation
var _rule: Dictionary = {}
var _home: Vector2 = Vector2.ZERO
var _half: float = 50.0
var _beds: Array[int] = []
## px, y down: its face now, and at the bottom of this stroke.
var _y: float = 0.0
var _speed: float = 0.0
var _down: bool = false
var _wait: int = 0


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule
	part = sim.part_named(str(rule["part"]))
	part.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	part.freeze = true
	_home = part.position
	_half = (part.spec["size"] as Vector2).y * 0.5 * Units.PX_PER_M
	_y = _home.y
	for n: String in rule["beds"]:
		_beds.append(sim.part_named(n).eid)


func _top() -> float:
	return _home.y


func _in_place(p: SimPart) -> bool:
	return p != null and not p.gone and p.position.distance_to(p.home) < ASTRAY


## The first thing under it that is still where it was put, or null.
func _bed() -> SimPart:
	for id: int in _beds:
		var p := _sim.bodies.get(id) as SimPart
		if _in_place(p):
			return p
	return null


func _stop_at(bed: SimPart) -> float:
	if bed == null:
		return Units.to_px(Vector2(0.0, float(_rule.get("bottom", 0.0)))).y - _half
	return bed.position.y - (bed.spec["size"] as Vector2).y * 0.5 * Units.PX_PER_M - _half


func tick() -> void:
	if _sim.warming_up() or not is_instance_valid(part) or part.gone:
		return
	var dt: float = 1.0 / Units.TICKS_PER_SECOND
	var was: float = _y
	if _down:
		_speed += FALL * Units.PX_PER_M * dt
		_y += _speed * dt
		var bed: SimPart = _bed()
		var stop: float = _stop_at(bed)
		if _y >= stop:
			_y = stop
			_strike(bed)
	elif _wait > 0:
		_wait -= 1
	else:
		var up: float = float(_rule["every"]) * RISE
		_y = move_toward(_y, _top(), (_stop_at(_bed()) - _top()) / up * dt)
		if _y <= _top():
			_y = _top()
			_down = true
			_speed = 0.0
			_sim.emit(&"hoist", {"id": part.eid})
	if is_equal_approx(was, _y):
		return
	part.pre_velocity = Vector2(0.0, (_y - was) / dt)
	part.home = Vector2(_home.x, _y)
	PhysicsServer2D.body_set_state(
		part.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, Vector2(_home.x, _y))
	)


func _strike(bed: SimPart) -> void:
	_down = false
	_speed = 0.0
	_wait = roundi(float(_rule["every"]) * (1.0 - RISE) * 0.5 * Units.TICKS_PER_SECOND)
	strokes += 1
	var at := Units.to_m(Vector2(_home.x, _y + _half))
	var ground: bool = bed == null
	var through: bool = not ground and bed.eid != _beds[0]
	_sim.emit(
		&"stroke",
		{"id": part.eid, "p": at, "n": strokes, "on": &"ground" if ground else bed.blame()}
	)
	_flatten()
	if through:
		last_blow = _sim.tick
		depth += 1
		bed.damage(bed.max_hp * 4.0, 4000.0, Vector2(_home.x, _y + _half))
	elif ground:
		last_blow = _sim.tick
		_shake(Vector2(_home.x, _y + _half))


## Rubble on the bed is dust now.
func _flatten() -> void:
	var w: float = (part.spec["size"] as Vector2).x * 0.5 * Units.PX_PER_M
	for id: int in _sim.bodies.keys():
		var p := _sim.bodies.get(id) as SimPart
		if p == null or p.generation == 0:
			continue
		if absf(p.position.x - _home.x) < w and absf(p.position.y - _y - _half) < 45.0:
			_sim.remove_body(p, &"crumble")


## It has reached the bottom, and the house is built on the bottom.
func _shake(at: Vector2) -> void:
	for id: int in _sim.bodies.keys():
		var p := _sim.bodies.get(id) as SimPart
		if p == null or p == part or p.freeze or p.generation > 0:
			continue
		var near: float = 1.0 - p.position.distance_to(at) / SHAKE_REACH
		if near > 0.0:
			p.sleeping = false
			p.apply_central_impulse(Vector2(0.0, -120.0 * near * p.mass))
			p.damage(p.max_hp * SHAKE * (0.4 + near))


func to_blame() -> bool:
	return _sim.tick - last_blow < LATELY
