# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Winter
extends RefCounted
## What the cold adds to a siege: icicles that let go when something is struck
## nearby, snow that listens, a lake that only holds while it is in one piece,
## balls that grow as they roll, and a grandmother who throws back. The bear
## has a file of its own (SimBeast).
##
## A castle asks for it with a "winter" entry (docs/LEVEL_FORMAT.md):
##   quiet  how much noise the snow above puts up with
##   snow   [x0, x1] where whatever rolls gets bigger
##   slick  [x0, x1] where the ground is sheet ice
##   reply  the engine on the other side

## How loud it is to strike this: what the hit rings on. Everything else is
## as loud as stone.
const RING: Dictionary = {
	&"ground": 0.3,
	&"thatch": 0.15,
	&"snow": 0.1,
	&"packed": 0.1,
	&"sand": 0.1,
	&"cloth": 0.1,
	&"wood": 0.8,
	&"glass": 1.0,
	&"iron": 1.5,
}
## Grip of a slope that has been polished by eleven winters.
const SLICK: float = 0.03
## Whoever strikes this wants to be heard, however softly it was done.
const GONG: float = 0.8
## A block going to pieces, on the same scale.
const CRASH: float = 0.04
## Momentum (kg m/s) of a blow as loud as a powder keg.
const LOUD_NS: float = 90000.0
## An icicle hears this far (m), and this much further for a loud noise.
const NEAR: float = 2.2
const FAR: float = 5.0
## Ticks a tremor takes over a metre of ceiling.
const TREMOR: float = 3.5
## Share of its strength an ice floe loses when the next one breaks.
const CRACK: float = 0.4
## A ball gains this much radius for every metre it rolls, up to BIGGEST.
const GROW: float = 0.05
const BIGGEST: float = 1.9
## The engine on the other side: how high it throws (m above the higher end),
## how near is near enough, and how long it takes to dig ours out.
const LOB: float = 9.0
const ON_US: float = 2.5
const DIG_TICKS: int = 900

## Noise so far; 1 is all the snow will stand.
var heard: float = 0.0
var replies: int = 0
## Pieces of ice melted away since the last shot was let go.
var melted: int = 0
var beast: SimBeast = null

var _sim: Simulation
var _rules: Dictionary = {}
var _icicles: Array[SimPart] = []
## Icicle id -> tick at which it comes down.
var _due: Dictionary[int, int] = {}
var _lake: Array[SimPart] = []
## Floes the last crack has run into. They feel it a tick later.
var _cracks: Array[SimPart] = []
var _balls: Array[SimPart] = []
var _cornice: SimPart = null
## It has heard enough.
var _break_lip: bool = false
var _reply_at: int = -1
## She could still answer when this shot was let go.
var _answering: bool = false
var _buried_until: int = -1
var _thrown: SimThrown = null
var _rng := RandomNumberGenerator.new()


func _init(sim: Simulation) -> void:
	_sim = sim
	_rules = sim.castle.winter
	_rng.seed = hash("winter:" + sim.castle.id)


func built() -> void:
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p == null:
			continue
		match p.tag:
			&"icicle":
				_icicles.append(p)
			&"lake":
				_lake.append(p)
			&"snowball":
				_balls.append(p)
			&"cornice":
				_cornice = p
	_lake.sort_custom(func(a: SimPart, b: SimPart) -> bool: return a.position.x < b.position.x)


# ----------------------------------------------------------------- noise ---
## A stone has struck something.
func struck(at_m: Vector2, momentum: float, on: StringName, tag: StringName) -> void:
	var loud: float = clampf(momentum / LOUD_NS, 0.0, 0.7) * float(RING.get(on, 1.0))
	hear(at_m, GONG if tag == &"gong" else loud)


func hear(at_m: Vector2, loud: float) -> void:
	if _sim.warming_up():
		return
	for p: SimPart in _icicles:
		if not is_instance_valid(p) or p.gone or p.held.is_empty() or _due.has(p.eid):
			continue
		var far: float = p.pos_m().distance_to(at_m)
		if far < NEAR + FAR * loud:
			_due[p.eid] = _sim.tick + 4 + roundi(far * TREMOR) + _rng.randi_range(0, 9)
	if beast != null:
		beast.hear(at_m, loud)
	_rumble(at_m, loud)


## What the snow makes of it.
func _rumble(at_m: Vector2, loud: float) -> void:
	if not _rules.has("quiet") or _cornice == null or not is_instance_valid(_cornice):
		return
	heard += loud / float(_rules["quiet"])
	_sim.emit(&"hush", {"n": minf(heard, 1.0), "p": _cornice.pos_m(), "by": at_m})
	if heard >= 1.0:
		_break_lip = true


