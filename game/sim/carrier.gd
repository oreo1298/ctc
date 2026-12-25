# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Carrier
extends RefCounted
## One part that goes about its business with a house on top of it: a raft, a
## cellar on its way into the bog, a boat in a procession, the back of a very
## old turtle. It moves by plan and never by accident, so whatever stands on
## it is carried and nothing is ever flung off it by the solver.
##
## `shift` (m, y up) and `turn` (radians, clockwise) are how far it is from
## where it was built.

const G: float = 9.8
## Water a metre of raft pushes aside, kg/m².
const WATER: float = 1000.0
## How a raft swings: springiness and what the water takes out of it, per s.
const SWING: float = 3.2
const CALM: float = 1.5
## Share of a boat's way it takes at an even pace; the rest is turning round.
const EVEN: float = 0.96
## Seconds a procession takes to get under way.
const AWAY: float = 2.0
## Anything faster than this (px/s) has not come to rest on it.
const LANDED: float = 420.0
## A tray is for one, and one is no taller than this, px.
const TALL: float = 200.0
## A turtle that has been knocked on: seconds down, seconds until it looks out.
const DUCK_DOWN: float = 0.16
const DUCK_BACK: float = 2.6

var part: SimPart = null
var kind: String = "raft"
var shift: Vector2 = Vector2.ZERO
var turn: float = 0.0
## Steps taken so far, by a house that sinks or an animal that walks.
var steps: int = 0
var gone: bool = false
## Tick at which it went down.
var lost_at: int = -1

var _sim: Simulation
var _rule: Dictionary = {}
var _home: Vector2 = Vector2.ZERO
var _half: float = 1.0
var _spin: float = 0.0
## What stood on it, and where, when everything had settled.
var _crew: Array[Array] = []
var _load: float = 0.0
var _lean: float = 0.0
## Ticks into the present step, and how many it takes; -1 between two.
var _step: int = -1
var _step_ticks: int = 1
var _step_from: Vector2 = Vector2.ZERO
var _step_to: Vector2 = Vector2.ZERO
var _duck: int = -1
## Metres it has let itself down.
var _crouch: float = 0.0
## Everything on it at the moment, kg, and which way that pulls, kg m.
var _sum: float = 0.0
var _moment: float = 0.0
var _last: Transform2D = Transform2D.IDENTITY
var _still: bool = true


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule
	kind = str(rule.get("kind", kind))
	part = sim.part_named(str(rule["part"]))
	_home = part.position
	_half = (part.spec["size"] as Vector2).x * 0.5 * Units.PX_PER_M
	_last = part.transform
	part.vessel = bool(rule.get("breaks", false))
	part.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	part.freeze = true
	# What stands in water does not burn. A boat on dry land does.
	part.wet = kind in ["raft", "sink", "rise"]


## Everything has settled: this is what level feels like.
func trim() -> void:
	_weigh()
	_load = _sum
	_lean = _moment
	var back: Transform2D = _last.affine_inverse()
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p != null and p != part and kind != "tray" and _over(back * p.position):
			_crew.append([p, back * p.home])
	for a: SimActor in _sim.actors:
		for h: Dictionary in a.hideouts:
			var at: Vector2 = Units.to_px(h["pos"])
			if _over(back * at):
				_crew.append([h, back * at])


## Half its length.
func reach_px() -> float:
	return _half


func has_crew(b: SimBody) -> bool:
	return not gone and _over(_last.affine_inverse() * b.position)


func _over(local: Vector2) -> bool:
	if kind == "tray":
		return absf(local.x) < _half and local.y < 0.0 and local.y > -TALL
	return absf(local.x) < _half + 40.0 and local.y < 60.0


