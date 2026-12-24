# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Marsh
extends RefCounted
## What the fen adds to a siege: houses that float, sink, sail and walk
## (Carrier), a lake behind one wooden gate, bad air that gathers in cellars
## until somebody brings a light, hot springs that keep the time, and painted
## relatives.
##
## A castle asks for it with a "marsh" entry (docs/LEVEL_FORMAT.md):
##   decks   parts that carry a house about
##   flood   the gate, and the pool that fills when it goes
##   gas     where it gathers
##   vents   hot springs
##   decoys  true when some of the family are wood

## Ticks between the spark and the consequences.
const SPARK: int = 9
## What a metre of bad air does when it is lit.
const GAS_REACH: float = 1.25
const GAS_SHOVE: float = 1900.0
const GAS_BITE: float = 75.0
## How often somebody checks whether anything in the cellar is on fire.
const SNIFF: int = 12
## Ticks a spring clears its throat before it blows.
const HISS: int = 84
## How soon it has whatever stands on it going, 1/s, and the most it can
## lift, N for each metre of its width.
const LIFT: float = 9.0
const PUSH: float = 110000.0
## Whoever comes down within this time blames the spring.
const AIRBORNE: int = 150
## A loud noise makes a real relative duck; wood never does. Metres.
const FLINCH := Vector2(7.0, 5.0)
## A floor this near the surface (m) is no longer one to stand on.
const WET: float = 0.45
## Degrees of list that people start to remark on.
const LIST: float = 9.0

var decks: Array[Carrier] = []
## Actors and decoys that have been given the chance to duck: did they?
var known: Dictionary[int, bool] = {}
## Actor id -> tick at which a spring last had hold of them.
var tossed: Dictionary[int, int] = {}

var _sim: Simulation
var _rules: Dictionary = {}
## {"p": px, "r": m, "lit": tick or -1}
var _gas: Array[Dictionary] = []
var _vents: Array[Dictionary] = []
var _gate: Array[SimPart] = []
var _boards: Array[int] = []
var _flood_at: int = -1
var _listed: bool = false


func _init(sim: Simulation) -> void:
	_sim = sim
	_rules = sim.castle.marsh


func built() -> void:
	for d: Dictionary in _rules.get("decks", []):
		decks.append(Carrier.new(_sim, d))
	for g: Dictionary in _rules.get("gas", []):
		_gas.append({"p": Units.to_px(Units.vec2(g["at"])), "r": float(g["first"]), "lit": -1})
		_smell(_gas.size() - 1)
	for v: Dictionary in _rules.get("vents", []):
		_vents.append({"p": Units.to_px(Units.vec2(v["at"])), "s": &"rest", "open": false})
	if _rules.has("flood"):
		for n: String in _rules["flood"]["gate"]:
			_gate.append(_sim.part_named(n))
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p != null and p.tag == &"decoy":
			_boards.append(id)


## Everything has stopped creaking. This is what level feels like.
func trim() -> void:
	for c: Carrier in decks:
		c.trim()


func deck_under(b: SimBody) -> Carrier:
	for c: Carrier in decks:
		if c.has_crew(b):
			return c
	return null


# ------------------------------------------------------------------ hooks ---
func new_shot() -> void:
	_listed = false


func shot_over() -> void:
	for c: Carrier in decks:
		c.shot_over()
		if c.kind == "sink" and c.stepping():
			_upstairs(c)
	for i: int in _gas.size():
		var rule: Dictionary = _rules["gas"][i]
		_gas[i]["r"] = minf(float(_gas[i]["r"]) + float(rule["grow"]), float(rule["most"]))
		_smell(i)


func _smell(i: int) -> void:
	_sim.emit(&"gas", {"i": i, "r": _gas[i]["r"], "p": Units.to_m(_gas[i]["p"])})


func struck(at_m: Vector2, momentum: float) -> void:
	startle(at_m)
	for c: Carrier in decks:
		if not c.gone and absf(c.part.position.x - at_m.x * Units.PX_PER_M) < c.reach_px():
			c.knock(at_m, momentum)


## Anybody real looks up.
func startle(at_m: Vector2) -> void:
	if not _rules.has("decoys") or _sim.warming_up():
		return
	for a: SimActor in _sim.actors:
		if a.is_out() or not a.is_target:
			continue
		if ((a.pos_m() - at_m) / FLINCH).length_squared() < 1.0:
			known[a.eid] = true
			_sim.emit(&"flinch", {"id": a.eid})
	for id: int in _boards:
		var p := _sim.bodies.get(id) as SimPart
		if p != null and ((p.pos_m() - at_m) / FLINCH).length_squared() < 1.0:
			known[id] = false


