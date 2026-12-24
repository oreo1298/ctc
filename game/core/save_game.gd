# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SaveGame
extends RefCounted
## Versioned save data with step-by-step migrations (docs/classic/DESIGN.md §8.7).
## Pure data + JSON (de)serialisation; file IO lives in the Game autoload.

const FORMAT_SUFFIX: String = "-save"
const VERSION: int = 2

## 2.0 castles: id -> {"medal", "best_shots", "best_score", "styles"}.
var castles: Dictionary = {}
## The classic campaign, kept as a record of its own:
## level id -> {"medal": String, "best_shots": int, "best_score": int}
var levels: Dictionary = {}
## Ammo ids the player has unlocked (also derivable from levels; cached).
var unlocked_ammo: PackedStringArray = PackedStringArray(["boulder"])
var last_level: String = ""
## What was paid for in the workshop, and what the trebuchet wears: slot -> id
## (Workshop knows what they are).
var bought: Array[String] = []
var fitted: Dictionary = {}


static func format_name() -> String:
	return (
		str(ProjectSettings.get_setting("application/config/custom_user_dir_name", "game"))
		+ FORMAT_SUFFIX
	)


func to_dict() -> Dictionary:
	return {
		"format": format_name(),
		"version": VERSION,
		"castles": castles,
		"levels": levels,
		"unlocked_ammo": Array(unlocked_ammo),
		"last_level": last_level,
		"bought": bought,
		"fitted": fitted,
	}


## Parse any supported version. Unknown or corrupt input yields a fresh save
## and a message in `errs` (the caller keeps a backup of the bad file).
static func from_dict(d: Dictionary, errs: PackedStringArray) -> SaveGame:
	var s := SaveGame.new()
	var migrated: Dictionary = migrate(d, errs)
	if not errs.is_empty():
		return s
	var lv: Variant = migrated.get("levels", {})
	if lv is Dictionary:
		for k: Variant in lv:
			var e: Variant = (lv as Dictionary)[k]
			if e is Dictionary:
				var ed: Dictionary = e
				s.levels[str(k)] = {
					"medal": str(ed.get("medal", "none")),
					"best_shots": int(ed.get("best_shots", 0)),
					"best_score": int(ed.get("best_score", 0)),
				}
	var cs: Variant = migrated.get("castles", {})
	if cs is Dictionary:
		for k: Variant in cs:
			var e: Variant = (cs as Dictionary)[k]
			if e is Dictionary:
				var ed: Dictionary = e
				var st: Variant = ed.get("styles", [])
				s.castles[str(k)] = {
					"medal": str(ed.get("medal", "none")),
					"best_shots": int(ed.get("best_shots", 0)),
					"best_score": int(ed.get("best_score", 0)),
					"styles": st if st is Array else [],
				}
	var ua: Variant = migrated.get("unlocked_ammo", ["boulder"])
	if ua is Array:
		s.unlocked_ammo = PackedStringArray(ua as Array)
	if not s.unlocked_ammo.has("boulder"):
		s.unlocked_ammo.append("boulder")
	s.last_level = str(migrated.get("last_level", ""))
	var bt: Variant = migrated.get("bought", [])
	if bt is Array:
		for b: Variant in bt:
			if b is String and not b in s.bought:
				s.bought.append(b)
	var ft: Variant = migrated.get("fitted", {})
	if ft is Dictionary:
		for k: Variant in ft:
			if (ft as Dictionary)[k] is String:
				s.fitted[str(k)] = (ft as Dictionary)[k]
	return s


## Bring an older save up to VERSION. Each step is a pure function v -> v+1.
static func migrate(d: Dictionary, errs: PackedStringArray) -> Dictionary:
	var v: int = int(d.get("version", 0))
	if v < 1:
		errs.append("not a save file")
		return d
	if v > VERSION:
		errs.append("save is from a newer version of the game (v%d > v%d)" % [v, VERSION])
		return d
	var out: Dictionary = d.duplicate(true)
	while v < VERSION:
		if v == 1:
			# 2.0 has castles of its own; the old levels stay as they are.
			out["castles"] = {}
		v += 1
	out["version"] = VERSION
	return out


## Record a win; returns true if anything improved.
func record_win(level_id: String, shots: int, medal: Scoring.Medal, score: int) -> bool:
	var prev: Dictionary = levels.get(level_id, {})
	var prev_medal: Scoring.Medal = Scoring.medal_from_key(str(prev.get("medal", "none")))
	var prev_shots: int = int(prev.get("best_shots", 0))
	var improved: bool = prev.is_empty()
	var entry: Dictionary = {
		"medal": Scoring.medal_key(prev_medal),
		"best_shots": prev_shots,
		"best_score": int(prev.get("best_score", 0)),
	}
	if Scoring.better(medal, prev_medal) or prev.is_empty():
		entry["medal"] = Scoring.medal_key(medal)
		improved = true
	if prev_shots == 0 or shots < prev_shots:
		entry["best_shots"] = shots
		improved = true
	if score > int(entry["best_score"]):
		entry["best_score"] = score
		improved = true
	levels[level_id] = entry
	return improved


## Keep the best of each; true if the score is a new record.
func record_castle(id: String, result: Dictionary) -> bool:
	var had: Dictionary = castles.get(id, {})
	var styles: Array = (had.get("styles", []) as Array).duplicate()
	for st: Variant in result.get("styles", []):
		if not str(st) in styles:
			styles.append(str(st))
	var medal_now: Scoring.Medal = Scoring.medal_from_key(str(result.get("medal", "none")))
	var medal_had: Scoring.Medal = Scoring.medal_from_key(str(had.get("medal", "none")))
	var shots: int = int(result.get("shots", 0))
	var best_shots: int = int(had.get("best_shots", 0))
	var better: bool = int(result.get("score", 0)) > int(had.get("best_score", -1))
	castles[id] = {
		"medal": Scoring.medal_key(maxi(medal_now, medal_had) as Scoring.Medal),
		"best_shots": shots if best_shots == 0 else mini(shots, best_shots),
		"best_score": maxi(int(result.get("score", 0)), int(had.get("best_score", 0))),
		"styles": styles,
	}
	return better


func is_completed(level_id: String) -> bool:
	return levels.has(level_id)


func medal(level_id: String) -> Scoring.Medal:
	var e: Dictionary = levels.get(level_id, {})
	return Scoring.medal_from_key(str(e.get("medal", "none")))
