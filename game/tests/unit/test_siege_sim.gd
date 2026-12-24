# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The 2.0 simulation: the same orders always end the same way, and a castle
## left alone stays up.

const KEEP: String = "res://data/castles/greenmantle-keep.json"
const SHOTS: Array[String] = ["keg:4:0.5479", "boulder:3:0.6357", "iron:3:0.6154"]


func _shots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s: String in SHOTS:
		out.append(ShotText.parse(s))
	return out


## Runs a siege; hands back [state hash, events, code].
func _siege(ticks: int, orders: Array[Dictionary] = []) -> Array:
	var sim := Simulation.new()
	add_child(sim)
	sim.build(CastleData.load_file(KEEP))
	var queue: Array[Dictionary] = _shots()
	var given: Array[Dictionary] = orders.duplicate()
	while sim.tick < ticks:
		if not orders.is_empty():
			while not given.is_empty() and sim.tick >= int(given[0]["t"]) - 1:
				var o: Dictionary = given.pop_front()
				if o["what"] == "trick":
					sim.order_trick()
				else:
					sim.order_fire(str(o["ammo"]), int(o["load"]), float(o["phase"]))
		elif (
			not queue.is_empty() and sim.tick >= Simulation.WARMUP_TICKS and not sim.shot_in_play()
		):
			var s: Dictionary = queue.pop_front()
			sim.order_fire(str(s["ammo"]), int(s["load"]), float(s["phase"]))
		await get_tree().physics_frame
	var code: String = ReplayCode.encode(sim.castle.id, sim.journal)
	var out: Array = [sim.state_hash(), sim.timeline.events.size(), code, sim.wrecked()]
	remove_child(sim)
	sim.queue_free()
	return out


func test_same_orders_same_ruins() -> void:
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	var a: Array = await _siege(900)
	# A different siege in between must leave nothing behind.
	var other: Dictionary = {"t": 95, "what": "fire", "ammo": "keg", "load": 5, "phase": 0.5332}
	await _siege(500, [other] as Array[Dictionary])
	var b: Array = await _siege(900)
	var journal: Array[Dictionary] = ReplayCode.decode(a[2])["journal"]
	var c: Array = await _siege(900, journal)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	assert_eq(a, b, "two runs")
	assert_eq(a, c, "a replay code gives the same siege")
	assert_gt(float(a[3]), 0.05, "three good shots leave a mark")


func test_every_castle_stands_until_somebody_shoots() -> void:
	var sims: Array[Simulation] = []
	for f: String in DirAccess.get_files_at("res://data/castles"):
		var sim := Simulation.new()
		add_child_autofree(sim)
		sim.build(CastleData.load_file("res://data/castles/" + f))
		sims.append(sim)
	assert_gt(sims.size(), 3)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	while sims[0].tick < 900:
		await get_tree().physics_frame
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	for sim: Simulation in sims:
		var id: String = sim.castle.id
		assert_eq(sim.timeline.count(&"broken"), 0, id)
		assert_eq(sim.wrecked(), 0.0, id)
		assert_eq(sim.royals_left, sim.castle.royals(), id)
		assert_false(sim.won, id)


func test_replay_codes_reject_nonsense() -> void:
	for bad: String in ["", "SR1", "SR1.x.y.z", "SF1.greenmantle-keep.91bou3_6000.abcdef"]:
		assert_ne(str(ReplayCode.decode(bad)["error"]), "", bad)
	var good: String = ReplayCode.encode(
		"greenmantle-keep",
		[{"t": 95, "what": "fire", "ammo": "iron", "load": 4, "phase": 0.61}] as Array[Dictionary]
	)
	assert_eq(str(ReplayCode.decode(good)["error"]), "")
	assert_ne(str(ReplayCode.decode(good.replace("61", "62"))["error"]), "", "typos are caught")


func test_wendel_only_runs_from_near_misses() -> void:
	var a := SimActor.new()
	autofree(a)
	a.position = Units.to_px(Vector2(28.4, 0.8))
	assert_false(a._rattled(PackedVector2Array([Vector2(12.0, 0.0), Vector2(36.0, 9.0)])))
	assert_true(a._rattled(PackedVector2Array([Vector2(12.0, 0.0), Vector2(27.0, 5.0)])))


func _named(sim: Simulation, who: String) -> SimActor:
	for a: SimActor in sim.actors:
		if a.actor_name == who:
			return a
	return null


func _quiet_siege() -> Simulation:
	var sim := Simulation.new()
	add_child_autofree(sim)
	sim.build(CastleData.load_file(KEEP))
	while sim.warming_up():
		await get_tree().physics_frame
	return sim


