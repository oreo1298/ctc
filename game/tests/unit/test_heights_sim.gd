# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What Skyreach adds to the simulation: lightning, cards, balloons, pipes, a
## bird, a clock, a tree and Mother. Each trick is tried in the castle that is
## built on it.


func _sim(id: String) -> Simulation:
	var s := Simulation.new()
	add_child_autofree(s)
	s.build(CastleData.load_file("res://data/castles/%s.json" % id))
	while s.warming_up():
		await get_tree().physics_frame
	await get_tree().physics_frame
	return s


func _run(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _events(s: Simulation, kind: StringName) -> Array:
	return s.timeline.events.filter(func(e: Dictionary) -> bool: return e["k"] == kind)


func _who(s: Simulation, n: String) -> SimActor:
	for a: SimActor in s.actors:
		if a.actor_name == n:
			return a
	return null


func _shot(s: Simulation, ammo: String, at: Vector2, v: Vector2) -> SimShot:
	s.spawn_shot(Data.ammo_def(ammo), Units.to_px(at), Units.to_px(v), 0.0, true)
	return s.live_shots()[-1]


func test_a_rod_with_a_chain_takes_all_of_it() -> void:
	var s: Simulation = await _sim("highest-house")
	assert_true(s.heights.thunder.earthed())
	s.heights.shot_over()
	await _run(Thunder.LAG + 10)
	assert_true(_events(s, &"strike")[0]["safe"])
	assert_eq(s.timeline.count(&"broken"), 0, "and nothing happens")


func test_a_rod_without_one_hands_it_on() -> void:
	var s: Simulation = await _sim("highest-house")
	s._cut(s.links[0], &"shot", s.links[0].anchor_a())
	s.heights.shot_over()
	await _run(Thunder.LAG + 10)
	assert_false(_events(s, &"strike")[0]["safe"])
	assert_gt(s.timeline.count(&"broken"), 0)
	assert_not_null(s.part_named("rod"), "the rod minds least of all")


func test_without_a_rod_it_is_the_tallest_man_in_the_family() -> void:
	var s: Simulation = await _sim("highest-house")
	s.remove_body(s.part_named("rod"), &"test")
	await _run(60)
	s.heights.shot_over()
	await _run(Thunder.LAG + 10)
	assert_eq(_who(s, "Uncle Ruprecht").out_by, &"lightning")


func test_a_house_of_cards_stands_until_somebody_takes_one() -> void:
	var s: Simulation = await _sim("house-of-cards")
	await _run(240)
	assert_eq(s.wrecked(), 0.0, "nobody has breathed out")
	s.heights.new_shot()
	s.part_named("b01").break_apart()
	await _run(240)
	assert_gt(s.wrecked(), 0.4, "half of the house was standing on it")
	assert_lt(s.royals_left, 5)


func test_it_hangs_from_balloons_and_leaves_without_ropes() -> void:
	var s: Simulation = await _sim("castle-in-the-air")
	var annexe: float = s.part_named("annexe").pos_m().y
	await _run(120)
	assert_almost_eq(s.part_named("annexe").pos_m().y, annexe, 0.1)
	s._cut(s.links[10], &"shot", s.links[10].anchor_a())
	await _run(700)
	assert_eq(_who(s, "Aunt Irmgard").out_by, &"sky")


func test_two_balloons_fewer_and_it_comes_down() -> void:
	var s: Simulation = await _sim("castle-in-the-air")
	var high: float = s.part_named("deck").pos_m().y
	s.part_named("balloon_2").break_apart()
	await _run(120)
	assert_almost_eq(s.part_named("deck").pos_m().y, high, 0.3, "one can be spared")
	s.part_named("balloon_1").break_apart()
	s.part_named("balloon_3").break_apart()
	await _run(240)
	assert_lt(s.part_named("deck").pos_m().y, high - 2.0)


func test_the_post_gets_there_and_the_drum_turns() -> void:
	var s: Simulation = await _sim("post-house")
	assert_eq(s.heights.post.address(1), 1)
	var parcel: SimShot = _shot(s, "boulder", Vector2(36.6, 21.5), Vector2(0.5, -8.0))
	await _run(20)
	assert_true(parcel.in_pipe)
	await _run(110)
	assert_eq(_events(s, &"post").size(), 2)
	assert_eq(_who(s, "Aunt Kunigunde").state, SimActor.State.OUT)
	assert_eq(s.heights.post.address(1), 2, "the next one goes to somebody else")


func test_a_broken_pipe_delivers_to_the_break() -> void:
	var s: Simulation = await _sim("post-house")
	s.part_named("out1_1").break_apart()
	await _run(30)
	_shot(s, "boulder", Vector2(36.6, 21.5), Vector2(0.5, -8.0))
	await _run(110)
	assert_eq(_events(s, &"post")[-1]["s"], &"lost")


func test_she_collects_until_the_roof_gives() -> void:
	var s: Simulation = await _sim("the-nest")
	var roost: Roost = s.heights.roost
	for i: int in 2:
		_shot(s, "iron", Vector2(33.0, 14.5), Vector2(9.0, 2.0))
		await _run(Roost.FETCH + Roost.AGAIN + 20)
		if i == 0:
			assert_eq(roost.things, 1)
			assert_false(roost.flown)
	assert_true(roost.flown)
	assert_eq(_events(s, &"gave").size(), 1)
	assert_null(s.part_named("n21"))


func test_what_passes_under_her_beak_is_not_hers() -> void:
	var s: Simulation = await _sim("the-nest")
	_shot(s, "boulder", Vector2(20.0, 8.0), Vector2(20.0, 2.0))
	await _run(60)
	assert_eq(s.heights.roost.things, 0)


func test_everybody_comes_out_when_it_strikes() -> void:
	var s: Simulation = await _sim("cuckoo-clock")
	var who: SimActor = _who(s, "Cousin Adelbert")
	var home: float = who.pos_m().x
	while s.heights.clock.how_far() < 1.0:
		await get_tree().physics_frame
	await _run(20)
	assert_almost_eq(who.pos_m().x, home - 3.3, 0.25)
	assert_eq(s.royals_left, 5, "and nobody falls off")
	await _run(420)
	assert_almost_eq(who.pos_m().x, home, 0.25)
	assert_eq(s.royals_left, 5)


func test_a_frozen_clock_keeps_them_out() -> void:
	var s: Simulation = await _sim("cuckoo-clock")
	while s.heights.clock.how_far() < 1.0:
		await get_tree().physics_frame
	s.freeze_area(s.part_named("bob").position, 2.6)
	await _run(900)
	assert_true(s.heights.clock.stopped)
	assert_eq(s.heights.clock.how_far(), 1.0)


func test_a_branch_takes_its_descendants_with_it() -> void:
	var s: Simulation = await _sim("family-tree")
	s.part_named("l").break_apart()
	await _run(240)
	for n: String in ["Great-Uncle Leberecht", "Cousin Adelbert", "Uncle Eberhard"]:
		assert_true(_who(s, n).is_out(), n)
	assert_eq(s.royals_left, 5, "the other side of the family is not concerned")


func test_mother_will_not_have_anybody_lying_about() -> void:
	var s: Simulation = await _sim("home")
	var who: SimActor = _who(s, "Lady Wilhelmina")
	who.hurt(1000.0, &"test")
	assert_eq(s.royals_left, 6)
	s.heights.shot_over()
	await _run(Mother.LAG + 5)
	assert_eq(s.royals_left, 7)
	assert_false(who.is_out())
	s.part_named("h0").break_apart()
	await _run(10)
	who.hurt(1000.0, &"test")
	await _run(60)
	s.heights.shot_over()
	await _run(Mother.LAG + 5)
	assert_true(who.is_out(), "there is nowhere to stand")


func test_nobody_puts_mother_out() -> void:
	var s: Simulation = await _sim("home")
	var her: SimActor = _who(s, "Mother")
	her.hurt(10000.0, &"powder")
	her.go_out(&"clouds")
	assert_false(her.is_out())
	for n: String in ["h0", "h1", "h2"]:
		s.part_named(n).break_apart()
	await _run(240)
	assert_true(her.upright())
	assert_false(her.is_out())


func test_the_cloud_gives_nothing_back() -> void:
	var s: Simulation = await _sim("highest-house")
	var who: SimActor = _who(s, "Cousin Adelbert")
	who.position = Units.to_px(Vector2(20.0, 1.0))
	await _run(120)
	assert_eq(who.out_by, &"clouds")
