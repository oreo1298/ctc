# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Scorekeeper
extends RefCounted
## Points, and the stylish things worth calling out as they happen.
## Watches the simulation's own events, so a replay scores the same.

## style -> points
const STYLES: Dictionary[StringName, int] = {
	&"special_delivery": 400,
	&"dropped_on": 900,
	&"saved_by_the_bell": 1200,
	&"let_there_be_light": 1200,
	&"swimming_lesson": 800,
	&"boom": 600,
	&"chain_reaction": 500,
	&"two_birds": 1500,
	&"full_house": 3000,
	&"clean_cut": 500,
	&"open_plan": 700,
	&"goat_unharmed": 1000,
	&"free_range": 600,
	&"rubble": 1500,
	&"one_shot": 2500,
	&"load_bearing": 900,
	&"bottoms_up": 1000,
	&"self_raising": 1200,
	&"found_wanting": 1200,
	&"topping_out": 1500,
	&"grist": 1200,
	&"downed_tools": 700,
	&"no_returns": 1200,
	&"wind_assisted": 800,
	&"family_tree": 1200,
	&"fireworks": 1000,
	&"sunburn": 1200,
	&"down_to_earth": 1000,
	&"defrosted": 1000,
	&"pointed_remark": 1200,
	&"broke_the_ice": 1200,
	&"all_downhill": 1200,
	&"spoke_up": 1200,
	&"woke_the_lodger": 1000,
	&"off_with_my_head": 1200,
	&"last_word": 1500,
	&"slight_list": 1000,
	&"not_fooled": 1500,
	&"high_water": 1200,
	&"excuse_me": 1200,
	&"sinking_feeling": 1200,
	&"on_the_hour": 1200,
	&"burial_at_sea": 1200,
	&"shaken_off": 1200,
	&"one_for_the_glazier": 1200,
	&"let_him_who": 800,
	&"sunk_in_the_middle": 1000,
	&"well_risen": 1000,
	&"magnetic_personality": 1200,
	&"nobody_on_the_pump": 1200,
	&"under_the_hammer": 1200,
	&"cast_in_bronze": 1200,
	&"wrong_way_round": 1200,
	&"own_medicine": 1500,
	&"out_of_puff": 1000,
	&"thunderstruck": 1200,
	&"fifty_two_pickup": 1500,
	&"up_in_the_world": 1200,
	&"down_in_the_world": 800,
	&"first_class_post": 1200,
	&"return_to_sender": 800,
	&"last_straw": 1200,
	&"time_stood_still": 1200,
	&"pruned": 1200,
	&"standing_room_only": 1000,
}
## What everything else rests on.
const LOAD_BEARING: Array[StringName] = [&"keystone", &"flyer", &"prop", &"chock"]
## Pieces of castle a single shot has to bring down to be worth a ribbon.
const OPEN_PLAN: int = 24
const DROPPABLE: Array[StringName] = [
	&"bell",
	&"chandelier",
	&"cage",
	&"portcullis",
	&"drawbridge",
	&"bathtub",
	&"bed",
	&"cask",
	&"pan",
	&"hung_stone",
	&"sails",
	&"millstone",
	&"tail_stone",
	&"gold_cap",
	&"dome",
]

## Ancestors one shot has to topple before it counts as the whole family.
const FAMILY: int = 3

## Blocks of ice one shot has to melt.
const THAW: int = 7
## Floes that have to go adrift together.
const STRETCH: int = 4
## Metres a house on runners has to travel.
const JOURNEY: float = 3.0

## Metres a house has to slide before anybody mentions it.
const SLIP: float = 0.5

var points: int = 0
var styles: Array[StringName] = []
## Royals out during the current shot, bangs, and pieces broken.
var _royals: int = 0
var _bangs: int = 0
var _broken: int = 0
var _open_plan: bool = false
## This shot came off an awning, or was let go in a gust.
var _bounced: bool = false
## Stone relatives still upright when it was let go.
var _upright: Array[SimPart] = []
## What a house on sand stands on, and where that was.
var _raft: SimPart = null
var _raft_at: Vector2 = Vector2.ZERO
var _gusty: bool = false
## The house on runners, and where it was.
var _sledge: SimPart = null
var _sledge_at: Vector2 = Vector2.ZERO
## What has been called out during this shot. Nobody needs telling twice.
var _called: Dictionary[StringName, bool] = {}

var _sim: Simulation


func _init(sim: Simulation) -> void:
	_sim = sim


func new_shot() -> void:
	_royals = 0
	_bangs = 0
	_broken = 0
	_open_plan = false
	_bounced = false
	_gusty = _sim.castle.gust_at(_sim.tick) > 0.5
	_called.clear()
	_upright.clear()
	_raft = null
	_sledge = null
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p != null and p.tag == &"raft" and p.generation == 0:
			_raft = p
			_raft_at = p.position
		if p != null and p.tag == &"sledge" and p.generation == 0:
			_sledge = p
			_sledge_at = p.position
		if p != null and p.tag == &"ancestor" and p.generation == 0 and absf(p.rotation) < 0.15:
			_upright.append(p)


func _fallen() -> int:
	var n: int = 0
	for p: SimPart in _upright:
		if not is_instance_valid(p) or p.gone or absf(p.rotation) > 0.3:
			n += 1
	return n


## A house on sand has gone somewhere since this shot was let go.
func _slipped() -> bool:
	return (
		is_instance_valid(_raft)
		and not _raft.gone
		and _raft.position.distance_to(_raft_at) > SLIP * Units.PX_PER_M
	)


