# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## A castle somebody drew themselves, besieged like any other.

var siege: Siege


func before_each() -> void:
	Shelf.root = "user://test_own"
	_wipe()
	Game.cli.erase("no-save")
	Game.replay = {}
	Game.plan = CastlePlan.clean(CastlePlan.example("mine"))
	Game.plan_from = "board"
	Game.castle_id = "mine"
	Game.seen_intro = "mine"
	siege = (load("res://siege/siege.tscn") as PackedScene).instantiate()
	add_child_autofree(siege)
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.READY, 6.0)


func after_each() -> void:
	Game.plan = {}
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	_wipe()
	Shelf.root = ""


func _wipe() -> void:
	for c: Dictionary in Shelf.list():
		Shelf.throw_away(str(c["path"]))


func _knock_down() -> void:
	siege.tap()
	await wait_seconds(0.9)
	siege.tap()
	await wait_until(func() -> bool: return siege.sim.shots_fired == 1, 2.0)
	for a: SimActor in siege.sim.actors:
		if a.is_target and not a.is_out():
			a.go_out(&"boulder")
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.WON, 8.0)
	for k: int in 6:
		if siege.phase == Siege.Phase.RESULT:
			break
		await wait_seconds(1.0)
		siege.tap()


func test_the_king_always_has_a_reason() -> void:
	assert_eq(siege.castle.name, "My Castle")
	assert_false(siege.castle.grievance.is_empty())
	assert_ne(siege.castle.verdict, "")


func test_winning_gives_it_medals() -> void:
	var before: int = Game.save.castles.size()
	await _knock_down()
	assert_eq(siege.phase, Siege.Phase.RESULT)
	assert_eq(int(Game.plan["par"]["gold"]), 1)
	assert_eq(int(Shelf.list()[0]["par"]["gold"]), 1, "and it is written down")
	assert_eq(Game.save.castles.size(), before, "but it is not the campaign's")
	assert_false(siege._result.has("code"), "nobody else could watch it")


func test_somebody_elses_castle_keeps_its_medals() -> void:
	Game.plan_from = "title"
	Game.plan["par"] = CastlePlan.par_from(4)
	await _knock_down()
	assert_eq(int(Game.plan["par"]["gold"]), 4)
	assert_eq(Shelf.list().size(), 0)
