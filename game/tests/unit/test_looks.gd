# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## Looks change what a castle looks like and nothing else.


func after_each() -> void:
	Data.set_look("")


func test_every_look_loads_and_leaves_no_trace() -> void:
	var before: String = JSON.stringify(Data.stage)
	var engine: String = JSON.stringify(Data.engine)
	assert_eq(Data.looks()[0], "", "the storybook look comes first")
	assert_eq(Data.looks().size(), 5)
	for id: String in Data.looks():
		Data.set_look(id)
		assert_eq(Data.look_id, id)
		assert_eq(JSON.stringify(Data.engine), engine, "%s leaves the trebuchet alone" % id)
		if id != "":
			assert_ne(JSON.stringify(Data.stage), before, "%s changes the picture" % id)
			assert_ne(str(Data.look["name"]), "")
	Data.set_look("")
	assert_eq(JSON.stringify(Data.stage), before, "the storybook look is put back exactly")


func test_a_look_that_does_not_exist_is_the_storybook_one() -> void:
	Data.set_look("no-such-look")
	assert_eq(Data.look_id, "")
	assert_true(Data.look.is_empty())
