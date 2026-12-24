# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The rules the 2.0 code is built on. The simulation knows nothing about how it
## looks, and the picture and the sound only ever read the timeline.


static func _classes_in(dir: String) -> PackedStringArray:
	var out := PackedStringArray()
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			for l: String in FileAccess.get_file_as_string(dir.path_join(f)).split("\n"):
				if l.begins_with("class_name "):
					out.append(l.trim_prefix("class_name ").strip_edges())
	return out


## Lines of `dir` that mention one of `names`, comments aside.
func _mentions(dir: String, names: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	var re := RegEx.create_from_string("\\b(%s)\\b" % "|".join(names))
	for f: String in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var n: int = 0
		for l: String in FileAccess.get_file_as_string(dir.path_join(f)).split("\n"):
			n += 1
			var code: String = l.get_slice("#", 0)
			if re.search(code) != null:
				out.append("%s:%d %s" % [f, n, l.strip_edges()])
	return out


func test_the_simulation_draws_nothing() -> void:
	var names: PackedStringArray = _classes_in("res://stage")
	names.append_array(_classes_in("res://siege"))
	names.append_array(_classes_in("res://sound"))
	names.append_array(_classes_in("res://ui"))
	names.append_array(
		["Node3D", "Camera3D", "MeshInstance3D", "Sprite2D", "AudioStreamPlayer", "Sfx", "Settings"]
	)
	var found: PackedStringArray = _mentions("res://sim", names)
	assert_eq(found.size(), 0, "\n".join(found))


func test_the_stage_only_reads_the_timeline() -> void:
	var found: PackedStringArray = _mentions("res://stage", _classes_in("res://sim"))
	assert_eq(found.size(), 0, "\n".join(found))
	found = _mentions("res://sound", _classes_in("res://sim"))
	assert_eq(found.size(), 0, "\n".join(found))


func test_rules_use_no_unseeded_chance() -> void:
	var found: PackedStringArray = _mentions(
		"res://sim", ["randf", "randi", "randfn", "randomize", "Time"]
	)
	var bad := PackedStringArray()
	for l: String in found:
		if not l.contains("rng."):
			bad.append(l)
	assert_eq(bad.size(), 0, "\n".join(bad))