func test_a_dropped_goat_is_a_free_goat() -> void:
	var sim: Simulation = await _quiet_siege()
	var before: int = sim.score.points
	_named(sim, "Bernard").go_out(&"thatch")
	assert_true(_named(sim, "Bernard").freed)
	assert_has(sim.score.styles, &"free_range")
	assert_gt(sim.score.points, before)
	var other: Simulation = await _quiet_siege()
	before = other.score.points
	_named(other, "Bernard").go_out(&"iron")
	assert_false(_named(other, "Bernard").freed, "a cannonball is another matter")
	assert_lt(other.score.points, before)


func test_a_rattled_royal_gives_up_in_the_end() -> void:
	var sim: Simulation = await _quiet_siege()
	var pumble: SimActor = _named(sim, "Lord Pumble")
	var close: PackedVector2Array = [pumble.pos_m() + Vector2(1.0, 1.0)]
	pumble.consider_leaving(close)
	assert_false(pumble.is_out(), "not yet")
	sim.shots_fired = SimActor.PATIENCE_SHOTS
	pumble.consider_leaving([Vector2(5.0, 0.0)] as PackedVector2Array)
	assert_false(pumble.is_out(), "a wild miss frightens nobody")
	pumble.consider_leaving(close)
	assert_eq(pumble.out_by, &"surrender")
	assert_eq(sim.royals_left, 2)


func test_a_stone_still_rolling_does_not_end_the_next_shot() -> void:
	var sim: Simulation = await _quiet_siege()
	sim.order_fire("boulder", 2, 0.5724)
	await wait_until(func() -> bool: return sim.shots_fired == 1, 1.0)
	await wait_until(func() -> bool: return not sim.shot_in_play(), 12.0)
	var old: int = sim.timeline.count(&"impact")
	# As if the first one never came to rest.
	sim.spawn_shot(Data.ammo_def("boulder"), Vector2(500, -300), Vector2.ZERO, 0.0, true)
	sim._live[-1].impacted = true
	sim.order_fire("iron", 4, 0.594)
	await wait_until(func() -> bool: return sim.shots_fired == 2, 1.0)
	await wait_until(
		func() -> bool: return not sim.shot_in_play() or sim.timeline.count(&"impact") > old, 12.0
	)
	assert_gt(sim.timeline.count(&"impact"), old, "over only once it has hit something")
	assert_true(sim.shot_in_play())


func _start_hash() -> Array[String]:
	var sim := Simulation.new()
	add_child(sim)
	sim.build(CastleData.load_file("res://data/castles/tumbledown-tower.json"))
	var out: Array[String] = []
	while out.size() < 40:
		var was: int = sim.tick
		await get_tree().physics_frame
		if sim.tick > was:
			out.append("%d %s" % [sim.tick, sim.state_hash()])
	remove_child(sim)
	sim.queue_free()
	return out


## A castle built in the middle of a physics frame used to be one step ahead of
## one built between two, and a replay code from the bot could end differently.
func test_it_does_not_matter_when_a_castle_is_built() -> void:
	await get_tree().process_frame
	var idle: Array[String] = await _start_hash()
	await get_tree().physics_frame
	var early: Array[String] = await _start_hash()
	await get_tree().physics_frame
	await get_tree().create_timer(0.02, true, true).timeout
	var late: Array[String] = await _start_hash()
	assert_eq(idle, early, "between frames, and before the physics of a frame")
	assert_eq(idle, late, "after the physics of a frame")
	# The one that used to go wrong: from the message queue, before the step.
	await get_tree().physics_frame
	var got: Array = []
	var later: Callable = func() -> void: got.append(await _start_hash())
	later.call_deferred()
	while got.is_empty():
		await get_tree().physics_frame
	assert_eq(idle, got[0], "deferred")


## The benchmark plays a siege that somebody won. Castles change, and then it
## would quietly measure something else.
func test_the_benchmark_siege_still_ends_in_a_win() -> void:
	var bench: GDScript = load("res://tools/benchmark/benchmark.gd")
	var code: Dictionary = ReplayCode.decode(str(bench.get_script_constant_map()["CODE"]))
	assert_eq(str(code["error"]), "")
	var sim := Simulation.new()
	add_child_autofree(sim)
	sim.build(CastleData.load_file("res://data/castles/%s.json" % code["castle"]))
	var queue: Array[Dictionary] = code["journal"]
	while sim.tick < 1500 and not sim.won:
		while not queue.is_empty() and sim.tick >= int(queue[0]["t"]) - 1:
			var o: Dictionary = queue.pop_front()
			if o["what"] == "trick":
				sim.order_trick()
			else:
				sim.order_fire(str(o["ammo"]), int(o["load"]), float(o["phase"]))
		await get_tree().physics_frame
	assert_true(sim.won)