## Boards still standing that have not given themselves away.
func plausible() -> Array[SimPart]:
	var out: Array[SimPart] = []
	for id: int in _boards:
		var p := _sim.bodies.get(id) as SimPart
		if p != null and not known.has(id) and p.position.distance_to(p.home) < 60.0:
			out.append(p)
	return out


# ------------------------------------------------------------------- tick ---
func tick() -> void:
	for id: int in _sim.bodies:
		_sim.bodies[id].carry = Vector2.ZERO
	for c: Carrier in decks:
		c.tick()
		if c.kind == "raft" and not _listed and absf(c.turn) > deg_to_rad(LIST):
			_listed = true
			_sim.score.award(&"slight_list", c.part.pos_m())
	_tick_flood()
	_tick_gas()
	_tick_vents()


# --------------------------------------------------------------- sinking ---
## The floor is going under. Whoever stands on it had better not be.
func _upstairs(c: Carrier) -> void:
	for a: SimActor in _sim.actors:
		if a.is_out() or a.hideouts.size() < 2 or not c.has_crew(a):
			continue
		var feet: float = (a.hideouts[a.hideout]["pos"] as Vector2).y
		if feet + c.bound_for().y - c.shift.y < WET:
			a.go_up()


# --------------------------------------------------------------- the lake ---
## Height of the water a pool holds, `k` of the way through a flood.
static func level(from: float, to: float, k: float) -> float:
	var t: float = clampf(k, 0.0, 1.0)
	return lerpf(from, to, 1.0 - (1.0 - t) * (1.0 - t))


func _tick_flood() -> void:
	if not _rules.has("flood"):
		return
	var rule: Dictionary = _rules["flood"]
	var pool: Dictionary = _sim.waters[int(rule["pool"])]
	var ticks: float = float(rule["time"]) * Units.TICKS_PER_SECOND
	if _flood_at < 0:
		for p: SimPart in _gate:
			if not is_instance_valid(p) or p.gone or p.position.distance_to(p.home) > 30.0:
				_flood_at = _sim.tick
				(
					_sim
					. emit(
						&"flood",
						{
							"pool": int(rule["pool"]),
							"from": pool["y"],
							"to": rule["to"],
							"t": ticks,
							"p": _sim.part_place(str(rule["gate"][0])),
						}
					)
				)
				_sim.score.award(&"high_water", _sim.part_place(str(rule["gate"][0])))
				break
		return
	pool["y"] = level(
		float(_sim.castle.water[int(rule["pool"])]["y"]),
		float(rule["to"]),
		(_sim.tick - _flood_at) / ticks
	)


func flooding() -> bool:
	return (
		_flood_at >= 0
		and _sim.tick - _flood_at < float(_rules["flood"]["time"]) * Units.TICKS_PER_SECOND
	)


# ---------------------------------------------------------------- bad air ---
## There is a light here, this big. px and m.
func flame(at: Vector2, reach_m: float) -> void:
	for g: Dictionary in _gas:
		var far: float = (g["p"] as Vector2).distance_to(at) / Units.PX_PER_M
		if g["lit"] < 0 and float(g["r"]) > 0.3 and far < float(g["r"]) + reach_m * 0.6:
			g["lit"] = _sim.tick


func gas_at(i: int) -> float:
	return _gas[i]["r"]


func _tick_gas() -> void:
	if _gas.is_empty():
		return
	if _sim.tick % SNIFF == 0:
		for id: int in _sim.bodies:
			var p := _sim.bodies[id] as SimPart
			if p != null and p.burning:
				flame(p.position, 0.2)
	for i: int in _gas.size():
		var g: Dictionary = _gas[i]
		if g["lit"] < 0 or _sim.tick - int(g["lit"]) < SPARK:
			continue
		var r: float = g["r"]
		g["lit"] = -1
		g["r"] = 0.0
		_smell(i)
		_sim.emit(&"whoomp", {"p": Units.to_m(g["p"]), "r": r})
		_sim.score.award(&"excuse_me", Units.to_m(g["p"]))
		_sim.blast(
			g["p"],
			{"radius": r * GAS_REACH, "impulse": r * GAS_SHOVE, "damage": 40.0 + r * GAS_BITE},
			null,
			clampf(r / 3.0, 0.4, 1.6),
			&"gas"
		)


