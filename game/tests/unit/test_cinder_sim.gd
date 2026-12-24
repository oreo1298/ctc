# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What Cinderreach adds to the simulation: dough, a lodestone, a pump, a trip
## hammer, molten bronze, polite sheds, a glass house and a dragon. Each trick
## is tried in the castle that is built on it.


func _sim(id: String) -> Simulation:
	var s := Simulation.new()
	add_child_autofree(s)
	s.build(CastleData.load_file("res://data/castles/%s.json" % id))
	while s.warming_up():
		await get_tree().physics_frame
	return s


func _run(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _events(s: Simulation, kind: StringName) -> Array:
	return s.timeline.events.filter(func(e: Dictionary) -> bool: return e["k"] == kind)


func _put_out(s: Simulation, n: String) -> void:
	for a: SimActor in s.actors:
		if a.actor_name == n:
			a.hurt(1000.0, &"test")


func test_dough_comes_up_after_every_shot_until_it_is_bread() -> void:
	var s: Simulation = await _sim("bakehouse")
	var dough: Dough = s.cinder.dough
	s.cinder.shot_over()
	await _run(120)
	assert_almost_eq(dough.deck.shift.y, 0.55, 0.02)
	dough.flame(s.part_named("dough").position, 2.0)
	await _run(260)
	assert_true(dough.baked)
	var bread: float = dough.deck.shift.y
	assert_gt(bread, 1.2, "an oven is twice as good as a night")
	s.cinder.shot_over()
	await _run(90)
	assert_almost_eq(dough.deck.shift.y, bread, 0.001, "and bread does not rise")


func test_a_stone_lets_the_air_out() -> void:
	var s: Simulation = await _sim("bakehouse")
	s.cinder.shot_over()
	await _run(120)
	s.cinder.struck(Vector2(34, 0.8), 12000.0, &"dough")
	await _run(90)
	assert_lt(s.cinder.dough.deck.shift.y, 0.0)


func test_iron_clings_until_the_stone_is_too_hot() -> void:
	var s: Simulation = await _sim("lodestone")
	await _run(120)
	var anvil: SimPart = s.part_named("iron_0")
	assert_lt(anvil.position.distance_to(anvil.home), 20.0, "it has hold of it")
	s.cinder.flame(s.part_named("stone").position, 1.0)
	await _run(100)
	assert_eq(_events(s, &"spoiled").size(), 1)
	assert_gt(anvil.position.y - anvil.home.y, 60.0, "an anvil again")


func test_iron_shot_leaves_its_arc_and_a_boulder_does_not() -> void:
	var landed: Dictionary[String, int] = {}
	for ammo: String in ["iron", "boulder"]:
		var s: Simulation = await _sim("lodestone")
		s.order_fire(ammo, 4, 0.60)
		await _run(260)
		landed[ammo] = _events(s, &"bent").size()
	assert_eq(landed["iron"], 1)
	assert_eq(landed["boulder"], 0)


func test_the_house_burns_when_the_pump_stops_and_not_before() -> void:
	var s: Simulation = await _sim("house-on-fire")
	await _run(400)
	var burning: Callable = func() -> int:
		var n: int = 0
		for id: int in s.bodies:
			var p := s.bodies[id] as SimPart
			n += int(p != null and p.burning)
		return n
	assert_eq(burning.call(), 2, "one room, as it has been since the spring")
	assert_true(s.cinder.pumping)
	_put_out(s, "Uncle Gethin")
	await _run(10)
	assert_true(s.cinder.pumping, "one of them can manage")
	_put_out(s, "Aunt Angharad")
	await _run(500)
	assert_false(s.cinder.pumping)
	assert_eq(_events(s, &"ablaze").size(), 1)
	assert_gt(burning.call() as int, 2)


func test_an_anvil_is_all_that_stops_the_hammer() -> void:
	var s: Simulation = await _sim("hammer-mill")
	await _run(700)
	var hammer: TripHammer = s.cinder.hammer
	assert_gt(hammer.strokes, 1)
	assert_eq(hammer.depth, 0)
	assert_eq(s.score.styles.size(), 0, "forty years of this and not a crack")
	s.remove_body(s.part_named("anvil"), &"test")
	await _run(900)
	assert_gt(hammer.depth, 0, "through the floor it stood on")
	assert_true(s.part_named("m11") == null)


func test_bronze_goes_down_through_the_house() -> void:
	var s: Simulation = await _sim("bell-foundry")
	await _run(200)
	assert_eq(_events(s, &"pour").size(), 0, "it hangs level")
	s.remove_body(s.part_named("pot"), &"test")
	await _run(600)
	assert_eq(_events(s, &"pour").size(), 1)
	assert_true(s.part_named("f21") == null, "a suggestion")
	await _run(400)
	assert_eq(s.cinder.crucible.hot_drops(), 0, "and then it is a lump")


func test_a_shed_goes_off_politely_and_one_does_not() -> void:
	var s: Simulation = await _sim("powder-works")
	var house: SimPart = s.part_named("h00")
	var polite := Vector2(28.6, 1.0) * Vector2(1, -1) * Units.PX_PER_M
	assert_almost_eq(s.cinder.shelter(polite, house), Cinder.SHELTERED, 0.001)
	var rude: Vector2 = s.part_named("big_1").position
	assert_almost_eq(s.cinder.shelter(rude, s.part_named("wagon")), 1.0, 0.001)


func test_people_in_glass_houses_throw_one_stone_from_indoors() -> void:
	var s: Simulation = await _sim("glass-house")
	s.cinder.shot_over()
	await _run(400)
	assert_eq(_events(s, &"reply").size(), 1)
	assert_true(&"let_him_who" in s.score.styles)


func test_the_dragon_lights_what_it_sees_and_only_while_it_has_breath() -> void:
	var s: Simulation = await _sim("the-dragon")
	assert_true(s.cinder.dragon.breathes())
	s.order_fire("boulder", 4, 0.62)
	await _run(300)
	assert_eq(_events(s, &"breath").size(), 1)
	s.order_fire("boulder", 5, 0.56)
	await _run(300)
	assert_eq(_events(s, &"breath").size(), 1, "over its head, where it does not look")
	_put_out(s, "Uncle Idris")
	_put_out(s, "Uncle Gethin")
	await _run(10)
	assert_eq(_events(s, &"out_of_puff").size(), 1)
	assert_false(s.cinder.dragon.breathes())
