# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Heights
extends RefCounted
## What the top of the world adds to a siege. A castle asks for it with a
## "heights" entry (docs/LEVEL_FORMAT.md):
##   lightning  strikes the highest thing standing after every shot (Thunder)
##   cards      parts tagged "card" are counted when they come down
##   pruning    limbs, and who was sitting on them
##   ceiling    metres up at which somebody has left
##   post       pipes that deliver whatever gets into them (TubePost)
##   roost      something large on the roof that collects stones (Roost)
##   clock      people who come out when it strikes (CuckooClock)
##   mother     nobody lies about in her house (Mother)

## Cards one shot has to bring down to be worth a ribbon.
const PICKUP: int = 12
## A card this far (px) or this much (radians) out of place is down.
const SLID: float = 60.0
const FLAT: float = 0.35
## Metres above the ceiling at which a part is no longer our business.
const GONE: float = 22.0
## Ticks after a limb has gone during which whoever falls can thank it.
const LATELY: int = 260

var thunder: Thunder = null
var post: TubePost = null
var roost: Roost = null
var clock: CuckooClock = null
var mother: Mother = null

var _sim: Simulation
var _rules: Dictionary = {}
## Ids, because a card that is gone is really gone.
var _cards: Array[int] = []
var _card_at: Vector2 = Vector2.ZERO
var _pruned_at: int = -100000


func _init(sim: Simulation) -> void:
	_sim = sim
	_rules = sim.castle.heights


## Everything but the people is there.
func built() -> void:
	if _rules.has("post"):
		post = TubePost.new(_sim, _rules["post"])
	if _rules.has("roost"):
		roost = Roost.new(_sim, _rules["roost"])
	if _rules.has("clock"):
		clock = CuckooClock.new(_sim, _rules["clock"])


## So are the people, and everything has settled.
func trim() -> void:
	if _rules.has("lightning"):
		thunder = Thunder.new(_sim, _rules["lightning"])
	if _rules.has("mother"):
		mother = Mother.new(_sim, _rules["mother"])
	if clock != null:
		clock.trim()


# ------------------------------------------------------------------ hooks ---
func new_shot() -> void:
	_cards.clear()
	if not _rules.has("cards"):
		return
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p != null and p.tag == &"card" and p.generation == 0 and not _is_down(p):
			_cards.append(id)
			_card_at = Units.to_m(p.home)


func _is_down(p: SimPart) -> bool:
	if p == null or p.gone:
		return true
	var was: float = Units.rot_to_godot(float(p.spec.get("rot", 0.0)))
	return p.position.distance_to(p.home) > SLID or absf(angle_difference(p.rotation, was)) > FLAT


## Somebody has it and has not put it down yet.
func busy() -> bool:
	return roost != null and roost.busy()


func shot_over() -> void:
	if _sim.won:
		return
	if thunder != null:
		thunder.shot_over()
	if mother != null:
		mother.shot_over()


func broke(p: SimPart) -> void:
	if p.tag == &"limb":
		_pruned_at = _sim.tick


func actor_out(a: SimActor) -> void:
	if mother != null:
		mother.fallen(a)


func tick() -> void:
	if clock != null:
		for id: int in _sim.bodies:
			_sim.bodies[id].carry = Vector2.ZERO
		clock.tick()
	if _sim.warming_up():
		return
	if thunder != null:
		thunder.tick()
	if post != null:
		post.tick()
	if roost != null:
		roost.tick()
	if mother != null:
		mother.tick()
	if _rules.has("ceiling"):
		_tick_ceiling(float(_rules["ceiling"]))
	if not _cards.is_empty() and _sim.tick % 10 == 0:
		_count_cards()


func _count_cards() -> void:
	var down: int = 0
	for id: int in _cards:
		if _is_down(_sim.bodies.get(id) as SimPart):
			down += 1
	if down >= PICKUP:
		_sim.score.award(&"fifty_two_pickup", _card_at)
		_cards.clear()


## Up and away. Nobody has thought about how to come down again.
func _tick_ceiling(top: float) -> void:
	for id: int in _sim.bodies.keys():
		var b: SimBody = _sim.bodies.get(id)
		if b == null or b.gone:
			continue
		var y: float = b.pos_m().y
		if b is SimActor and y > top:
			(b as SimActor).go_out(&"sky")
		elif b is SimPart and y > top + GONE:
			_sim.remove_body(b, &"gone")


# ---------------------------------------------------------- who did that ---
## The ribbon a royal's exit has earned, or nothing.
func credit(a: SimActor, by: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	match by:
		&"lightning":
			out.append(&"thunderstruck")
		&"sky":
			out.append(&"up_in_the_world")
		&"clouds":
			out.append(&"down_in_the_world")
	if post != null and post.to_blame():
		out.append(&"first_class_post")
	if roost != null and roost.to_blame():
		out.append(&"last_straw")
	if clock != null and clock.caught_out(a):
		out.append(&"time_stood_still")
	if _sim.tick - _pruned_at < LATELY:
		out.append(&"pruned")
	return out
