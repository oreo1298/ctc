# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name OldPlan
extends RefCounted
## Castles of the classic game, put on the new drawing board: every block
## where it was, in the material it was, looking as such a thing looks now.
## Kings and queens have become relatives; they always were.

## Who takes the places of the kings, the queens and the hostages.
const KINGS: Array[String] = [
	"odo",
	"edwin",
	"tobias",
	"wendel",
	"barnaby",
	"humphrey",
	"leopold",
	"ragnar",
	"pieter",
	"gethin"
]
const QUEENS: Array[String] = [
	"sybil", "agnes", "griselda", "prudence", "constance", "ottilie", "sigrun", "griet", "dilys"
]
## The classic game's skies have no name here; its realms do.
const SKIES: Dictionary = {
	"greenmantle": "gloom",
	"saffron": "dust",
	"frostfang": "frost",
	"mirefen": "fog",
	"cinderreach": "embers",
	"skyreach": "tempest",
}

## How far up from the soles the classic game put the middle of somebody.
const HALF: Dictionary = {"king": 0.55, "queen": 0.55, "knight": 0.575, "hostage": 0.5}


## A classic level (docs/LEVEL_FORMAT.md §2) as a clean plan.
static func convert(lv: Dictionary) -> Dictionary:
	var treb: Dictionary = lv.get("trebuchet", {}) if lv.get("trebuchet") is Dictionary else {}
	var origin := Vector2(CastlePlan._f(treb.get("x")), CastlePlan._f(treb.get("y")))
	var out: Dictionary = CastlePlan.fresh(str(lv.get("id", "")))
	out["name"] = lv.get("name")
	out["lines"] = [lv.get("grievance")]
	out["wind"] = lv.get("wind")
	out["look"] = SKIES.get(str(lv.get("realm", "")), "gloom")
	if out["look"] == "tempest":
		# There is solid ground under all of them.
		out["look"] = "gloom"
	out["ground"] = _ground(lv, origin)
	out["pieces"] = []
	for b: Variant in CastlePlan._list(lv.get("blocks")):
		if b is Dictionary:
			out["pieces"].append(_block(b, origin))
	out["people"] = []
	var kings: int = 0
	var queens: int = 0
	var goat: bool = false
	for e: Variant in CastlePlan._list(lv.get("enemies")):
		if not e is Dictionary:
			continue
		var type: String = str((e as Dictionary).get("type", "king"))
		var at: Vector2 = CastlePlan._v((e as Dictionary).get("pos")) - origin
		# The classic game measured people from the middle.
		at.y -= float(HALF.get(type, 0.55))
		var who: String = "knight"
		match type:
			"king":
				who = KINGS[kings % KINGS.size()]
				kings += 1
			"queen":
				who = QUEENS[queens % QUEENS.size()]
				queens += 1
			"hostage":
				if goat:
					continue
				who = "goat"
				goat = true
		out["people"].append(
			{
				"who": who,
				"at": [at.x, at.y],
				"role": "stand",
				"flip": (e as Dictionary).get("flip", false)
			}
		)
	var tight: Dictionary = {"boulder": -1}
	for id: String in ["iron", "scatter", "keg", "firepot", "chain", "frost"]:
		tight[id] = 1
	out["supply"] = tight
	var par: Variant = lv.get("par")
	if par is Dictionary:
		out["par"] = {"gold": (par as Dictionary).get("gold")}
	return CastlePlan.clean(out)


static func _block(b: Dictionary, origin: Vector2) -> Dictionary:
	var at: Vector2 = CastlePlan._v(b.get("pos")) - origin
	var shape: String = str(b.get("shape", "rect"))
	var size: Vector2 = CastlePlan._v(b.get("size"))
	if shape == "circle":
		size = Vector2.ONE * CastlePlan._f(b.get("radius", 0.5)) * 2.0
	var out: Dictionary = {
		"kind": CastlePlan.OLD,
		"of": str(b.get("material", "wood")),
		"shape": shape,
		"at": [at.x, at.y],
		"size": [size.x, size.y],
		"rot": b.get("rot", 0.0),
		"nailed": b.get("static", false),
	}
	if shape == "poly":
		var pts: Array = CastlePlan._list(b.get("points"))
		out["points"] = pts
		var r := Rect2()
		for i: int in pts.size():
			var v: Vector2 = CastlePlan._v(pts[i])
			r = Rect2(v, Vector2.ZERO) if i == 0 else r.expand(v)
		out["size"] = [r.size.x, r.size.y]
	return out


## The highest of its hills, as one line.
static func _ground(lv: Dictionary, origin: Vector2) -> Array:
	var hills: Array[PackedVector2Array] = []
	var xs: Array[float] = []
	for t: Variant in CastlePlan._list(lv.get("terrain")):
		if not t is Dictionary:
			continue
		var line := PackedVector2Array()
		for p: Variant in CastlePlan._list((t as Dictionary).get("points")):
			var v: Vector2 = CastlePlan._v(p) - origin
			line.append(v)
			if v.x > CastlePlan.FREE_FROM + 0.3 and v.x < 88.0:
				xs.append(v.x)
		if line.size() >= 2:
			hills.append(line)
	xs.append_array([CastlePlan.FREE_FROM + 1.0, 84.0])
	xs.sort()
	var out: Array = []
	var last: float = -INF
	for x: float in xs:
		if x - last < 0.12:
			continue
		var y: float = -INF
		for h: PackedVector2Array in hills:
			if x >= h[0].x - 0.01 and x <= h[-1].x + 0.01:
				y = maxf(y, CastlePlan.height_at(h, x))
		out.append([x, y if is_finite(y) else CastlePlan.LOWEST])
		last = x
	return out
