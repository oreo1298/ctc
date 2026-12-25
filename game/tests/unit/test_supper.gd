# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The end of the campaign: every line, camera and stage direction in it
## exists, it gets to the end by itself, and nobody can be stuck in it.


func _supper() -> Supper:
	var s: Supper = load("res://siege/supper.tscn").instantiate()
	add_child_autofree(s)
	return s


func test_everything_in_the_play_exists() -> void:
	var s: Supper = _supper()
	var guests: Array = Supper.PARTY.map(func(p: Array) -> String: return p[0])
	var said: Dictionary = {}
	for b: Dictionary in Supper.PLAY:
		if b.has("shot"):
			assert_true(Supper.SHOTS.has(b["shot"]), str(b["shot"]))
		if b.has("do"):
			assert_true(s.has_method("_" + str(b["do"])), str(b["do"]))
		for m: String in ["mood", "face"]:
			if b.has(m):
				assert_true(Person.MOODS.has(b[m]), str(b[m]))
		if str(b.get("stare", "")) != "":
			assert_has(guests, b["stare"])
		if b.has("who"):
			var who: String = b["who"]
			var lines: Array = Data.lines["lines"][who]["supper"]
			assert_lt(int(b["n"]), lines.size(), who)
			assert_true(who in guests or who in ["king", "squire"], who)
			said["%s/%d" % [who, b["n"]]] = true
	# Nothing was written, recorded and then forgotten.
	for who: String in Data.lines["lines"]:
		for i: int in (Data.lines["lines"][who].get("supper", []) as Array).size():
			assert_true(said.has("%s/%d" % [who, i]), "%s/%d is never said" % [who, i])


func test_tapping_gets_to_the_end() -> void:
	var s: Supper = _supper()
	await wait_process_frames(3)
	var last: int = -1
	for i: int in 1500:
		assert_true(s.beat >= last, "goes forward")
		last = s.beat
		s.tap()
		await get_tree().process_frame
		if s.is_over():
			break
	assert_true(s.is_over(), "stuck at %d" % s.beat)
	assert_eq(s.beat, Supper.PLAY.size() - 1)


func test_only_the_king_came_in_a_crown() -> void:
	var s: Supper = _supper()
	for who: String in ["thyra", "mother", "wendel", "zenobia"]:
		assert_false(s.guest(who).part("Crown").visible, who)
	assert_true(s.guest("grumbold").part("Crown").visible)