# ----------------------------------------------------------------- weight ---
## What hangs from the house weighs on it wherever it swings.
func _weigh() -> void:
	_sum = 0.0
	_moment = 0.0
	var hung: Dictionary[int, bool] = {}
	for k: SimLink in _sim.links:
		if not k.cut and k.a != null and k.visible_line():
			hung[k.b.eid] = true
	var back: Transform2D = _last.affine_inverse()
	for id: int in _sim.bodies:
		var b: SimBody = _sim.bodies[id]
		if b == part or b.freeze or b.gone:
			continue
		var at: Vector2 = back * b.position
		var on: bool = absf(at.x) < _half and at.y < 0.0
		if not hung.has(id) and (not on or (b.linear_velocity - b.carry).y > LANDED):
			continue
		_sum += b.mass
		_moment += b.mass * at.x / Units.PX_PER_M


## A stone has come down on it, or on something that stands on it.
func knock(at_m: Vector2, momentum: float) -> void:
	if kind == "walk":
		if _duck < 0 and _step < 0:
			_duck = 0
			_sim.emit(&"duck", {"id": part.eid, "p": at_m})
		return
	var width: float = _half * 2.0 / Units.PX_PER_M
	var stiff: float = WATER * width * width * width / 12.0
	_spin += (
		momentum * (at_m.x - Units.to_m(_last.origin).x) / stiff * float(_rule.get("roll", 0.0))
	)


# ------------------------------------------------------------------ plans ---
## One shot is over. Some of these have been waiting for that.
func shot_over() -> void:
	if gone or _sim.won:
		return
	var most: int = int(_rule.get("steps", 0))
	if steps >= most or _step >= 0:
		return
	steps += 1
	_step = 0
	_step_ticks = roundi(float(_rule.get("time", 2.4)) * Units.TICKS_PER_SECOND)
	_step_from = shift
	var by: float = float(_rule.get("by", 1.0))
	_step_to = shift + (Vector2(0.0, -by) if kind == "sink" else Vector2(by, 0.0))
	_sim.emit(
		&"step",
		{"id": part.eid, "what": kind, "n": steps, "left": most - steps, "ticks": _step_ticks}
	)


## Where it will be at the end of the step it is taking.
func bound_for() -> Vector2:
	return _step_to if _step >= 0 else shift


func stepping() -> bool:
	return _step >= 0


## Up on its legs, or only just down again.
func restless() -> bool:
	return _step >= 0 or (_duck >= 0 and _duck < 90)


func last_x() -> float:
	return _last.origin.x / Units.PX_PER_M


## Metres a boat will have gone in this many ticks. The bot leads its target
## by it, as a person would.
func ahead(ticks: float) -> Vector2:
	if kind != "sail":
		return Vector2.ZERO
	return Vector2(_way(_sim.tick + ticks) - _way(_sim.tick), 0.0)


## A boat goes down the lake, turns round and comes back, for ever.
func _way(tick: float) -> float:
	var far: float = float(_rule["to"]) - float(_rule["from"])
	var lap: float = 2.0 * absf(far) / float(_rule["speed"])
	# It casts off gently: nobody aboard is holding on to anything.
	var t: float = maxf(0.0, tick - Simulation.WARMUP_TICKS) / Units.TICKS_PER_SECOND
	t = (t * t / (2.0 * AWAY) if t < AWAY else t - AWAY * 0.5) / lap
	var u: float = asin(EVEN * sin(t * TAU)) / asin(EVEN)
	return lerpf(float(_rule["from"]), float(_rule["to"]), u * 0.5 + 0.5)


func _plan() -> void:
	var now: float = _sim.tick / float(Units.TICKS_PER_SECOND)
	match kind:
		"raft":
			_float(0.0)
		"ark":
			var keel: float = Units.to_m(_home).y + float(_rule.get("draft", 0.4))
			var up: float = maxf(0.0, _sim.level_at(Units.to_m(_home).x) - keel)
			if up > 0.0:
				_float(up)
		"sail":
			shift.x = _way(_sim.tick)
			var sea: float = smoothstep(0.0, 180.0, float(_sim.tick - Simulation.WARMUP_TICKS))
			shift.y = 0.05 * sin(now * 1.3 + _home.x * 0.004) * sea
			turn = 0.012 * sin(now * 0.9 + _home.x * 0.007) * sea
		"sink":
			if _step >= 0:
				var k: float = smoothstep(0.0, 1.0, float(_step) / _step_ticks)
				shift = _step_from.lerp(_step_to, k)
				# Not both corners at once.
				turn = 0.022 * sin(k * PI) * (1.0 if steps % 2 == 0 else -1.0)
		"walk":
			_walk(now)
		# "rise" goes where the dough tells it to, and a "tray" when the clock does.
	if _step >= 0:
		_step += 1
		if _step > _step_ticks:
			_step = -1
			shift = _step_to
			_sim.emit(&"step", {"id": part.eid, "what": "done", "n": steps})