func bounced(by: SimBody) -> void:
	# What drops onto an awning after hitting the wall is only rubble.
	var shot := by as SimShot
	_bounced = _bounced or (shot != null and not shot.impacted)


## Called every tick: what a shot does to a house on runners takes a while.
func watch() -> void:
	if (
		_sledge != null
		and is_instance_valid(_sledge)
		and not _sledge.gone
		and _sledge_at.x - _sledge.position.x > JOURNEY * Units.PX_PER_M
	):
		award(&"all_downhill", _sledge.pos_m())
		_sledge = null


func thawed(blocks: int, at: Vector2) -> void:
	if blocks >= THAW:
		award(&"defrosted", at)


func adrift(floes: int, at: Vector2) -> void:
	if floes >= STRETCH:
		award(&"broke_the_ice", at)


func award(style: StringName, at: Vector2) -> void:
	var pts: int = int(STYLES.get(style, 0))
	points += pts
	if _called.has(style):
		return
	_called[style] = true
	styles.append(style)
	_sim.emit(&"style", {"what": style, "points": pts, "p": at})


func part_broken(part: SimPart) -> void:
	points += Scoring.block_points(int(part.mat.get("points", 50)), part.area_m2)
	if part.generation > 0:
		return
	if part.tag in LOAD_BEARING and _sim.shots_fired > 0:
		award(&"load_bearing", part.pos_m())
	_broken += 1
	if _broken >= OPEN_PLAN and not _open_plan:
		_open_plan = true
		award(&"open_plan", part.pos_m())


func bang(at: Vector2) -> void:
	_bangs += 1
	if _bangs == 2:
		award(&"chain_reaction", at)


func link_cut(how: StringName, at: Vector2) -> void:
	if how == &"shot":
		award(&"clean_cut", at)


func actor_out(actor: SimActor, by: StringName) -> void:
	var at: Vector2 = actor.pos_m()
	if actor.is_friend:
		if actor.freed:
			award(&"free_range", at)
		else:
			points -= 1500
		return
	points += 1000 if actor.is_target else 250
	if actor.kind == "mason":
		award(&"downed_tools", at)
	if not actor.is_target:
		return
	_royals += 1
	match _culprit(actor, by):
		&"bell":
			award(&"saved_by_the_bell", at)
		&"chandelier":
			award(&"let_there_be_light", at)
		&"cask":
			award(&"bottoms_up", at)
		&"pan":
			award(&"found_wanting", at)
		&"hung_stone":
			award(&"topping_out", at)
		&"sails", &"millstone":
			award(&"grist", at)
		&"flour":
			award(&"self_raising", at)
		&"water":
			award(&"swimming_lesson", at)
		&"bog":
			award(&"sinking_feeling", at)
		&"powder", &"keg":
			award(&"boom", at)
		&"boulder", &"iron", &"scatter", &"chain", &"firepot", &"frost", &"void":
			if _gusty:
				award(&"wind_assisted", at)
			else:
				award(&"special_delivery", at)
		&"icicle":
			award(&"pointed_remark", at)
		&"rocket":
			award(&"fireworks", at)
		&"mirror":
			award(&"sunburn", at)
		_:
			if by in DROPPABLE:
				award(&"dropped_on", at)
	if _bounced:
		award(&"no_returns", at)
	if _fallen() >= FAMILY:
		award(&"family_tree", at)
	if _slipped():
		award(&"down_to_earth", at)
	if _sim.marsh != null:
		_wet_feet(actor, at)
	if _sim.cinder != null:
		for s: StringName in _sim.cinder.credit(by):
			award(s, at)
	if _sim.heights != null:
		for s: StringName in _sim.heights.credit(actor, by):
			award(s, at)
	if _royals == 2:
		award(&"two_birds", at)
	elif _royals == 3 and &"full_house" not in styles:
		award(&"full_house", at)


## The bell pushes a floor in front of it, and the floor does the hitting. The
## bell still gets the credit: that is what everybody saw.
func _culprit(actor: SimActor, by: StringName) -> StringName:
	if by not in [&"wood", &"stone", &"fall", &"iron", &"masonry"]:
		return by
	for id: int in _sim.bodies:
		var p := _sim.bodies[id] as SimPart
		if p == null or p.tag not in DROPPABLE:
			continue
		# A splinter of a cask came down the hill as much as the cask did.
		var whole: Dictionary = p.spec.get("whole", {})
		var from: Vector2 = Units.to_px(whole["pos"]) if whole.has("pos") else p.home
		# Casks bring the house down from the outside.
		var near: float = 520.0 if p.tag == &"cask" else 260.0
		if (
			p.position.y - from.y > 180.0
			and p.position.distance_to(actor.position) < near + p.reach
		):
			return p.tag
	return by


## The fen had a hand in it.
func _wet_feet(actor: SimActor, at: Vector2) -> void:
	if _sim.marsh.was_tossed(actor.eid):
		award(&"on_the_hour", at)
	if _sim.marsh.was_holed(at):
		award(&"burial_at_sea", at)
	if _sim.marsh.was_shaken():
		award(&"shaken_off", at)


func finish(shots: int, friends_ok: bool, had_friends: bool, wrecked: float) -> void:
	var at := Vector2.ZERO
	if had_friends and friends_ok:
		award(&"goat_unharmed", at)
	if wrecked >= 0.75:
		award(&"rubble", at)
	if _sim.marsh != null and _sim.marsh.saw_through():
		award(&"not_fooled", at)
	if shots == 1:
		award(&"one_shot", at)
