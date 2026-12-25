# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Catalogue
extends RefCounted
## What the drawing office has to offer (data/catalogue.json): walls, roofs,
## rooms, pieces, people and what they are doing.

const PATH: String = "res://data/catalogue.json"

static var _all: Dictionary = {}
static var _index: Dictionary = {}


## Everything in one section: "walls", "tops", "rooms", "pieces", "people",
## "roles", "sites" or "skies".
static func list(section: String) -> Array:
	_load()
	return _all.get(section, [])


static func find(section: String, id: String) -> Dictionary:
	_load()
	return (_index.get(section, {}) as Dictionary).get(id, {})


static func has(section: String, id: String) -> bool:
	return not find(section, id).is_empty()


static func ids(section: String) -> PackedStringArray:
	var out := PackedStringArray()
	for e: Dictionary in list(section):
		out.append(str(e["id"]))
	return out


## The first in a section, for when somebody asks for a thing we do not have.
static func or_first(section: String, id: String) -> String:
	return id if has(section, id) else str((list(section)[0] as Dictionary)["id"])


## Guards take their names in the order they were hired.
static func guard_name(n: int) -> String:
	_load()
	var names: Array = _all["guards"]
	return str(names[n % names.size()])


static func piece_size(e: Dictionary, key: String = "size") -> Vector2:
	return Units.vec2(e.get(key, e["size"]))


static func _load() -> void:
	if not _all.is_empty():
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		push_error("cannot read " + PATH)
		return
	_all = parsed
	for section: String in _all:
		if not _all[section] is Array:
			continue
		var by_id: Dictionary = {}
		for e: Variant in _all[section]:
			if e is Dictionary:
				by_id[str((e as Dictionary)["id"])] = e
		_index[section] = by_id
