# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What Saffron Reach adds to the simulation: awnings, sand, gusts, rockets
## and mirrors.


func _castle(parts: Array, extra: Dictionary = {}) -> CastleData:
	var d: Dictionary = {
		"format": 2,
		"id": "yard",
		"trebuchet": [0, 0],
		"ground": [[-60, 0], [90, 0]],
		"supply": {"boulder": -1, "iron": -1, "firepot": -1},
		"parts": parts,
		"actors": [{"name": "Nobody", "kind": "royal", "pos": [60, 0]}],
	}
	d.merge(extra, true)
	var c: CastleData = CastleData.parse(d)
	assert_eq(c.errors, PackedStringArray())
	return c


func _sim(c: CastleData) -> Simulation:
	var s := Simulation.new()
	add_child_autofree(s)
	s.build(c)
	while s.warming_up():
		await get_tree().physics_frame
	return s


func _events(s: Simulation, kind: StringName) -> Array:
	return s.timeline.events.filter(func(e: Dictionary) -> bool: return e["k"] == kind)


func _awning() -> Array:
	return [
		{"id": "p0", "material": "wood", "pos": [28, 1.5], "size": [0.3, 3.0]},
		{"id": "p1", "material": "wood", "pos": [36, 1.5], "size": [0.3, 3.0]},
		{
			"id": "cloth",
			"material": "cloth",
			"pos": [32, 3.1],
			"size": [9, 0.12],
			"spring": 0.8,
			"held": ["p0", "p1"],
			"tough": 9
		},
	]


func _drop(s: Simulation, ammo: String, at: Vector2) -> SimShot:
	s.spawn_shot(Data.ammo_def(ammo), Units.to_px(at), Vector2(0, 900), 0.0, true)
	return s.bodies[s.bodies.keys()[-1]]


func test_an_awning_throws_a_boulder_back_and_iron_goes_through() -> void:
	var s: Simulation = await _sim(_castle(_awning()))
	var stone: SimShot = _drop(s, "boulder", Vector2(32, 9))
	var top: float = 0.0
	for k: int in 120:
		await get_tree().physics_frame
		if stone.bounces == 1:
			top = maxf(top, stone.pos_m().y)
	assert_gte(stone.bounces, 1)
	assert_gt(top, 6.0, "it comes back up")
	assert_false(stone.impacted and top == 0.0)
	s = await _sim(_castle(_awning()))
	var ball: SimShot = _drop(s, "iron", Vector2(32, 9))
	await wait_physics_frames(60)
	assert_eq(ball.bounces, 0)
	assert_null(s.part_named("cloth"), "torn")
	assert_lt(ball.pos_m().y, 2.0, "and through")


func test_an_awning_comes_down_with_its_pole() -> void:
	var s: Simulation = await _sim(_castle(_awning()))
	assert_true(s.part_named("cloth").freeze)
	s.part_named("p0").break_apart()
	await wait_physics_frames(5)
	assert_false(s.part_named("cloth").freeze)


func test_gusts_come_and_go_and_a_shot_keeps_its_own() -> void:
	var c: CastleData = _castle(_awning(), {"gusts": {"period": 4.0, "speed": -10, "calm": 0.5}})
	assert_eq(c.wind_at(10), 0.0)
	assert_almost_eq(c.wind_at(180), -10.0, 0.01)
	assert_almost_eq(c.wind_at(180 + 240 * 7), -10.0, 0.01, "every four seconds")
	var s: Simulation = await _sim(c)
	while s.tick < 179:
		await get_tree().physics_frame
	s.order_fire("boulder", 3, 0.62)
	await wait_physics_frames(3)
	var shot: SimShot = s.lead_shot()
	assert_almost_eq(shot.wind_accel, -3.5, 0.02)
	await wait_physics_frames(80)
	assert_almost_eq(shot.wind_accel, -3.5, 0.02, "still, though the gust is over")


func test_a_rocket_flies_where_it_points_and_then_goes_bang() -> void:
	var s: Simulation = await _sim(
		_castle(
			[
				{"id": "box", "material": "stone", "pos": [30, 0.5], "size": [2, 1]},
				{
					"id": "r",
					"material": "rocket",
					"pos": [30, 1.7],
					"size": [0.2, 1.2],
					"rot": -45,
					"held": ["box"]
				},
			]
		)
	)
	s.part_named("r").ignite()
	await wait_physics_frames(170)
	assert_eq(_events(s, &"rocket").size(), 1)
	var bangs: Array = _events(s, &"blast")
	assert_eq(bangs.size(), 1)
	var p: Vector2 = bangs[0]["p"]
	assert_gt(p.x, 34.0, "up and to the right")
	assert_gt(p.y, 5.0)


