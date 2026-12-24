# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## Trophies, groats and what the trebuchet wears.

const YARD: PackedScene = preload("res://siege/yard.tscn")

var _was: SaveGame


func before_each() -> void:
	_was = Game.save
	Game.save = SaveGame.new()


func after_each() -> void:
	Game.save = _was


func _win(id: String, medal: String = "gold", styles: Array = []) -> void:
	Game.save.record_castle(id, {"medal": medal, "shots": 2, "score": 100, "styles": styles})


func test_every_castle_gives_up_one_trophy_and_it_has_a_place() -> void:
	var slots: Array = Workshop.slots().map(func(s: Dictionary) -> String: return str(s["id"]))
	var seen: Dictionary = {}
	for i: Dictionary in Workshop.items():
		assert_false(seen.has(i["id"]), "%s is there twice" % i["id"])
		seen[i["id"]] = true
		assert_has(slots, str(i["slot"]))
		if i.has("from"):
			assert_has(Campaign.order(), str(i["from"]))
	for id: String in Campaign.order():
		assert_false(Workshop.trophy_of(id).is_empty(), "%s has no trophy" % id)


func test_playing_again_never_pays_twice() -> void:
	_win("toll-bridge", "silver")
	var once: int = Workshop.earned(Game.save)
	assert_gt(once, 0)
	for k: int in 5:
		_win("toll-bridge", "bronze")
	assert_eq(Workshop.earned(Game.save), once, "a worse result changes nothing")
	_win("toll-bridge", "gold")
	var better: int = Workshop.earned(Game.save)
	assert_gt(better, once, "a better one pays the difference")
	_win("toll-bridge", "gold")
	assert_eq(Workshop.earned(Game.save), better)


func test_buying_costs_groats_once_and_fits_the_thing() -> void:
	assert_false(Workshop.buy(Game.save, "tarred"), "nobody lends the King money")
	_win("toll-bridge")
	var had: int = Workshop.purse(Game.save)
	assert_true(Workshop.buy(Game.save, "tarred"))
	assert_eq(Workshop.purse(Game.save), had - int(Workshop.item("tarred")["price"]))
	assert_eq(Workshop.fitted(Game.save).get("timber"), "tarred")
	assert_false(Workshop.buy(Game.save, "tarred"), "it is already ours")
	assert_false(Workshop.buy(Game.save, "beer-tub"), "trophies are not for sale")


func test_a_trophy_can_only_be_worn_once_it_is_won() -> void:
	Workshop.fit(Game.save, "beer-tub")
	assert_eq(Workshop.fitted(Game.save), {})
	_win("barnabys-brewery", "none")
	Workshop.fit(Game.save, "beer-tub")
	assert_eq(Workshop.fitted(Game.save), {"weight": "beer-tub"}, "medals have no say in it")
	Workshop.take_off(Game.save, "weight")
	assert_eq(Workshop.fitted(Game.save), {})


## One gold everywhere without any style buys most of the yard; everything in
## it must be within reach of somebody who plays each castle well once.
func test_the_whole_yard_is_affordable_without_grinding() -> void:
	var styles: Array = []
	for k: int in 6:
		styles.append("style-%d" % k)
	for id: String in Campaign.order():
		_win(id, "gold", styles)
	var all: int = 0
	for i: Dictionary in Workshop.items():
		all += int(i.get("price", 0))
	assert_gte(Workshop.earned(Game.save), int(all * 0.7))


func test_the_workshop_survives_a_save_and_a_broken_one() -> void:
	_win("toll-bridge")
	Workshop.buy(Game.save, "tarred")
	Workshop.fit(Game.save, "toll-board")
	var text: String = JSON.stringify(Game.save.to_dict())
	var back: SaveGame = SaveGame.from_dict(JSON.parse_string(text), PackedStringArray())
	assert_eq(Workshop.fitted(back), {"timber": "tarred", "banner": "toll-board"})
	assert_eq(Workshop.purse(back), Workshop.purse(Game.save))
	var odd: Dictionary = JSON.parse_string(text)
	odd["bought"] = ["tarred", "tarred", 7, "no-such-thing"]
	odd["fitted"] = {"timber": "no-such-thing", "banner": 3, "top": "tarred"}
	back = SaveGame.from_dict(odd, PackedStringArray())
	assert_eq(Workshop.fitted(back), {})
	assert_eq(Workshop.spent(back), int(Workshop.item("tarred")["price"]))


func test_improvements_help_the_crew_and_nobody_else() -> void:
	assert_eq(Workshop.effect(Game.save, "rewind", 1.0), 1.0)
	Game.save.bought.append("goose-grease")
	Game.save.bought.append("better-chalk")
	assert_almost_eq(Workshop.effect(Game.save, "rewind", 1.0), 0.5, 0.001)
	assert_almost_eq(Workshop.effect(Game.save, "chalk", 0.0), 0.12, 0.001)
	# The engine that throws knows nothing about any of it.
	for path: String in ["res://sim/simulation.gd", "res://core/trebuchet_model.gd"]:
		assert_false(FileAccess.get_file_as_string(path).contains("Workshop"), path)


func test_the_engine_can_wear_everything() -> void:
	var e := EngineView.new()
	add_child_autofree(e)
	e.setup(TrebuchetModel.from_dict(Data.engine))
	for i: Dictionary in Workshop.items():
		e.dress({str(i["slot"]): str(i["id"])})
		for k: int in 5:
			e.pose(k / 4.0)
		e.show_frame(0.016, true)
	assert_true(is_instance_valid(e))


func test_shopping_in_the_yard() -> void:
	_win("toll-bridge")
	var y: Yard = YARD.instantiate()
	add_child_autofree(y)
	var card: YardCard = y._card
	card.changed.disconnect(y._on_changed)
	card.open("timber")
	card.pick("tarred")
	assert_eq(y._wear.get("timber"), "tarred", "tried on before it is paid for")
	assert_eq(Workshop.fitted(Game.save), {})
	card._do()
	assert_eq(Workshop.fitted(Game.save).get("timber"), "tarred")
	card.pick("")
	card._do()
	assert_eq(Workshop.fitted(Game.save), {})
	assert_true(Workshop.owns(Game.save, "tarred"), "still ours, just not on")
