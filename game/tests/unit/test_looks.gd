# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## A castle's weather changes what it looks like and nothing else.


func after_each() -> void:
	Data.set_look(Data.FIRST_LOOK)


func test_every_look_loads_and_leaves_no_trace() -> void:
	var before: String = JSON.stringify(Data.stage)
	var engine: String = JSON.stringify(Data.engine)
	assert_eq(Data.look_id, Data.FIRST_LOOK)
	assert_gt(Data.looks().size(), 3)
	for id: String in Data.looks():
		Data.set_look(id)
		assert_eq(Data.look_id, id)
		assert_eq(JSON.stringify(Data.engine), engine, "%s leaves the trebuchet alone" % id)
		if id != Data.FIRST_LOOK:
			assert_ne(JSON.stringify(Data.stage), before, "%s changes the picture" % id)
		assert_ne(str(Data.look["name"]), "")
		for k: String in ["plate", "sun", "ambient", "haze", "horizon", "sky_tint"]:
			assert_has(Data.stage["light"], k, "%s has a %s" % [id, k])
	Data.set_look(Data.FIRST_LOOK)
	assert_eq(JSON.stringify(Data.stage), before, "the first look is put back exactly")


func test_every_castle_has_weather() -> void:
	for f: String in ResourceLoader.list_directory("res://data/castles"):
		var c: CastleData = CastleData.load_file("res://data/castles/" + f)
		assert_has(Data.looks(), c.look, "%s: %s" % [f, c.look])
