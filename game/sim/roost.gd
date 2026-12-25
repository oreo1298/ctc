# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Roost
extends RefCounted
## Something very large is sitting on the roof. It takes whatever flies past
## too high for an egg, and puts it with the others. Nobody has told it about
## the roof.
##
## It cannot be hit and will not be harmed: when the nest goes, it goes too,
## egg and all, and finds somewhere quieter.

## Ticks from the snatch until the thing is in the nest, and until it can
## reach for the next.
const FETCH: int = 58
const AGAIN: int = 40
## A nest this far (px) from where it was built is firewood.
const ASTRAY: float = 85.0
const LATELY: int = 320
## Ticks after that until everybody knows how it went.
const SETTLE: int = 90

## Kilograms of ours it has collected, and how many things.
var hoard: float = 0.0
var things: int = 0
var flown: bool = false

var _sim: Simulation
var _rule: Dictionary = {}
var _at: Vector2 = Vector2.ZERO
## What it is carrying home: {ammo, mass, r, due}
var _carrying: Dictionary = {}
var _rest: int = 0
var _gave_at: int = -100000
var _laid_at: int = -100000


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule
	_at = Units.to_px(Units.vec2(rule["at"]))


func load_share() -> float:
	return hoard / float(_rule["bears"])


func _nest_holds() -> bool:
	var n: SimPart = _sim.part_named(str(_rule["nest"]))
	return n != null and not n.burning and n.position.distance_to(n.home) < ASTRAY


func tick() -> void:
	if flown:
		return
	if not _nest_holds():
		_leave()
		return
	_rest = maxi(0, _rest - 1)
	if not _carrying.is_empty():
		_carrying["due"] -= 1
		if int(_carrying["due"]) <= 0:
			_put_down()
		return
	if _rest > 0:
		return
	for s: SimShot in _sim.live_shots():
		if s.done or s.gone or s.impacted or not _in_reach(s.position):
			continue
		_snatch(s)
		return


## It only looks up. What passes under its beak is somebody else's business.
func _in_reach(p: Vector2) -> bool:
	return (
		p.distance_to(_at) < float(_rule["reach"]) * Units.PX_PER_M
		and p.y < Units.to_px(Vector2(0.0, float(_rule["above"]))).y
	)


func _snatch(s: SimShot) -> void:
	things += 1
	_carrying = {"ammo": s.ammo, "mass": s.mass, "r": s.radius_m, "due": FETCH}
	_sim.emit(
		&"snatch",
		{
			"id": s.eid,
			"n": things,
			"p": s.pos_m(),
			"to": Units.to_m(_at),
			"ticks": FETCH,
			"ammo": s.blame(),
			"r": s.radius_m
		}
	)
	s.taken()


func _put_down() -> void:
	var what: Dictionary = _carrying
	_carrying = {}
	_rest = AGAIN
	_laid_at = _sim.tick
	var def: Dictionary = what["ammo"]
	var fx: Variant = def.get("effect", {})
	_sim.emit(&"laid", {"n": things, "p": Units.to_m(_at), "ammo": def.get("id", "")})
	match str(def.get("shape", "circle")):
		"keg":
			_leave()
			_sim.blast(_at, fx, null, 1.0, &"keg")
			return
		"flask":
			if (fx as Dictionary).has("ignite_radius"):
				_leave()
				_sim.ignite_area(_at, float(fx["ignite_radius"]), float(fx.get("damage", 25.0)))
				return
	hoard += float(what["mass"])
	var r: float = clampf(float(what["r"]), 0.2, 0.42)
	# Between the others, one to the left, one to the right.
	var side: float = [0.0, -0.75, 0.75, -0.4, 0.4][things % 5]
	(
		_sim
		. add_piece(
			{
				"shape": "circle",
				"material": str(def.get("material", "stone")),
				"radius": r,
				"size": Vector2(r, r) * 2.0,
				"pos": Units.to_m(_at) + Vector2(side, 0.6),
				"style": "clutch",
				"tag": "clutch",
				"tough": 6.0,
			}
		)
	)
	if hoard >= float(_rule["bears"]):
		_give()
	else:
		_sim.emit(&"creak", {"share": load_share(), "p": Units.to_m(_at)})


## One too many.
func _give() -> void:
	_gave_at = _sim.tick
	_sim.emit(&"gave", {"p": Units.to_m(_at)})
	for n: String in _rule["beams"]:
		var p: SimPart = _sim.part_named(n)
		if p != null:
			p.damage(p.max_hp * 4.0, 5000.0, _at + Vector2(0.0, 60.0))
	_leave()


func _leave() -> void:
	flown = true
	_sim.emit(&"flown", {"p": Units.to_m(_at), "n": things})


func busy() -> bool:
	return not _carrying.is_empty() or _sim.tick - _laid_at < SETTLE


func to_blame() -> bool:
	return _sim.tick - _gave_at < LATELY
