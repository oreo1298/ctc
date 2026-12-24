# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The order of the war, and what is left behind.


func _save(done: Array) -> SaveGame:
	var s := SaveGame.new()
	for id: String in done:
		s.record_castle(id, {"medal": "none", "shots": 40, "score": 1})
	return s


func test_every_castle_on_the_map_exists_once() -> void:
	var all: PackedStringArray = Campaign.order()
	assert_gt(all.size(), 7)
	var seen: Dictionary = {}
	for id: String in all:
		assert_false(seen.has(id), id + " twice")
		seen[id] = true
		var c: CastleData = CastleData.load_file("res://data/castles/%s.json" % id)
		assert_true(c.is_valid(), id)
		assert_eq(c.realm, str(Campaign.realm_of(id)["id"]))


func test_no_two_castles_share_a_hook_or_a_name() -> void:
	var hooks: Dictionary = {}
	var names: Dictionary = {}
	for id: String in Campaign.order():
		var c: CastleData = CastleData.load_file("res://data/castles/%s.json" % id)
		assert_ne(c.hook, "")
		hooks[c.hook] = true
		names[c.name] = true
	assert_eq(hooks.size(), Campaign.order().size())
	assert_eq(names.size(), Campaign.order().size())


func test_a_fresh_war_starts_with_one_castle() -> void:
	var s := _save([])
	var open: int = 0
	for id: String in Campaign.order():
		open += int(Campaign.is_open(id, s))
	assert_eq(open, 1)
	assert_eq(Campaign.next_up(s), Campaign.order()[0])


func test_finishing_opens_the_next_whatever_the_medal() -> void:
	var all: PackedStringArray = Campaign.order()
	for i: int in all.size() - 1:
		var s := _save(Array(all.slice(0, i + 1)))
		assert_eq(s.castles[all[i]]["medal"], "none")
		assert_true(Campaign.is_open(all[i + 1], s), all[i + 1])
		assert_eq(Campaign.next_up(s), all[i + 1])
	assert_true(Campaign.finished(_save(Array(all))))
	assert_eq(Campaign.after(all[all.size() - 1]), "")


func test_unknown_castles_stay_shut() -> void:
	assert_false(Campaign.is_open("castle-of-nowhere", _save([])))


func test_wreckage_survives_a_round_trip() -> void:
	var c: CastleData = CastleData.load_file("res://data/castles/short-weight-mill.json")
	var was: Array[Dictionary] = Ruin.standing(c)
	assert_gt(was.size(), c.parts.size(), "the sails are two pieces")
	Ruin.keep("test-ruin", was)
	var now: Array[Dictionary] = Ruin.recall("test-ruin")
	assert_eq(now.size(), was.size())
	assert_almost_eq((now[5]["p"] as Vector2).x, (was[5]["p"] as Vector2).x, 0.006)
	assert_eq((now[5]["o"] as PackedVector2Array).size(), was[5]["o"].size())
	DirAccess.remove_absolute(Ruin.path("test-ruin"))
	assert_eq(Ruin.recall("test-ruin").size(), 0)


func test_a_spoilt_ruin_is_ignored() -> void:
	DirAccess.make_dir_recursive_absolute(Ruin.FOLDER)
	var f := FileAccess.open(Ruin.path("test-spoilt"), FileAccess.WRITE)
	f.store_string('{"format":1,"pieces":[["stone",1,"x"],7,[],["stone",1,1,0,0,1,0,0,1,0,1,1e9]]}')
	f.close()
	assert_eq(Ruin.recall("test-spoilt").size(), 0)
	DirAccess.remove_absolute(Ruin.path("test-spoilt"))


func test_a_guessed_ruin_is_lower_than_the_castle() -> void:
	for id: String in Campaign.order():
		var c: CastleData = CastleData.load_file("res://data/castles/%s.json" % id)
		var top := func(a: Array[Dictionary]) -> float:
			return a.map(func(p: Dictionary) -> float: return p["p"].y - c.ground_y(p["p"].x)).max()
		assert_lt(top.call(Ruin.guess(c)), top.call(Ruin.standing(c)) * 0.7, id)
