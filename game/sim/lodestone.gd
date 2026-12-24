# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Lodestone
extends RefCounted
## A magnet as big as a cart. Whatever is made of iron and not nailed down goes
## to it: anvils, a smith in an iron apron, and iron shot, which leaves its arc
## to do so. Heat spoils a magnet, as it does a real one, and then everything
## that clung to it remembers its weight.

## Ticks it stays spoiled by one firepot.
const SPOILED: int = 900
## Nearer than this (px) and there is no further to go.
const TOUCHING: float = 40.0
## What a shot feels, compared with everything that lies about.
const ON_SHOT: float = 1.0
const ON_LOOSE: float = 0.3
## An iron thing it has let go of within this time falls on its account.
const DROPPED: int = 260

var part: SimPart = null
var spoiled_until: int = -1
var let_go_at: int = -1

var _sim: Simulation
var _reach: float = 1000.0
var _pull: float = 40.0
var _on: bool = true
## Iron it was holding when the siege began.
var _clinging: Array[SimPart] = []
## Shots it has bent off their course.
var _bent: Dictionary[int, bool] = {}


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	part = sim.part_named(str(rule["part"]))
	_reach = float(rule["reach"]) * Units.PX_PER_M
	_pull = float(rule["pull"]) * Units.PX_PER_M
	for id: int in sim.bodies:
		var p := sim.bodies[id] as SimPart
		if p != null and p != part and part in p.held:
			_clinging.append(p)


func works() -> bool:
	return is_instance_valid(part) and not part.gone and _sim.tick >= spoiled_until


static func is_iron(b: SimBody) -> bool:
	if b is SimPart:
		return (b as SimPart).material_id == "iron"
	if b is SimShot:
		return str((b as SimShot).ammo.get("material", "")) == "iron"
	return b is SimActor and bool((b as SimActor).def.get("iron", false))


## Fire has got at it.
func flame(at: Vector2, reach_m: float) -> void:
	if not works() or part.position.distance_to(at) > reach_m * Units.PX_PER_M + part.reach:
		return
	spoiled_until = _sim.tick + SPOILED
	_sim.emit(&"spoiled", {"id": part.eid, "ticks": SPOILED})


func tick() -> void:
	if _sim.warming_up():
		return
	if works() != _on:
		_on = not _on
		if is_instance_valid(part):
			_sim.emit(&"magnet", {"id": part.eid, "on": _on})
		if not _on:
			_drop_everything()
	if not _on:
		return
	for id: int in _sim.bodies:
		var b: SimBody = _sim.bodies[id]
		if b == part or b.freeze or b.gone or not is_iron(b):
			continue
		var off: Vector2 = part.position - b.position
		var far: float = off.length()
		if far > _reach or far < TOUCHING:
			continue
		var near: float = 1.0 - far / _reach
		var g: float = _pull * near * (ON_SHOT if b is SimShot else ON_LOOSE)
		b.sleeping = false
		b.linear_velocity += off / far * g / Units.TICKS_PER_SECOND
		if b is SimShot and not (b as SimShot).impacted and near > 0.15 and not _bent.has(id):
			_bent[id] = true
			_sim.emit(&"bent", {"id": id, "p": b.pos_m()})


func _drop_everything() -> void:
	let_go_at = _sim.tick
	for p: SimPart in _clinging:
		if is_instance_valid(p) and not p.gone and not p.held.is_empty():
			p.let_go()
	_clinging.clear()


## Something it had hold of has come down on somebody.
func to_blame(by: StringName) -> bool:
	return by == &"clinging" or (let_go_at >= 0 and _sim.tick - let_go_at < DROPPED)
