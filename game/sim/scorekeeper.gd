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
]

var points: int = 0
var styles: Array[StringName] = []
## Royals out during the current shot, bangs, and pieces broken.
var _royals: int = 0
var _bangs: int = 0
var _broken: int = 0
var _open_plan: bool = false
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
	_called.clear()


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
		&"powder", &"keg":
			award(&"boom", at)
		&"boulder", &"iron", &"scatter", &"chain", &"firepot", &"frost", &"void":
			award(&"special_delivery", at)
		_:
			if by in DROPPABLE:
				award(&"dropped_on", at)
	if _royals == 2:
		award(&"two_birds", at)
	elif _royals == 3:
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


func finish(shots: int, friends_ok: bool, had_friends: bool, wrecked: float) -> void:
	var at := Vector2.ZERO
	if had_friends and friends_ok:
		award(&"goat_unharmed", at)
	if wrecked >= 0.75:
		award(&"rubble", at)
	if shots == 1:
		award(&"one_shot", at)
