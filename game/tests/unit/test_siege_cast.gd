# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## Everybody can move and talk: every animation the stage asks for exists, and
## every line of dialogue has its recording.

const VOICES: String = "res://art/audio/voices/%s_%s.ogg"


func _person(look: String) -> Person:
	var p := Person.new()
	add_child_autofree(p)
	p.setup(look, 1)
	return p


func test_every_clip_the_stage_asks_for_exists() -> void:
	var p: Person = _person("wendel")
	var re := RegEx.create_from_string('(?:play|_perform|_do_king)\\(\\s*"([A-Za-z_-]+)"')
	var asked: Dictionary = {}
	for f: String in DirAccess.get_files_at("res://stage"):
		if f.ends_with(".gd"):
			for m: RegExMatch in re.search_all(FileAccess.get_file_as_string("res://stage/" + f)):
				asked[m.get_string(1)] = f
	assert_gt(asked.size(), 6)
	for clip: String in asked:
		assert_true(p.player.has_animation(clip), "%s (%s)" % [clip, asked[clip]])


func test_every_character_has_its_moods() -> void:
	for mood: StringName in [&"calm", &"alert", &"panic", &"hurt", &"beaten", &"joy"]:
		assert_true(Person.MOODS.has(mood), str(mood))
	for look: String in ["grumbold", "squire", "wendel", "hortensia", "pumble", "knight"]:
		var p: Person = _person(look)
		for mood: StringName in Person.MOODS:
			p.set_mood(mood)
			p.show_frame(0.1)
		assert_not_null(p.skeleton, look)


func test_every_line_is_recorded() -> void:
	var n: int = 0
	for who: String in Data.lines["lines"]:
		for topic: String in Data.lines["lines"][who]:
			for l: String in Data.lines["lines"][who][topic]:
				n += 1
				var path: String = VOICES % [who, l.md5_text().left(10)]
				assert_true(ResourceLoader.exists(path), "%s: %s" % [who, l])
	assert_gt(n, 60)


func test_every_grievance_is_recorded() -> void:
	for f: String in DirAccess.get_files_at("res://data/castles"):
		if not f.ends_with(".json"):
			continue
		var c: CastleData = CastleData.load_file("res://data/castles/" + f)
		for l: String in c.grievance:
			assert_true(ResourceLoader.exists(VOICES % ["king", l.md5_text().left(10)]), l)
