# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Campaign
extends RefCounted
## Which castle comes after which (data/campaign.json). Finishing a castle
## always opens the next; medals never do.

const PATH: String = "res://data/campaign.json"

static var _realms: Array = []


static func realms() -> Array:
	if _realms.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			_realms = (d as Dictionary).get("realms", [])
	return _realms


static func order() -> PackedStringArray:
	var out := PackedStringArray()
	for r: Dictionary in realms():
		for c: Dictionary in r["castles"]:
			out.append(str(c["id"]))
	return out


static func realm_of(castle: String) -> Dictionary:
	for r: Dictionary in realms():
		for c: Dictionary in r["castles"]:
			if str(c["id"]) == castle:
				return r
	return {}


static func realm(id: String) -> Dictionary:
	for r: Dictionary in realms():
		if str(r["id"]) == id:
			return r
	return {}


static func after(castle: String) -> String:
	var all: PackedStringArray = order()
	var i: int = all.find(castle)
	return all[i + 1] if i >= 0 and i + 1 < all.size() else ""


static func is_open(castle: String, save: SaveGame) -> bool:
	var all: PackedStringArray = order()
	var i: int = all.find(castle)
	if i <= 0 or save.castles.has(castle) or save.castles.has(all[i - 1]):
		return i >= 0
	# Whoever had reached a realm in the classic game may start there.
	var r: Dictionary = realm_of(castle)
	return str(r["castles"][0]["id"]) == castle and _reached(str(r["id"]), save)


## The first castle still standing that may be besieged, or the last one.
static func next_up(save: SaveGame) -> String:
	var all: PackedStringArray = order()
	for id: String in all:
		if not save.castles.has(id) and is_open(id, save):
			return id
	return all[all.size() - 1] if not all.is_empty() else ""


static func finished(save: SaveGame) -> bool:
	for id: String in order():
		if not save.castles.has(id):
			return false
	return true


## Whether its map may be unrolled.
static func reached(realm: String, save: SaveGame) -> bool:
	for r: Dictionary in realms():
		if str(r["id"]) == realm:
			return is_open(str(r["castles"][0]["id"]), save)
	return false


static func _reached(realm: String, save: SaveGame) -> bool:
	var before: Array = []
	for r: Dictionary in Data.realms:
		var levels: Array = r.get("levels", [])
		if str(r.get("id", "")) == realm:
			if not before.is_empty() and save.levels.has(str(before[before.size() - 1])):
				return true
			return levels.any(func(l: Variant) -> bool: return save.levels.has(str(l)))
		before = levels
	return false
