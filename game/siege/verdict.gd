# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Verdict
extends RefCounted
## Turns a finished siege into something worth reading.

# In order of how remarkable it is: the first that is true goes at the top of
# the dispatch.
# translated
const HEADLINES: Dictionary = {
	&"one_shot": "One stone. One. Tell everybody.",
	&"up_in_the_world": "House leaves",
	&"thunderstruck": "King blames weather. Weather declines to comment",
	&"fifty_two_pickup": "House of cards folds",
	&"return_to_sender": "Parcel returned to King, unopened",
	&"first_class_post": "Delivered by hand, to the desk, with regrets",
	&"last_straw": "Stork gives notice",
	&"time_stood_still": "Time of defeat uncertain",
	&"standing_room_only": "Relatives asked to stand up straight",
	&"pruned": "Family tree cut back, hard",
	&"down_in_the_world": "House comes down in the world",
	&"topping_out": "Construction is now complete",
	&"self_raising": "A light and even rise",
	&"found_wanting": "A fair and balanced victory",
	&"bottoms_up": "Drinks are on the house. So is the cellar",
	&"family_tree": "The family tree has been pruned",
	&"sunburn": "Too much sun, say doctors",
	&"no_returns": "Goods returned, forcefully",
	&"fireworks": "The display was much admired from a distance",
	&"last_word": "Outlived, outlasted and outthrown: Grandmother",
	&"woke_the_lodger": "Tenant complains of noise",
	&"off_with_my_head": "King loses head, takes it well",
	&"spoke_up": "Snow follows raised voices",
	&"broke_the_ice": "The ice has been broken. Conversation has not improved",
	&"all_downhill": "House moves, with contents",
	&"own_medicine": "Dragon returns stone, warmer",
	&"let_him_who": "Stone thrown in glass house. By the owner",
	&"cast_in_bronze": "Bell poured early, and in the wrong room",
	&"under_the_hammer": "House goes under the hammer",
	&"well_risen": "Bakery outgrown by its bread",
	&"nobody_on_the_pump": "Fire, at last, given a free hand",
	&"magnetic_personality": "Family irons out its differences",
	&"wrong_way_round": "Thin wall found to be facing the house",
	&"out_of_puff": "Dragon stops for breath, and stops",
	&"shaken_off": "Tenants leave as island departs",
	&"burial_at_sea": "Funeral goes ahead, then down",
	&"on_the_hour": "Bath taken. It has not been brought back",
	&"excuse_me": "It was the cellar",
	&"high_water": "The lake is back, and is staying",
	&"sinking_feeling": "Property goes down again",
	&"not_fooled": "King sees through several relatives",
	&"slight_list": "House leans towards surrender",
	&"defrosted": "A thaw, against all expectations",
	&"full_house": "All of them at once!",
	&"saved_by_the_bell": "Rung out of his own tower",
	&"let_there_be_light": "Lights out at dinner",
}


static func sum_up(castle: CastleData, sim: Simulation) -> Dictionary:
	var deeds: Array[Dictionary] = []
	var seen: Dictionary = {}
	for s: StringName in sim.score.styles:
		var pts: int = int(Scorekeeper.STYLES.get(s, 0))
		if seen.has(s):
			var d: Dictionary = seen[s]
			d["points"] = int(d["points"]) + pts
			d["n"] = int(d["n"]) + 1
		else:
			var d: Dictionary = {
				"what": s, "text": SiegeHud.STYLE_NAMES.get(s, ""), "points": pts, "n": 1
			}
			seen[s] = d
			deeds.append(d)
	deeds.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool: return int(a["points"]) > int(b["points"])
	)
	deeds = deeds.slice(0, 5)
	var medal: Scoring.Medal = Scoring.medal_for(sim.shots_fired, castle.par)
	return {
		"shots": sim.shots_fired,
		"medal": Scoring.medal_key(medal),
		"score": Scoring.final_score(sim.score.points, sim.shots_fired, castle.par),
		"wrecked": sim.wrecked(),
		"deeds": deeds,
		"styles": sim.score.styles.map(func(s: StringName) -> String: return str(s)),
		"headline": _headline(sim, medal),
		"code": ReplayCode.encode(castle.id, sim.journal),
	}


## The first line of the dispatch: the most remarkable thing that is true.
static func _headline(sim: Simulation, medal: Scoring.Medal) -> String:
	var st: Array[StringName] = sim.score.styles
	for what: StringName in HEADLINES:
		if what in st:
			return HEADLINES[what]
	if sim.wrecked() > 0.75:
		return I18n.tr_noop("There used to be a castle here")
	match medal:
		Scoring.Medal.GOLD:
			return I18n.tr_noop("A crown, neatly recovered")
		Scoring.Medal.SILVER:
			return I18n.tr_noop("The crown is home")
		Scoring.Medal.BRONZE:
			return I18n.tr_noop("We got there")
	return I18n.tr_noop("It was a long siege")
