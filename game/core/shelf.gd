# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Shelf
extends RefCounted
## The player's own castles: one plan each, in user://castles (on Linux
## ~/.local/share/siegefall/castles). Writes are atomic, so a crash never
## leaves half a castle behind. Castles of the classic editor are still in
## user://levels; they are listed too, and stay as they are when one is
## taken down and put on the drawing board.

const DIR: String = "user://castles"
const OLD_DIR: String = "user://levels"
const MOST_BYTES: int = 1048576

## Tests point this somewhere else.
static var root: String = ""


static func folder() -> String:
	return root if not root.is_empty() else DIR


static func old_folder() -> String:
	return root.path_join("old") if not root.is_empty() else OLD_DIR


static func path_of(id: String) -> String:
	return folder().path_join(CastlePlan.slug(id) + ".json")


## An id that no castle on the shelf has yet.
static func new_id() -> String:
	var stem: String = "castle-%d" % int(Time.get_unix_time_from_system())
	var id: String = stem
	var n: int = 2
	while FileAccess.file_exists(path_of(id)):
		id = "%s-%d" % [stem, n]
		n += 1
	return id


## Everything on it, latest first: [{"path", "id", "name", "changed", "rooms",
## "people", "par", "old"}].
static func list() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for old: bool in [false, true]:
		var dir: String = old_folder() if old else folder()
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f: String in d.get_files():
			if not f.ends_with(".json"):
				continue
			var path: String = dir.path_join(f)
			var plan: Dictionary = read(path)["plan"]
			if plan.is_empty():
				continue
			(
				out
				. append(
					{
						"path": path,
						"id": plan["id"],
						"name": plan["name"],
						"changed": FileAccess.get_modified_time(path),
						"rooms": (plan["rooms"] as Array).size(),
						"people": (plan["people"] as Array).size(),
						"par": plan.get("par", {}),
						"old": old,
					}
				)
			)
	out.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool: return int(a["changed"]) > int(b["changed"])
	)
	return out


static func save(plan: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(folder())
	return write(path_of(str(plan["id"])), plan)


static func throw_away(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Works for user:// and for any place chosen in a file dialog.
static func write(path: String, plan: Dictionary) -> bool:
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(plan, "  ") + "\n")
	f.close()
	return DirAccess.rename_absolute(tmp, path) == OK


## {"plan": Dictionary, "error": String}. Takes classic levels too.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return _no(I18n.tr_noop("File not found."))
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return _no(I18n.tr_noop("That file can't be opened."))
	if f.get_length() > MOST_BYTES:
		return _no(I18n.tr_noop("That file is too large to be a castle."))
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	var plan: Dictionary = {}
	if parsed is Dictionary:
		if str((parsed as Dictionary).get("format", "")) == "level":
			plan = OldPlan.convert(parsed)
		else:
			plan = CastlePlan.clean(parsed)
	if plan.is_empty():
		return _no(I18n.tr_noop("That file isn't a Siegefall castle."))
	return {"plan": plan, "error": ""}


static func _no(why: String) -> Dictionary:
	return {"plan": {}, "error": why}


## Keep somebody else's castle, under an id of its own so that it never
## replaces one of the player's.
static func adopt(plan: Dictionary) -> Dictionary:
	var p: Dictionary = plan.duplicate(true)
	p["id"] = new_id()
	save(p)
	return p
