# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Cinder
extends RefCounted
## What the side of the family that works for a living brings to a siege. A
## castle asks for it with a "cinder" entry (docs/LEVEL_FORMAT.md):
##   throws    somebody in a glass house, with a pile of stones
##   dough     something in the cellar that is still rising (Dough)
##   magnet    a lodestone as big as a cart (Lodestone)
##   pump      what keeps a house that is on fire from burning down
##   hammer    comes down every few seconds, whatever is under it (TripHammer)
##   crucible  molten bronze on two chains (Crucible)
##   sheds     powder sheds with three thick walls and a thin one
##   dragon    tin, bellows and four relatives (Dragon)

## A thick wall lets this much of a bang through, and takes this much of it.
const SHELTERED: float = 0.1
const THICK: float = 0.16
## How far (px) the pump can be from where it was put and still pump.
const ASTRAY: float = 50.0
## Ticks after a shot before the reply, and how high it goes, m.
const FUMBLE: int = 70
const LOB: float = 7.0
const PEBBLE: float = 0.16
## Near enough to our engine, m.
const ON_US: float = 2.0
## Panes one shot has to break to keep a glazier for a year.
const PANES: int = 9

var dough: Dough = null
var magnet: Lodestone = null
var hammer: TripHammer = null
var crucible: Crucible = null
var dragon: Dragon = null
## The hoses are on.
var pumping: bool = false
var thrown: int = 0
## Panes gone since the last shot was let go.
var panes: int = 0

var _sim: Simulation
var _rules: Dictionary = {}
var _dry_at: int = -1
var _dried: bool = false
var _kept: Array[SimPart] = []
var _thick: Array[SimPart] = []
var _throw_at: int = -1
var _in_the_air: SimThrown = null
## The pane in front of him, and the tick at which he finds it.
var _pane: SimPart = null
var _pane_at: int = -1


func _init(sim: Simulation) -> void:
	_sim = sim
	_rules = sim.castle.cinder


func built() -> void:
	if _rules.has("dough"):
		dough = Dough.new(_sim, _rules["dough"])
	if _rules.has("magnet"):
		magnet = Lodestone.new(_sim, _rules["magnet"])
	if _rules.has("hammer"):
		hammer = TripHammer.new(_sim, _rules["hammer"])
	if _rules.has("crucible"):
		crucible = Crucible.new(_sim, _rules["crucible"])
	if _rules.has("dragon"):
		dragon = Dragon.new(_sim, _rules["dragon"])
	if _rules.has("sheds"):
		for id: int in _sim.bodies:
			var p := _sim.bodies[id] as SimPart
			if p != null and p.tag == &"thick":
				_thick.append(p)
	if _rules.has("pump"):
		_light_the_house()


func trim() -> void:
	if dough != null:
		dough.deck.trim()


# ------------------------------------------------------------------ hooks ---
func new_shot() -> void:
	panes = 0


func shot_over() -> void:
	if dough != null and not _sim.won:
		dough.shot_over()
	if _rules.has("throws") and _throw_at < 0 and _in_the_air == null and _thrower() != null:
		_throw_at = _sim.tick + int(_rules["throws"].get("after", FUMBLE))


func struck(at_m: Vector2, momentum: float, tag: StringName) -> void:
	if dough != null:
		dough.struck(at_m, momentum, tag)


func bang(at_m: Vector2, reach_m: float) -> void:
	if dough != null:
		dough.blown(at_m, reach_m)


## There is a light here, this big. px and m.
func flame(at: Vector2, reach_m: float) -> void:
	if dough != null:
		dough.flame(at, reach_m)
	if magnet != null:
		magnet.flame(at, reach_m)


func broke(p: SimPart) -> void:
	if _rules.has("throws") and p.material_id == "glass" and p.generation == 0:
		panes += 1
		if panes == PANES:
			_sim.score.award(&"one_for_the_glazier", p.pos_m())
	if p.tag == &"wrong_way":
		_sim.score.award(&"wrong_way_round", p.pos_m())


func tick() -> void:
	if dough != null:
		for id: int in _sim.bodies:
			_sim.bodies[id].carry = Vector2.ZERO
		dough.tick()
	if magnet != null:
		magnet.tick()
	if hammer != null:
		hammer.tick()
	if crucible != null:
		crucible.tick()
	if dragon != null:
		dragon.tick()
	_tick_pump()
	_tick_throw()


# --------------------------------------------------------------- the pump ---
## It has been on fire since the spring, in one room, and everything else is
## soaked. It costs them eleven barrels a day.
func _light_the_house() -> void:
	pumping = true
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p != null:
			p.wet = true
	for n: String in _rules["pump"]["burning"]:
		var p: SimPart = _sim.part_named(n)
		p.wet = false
		p.kept = true
		p.ignite()
		_kept.append(p)


func _pump_works() -> bool:
	for n: String in _rules["pump"]["parts"]:
		var p: SimPart = _sim.part_named(n)
		if p == null or p.frozen or p.position.distance_to(p.home) > ASTRAY:
			return false
	for a: SimActor in _sim.actors:
		if a.actor_name in _rules["pump"]["by"] and not a.is_out() and not a.frozen:
			return true
	return false


