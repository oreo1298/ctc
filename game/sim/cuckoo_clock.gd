# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name CuckooClock
extends RefCounted
## A house that is also a clock. Every so often it strikes; the doors open,
## everybody comes out on a little tray, and when it has finished they go in
## again and shut the doors behind them.
##
## The pendulum drives it. Break that, or freeze it, and the clock stops with
## everybody wherever they happen to be.

## Seconds a tray takes one way, and that the works clear their throat before.
const SLIDE: float = 0.9
const WHIRR: float = 1.4
## How far the pendulum swings, radians, and how long a swing takes, s.
const SWING: float = 0.42
const BEAT: float = 2.0
## A tray this far out (0-1) has somebody on it who can be seen.
const SHOWN: float = 0.35

var trays: Array[Carrier] = []
## Seconds on the clock.
var time: float = 0.0
var stopped: bool = false
var strikes: int = 0

var _sim: Simulation
var _rule: Dictionary = {}
var _bob: SimPart = null
var _pivot: Vector2 = Vector2.ZERO
var _long: float = 100.0
var _doors: Array[SimPart] = []
var _state: StringName = &"in"
## Everybody was out when it stopped.
var _caught: bool = false


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule
	time = float(rule["every"]) - float(rule.get("first", 6.0))
	_bob = sim.part_named(str(rule["pendulum"]))
	_pivot = Units.to_px(Units.vec2(rule["pivot"]))
	_long = _bob.position.distance_to(_pivot)
	_bob.vessel = true
	_bob.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	_bob.freeze = true
	for t: Dictionary in rule["trays"]:
		trays.append(Carrier.new(sim, {"part": t["part"], "kind": "rise"}))
		var door: SimPart = sim.part_named(str(t["door"]))
		door.vessel = true
		door.freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
		door.freeze = true
		_doors.append(door)


func trim() -> void:
	for t: Carrier in trays:
		t.trim()


## 0 in, 1 out, at so many seconds on the clock.
func _out_at(secs: float) -> float:
	var t: float = fposmod(secs, float(_rule["every"]))
	var open: float = _rule["open"]
	return smoothstep(0.0, SLIDE, t) * (1.0 - smoothstep(open - SLIDE, open, t))


func how_far(ticks_from_now: float = 0.0) -> float:
	return _out_at(time + (0.0 if stopped else ticks_from_now / Units.TICKS_PER_SECOND))


## Metres the tray under somebody will have moved by then.
func ahead(b: SimBody, ticks: float) -> Vector2:
	for i: int in trays.size():
		if trays[i].has_crew(b):
			var by: float = float(_rule["trays"][i]["by"])
			return Vector2((how_far(ticks) - how_far()) * by, 0.0)
	return Vector2.ZERO


## Is this somebody who comes and goes, and will they be out by then?
func shows(b: SimBody, ticks: float) -> bool:
	for t: Carrier in trays:
		if t.has_crew(b):
			return how_far(ticks) > 0.95
	return true


func tick() -> void:
	if not _sim.warming_up():
		if not stopped:
			if _bob.gone or _bob.frozen:
				_stop()
			else:
				time += 1.0 / Units.TICKS_PER_SECOND
		_strike_or_not()
		if is_instance_valid(_bob) and not _bob.gone:
			_swing()
	var k: float = how_far()
	for i: int in trays.size():
		if not trays[i].gone:
			trays[i].shift.x = float(_rule["trays"][i]["by"]) * k
		trays[i].tick()
		_mind_the_door(i, k)


func _stop() -> void:
	stopped = true
	_caught = how_far() > SHOWN
	_sim.emit(&"clock", {"s": &"stopped", "k": how_far()})
	if not _bob.gone:
		_bob.pre_velocity = Vector2.ZERO


func _strike_or_not() -> void:
	if stopped:
		return
	var every: float = _rule["every"]
	var t: float = fposmod(time, every)
	var s: StringName = &"in"
	if t < float(_rule["open"]):
		s = &"strike"
	elif t > every - WHIRR:
		s = &"whirr"
	if s == _state:
		return
	_state = s
	if s == &"strike":
		strikes += 1
	_sim.emit(&"clock", {"s": s, "n": strikes, "k": how_far()})


func _swing() -> void:
	var a: float = SWING * sin(time * TAU / BEAT)
	var at: Vector2 = _pivot + Vector2(sin(a), cos(a)) * _long
	if at.is_equal_approx(_bob.position):
		return
	_bob.pre_velocity = (at - _bob.position) * Units.TICKS_PER_SECOND
	_bob.home = at
	PhysicsServer2D.body_set_state(
		_bob.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(-a, at)
	)


## Open, it is out of everybody's way.
func _mind_the_door(i: int, k: float) -> void:
	var d: SimPart = _doors[i]
	if not is_instance_valid(d) or d.gone:
		return
	var open: bool = k > 0.01
	if open == (d.collision_layer == 0):
		return
	d.collision_layer = 0 if open else SimBody.Layer.PARTS
	_sim.emit(&"door", {"id": d.eid, "open": open})


## Out on their tray, and the clock has stopped.
func caught_out(a: SimActor) -> bool:
	if not _caught:
		return false
	for t: Carrier in trays:
		if t.has_crew(a):
			return true
	return false
