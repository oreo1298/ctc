# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What Mirefen adds to the simulation: houses that float, sink, sail and
## walk, a gate with a lake behind it, bad air, hot springs and painted people.

## Room to move: the ground is well below the deck.
const WATER: Dictionary = {"ground": [[-60, -8], [90, -8]]}


func _castle(parts: Array, marsh: Dictionary, extra: Dictionary = {}) -> CastleData:
	var d: Dictionary = {
		"format": 2,
		"id": "houseboat",
		"trebuchet": [0, 0],
		"ground": [[-60, 0], [90, 0]],
		"supply": {"boulder": -1, "firepot": -1, "keg": -1},
		"parts": parts,
		"actors": [{"name": "Nobody", "kind": "royal", "pos": [70, 0]}],
		"marsh": marsh,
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


func _deck(kind: String, more: Dictionary = {}) -> Dictionary:
	var d: Dictionary = {"part": "deck", "kind": kind}
	d.merge(more)
	return {"decks": [d]}


## A deck 16 m wide with a tower on it at either end.
func _afloat() -> Array:
	var out: Array = [
		{"id": "deck", "material": "wood", "pos": [30, -0.5], "size": [16, 1], "static": true}
	]
	for x: float in [24.0, 36.0]:
		for k: int in 3:
			(
				out
				. append(
					{
						"id": "t%d%d" % [int(x), k],
						"material": "stone",
						"pos": [x, 0.5 + k],
						"size": [1.4, 1.0],
					}
				)
			)
	return out


func _drift(s: Simulation, n: String) -> float:
	var p: SimPart = s.part_named(n)
	return p.position.distance_to(p.home)


func test_a_raft_is_level_until_somebody_takes_the_other_end() -> void:
	var s: Simulation = await _sim(_castle(_afloat(), _deck("raft", {"roll": 2.0}), WATER))
	await _run(200)
	var raft: Carrier = s.marsh.decks[0]
	assert_almost_eq(raft.turn, 0.0, 0.003)
	assert_lt(_drift(s, "t362"), 5.0)
	for k: int in 3:
		s.remove_body(s.part_named("t24%d" % k), &"test")
	await _run(240)
	assert_gt(raft.turn, 0.02, "down on the side that still has a tower")
	assert_gt(raft.shift.y, 0.1, "and higher for having less on it")


func test_a_boat_carries_its_house_along() -> void:
	var c: CastleData = _castle(
		_afloat(), _deck("sail", {"from": -4, "to": 4, "speed": 1.0}), WATER
	)
	var s: Simulation = await _sim(c)
	var boat: Carrier = s.marsh.decks[0]
	var soon: Vector2 = boat.ahead(180.0)
	var from: float = boat.shift.x
	await _run(180)
	assert_almost_eq(boat.shift.x - from, soon.x, 0.05, "it goes where it said it would")
	assert_gt(boat.shift.x, 1.5)
	await _run(500)
	assert_lt(_drift(s, "t242"), 8.0, "nothing on it has moved on it")
	assert_true(s.calm(), "and nobody aboard thinks it is moving")


func test_a_house_that_sinks_takes_its_rooms_with_it() -> void:
	var parts: Array = _afloat()
	var marsh: Dictionary = _deck("sink", {"steps": 2, "by": 1.5, "time": 1.0})
	var floor_part: Dictionary = {
		"id": "up", "material": "wood", "pos": [30, 3.2], "size": [14, 0.4]
	}
	parts.append(floor_part)
	var cook: Dictionary = {
		"name": "Cook",
		"kind": "royal",
		"pos": [30, 0],
		"hideouts":
		[{"pos": [30, 0], "room": "down"}, {"pos": [30, 3.4], "floor": "up", "room": "up"}],
	}
	var c: CastleData = _castle(parts, marsh, {"actors": [cook], "ground": WATER["ground"]})
	var s: Simulation = await _sim(c)
	s.marsh.shot_over()
	await _run(260)
	assert_almost_eq(s.marsh.decks[0].shift.y, -1.5, 0.01)
	var a: SimActor = s.actors[0]
	assert_eq(a.hideout, 1, "upstairs, in time")
	assert_almost_eq(a.pos_m().y, 3.4 - 1.5 + 0.8, 0.1)
	assert_almost_eq((c.actors[0]["hideouts"][1]["pos"] as Vector2).y, 3.4, 0.001, "not the plan")


func test_the_lake_comes_in_through_the_gate() -> void:
	var parts: Array = [
		{"id": "sill", "material": "stone", "pos": [20, -0.5], "size": [1, 1], "static": true},
		{
			"id": "gate",
			"material": "wood",
			"pos": [20, 1],
			"size": [0.4, 2],
			"held": ["sill"],
		},
		{"id": "crate", "material": "wood", "pos": [30, 0.5], "size": [1, 1]},
	]
	var c: CastleData = _castle(
		parts,
		{"flood": {"gate": ["gate"], "pool": 0, "to": 3.0, "time": 3.0}},
		{
			"water": [{"x": [21, 50], "y": 0, "bottom": 0}],
			"actors": [{"name": "Low", "kind": "royal", "pos": [40, 0]}],
		}
	)
	var s: Simulation = await _sim(c)
	await _run(60)
	assert_almost_eq(s.level_at(30.0), 0.0, 0.001)
	s.part_named("gate").break_apart()
	await _run(240)
	assert_almost_eq(s.level_at(30.0), 3.0, 0.001)
	assert_eq(s.actors[0].out_by, &"water")
	assert_gt(s.part_named("crate").pos_m().y, 2.0, "wood floats")
	assert_almost_eq(float(c.water[0]["y"]), 0.0, 0.001, "the next game starts dry")


func test_bad_air_gathers_and_waits_for_a_light() -> void:
	var parts: Array = [
		{"id": "a", "material": "stone", "pos": [32, 0.5], "size": [1, 1]},
		{"id": "b", "material": "stone", "pos": [60, 0.5], "size": [1, 1]},
	]
	var marsh: Dictionary = {"gas": [{"at": [33, 1], "first": 0.6, "grow": 1.0, "most": 3.0}]}
	var s: Simulation = await _sim(_castle(parts, marsh))
	s.ignite_area(Units.to_px(Vector2(36, 1)), 2.0, 0.0)
	await _run(30)
	assert_eq(_events(s, &"whoomp").size(), 0, "too little and too far off")
	for k: int in 4:
		s.marsh.shot_over()
	assert_almost_eq(s.marsh.gas_at(0), 3.0, 0.001, "and there it is full")
	s.ignite_area(Units.to_px(Vector2(36, 1)), 2.0, 0.0)
	await _run(30)
	assert_eq(_events(s, &"whoomp").size(), 1)
	assert_eq(s.marsh.gas_at(0), 0.0)
	assert_null(s.part_named("a"), "the wall beside it is gone")


func test_a_spring_keeps_time_and_its_lid_keeps_the_spring() -> void:
	var parts: Array = [
		{"id": "lid", "material": "iron", "pos": [40, 0.5], "size": [1, 1]},
		{"id": "crate", "material": "wood", "pos": [30, 0.5], "size": [1, 1]},
	]
	var vent: Dictionary = {
		"at": [30, 0], "width": 1.5, "high": 8, "every": 4, "late": 3, "lasts": 1, "plug": "lid"
	}
	var s: Simulation = await _sim(_castle(parts, {"vents": [vent]}))
	await _run(200)
	assert_lt(_drift(s, "crate"), 5.0, "it only hisses")
	s.remove_body(s.part_named("lid"), &"test")
	var top: float = 0.0
	for i: int in 260:
		await get_tree().physics_frame
		top = maxf(top, s.part_named("crate").pos_m().y)
	assert_gt(top, 5.0)
	assert_lt(top, 9.5)


func test_a_turtle_walks_after_a_shot_and_sits_down_when_struck() -> void:
	var rule: Dictionary = {"steps": 1, "by": -2.0, "time": 2.0, "strides": 2, "rock": 0.5}
	rule["duck"] = 0.4
	var s: Simulation = await _sim(_castle(_afloat(), _deck("walk", rule), WATER))
	var back: Carrier = s.marsh.decks[0]
	s.marsh.shot_over()
	await _run(180)
	assert_almost_eq(back.shift.x, -2.0, 0.01)
	assert_lt(_drift(s, "t362"), 12.0)
	s.marsh.shot_over()
	await _run(150)
	assert_almost_eq(back.shift.x, -2.0, 0.01, "it has arrived")
	var high: float = s.part_named("deck").position.y
	s.marsh.struck(Vector2(28, 0), 20000.0)
	await _run(20)
	assert_gt(s.part_named("deck").position.y - high, 30.0)


func test_only_the_real_ones_flinch() -> void:
	var parts: Array = [
		{
			"id": "aunt",
			"material": "wood",
			"pos": [34, 0.8],
			"size": [0.5, 1.6],
			"tag": "decoy",
			"of": "griet"
		},
	]
	var who: Array = [
		{"name": "Near", "kind": "royal", "pos": [38, 0]},
		{"name": "Far", "kind": "royal", "pos": [70, 0]},
	]
	var s: Simulation = await _sim(_castle(parts, {"decoys": true}, {"actors": who}))
	assert_eq(s.marsh.plausible().size(), 1, "from here she is an aunt")
	s.marsh.startle(Vector2(36, 1))
	var seen: Array = _events(s, &"flinch")
	assert_eq(seen.size(), 1)
	assert_eq(seen[0]["id"], s.actors[0].eid)
	assert_eq(s.marsh.plausible().size(), 0)


func test_a_bog_takes_people_and_leaves_the_house_in_order() -> void:
	var c: CastleData = _castle(
		_afloat(),
		_deck("sink", {"steps": 1, "by": 1.4, "time": 1.0}),
		{
			"ground": [[-60, 0], [21, 0], [21.01, -8], [39, -8], [39.01, 0], [90, 0]],
			"water": [{"x": [21, 39], "y": 0, "bottom": -8, "kind": "bog"}],
			"actors": [{"name": "Low", "kind": "royal", "pos": [30, 0]}],
		}
	)
	var s: Simulation = await _sim(c)
	s.marsh.shot_over()
	await _run(120)
	assert_eq(s.actors[0].out_by, &"bog")
	assert_lt(_drift(s, "t240"), 6.0)