func _tick_pump() -> void:
	if not _rules.has("pump") or _sim.warming_up() or _dried:
		return
	if pumping and not _pump_works():
		pumping = false
		var lag: int = roundi(float(_rules["pump"]["lag"]) * Units.TICKS_PER_SECOND)
		_dry_at = _sim.tick + lag
		var at: Vector2 = _sim.part_place(str(_rules["pump"]["parts"][0]))
		_sim.emit(&"pump", {"on": false, "ticks": lag, "p": at})
		_sim.score.award(&"nobody_on_the_pump", at)
	if not pumping and _sim.tick >= _dry_at:
		_dried = true
		for id: int in _sim.bodies:
			var p := _sim.bodies[id] as SimPart
			if p != null:
				p.wet = false
		for p: SimPart in _kept:
			if is_instance_valid(p):
				p.kept = false
		_sim.emit(&"ablaze", {})


# -------------------------------------------------------------- the stones ---
func _thrower() -> SimActor:
	for a: SimActor in _sim.actors:
		if a.actor_name == str(_rules["throws"]["by"]):
			var fit: bool = a.state == SimActor.State.CALM and not a.frozen
			return a if fit and not _sim.won else null
	return null


func _tick_throw() -> void:
	if _pane_at >= 0 and _sim.tick >= _pane_at:
		_pane_at = -1
		if is_instance_valid(_pane) and not _pane.gone:
			_sim.score.award(&"let_him_who", _pane.pos_m())
			_pane.damage(_pane.max_hp * 2.0, 100.0)
	if _in_the_air != null and _in_the_air.landed:
		var at: Vector2 = _in_the_air.pos_m()
		var hit: bool = absf(at.x - _sim.castle.trebuchet.x) < ON_US
		_sim.emit(&"thud", {"id": _in_the_air.eid, "p": at, "hit": hit, "r": PEBBLE})
		_sim.remove_body(_in_the_air, &"splat")
		_in_the_air = null
	if _throw_at >= 0 and _sim.tick >= _throw_at:
		_throw_at = -1
		var who: SimActor = _thrower()
		if who != null:
			_throw(who)


## Overarm, with feeling, and without looking at what is in between.
func _throw(who: SimActor) -> void:
	var rule: Dictionary = _rules["throws"]
	var aims: Array = rule["aim"]
	var x: float = _sim.castle.trebuchet.x + float(aims[mini(thrown, aims.size() - 1)])
	var to := Vector2(x, _sim.castle.ground_y(x))
	var from: Vector2 = who.pos_m() + Vector2(-0.35, 0.75)
	thrown += 1
	_in_the_air = SimThrown.new()
	_pane = _pane_before(from)
	if _pane != null:
		# It gets as far as the window.
		var far: float = from.x - _pane.pos_m().x
		_in_the_air.aim(from, Vector2(_pane.pos_m().x - 0.7, to.y), from.y + 0.3, PEBBLE)
		var secs: float = far / maxf(absf(_in_the_air.start_speed().x), 0.1)
		_pane_at = _sim.tick + maxi(2, roundi(secs * Units.TICKS_PER_SECOND))
	else:
		_in_the_air.aim(from, to, maxf(from.y, to.y) + LOB, PEBBLE)
	_sim.add_thrown(_in_the_air, thrown, &"pebble", who.eid)


func _pane_before(from: Vector2) -> SimPart:
	var best: SimPart = null
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p == null or p.material_id != "glass" or p.generation > 0:
			continue
		var half: Vector2 = (p.spec["size"] as Vector2) * 0.5
		var off: Vector2 = p.pos_m() - from
		if off.x > 0.0 or absf(off.y) > half.y or half.x > half.y:
			continue
		if best == null or p.position.x > best.position.x:
			best = p
	return best


# --------------------------------------------------------------- the sheds ---
## Share of a bang that gets to somebody. Three walls of every shed are a yard
## thick, so that it goes off politely.
func shelter(center: Vector2, b: SimBody) -> float:
	if _thick.is_empty():
		return 1.0
	if b is SimPart and (b as SimPart).tag == &"thick":
		return THICK
	for w: SimPart in _thick:
		if not is_instance_valid(w) or w.gone:
			continue
		var to_wall: Transform2D = w.transform.affine_inverse()
		var half: Vector2 = (w.spec["size"] as Vector2) * 0.5 * Units.PX_PER_M
		if _crosses(to_wall * center, to_wall * b.position, half):
			return SHELTERED
	return 1.0


## Does the segment p-q pass through a box of half size `h` round the origin?
static func _crosses(p: Vector2, q: Vector2, h: Vector2) -> bool:
	var t0: float = 0.0
	var t1: float = 1.0
	var d: Vector2 = q - p
	for i: int in 2:
		if absf(d[i]) < 0.001:
			if absf(p[i]) > h[i]:
				return false
			continue
		var a: float = (-h[i] - p[i]) / d[i]
		var b: float = (h[i] - p[i]) / d[i]
		t0 = maxf(t0, minf(a, b))
		t1 = minf(t1, maxf(a, b))
	return t0 < t1


# ---------------------------------------------------------- who did that ---
## The ribbon a royal's exit has earned, or nothing.
func credit(by: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if magnet != null and magnet.to_blame(by):
		out.append(&"magnetic_personality")
	if hammer != null and hammer.to_blame():
		out.append(&"under_the_hammer")
	if by == &"bronze":
		out.append(&"cast_in_bronze")
	if dragon != null and dragon.to_blame(by):
		out.append(&"own_medicine")
	if dough != null and dough.to_blame():
		out.append(&"well_risen")
	return out
