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
		return "One stone. One. Tell everybody."
	if &"full_house" in st:
		return "All of them at once!"
	if &"saved_by_the_bell" in st:
		return "Rung out of his own tower"
	if &"let_there_be_light" in st:
		return "Lights out at dinner"
	if sim.wrecked() > 0.75:
		return "There used to be a castle here"
	match medal:
		Scoring.Medal.GOLD:
			return "A crown, neatly recovered"
		Scoring.Medal.SILVER:
			return "The crown is home"
		Scoring.Medal.BRONZE:
			return "We got there"
	return "It was a long siege"
