# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Dough
extends RefCounted
## It has been rising since Monday. After every shot there is more of it, and
## the house has to make room. Heat makes it rise faster and then sets it for
## good; a stone lets the air out; cold stops it where it is.

## Share of a step one heavy stone lets out, and the most at once.
const SAG: float = 2.4
## Kg m/s of a blow that lets out one step.
const HEAVY: float = 9000.0
const OVEN: float = 2.0
## m/s going up and coming down.
const UP: float = 0.42
const DOWN: float = 3.4
const LATELY: int = 200

var deck: Carrier
## Baked through. It will not move again.
var baked: bool = false
var last_moved: int = -10000

var _sim: Simulation
var _rule: Dictionary = {}
var _want: float = 0.0
var _bake: bool = false


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule
	deck = Carrier.new(sim, {"part": rule["part"], "kind": "rise"})


func _most() -> float:
	return float(_rule["by"]) * float(_rule["steps"])


func shot_over() -> void:
	if baked or deck.part.frozen:
		return
	_rise(float(_rule["by"]))


func _rise(by: float) -> void:
	var was: float = _want
	_want = clampf(_want + by, -float(_rule.get("low", 0.8)), _most())
	if is_equal_approx(was, _want):
		return
	_sim.emit(
		&"dough",
		{
			"id": deck.part.eid,
			"by": _want - was,
			"secs": absf(_want - was) / (UP if by > 0.0 else DOWN)
		}
	)


## Something heavy has landed in it.
func struck(at_m: Vector2, momentum: float, tag: StringName) -> void:
	if baked or tag != &"dough" or deck.part.frozen:
		return
	_rise(-float(_rule["by"]) * clampf(momentum / HEAVY, 0.3, SAG))
	_sim.score.award(&"sunk_in_the_middle", at_m)


func blown(at_m: Vector2, reach_m: float) -> void:
	if baked or deck.part.frozen or _far(at_m) > reach_m * 0.6:
		return
	_rise(-float(_rule["by"]) * SAG)


func flame(at: Vector2, reach_m: float) -> void:
	if baked or _bake or _far(Units.to_m(at)) > reach_m:
		return
	_bake = true
	_rise(float(_rule["by"]) * OVEN)
	_sim.emit(&"baking", {"id": deck.part.eid})


func _far(at_m: Vector2) -> float:
	var half: Vector2 = (deck.part.spec["size"] as Vector2) * 0.5
	var off: Vector2 = (deck.part.pos_m() - at_m).abs() - half
	return Vector2(maxf(off.x, 0.0), maxf(off.y, 0.0)).length()


func tick() -> void:
	var dt: float = 1.0 / Units.TICKS_PER_SECOND
	if not deck.part.frozen and not is_equal_approx(deck.shift.y, _want):
		var pace: float = (UP * (2.0 if _bake else 1.0)) if _want > deck.shift.y else DOWN
		deck.shift.y = move_toward(deck.shift.y, _want, pace * dt)
		last_moved = _sim.tick
	elif _bake and not baked:
		baked = true
		_sim.emit(&"baked", {"id": deck.part.eid})
	deck.tick()


func to_blame() -> bool:
	return _sim.tick - last_moved < LATELY
