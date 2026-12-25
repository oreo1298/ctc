# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Mother
extends RefCounted
## The King's mother. She will not have anybody lying about, so after every
## shot whoever has been down longest gets up, brushes himself off and goes
## back to his place, as long as there is a floor there to stand on.
##
## Nothing can be done about her. Something can be done about the floors.

## Ticks between the end of a shot and "Up".
const LAG: int = 70
## A floor this far (px) or this much (radians) out of place is no floor.
const ASTRAY: float = 40.0
const ASKEW: float = 0.12

## How many times she has had to say it.
var said: int = 0

var _sim: Simulation
var _rule: Dictionary = {}
var _down: Array[SimActor] = []
var _due: int = -1


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule


func fallen(a: SimActor) -> void:
	if a.is_target:
		_down.append(a)


func has_a_place(a: SimActor) -> bool:
	var p: SimPart = _sim.part_named(str(_rule["floors"].get(a.actor_name, "")))
	if p == null or p.position.distance_to(p.home) > ASTRAY:
		return false
	return absf(wrapf(p.rotation, -PI, PI)) < ASKEW and a.has_room()


func shot_over() -> void:
	if not _down.is_empty():
		_due = _sim.tick + LAG


func tick() -> void:
	if _due < 0 or _sim.tick < _due:
		return
	_due = -1
	if _sim.won:
		return
	for a: SimActor in _down:
		if has_a_place(a):
			_down.erase(a)
			said += 1
			_sim.royals_left += 1
			a.get_up()
			_sim.emit(&"up", {"id": a.eid, "p": a.pos_m(), "n": said, "left": _sim.royals_left})
			return
	_sim.score.award(&"standing_room_only", _down[0].pos_m())
	_sim.emit(&"no_room", {"n": _down.size()})
