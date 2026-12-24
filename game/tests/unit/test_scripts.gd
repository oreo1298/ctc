# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## Importing a project does not compile it. A script nobody loads in the other
## tests can be broken for good without anyone hearing about it, so: load all.


func test_every_script_compiles() -> void:
	var seen: int = 0
	var todo: Array[String] = ["res://"]
	while not todo.is_empty():
		var dir: String = todo.pop_back()
		if dir.begins_with("res://addons") or dir.begins_with("res://."):
			continue
		for d: String in DirAccess.get_directories_at(dir):
			todo.append(dir.path_join(d))
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var s := load(dir.path_join(f)) as GDScript
			seen += 1
			assert_true(s != null and s.can_instantiate() or _is_abstract(s), dir.path_join(f))
	assert_gt(seen, 100)


func _is_abstract(s: GDScript) -> bool:
	return s != null and s.is_abstract()
