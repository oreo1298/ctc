# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TubePost
extends RefCounted
## Everything in this house goes by pipe. What gets into a funnel is blown to
## the sorting drum and out again onto somebody's desk; the drum turns by one
## after every delivery, so the next parcel goes to somebody else. One of the
## addresses is ours.
##
## A pipe with a piece missing delivers to wherever the piece was.

## How near (px) the middle of a funnel a shot has to pass.
const MOUTH: float = 100.0
## A length of pipe this far (px) from where it was put is no pipe.
const ASTRAY: float = 40.0
## How far (px) from the end of the pipe it is properly out of it.
const CLEAR: float = 58.0
## Whoever goes this soon after a delivery (ticks) had it coming.
const LATELY: int = 110

## How many it has delivered, and the address the first funnel has now.
var delivered: int = 0
var turned: int = 0

var _sim: Simulation
var _rule: Dictionary = {}
## Shot id -> {way, parts, far, to, i}
var _under_way: Dictionary[int, Dictionary] = {}
var _last: int = -100000


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	_rule = rule


## Which address funnel `i` delivers to at the moment.
func address(i: int) -> int:
	return posmod(i + turned, (_rule["out"] as Array).size())


func _whole(n: String) -> bool:
	if n.is_empty():
		return true
	var p: SimPart = _sim.part_named(n)
	return p != null and p.position.distance_to(p.home) < ASTRAY


func tick() -> void:
	for id: int in _under_way.keys():
		_carry(id)
	for s: SimShot in _sim.live_shots().duplicate():
		if s.done or s.gone or s.in_pipe or s.impacted or _under_way.has(s.eid):
			continue
		for i: int in (_rule["in"] as Array).size():
			if _gets_in(s, _rule["in"][i]):
				_post(s, i)
				break


func _gets_in(s: SimShot, funnel: Dictionary) -> bool:
	if not _whole(str(funnel.get("mouth", ""))):
		return false
	var way: Array = funnel["pipe"]
	var at: Vector2 = Units.to_px(Units.vec2(way[0]))
	var into: Vector2 = Units.to_px(Units.vec2(way[1])) - at
	if s.linear_velocity.dot(into) <= 0.0:
		return false
	return (
		Geometry2D.get_closest_point_to_segment(at, s.prev_pos, s.position).distance_to(at) < MOUTH
	)


func _post(s: SimShot, i: int) -> void:
	var funnel: Dictionary = _rule["in"][i]
	var to: int = address(i)
	var out: Dictionary = _rule["out"][to]
	var way := PackedVector2Array()
	var parts: Array[String] = []
	for leg: Dictionary in [funnel, out]:
		for n: Variant in leg["pipe"]:
			way.append(Units.to_px(Units.vec2(n)))
		for n: String in leg["parts"]:
			parts.append(n)
		if leg == funnel:
			# Across the drum.
			parts.append(str(_rule["drum"]))
	_under_way[s.eid] = {"way": way, "parts": parts, "far": 0.0, "to": to, "i": i}
	s.go_in_pipe()
	s.position = way[0]
	_sim.emit(&"post", {"id": s.eid, "s": &"in", "i": i, "to": to, "p": Units.to_m(way[0])})


func _carry(id: int) -> void:
	var s := _sim.bodies.get(id) as SimShot
	if s == null:
		_under_way.erase(id)
		return
	var job: Dictionary = _under_way[id]
	var way: PackedVector2Array = job["way"]
	job["far"] += float(_rule["speed"]) * Units.PX_PER_M / Units.TICKS_PER_SECOND
	var left: float = job["far"]
	for k: int in way.size() - 1:
		var leg: Vector2 = way[k + 1] - way[k]
		if not _whole(job["parts"][k]):
			_deliver(s, way[k], leg.normalized(), job, true)
			return
		if left <= leg.length():
			s.position = way[k] + leg.normalized() * left
			return
		left -= leg.length()
	var last: Vector2 = way[-1] - way[-2]
	_deliver(s, way[-1], last.normalized(), job, false)


func _deliver(s: SimShot, at: Vector2, dir: Vector2, job: Dictionary, lost: bool) -> void:
	_under_way.erase(s.eid)
	var out: Dictionary = _rule["out"][int(job["to"])]
	s.position = at + dir * CLEAR
	s.out_of_pipe(dir * float(out.get("spit", 14.0)) * Units.PX_PER_M)
	_last = _sim.tick
	delivered += 1
	turned = posmod(turned + 1, (_rule["out"] as Array).size())
	_sim.emit(
		&"post",
		{
			"id": s.eid,
			"s": &"lost" if lost else &"out",
			"i": job["i"],
			"to": job["to"],
			"p": Units.to_m(at),
			"turn": turned
		}
	)
	if not lost and bool(out.get("ours", false)):
		_sim.score.award(&"return_to_sender", Units.to_m(at))


func to_blame() -> bool:
	return _sim.tick - _last < LATELY
