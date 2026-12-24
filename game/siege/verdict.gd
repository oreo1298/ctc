# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Verdict
extends RefCounted
## Turns a finished siege into something worth reading.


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
	if &"one_shot" in st:
		return I18n.tr_noop("One stone. One. Tell everybody.")
	if &"topping_out" in st:
		return I18n.tr_noop("Construction is now complete")
	if &"self_raising" in st:
		return I18n.tr_noop("A light and even rise")
	if &"found_wanting" in st:
		return I18n.tr_noop("A fair and balanced victory")
	if &"bottoms_up" in st:
		return I18n.tr_noop("Drinks are on the house. So is the cellar")
	if &"family_tree" in st:
		return I18n.tr_noop("The family tree has been pruned")
	if &"sunburn" in st:
		return I18n.tr_noop("Too much sun, say doctors")
	if &"no_returns" in st:
		return I18n.tr_noop("Goods returned, forcefully")
	if &"fireworks" in st:
		return I18n.tr_noop("The display was much admired from a distance")
	if &"last_word" in st:
		return I18n.tr_noop("Outlived, outlasted and outthrown: Grandmother")
	if &"woke_the_lodger" in st:
		return I18n.tr_noop("Tenant complains of noise")
	if &"off_with_my_head" in st:
		return I18n.tr_noop("King loses head, takes it well")
	if &"spoke_up" in st:
		return I18n.tr_noop("Snow follows raised voices")
	if &"broke_the_ice" in st:
		return I18n.tr_noop("The ice has been broken. Conversation has not improved")
	if &"all_downhill" in st:
		return I18n.tr_noop("House moves, with contents")
	if &"own_medicine" in st:
		return I18n.tr_noop("Dragon returns stone, warmer")
	if &"let_him_who" in st:
		return I18n.tr_noop("Stone thrown in glass house. By the owner")
	if &"cast_in_bronze" in st:
		return I18n.tr_noop("Bell poured early, and in the wrong room")
	if &"under_the_hammer" in st:
		return I18n.tr_noop("House goes under the hammer")
	if &"well_risen" in st:
		return I18n.tr_noop("Bakery outgrown by its bread")
	if &"nobody_on_the_pump" in st:
		return I18n.tr_noop("Fire, at last, given a free hand")
	if &"magnetic_personality" in st:
		return I18n.tr_noop("Family irons out its differences")
	if &"wrong_way_round" in st:
		return I18n.tr_noop("Thin wall found to be facing the house")
	if &"out_of_puff" in st:
		return I18n.tr_noop("Dragon stops for breath, and stops")
	if &"shaken_off" in st:
		return I18n.tr_noop("Tenants leave as island departs")
	if &"burial_at_sea" in st:
		return I18n.tr_noop("Funeral goes ahead, then down")
	if &"on_the_hour" in st:
		return I18n.tr_noop("Bath taken. It has not been brought back")
	if &"excuse_me" in st:
		return I18n.tr_noop("It was the cellar")
	if &"high_water" in st:
		return I18n.tr_noop("The lake is back, and is staying")
	if &"sinking_feeling" in st:
		return I18n.tr_noop("Property goes down again")
	if &"not_fooled" in st:
		return I18n.tr_noop("King sees through several relatives")
	if &"slight_list" in st:
		return I18n.tr_noop("House leans towards surrender")
	if &"defrosted" in st:
		return I18n.tr_noop("A thaw, against all expectations")
	if &"full_house" in st:
		return I18n.tr_noop("All of them at once!")
	if &"saved_by_the_bell" in st:
		return I18n.tr_noop("Rung out of his own tower")
	if &"let_there_be_light" in st:
		return I18n.tr_noop("Lights out at dinner")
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