# ------------------------------------------------------------ hot springs ---
## 0-1: how far through its round a spring is; it blows at 1.
func clock(i: int, at_tick: float) -> float:
	var rule: Dictionary = _rules["vents"][i]
	var every: float = float(rule["every"]) * Units.TICKS_PER_SECOND
	return fposmod((at_tick - float(rule.get("late", 0.0)) * Units.TICKS_PER_SECOND) / every, 1.0)


func _tick_vents() -> void:
	for i: int in _vents.size():
		var rule: Dictionary = _rules["vents"][i]
		var v: Dictionary = _vents[i]
		var every: float = float(rule["every"]) * Units.TICKS_PER_SECOND
		var left: float = (1.0 - clock(i, _sim.tick)) * every
		var since: float = every - left
		var s: StringName = &"rest"
		if since < float(rule.get("lasts", 1.0)) * Units.TICKS_PER_SECOND:
			s = &"blow"
		elif left < HISS:
			s = &"hiss"
		if not bool(v["open"]) and _unplugged(rule):
			v["open"] = true
			_sim.emit(&"vent", {"i": i, "s": &"open", "p": Units.to_m(v["p"])})
		if s != v["s"]:
			v["s"] = s
			_sim.emit(&"vent", {"i": i, "s": s, "p": Units.to_m(v["p"]), "open": v["open"]})
		if s == &"blow" and v["open"]:
			_blow(i, rule, v)


func _unplugged(rule: Dictionary) -> bool:
	if not rule.has("plug"):
		return true
	var p: SimPart = _sim.part_named(str(rule["plug"]))
	return p == null or p.position.distance_to(p.home) > 45.0


## Up it goes, whatever it is, as fast as something thrown to that height.
func _blow(i: int, rule: Dictionary, v: Dictionary) -> void:
	var at: Vector2 = v["p"]
	var half: float = float(rule["width"]) * 0.5 * Units.PX_PER_M
	var high: float = float(rule["high"]) * Units.PX_PER_M
	var dt: float = 1.0 / Units.TICKS_PER_SECOND
	for id: int in _sim.bodies.keys():
		var b: SimBody = _sim.bodies[id]
		if b.freeze or b.gone or absf(b.position.x - at.x) > half + b.girth_px():
			continue
		var up: float = at.y - b.position.y
		if up < -40.0 or up > high:
			continue
		var want: float = -sqrt(2.0 * 980.0 * maxf(0.0, high - up))
		var need: float = (want - b.linear_velocity.y) * LIFT * dt
		if need >= 0.0:
			continue
		var most: float = PUSH * float(rule["width"]) * Units.PX_PER_M / b.mass * dt
		b.sleeping = false
		b.linear_velocity.y += maxf(need, -most)
		b.linear_velocity.x += (at.x - b.position.x) * 0.02
		if b is SimActor:
			if _sim.tick - int(tossed.get(id, -1000)) > AIRBORNE:
				_sim.emit(&"tossed", {"id": id, "i": i})
			tossed[id] = _sim.tick
		elif b is SimPart:
			(b as SimPart).douse()


# ---------------------------------------------------------- who did that ---
## A spring had hold of them a moment ago.
func was_tossed(id: int) -> bool:
	return _sim.tick - int(tossed.get(id, -100000)) < AIRBORNE + 60


## A boat went down here a moment ago.
func was_holed(at_m: Vector2) -> bool:
	for c: Carrier in decks:
		if c.gone and _sim.tick - c.lost_at < AIRBORNE * 2 and absf(c.last_x() - at_m.x) < 8.0:
			return true
	return false


## The ground is on its way somewhere, or has just sat down.
func was_shaken() -> bool:
	return decks.any(func(c: Carrier) -> bool: return c.kind == "walk" and c.restless())


## Everybody found, and the paintings all but untouched.
func saw_through() -> bool:
	var lost: int = 0
	for id: int in _boards:
		var p := _sim.bodies.get(id) as SimPart
		if p == null or p.position.distance_to(p.home) > 60.0:
			lost += 1
	return _boards.size() > 2 and lost <= 1


## The light itself has come down.
func broke(p: SimPart) -> void:
	if p.tag == &"lantern" and p.generation == 0 and not p.wet:
		_sim.ignite_area(p.position, 1.5, 12.0)
