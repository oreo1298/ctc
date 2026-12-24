# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What Frostfang adds to the simulation: ice that melts, icicles that listen,
## a lake, growing snowballs, snow that wants quiet, a bear and a reply.


func _castle(parts: Array, extra: Dictionary = {}) -> CastleData:
	var d: Dictionary = {
		"format": 2,
		"id": "icehouse",
		"trebuchet": [0, 0],
		"ground": [[-60, 0], [90, 0]],
		"supply": {"boulder": -1, "firepot": -1, "keg": -1},
		"parts": parts,
		"actors": [{"name": "Nobody", "kind": "royal", "pos": [60, 0]}],
		"winter": {"snow": [0, 1]},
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


func _run(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _events(s: Simulation, kind: StringName) -> Array:
	return s.timeline.events.filter(func(e: Dictionary) -> bool: return e["k"] == kind)


func _throw(s: Simulation, ammo: String, at: Vector2, v: Vector2) -> SimShot:
	s.spawn_shot(Data.ammo_def(ammo), Units.to_px(at), Vector2(v.x, -v.y) * 100.0, 0.0, true)
	return s.bodies[s.bodies.keys()[-1]]


func _ice_wall() -> Array:
	return [
		{"id": "w0", "material": "glacier", "pos": [30, 0.75], "size": [1.0, 1.5]},
		{"id": "w1", "material": "glacier", "pos": [30, 2.25], "size": [1.0, 1.5]},
		{"id": "lid", "material": "glacier", "pos": [30, 3.25], "size": [2.4, 0.5]},
	]


func test_old_ice_shrugs_off_a_stone_and_a_warm_pot_goes_through() -> void:
	var s: Simulation = await _sim(_castle(_ice_wall()))
	_throw(s, "boulder", Vector2(25, 1.0), Vector2(14, 1))
	await _run(120)
	assert_eq(_events(s, &"broken").size(), 0, "a stone only scratches it")
	assert_gt(_events(s, &"worn").size(), 0)
	_throw(s, "firepot", Vector2(26, 2.0), Vector2(14, 1))
	await _run(150)
	var gone: Array = _events(s, &"broken")
	assert_gt(gone.size(), 0)
	assert_true(gone.all(func(e: Dictionary) -> bool: return e["style"] == "melt"))
	assert_gt(_events(s, &"melt").size(), 0)
	assert_gt(s.winter.melted, 0)


func test_an_icicle_lets_go_when_something_is_struck_nearby() -> void:
	var parts: Array = []
	for x: float in [29.4, 30.2, 44.0]:
		var n: String = "beam%d" % int(x)
		parts.append(
			{"id": n, "material": "wood", "pos": [x, 6.15], "size": [0.6, 0.3], "static": true}
		)
		parts.append(
			{
				"id": "ice%d" % int(x),
				"material": "ice",
				"tag": "icicle",
				"shape": "poly",
				"pos": [x, 5.0],
				"size": [0.3, 2.0],
				"points": [[-0.15, 1.0], [0.15, 1.0], [0.0, -1.0]],
				"held": [n]
			}
		)
	parts.append({"material": "stone", "pos": [28, 3], "size": [1, 6], "static": true})
	var s: Simulation = await _sim(_castle(parts))
	await _run(30)
	assert_eq(_events(s, &"loose").size(), 0, "they hang there until something happens")
	_throw(s, "boulder", Vector2(25, 4.5), Vector2(18, 1))
	await _run(120)
	assert_eq(_events(s, &"loose").size(), 2, "the near two; not the one at the far end")
	assert_false(s.part_named("ice44").held.is_empty())


func _lake() -> Array:
	var parts: Array = [
		{"id": "bank0", "material": "stone", "pos": [25, -0.5], "size": [2, 1], "static": true},
		{"id": "bank1", "material": "stone", "pos": [43, -0.5], "size": [2, 1], "static": true},
	]
	for i: int in 8:
		parts.append(
			{
				"id": "f%d" % i,
				"material": "ice",
				"tag": "lake",
				"pos": [27.0 + i * 2.0, -0.2],
				"size": [1.98, 0.4],
				"tough": 4,
				"held": ["bank0", "bank1"]
			}
		)
	return parts


func test_a_floe_cut_off_from_both_banks_goes_down() -> void:
	var c: CastleData = _castle(
		_lake(),
		{
			"ground": [[-60, 0], [26, 0], [26.1, -5], [41.9, -5], [42, 0], [90, 0]],
			"water": [{"x": [26.05, 41.95], "y": -0.3, "bottom": -5}],
		}
	)
	var s: Simulation = await _sim(c)
	assert_true(s.winter.has_lake())
	s.part_named("f2").break_apart()
	await _run(2)
	assert_false(s.part_named("f3").held.is_empty(), "still joined to the far bank")
	assert_false(s.part_named("f1").held.is_empty(), "still joined to the near one")
	s.part_named("f5").break_apart()
	await _run(3)
	assert_true(s.part_named("f3").held.is_empty(), "adrift")
	assert_true(s.part_named("f4").held.is_empty(), "adrift")
	assert_false(s.part_named("f6").held.is_empty())


func test_a_ball_grows_as_it_rolls_and_so_does_the_boulder() -> void:
	var c: CastleData = _castle(
		[
			{
				"id": "head",
				"material": "packed",
				"tag": "snowball",
				"shape": "circle",
				"radius": 0.5,
				"pos": [20, 5.4]
			}
		],
		{"ground": [[-60, 5], [18, 5], [50, 0], [90, 0]], "winter": {"snow": [10, 60]}}
	)
	var s: Simulation = await _sim(c)
	_throw(s, "boulder", Vector2(24, 5.0), Vector2(6, 0))
	var stone: SimShot = s.lead_shot() if s.lead_shot() != null else s.live_shots()[0]
	var was: float = stone.radius_m
	await _run(300)
	assert_gt(s.part_named("head").ball_radius(), 0.9)
	assert_gt(_events(s, &"grow").size(), 10)
	var grown: Array = _events(s, &"grow").filter(
		func(e: Dictionary) -> bool: return e["id"] == stone.eid
	)
	assert_gt(grown.size(), 0)
	assert_gt(float(grown[-1]["r"]), was + 0.1)


func test_the_snow_above_puts_up_with_so_much_noise() -> void:
	var parts: Array = [
		{"id": "sill", "material": "stone", "pos": [40, 10], "size": [1, 20], "static": true},
		{
			"id": "edge",
			"material": "packed",
			"tag": "cornice",
			"pos": [39, 19],
			"size": [1, 1],
			"held": ["sill"]
		},
		{"id": "hut", "material": "thatch", "pos": [25, 0.5], "size": [1.5, 1], "static": true},
		{"id": "wall", "material": "stone", "pos": [32, 1], "size": [1, 2], "static": true},
	]
	var s: Simulation = await _sim(_castle(parts, {"winter": {"quiet": 1.0}}))
	_throw(s, "boulder", Vector2(22, 0.7), Vector2(14, 1))
	await _run(60)
	var soft: float = s.winter.heard
	assert_between(soft, 0.001, 0.15, "thatch hardly makes a sound")
	_throw(s, "boulder", Vector2(28, 1.2), Vector2(14, 1))
	await _run(60)
	assert_gt(s.winter.heard, soft * 3.0, "stone rings")
	assert_not_null(s.part_named("edge"))
	_throw(s, "keg", Vector2(28, 1.2), Vector2(14, 1))
	await _run(60)
	assert_null(s.part_named("edge"), "and a keg is out of the question")


func test_the_bear_sleeps_through_two_knocks_and_not_the_third() -> void:
	var c: CastleData = _castle(
		[{"id": "slab", "material": "stone", "pos": [30, 0.5], "size": [1, 1], "tough": 90}],
		{
			"winter": {"bear": {"pos": [34, 0]}},
			"actors": [{"name": "Nobody", "kind": "royal", "pos": [40, 0]}],
		}
	)
	var s: Simulation = await _sim(c)
	var bear: SimBeast = s.winter.beast
	for k: int in 3:
		assert_eq(bear.state, SimBeast.State.ASLEEP)
		_throw(s, "boulder", Vector2(28, 0.6), Vector2(14, 1))
		await _run(70)
	assert_ne(bear.state, SimBeast.State.ASLEEP)
	await _run(240)
	assert_true(s.actors[0].is_out())
	assert_eq(s.actors[0].out_by, &"bear")
	assert_eq(
		(
			_events(s, &"beast")
			. filter(func(e: Dictionary) -> bool: return e["s"] == &"grumble")
			. size()
		),
		2
	)


func _her_engine() -> Dictionary:
	return {
		"winter":
		{"reply": {"frame": "frame", "by": "Granny", "from": [50, 4], "aim": [12, 0], "after": 40}},
		"actors": [{"name": "Granny", "kind": "royal", "pos": [55, 0]}],
	}


func test_she_throws_back_after_every_shot_until_the_engine_is_down() -> void:
	var s: Simulation = await _sim(
		_castle(
			[{"id": "frame", "material": "wood", "pos": [50, 1.5], "size": [2, 3]}], _her_engine()
		)
	)
	s.order_fire("boulder", 2, 0.05)
	while s.winter.replies < 1:
		await _run(1)
	assert_eq(_events(s, &"winding").size(), 1)
	while _events(s, &"thud").is_empty():
		await _run(1)
	assert_false(bool(_events(s, &"thud")[0]["hit"]), "the first one is only ranging")
	assert_false(s.buried())
	s.order_fire("boulder", 2, 0.05)
	while _events(s, &"thud").size() < 2:
		await _run(1)
	assert_true(bool(_events(s, &"thud")[1]["hit"]))
	assert_true(s.buried(), "it costs time")
	s.part_named("frame").break_apart()
	assert_false(s.winter.answers())


func test_every_hook_of_the_realm_has_its_ribbon() -> void:
	var s: Simulation = await _sim(_castle(_ice_wall()))
	s.score.thawed(Scorekeeper.THAW, Vector2.ZERO)
	s.score.adrift(Scorekeeper.STRETCH, Vector2.ZERO)
	s.score.actor_out(s.actors[0], &"icicle")
	for what: StringName in [&"defrosted", &"broke_the_ice", &"pointed_remark"]:
		assert_has(s.score.styles, what)


func test_her_engine_is_answered_for() -> void:
	var s: Simulation = await _sim(
		_castle(
			[{"id": "frame", "material": "wood", "pos": [50, 1.5], "size": [2, 3]}], _her_engine()
		)
	)
	s.order_fire("boulder", 2, 0.05)
	await _run(5)
	s.part_named("frame").break_apart()
	await _run(3)
	assert_has(s.score.styles, &"last_word")


func test_a_house_on_runners_goes_when_its_rope_does() -> void:
	var s: Simulation = await _sim(CastleData.load_file("res://data/castles/house-on-runners.json"))
	var sledge: SimPart = s.part_named("sledge")
	assert_lt(sledge.position.distance_to(sledge.home), 5.0, "the rope holds it")
	s.score.new_shot()
	s._cut(s.links[0], &"shot", s.links[0].anchor_b())
	await _run(400)
	assert_has(s.score.styles, &"all_downhill")
	assert_true(s.part_named("lodge_roof") == null or s.royals_left < 3, "into the lodge")
	assert_lt(s.royals_left, 3)
