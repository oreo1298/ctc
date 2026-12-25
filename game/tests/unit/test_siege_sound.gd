# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## A sound that is asked for by a name nobody recorded is simply not heard, and
## nobody hears about it either. So: every name in the source is on file.

const SOURCES: Array[String] = ["res://siege", "res://stage", "res://sound", "res://ui"]


func _calls(what: String) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	var call := RegEx.create_from_string(what + "\\(\\s*([^,)]*)")
	# Not the names it compares with, or looks things up by.
	var other := RegEx.create_from_string('== &?"[a-z_]*"|\\["[a-z_]*"\\]|\\.get\\("[a-z_]*"')
	var word := RegEx.create_from_string('"([a-z_0-9]+)"( \\+)?')
	for dir: String in SOURCES:
		for f: String in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var text: String = FileAccess.get_file_as_string(dir.path_join(f))
			for c: RegExMatch in call.search_all(text):
				for w: RegExMatch in word.search_all(other.sub(c.get_string(1), "", true)):
					out[w.get_string(1) + ("*" if w.get_string(2) != "" else "")] = f
	return out


func test_every_sound_that_is_called_for_was_recorded() -> void:
	var names: Dictionary[String, String] = _calls("foley\\.play")
	names.merge(_calls("foley\\.bed"))
	assert_gt(names.size(), 90)
	assert_true(names.has("thunder"))
	for n: String in names:
		if n.ends_with("*"):
			for size: String in ["small", "medium", "large"]:
				if not (n == "ui_*"):
					assert_true(Foley.has(n.trim_suffix("*") + size), n + size)
		else:
			assert_true(Foley.has(n), "%s, wanted by %s" % [n, names[n]])


func test_every_look_has_air_and_every_realm_a_band() -> void:
	for f: String in DirAccess.get_files_at("res://data/looks"):
		var look: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string("res://data/looks/" + f)
		)
		assert_true(Foley.has(str(look.get("air", "meadow"))), f)
	for r: Dictionary in Campaign.realms():
		for stem: String in Band.STEMS:
			assert_true(
				ResourceLoader.exists(
					"res://art/audio/music/%s/%s.ogg" % [r.get("tunes", "greenmantle"), stem]
				),
				"%s: %s" % [r["id"], stem]
			)