## Lower for what it carries, and down on the side where it carries it.
func _float(up: float) -> void:
	_weigh()
	var width: float = _half * 2.0 / Units.PX_PER_M
	var low: float = up - (_sum - _load) / (WATER * width)
	var roll: float = float(_rule.get("roll", 1.0))
	var want: float = (_moment - _lean) / (WATER * width * width * width / 12.0) * roll
	var most: float = deg_to_rad(float(_rule.get("most", 28.0)))
	want = clampf(want, -most, most)
	var dt: float = 1.0 / Units.TICKS_PER_SECOND
	_spin += ((want - turn) * SWING - _spin * CALM) * dt
	turn += _spin * dt
	shift.y = lerpf(shift.y, low, 0.2 if kind == "ark" else 0.03)


## Four strides to a step. The back goes up and down with every one of them.
func _walk(now: float) -> void:
	if _step >= 0:
		var k: float = float(_step) / _step_ticks
		var strides: float = float(_rule.get("strides", 3))
		shift = _step_from.lerp(_step_to, smoothstep(0.0, 1.0, k))
		var on: float = smoothstep(0.0, 0.15, k) * (1.0 - smoothstep(0.85, 1.0, k))
		var rock: float = deg_to_rad(float(_rule.get("rock", 3.0)))
		shift.y += float(_rule.get("heave", 0.1)) * 0.5 * (1.0 - cos(k * strides * TAU)) * on
		turn = rock * sin(k * strides * PI) * on
	else:
		turn = lerpf(turn, 0.004 * sin(now * 0.8), 0.1)
	if _duck >= 0:
		_duck += 1
		var t: float = _duck / float(Units.TICKS_PER_SECOND)
		var deep: float = float(_rule.get("duck", 0.6))
		var down: float = smoothstep(0.0, DUCK_DOWN, t)
		var back: float = smoothstep(DUCK_BACK, DUCK_BACK + 1.4, t)
		if t > DUCK_BACK + 1.4:
			_duck = -1
		_crouch = deep * (down - back)
	else:
		_crouch = 0.0


# ------------------------------------------------------------------- tick ---
func tick() -> void:
	if gone:
		return
	if _sim.warming_up():
		return
	if part.gone:
		gone = true
		lost_at = _sim.tick
		_sim.emit(&"foundered", {"id": part.eid, "p": Units.to_m(_last.origin)})
		return
	_plan()
	var at := Transform2D(turn, _home + Vector2(shift.x, -(shift.y - _crouch)) * Units.PX_PER_M)
	var was: Transform2D = _last
	_last = at
	var by: Vector2 = (at.origin - was.origin) * Units.TICKS_PER_SECOND
	var spin: float = (at.get_rotation() - was.get_rotation()) * Units.TICKS_PER_SECOND
	var still: bool = by.length() < 0.5 and absf(spin) < 0.0005
	if still and _still:
		return
	PhysicsServer2D.body_set_state(part.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, at)
	part.home = at.origin
	part.pre_velocity = by
	_still = still
	for c: Array in _crew:
		var here: Vector2 = at * (c[1] as Vector2)
		if c[0] is Dictionary:
			c[0]["pos"] = Units.to_m(here)
		elif is_instance_valid(c[0]):
			(c[0] as SimPart).home = here
	var back: Transform2D = at.affine_inverse()
	for id: int in _sim.bodies:
		var b: SimBody = _sim.bodies[id]
		if b.freeze or b.gone or not _over(back * b.position):
			continue
		var arm: Vector2 = b.position - at.origin
		b.carry = by + Vector2(-arm.y, arm.x) * spin
		if b.sleeping:
			b.sleeping = false
