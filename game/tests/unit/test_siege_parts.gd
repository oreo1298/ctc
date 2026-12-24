# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The machinery castles are made of: sails, arches, flour and masons.


func _castle(parts: Array, more: Dictionary = {}) -> CastleData:
	var d: Dictionary = {
		"format": 2,
		"id": "test",
		"realm": "greenmantle",
		"name": "Test",
		"trebuchet": [0, 0],
		"ground": [[-60, 0], [90, 0]],
		"supply": {"boulder": -1, "firepot": 3},
		"par": {"gold": 1, "silver": 2, "bronze": 3},
		"parts": parts,
		"actors": [{"name": "Nobody", "kind": "royal", "pos": [60, 0], "look": "odo"}],
	}
	d.merge(more, true)
	return CastleData.parse(d)


func _sim(c: CastleData) -> Simulation:
	assert_eq(c.errors, PackedStringArray())
	var sim := Simulation.new()
	add_child_autofree(sim)
	sim.build(c)
	return sim


func _run(ticks: int) -> void:
	for i: int in ticks:
		await get_tree().physics_frame


func _part(sim: Simulation, tag: StringName) -> SimPart:
	for id: int in sim.bodies:
		var p := sim.bodies[id] as SimPart
		if p != null and p.tag == tag and p.generation == 0:
			return p
	return null


func _block(x: float, y: float, w: float, h: float, more: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {"pos": [x, y + h * 0.5], "size": [w, h], "material": "stone"}
	out.merge(more, true)
	return out


func test_sails_turn_and_touch_nothing_but_shots() -> void:
	var sails: Dictionary = {
		"pos": [30, 5],
		"size": [8, 8],
		"shape": "sails",
		"blade": 1.0,
		"material": "wood",
		"id": "sails",
		"tag": "sails",
		"aloof": true,
	}
	var link: Dictionary = {
		"type": "axle", "a": "tower", "b": "sails", "at_a": [30, 5], "spin": -1.0
	}
	var sim: Simulation = _sim(
		_castle([_block(30, 0, 3, 6, {"id": "tower", "tag": "tower"}), sails], {"links": [link]})
	)
	await _run(150)
	var s: SimPart = _part(sim, &"sails")
	assert_almost_eq(s.angular_velocity, 1.0, 0.1, "clockwise, as fast as the wind")
	assert_almost_eq(s.pos_m().x, 30.0, 0.05)
	assert_almost_eq(s.pos_m().y, 5.0, 0.05)
	assert_almost_eq(_part(sim, &"tower").pos_m().x, 30.0, 0.02, "the tower does not mind")
	assert_eq(s.collision_mask & SimBody.Layer.PARTS, 0)


func test_flour_minds_nothing_but_a_flame() -> void:
	for lit: bool in [false, true]:
		var sim: Simulation = _sim(
			_castle([_block(30, 0, 0.6, 0.54, {"material": "flour", "tag": "flour"})])
		)
		await _run(95)
		var sack: SimPart = _part(sim, &"flour")
		if lit:
			sack.ignite()
			await _run(400)
		else:
			sack.damage(9999.0, 100.0, sack.position)
			await _run(30)
		assert_eq(sim.timeline.count(&"blast") > 0, lit, "lit: %s" % lit)


func test_masons_put_stones_back() -> void:
	var wall: Array = []
	for k: int in 3:
		wall.append(_block(50, k * 0.9, 0.8, 0.9, {"tag": "wall%d" % k, "mend": true}))
	var mason: Dictionary = {"name": "Mason", "kind": "mason", "pos": [54, 0], "look": "mason"}
	var royal: Dictionary = {"name": "Nobody", "kind": "royal", "pos": [60, 0], "look": "odo"}
	for downed: bool in [false, true]:
		var sim: Simulation = _sim(_castle(wall, {"actors": [royal, mason], "masons_lay": 2}))
		await _run(95)
		if downed:
			for a: SimActor in sim.actors:
				if a.kind == "mason":
					a.hurt(9999.0, &"stone")
		var top: SimPart = _part(sim, &"wall2")
		sim.remove_body(top, &"gone")
		# A shot that hits nothing: the masons get to work when it is over.
		sim.order_fire("boulder", 1, 0.62)
		var ticks: int = 0
		while (sim.shots_fired == 0 or sim.shot_in_play()) and ticks < 1200:
			ticks += 1
			await get_tree().physics_frame
		await _run(90)
		assert_eq(_part(sim, &"wall2") != null, not downed, "downed: %s" % downed)
		assert_eq(sim.timeline.count(&"laid"), 0 if downed else 1)