func test_a_mirror_lights_what_it_shines_on() -> void:
	var parts: Array = [
		{"id": "post", "material": "stone", "pos": [40, 2], "size": [1, 4], "static": true},
		{
			"id": "glass",
			"material": "iron",
			"pos": [40, 6],
			"size": [0.3, 3],
			"beam": true,
			"static": true
		},
		{"id": "straw", "material": "thatch", "pos": [30, 3.5], "size": [2, 7]},
	]
	var s: Simulation = await _sim(_castle(parts))
	await wait_physics_frames(70)
	assert_true(s.part_named("straw").burning)
	assert_false(s.dazzled())
	parts.pop_back()
	parts[1]["rot"] = 7
	s = await _sim(_castle(parts))
	await wait_physics_frames(20)
	assert_true(s.dazzled(), "nothing in the way: it finds the trebuchet")


func test_sand_runs_out_when_the_wall_goes() -> void:
	var c: CastleData = CastleData.load_file("res://data/castles/built-on-sand.json")
	var s: Simulation = await _sim(c)
	var raft: SimPart = s.part_named("raft")
	await wait_physics_frames(120)
	assert_lt(raft.position.distance_to(raft.home), 5.0, "it stands")
	for i: int in 5:
		s.part_named("wall_%d" % i).break_apart()
	await wait_physics_frames(500)
	raft = s.part_named("raft")
	assert_true(raft == null or raft.position.distance_to(raft.home) > 150.0, "and now it does not")


func test_royals_are_told_what_hit_them() -> void:
	var said: Dictionary[StringName, StringName] = {
		&"rocket": &"fireworks",
		&"mirror": &"sunburn",
		&"boulder": &"special_delivery",
	}
	for by: StringName in said:
		var s: Simulation = await _sim(_castle(_awning(), {"actors": [_royal()]}))
		s.actors[0].go_out(by)
		assert_has(s.score.styles, said[by], by)
	var bank: Simulation = await _sim(_castle(_awning(), {"actors": [_royal()]}))
	bank.score.new_shot()
	bank.score.bounced(_drop(bank, "boulder", Vector2(32, 9)))
	bank.actors[0].go_out(&"boulder")
	assert_has(bank.score.styles, &"no_returns")


func test_a_family_falls_together() -> void:
	var row: Array = []
	for k: int in 4:
		var one: Dictionary = {"id": "a%d" % k, "material": "stone", "tag": "ancestor"}
		one.merge({"pos": [30 + 3 * k, 1.5], "size": [0.8, 3]})
		row.append(one)
	var s: Simulation = await _sim(_castle(row, {"actors": [_royal()]}))
	s.score.new_shot()
	s.part_named("a0").break_apart()
	s.part_named("a1").break_apart()
	assert_eq(s.score._fallen(), 2)
	s.part_named("a2").rotation = 1.5
	s.actors[0].go_out(&"stone")
	assert_has(s.score.styles, &"family_tree")


func test_a_house_on_sand_is_said_to_have_moved() -> void:
	var raft: Dictionary = {"id": "r", "material": "wood", "tag": "raft", "pos": [30, 0.2]}
	raft["size"] = [6, 0.4]
	var s: Simulation = await _sim(_castle([raft], {"actors": [_royal()]}))
	s.score.new_shot()
	assert_false(s.score._slipped())
	s.part_named("r").position.x -= 90.0
	s.actors[0].go_out(&"stone")
	assert_has(s.score.styles, &"down_to_earth")


func test_a_rocket_gets_the_credit_for_its_bang() -> void:
	var s: Simulation = await _sim(_castle(_awning(), {"actors": [_royal()]}))
	var fx: Dictionary = {"radius": 4.0, "impulse": 100.0, "damage": 900.0}
	s.blast(s.actors[0].position, fx, null, 1.0, &"rocket")
	assert_true(s.actors[0].is_out())
	assert_has(s.score.styles, &"fireworks")


func _royal() -> Dictionary:
	return {"name": "Aunt", "kind": "royal", "pos": [44, 0], "look": "wendel", "role": "idle"}