# ------------------------------------------------------------------ tick ---
func tick() -> void:
	for id: int in _due.keys():
		if _sim.tick < _due[id]:
			continue
		_due.erase(id)
		var p := _sim.bodies.get(id) as SimPart
		if p != null and not p.held.is_empty():
			p.let_go()
			_sim.emit(&"loose", {"id": id, "p": p.pos_m()})
	if _break_lip:
		_break_lip = false
		var lip: SimPart = _cornice
		_cornice = null
		if is_instance_valid(lip) and not lip.gone:
			_sim.score.award(&"spoke_up", lip.pos_m())
			lip.break_apart()
	var cracks: Array[SimPart] = _cracks
	_cracks = []
	for p: SimPart in cracks:
		if is_instance_valid(p) and not p.gone:
			p.damage(p.max_hp * CRACK)
	_roll()
	_answer()


## Falling masonry is not quiet either. And a floe stands as long as it is
## joined to one of the banks.
func broke(p: SimPart) -> void:
	_rumble(p.pos_m(), CRASH * float(RING.get(StringName(p.material_id), 1.0)))
	var at: int = _lake.find(p)
	if at < 0:
		return
	for k: int in [at - 1, at + 1]:
		if k >= 0 and k < _lake.size() and _whole(k):
			_cracks.append(_lake[k])
	var left: int = 0
	while left < _lake.size() and _whole(left) and left != at:
		left += 1
	var right: int = _lake.size() - 1
	while right >= 0 and _whole(right) and right != at:
		right -= 1
	var off: int = 0
	for k: int in range(left + 1, right):
		if _whole(k) and not _lake[k].held.is_empty():
			_lake[k].let_go()
			off += 1
	if off > 0:
		_sim.emit(&"adrift", {"n": off, "p": p.pos_m()})
		_sim.score.adrift(off, p.pos_m())


func _whole(k: int) -> bool:
	return is_instance_valid(_lake[k]) and not _lake[k].gone


func has_lake() -> bool:
	return not _lake.is_empty()


# ----------------------------------------------------------------- rolls ---
func _roll() -> void:
	if not _rules.has("snow"):
		return
	var from: float = float(_rules["snow"][0])
	var to: float = float(_rules["snow"][1])
	for p: SimPart in _balls:
		if is_instance_valid(p) and not p.gone and not p.freeze:
			_pick_up(p, from, to)
	for s: SimShot in _sim.live_shots():
		if s.shape == "circle" and s.impacted and not s.done:
			_pick_up(s, from, to)


func _pick_up(b: SimBody, from: float, to: float) -> void:
	var at: Vector2 = b.pos_m()
	if at.x < from or at.x > to or absf(b.angular_velocity) < 0.6:
		return
	var r: float = b.ball_radius()
	if r <= 0.0 or r >= BIGGEST or at.y - r > _sim.castle.ground_y(at.x) + 0.25:
		return
	b.swell(absf(b.angular_velocity) * r / Units.TICKS_PER_SECOND * GROW)


# -------------------------------------------------------------- the reply ---
## Our shot is over. Hers is next.
func shot_over() -> void:
	if _rules.has("reply") and _reply_at < 0 and _thrown == null and answers():
		_reply_at = _sim.tick + int(_rules["reply"].get("after", 150))
		_sim.emit(&"winding", {"n": replies + 1, "t": _reply_at - _sim.tick})


func new_shot() -> void:
	melted = 0
	_answering = _rules.has("reply") and answers()


## A block of ice has become a puddle.
func thaw(at_m: Vector2) -> void:
	melted += 1
	_sim.score.thawed(melted, at_m)


## Her engine is whole and there is somebody to work it.
func answers() -> bool:
	if _sim.won:
		return false
	var frame: SimPart = _sim.part_named(str(_rules["reply"]["frame"]))
	if frame == null or frame.position.distance_to(frame.home) > 60.0:
		return false
	for a: SimActor in _sim.actors:
		if a.actor_name == str(_rules["reply"]["by"]):
			return not a.is_out()
	return false


func _answer() -> void:
	if _answering and not _sim.won and not answers():
		_answering = false
		_reply_at = -1
		_sim.score.award(&"last_word", _sim.part_place(str(_rules["reply"]["frame"])))
	if _reply_at >= 0 and _sim.tick >= _reply_at:
		_reply_at = -1
		if answers():
			_throw()
	if _thrown != null and _thrown.landed:
		var hit: bool = absf(_thrown.pos_m().x - _sim.castle.trebuchet.x) < ON_US
		if hit:
			_buried_until = _sim.tick + DIG_TICKS
		_sim.emit(
			&"thud", {"id": _thrown.eid, "p": _thrown.pos_m(), "hit": hit, "r": _thrown.radius_m}
		)
		_sim.remove_body(_thrown, &"splat")
		_thrown = null


func _throw() -> void:
	var rule: Dictionary = _rules["reply"]
	var off: Array = rule.get("aim", [0.0])
	var miss: float = float(off[mini(replies, off.size() - 1)])
	replies += 1
	var from: Vector2 = Units.vec2(rule["from"])
	var x: float = _sim.castle.trebuchet.x + miss
	var to := Vector2(x, _sim.castle.ground_y(x))
	_thrown = SimThrown.new()
	_thrown.aim(from, to, maxf(from.y, to.y) + LOB, float(rule.get("radius", 0.7)))
	_sim.add_thrown(_thrown, replies)


## Snowed in: there is digging to do before there is any winding.
func buried() -> bool:
	return _sim.tick < _buried_until
