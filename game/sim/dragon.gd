# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Dragon
extends RefCounted
## Tin, on a wooden frame, with a family inside and a pair of bellows. It
## breathes on whatever flies at its face. Powder goes off there and flasks
## burst; a stone comes out of the other side red hot, and it was coming this
## way already.

## Ticks one breath lasts.
const PUFF: int = 44
## Half the width of the flame, radians, and how far round it can turn its head.
const WIDE: float = 0.34
const TURN: float = 1.25
## A head this far (px) from its shoulders does not breathe.
const ASTRAY: float = 80.0

var lungs: float = 1.0
## The shot it breathed on, if any of it got through.
var lit_volley: int = -1

var _sim: Simulation
var _rule: Dictionary = {}
var _left: int = 0
var _aim: Vector2 = Vector2.LEFT
var _mute: bool = false
## It has breathed in something cold.
var _cold: int = -1


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule


func mouth() -> Vector2:
	var head: SimPart = _sim.part_named(str(_rule["head"]))
	if head == null:
		return Units.to_px(Units.vec2(_rule["mouth"]))
	var off: Vector2 = Units.to_px(Units.vec2(_rule["mouth"])) - head.home
	return head.transform * off


## The head is on, the bellows are whole, and somebody is working them.
func breathes() -> bool:
	for n: String in ["head", "bellows"]:
		var p: SimPart = _sim.part_named(str(_rule[n]))
		if p == null or p.burning or p.frozen or p.position.distance_to(p.home) > ASTRAY:
			return false
	for a: SimActor in _sim.actors:
		if a.actor_name in _rule["by"] and not a.is_out() and not a.frozen:
			return true
	return false


func chill() -> void:
	_cold = _sim.shots_fired + 1
	_sim.emit(&"sneeze", {"p": Units.to_m(mouth())})


func tick() -> void:
	if _sim.warming_up() or _mute:
		return
	if not breathes():
		_mute = true
		_left = 0
		_sim.emit(&"out_of_puff", {"p": Units.to_m(mouth())})
		if _sim.shots_fired > 0:
			_sim.score.award(&"out_of_puff", Units.to_m(mouth()))
		return
	var from: Vector2 = mouth()
	var reach: float = float(_rule["reach"]) * Units.PX_PER_M
	if _left > 0:
		_left -= 1
	else:
		lungs = minf(1.0, lungs + 1.0 / (float(_rule["breath"]) * Units.TICKS_PER_SECOND))
	for s: SimShot in _sim.live_shots().duplicate():
		if s.done or s.impacted or s.hot or s.gone:
			continue
		var off: Vector2 = s.position - from
		if off.length() > reach or absf(off.angle_to(Vector2.LEFT)) > TURN:
			continue
		if _left <= 0 and lungs >= 1.0 and _cold != _sim.shots_fired:
			_breathe(from, off)
		if _left > 0 and absf(off.angle_to(_aim)) < WIDE:
			_scorch(s)


func _breathe(from: Vector2, off: Vector2) -> void:
	_left = PUFF
	lungs = 0.0
	_aim = off.normalized()
	_sim.emit(
		&"breath",
		{
			"p": Units.to_m(from),
			"dir": Vector2(_aim.x, -_aim.y),
			"r": float(_rule["reach"]),
			"ticks": PUFF
		}
	)


func _scorch(s: SimShot) -> void:
	lit_volley = s.volley
	if str(s.ammo.get("id", "")) == "frost":
		chill()
	s.heat()


func to_blame(by: StringName) -> bool:
	return (
		lit_volley == _sim.shots_fired
		and by in [&"fire", &"firepot", &"boulder", &"iron", &"scatter", &"chain"]
	)
