# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Thunder
extends RefCounted
## The storm. It waits until everybody has had their say, and then it strikes
## the highest thing standing, whatever that has become in the meantime.
##
## A rod with its chain takes the whole of it down into the rock and nothing
## happens. A rod without a chain hands it on to the house underneath.

## Ticks from the end of a shot to the flash.
const LAG: int = 84
## Half the width (px) of what it goes through on the way down.
const WIDE: float = 42.0
## Share of its strength each thing it goes through loses, from the top.
const BITE: Array[float] = [3.0, 1.1, 0.6, 0.35, 0.2]
## Somebody this near (px) to the way down feels all of it.
const SINGE: float = 95.0
const JOLT: float = 60.0
## What falls faster than this (px/s) is not standing.
const STANDING: float = 160.0
## A rod that has come this far (px) from where it was put has come off.
const ASTRAY: float = 90.0
## How often it looks round for something higher.
const LOOK: int = 6

## What it will strike next, and where the top of that is (px).
var mark: int = -1
var mark_at: Vector2 = Vector2.ZERO
var strikes: int = 0

var _sim: Simulation
var _rule: Dictionary = {}
var _due: int = -1


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule
	_look()


func shot_over() -> void:
	_due = _sim.tick + LAG
	_sim.emit(&"brewing", {"ticks": LAG})


func tick() -> void:
	if _sim.tick % LOOK == 0:
		_look()
	if _due >= 0 and _sim.tick >= _due:
		_due = -1
		if not _sim.won:
			_strike()


func _top_of(b: SimBody) -> Vector2:
	if b is SimActor:
		var a := b as SimActor
		return a.position - Vector2(0.0, float(a.def.get("height", 1.6)) * 0.5 * Units.PX_PER_M)
	var poly: PackedVector2Array = (
		b.transform * ShapeGeometry.polygon_for((b as SimPart).spec)
	)
	var best: Vector2 = poly[0]
	for q: Vector2 in poly:
		if q.y < best.y - 1.0:
			best = q
		elif absf(q.y - best.y) <= 1.0:
			best = best.lerp(q, 0.5)
	return best


func _look() -> void:
	var found: int = -1
	var at := Vector2(0.0, INF)
	for id: int in _sim.bodies:
		var b: SimBody = _sim.bodies[id]
		if b.gone or not (b is SimPart or b is SimActor):
			continue
		if b is SimActor and (b as SimActor).state == SimActor.State.HIDDEN:
			continue
		if b.linear_velocity.length() > STANDING:
			continue
		var top: Vector2 = _top_of(b)
		if top.y < at.y - 2.0:
			at = top
			found = id
	mark_at = at
	if found != mark:
		mark = found
		_sim.emit(&"crackle", {"id": mark, "p": Units.to_m(at), "safe": earthed()})


## The rod is the highest thing there is, it stands, and its chain holds.
func earthed() -> bool:
	var rod: SimPart = _sim.part_named(str(_rule.get("rod", "")))
	if rod == null or rod.eid != mark or rod.position.distance_to(rod.home) > ASTRAY:
		return false
	var chain: SimLink = _sim.links[int(_rule["earth"])]
	return not chain.cut


func _strike() -> void:
	_look()
	if mark < 0:
		return
	strikes += 1
	var safe: bool = earthed()
	var from: Vector2 = mark_at
	var deep: float = from.y
	if not safe:
		deep = _go_through(from)
	_sim.emit(
		&"strike",
		{
			"id": mark,
			"n": strikes,
			"p": Units.to_m(from),
			"q": Units.to_m(Vector2(from.x, deep)),
			"safe": safe
		}
	)
	if safe:
		return
	_sim.scare(Units.to_m(from))
	_singe(from, deep)


## Straight down, through one thing after another. Returns how far it got.
func _go_through(from: Vector2) -> float:
	var column: Array[SimPart] = []
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p == null or p.gone:
			continue
		var box: Rect2 = Simulation._box(p)
		if box.position.x < from.x + WIDE and box.end.x > from.x - WIDE:
			column.append(p)
	column.sort_custom(
		func(a: SimPart, b: SimPart) -> bool:
			var ya: float = Simulation._box(a).position.y
			var yb: float = Simulation._box(b).position.y
			return ya < yb if not is_equal_approx(ya, yb) else a.eid < b.eid
	)
	var n: int = 0
	var deep: float = from.y
	for p: SimPart in column:
		if n >= BITE.size():
			break
		if not p.feels():
			continue
		deep = Simulation._box(p).end.y
		if p.material_id == "iron":
			# It has always wanted to do this.
			continue
		p.ignite()
		p.sleeping = false
		p.apply_central_impulse(Vector2(signf(p.position.x - from.x), -0.6) * p.mass * JOLT)
		p.damage(p.max_hp * BITE[n], 900.0, Vector2(from.x, p.position.y))
		n += 1
	return deep


func _singe(from: Vector2, deep: float) -> void:
	for a: SimActor in _sim.actors:
		if a.is_out() or absf(a.position.x - from.x) > SINGE:
			continue
		if a.position.y > from.y - 120.0 and a.position.y < deep + 60.0:
			a.hurt(60.0, &"lightning")
