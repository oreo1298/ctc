# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What the builder makes of a plan has to stand by itself: every kind of
## wall under every kind of roof, thin and thick, narrow and wide, on the
## flat and on a slope.

const TICKS: int = 260


func _moved(plan: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	var c := CastleData.parse(PlanBuilder.build(CastlePlan.clean(plan)))
	var sim := Simulation.new()
	add_child(sim)
	sim.build(c)
	while sim.tick < TICKS:
		await get_tree().physics_frame
	for i: int in sim._first_parts.size():
		var was: Dictionary = c.parts[i]
		var n: Node2D = sim.bodies.get(sim._first_parts[i])
		var what: String = "%s %s at %s" % [was["el"], was.get("style", ""), was["pos"]]
		if n == null:
			out.append(what + " broke")
		elif Units.to_m(n.position).distance_to(was["pos"]) > 0.15:
			out.append("%s went to %s" % [what, Units.to_m(n.position)])
	remove_child(sim)
	sim.free()
	return out


func _room(x: float, y: float, w: float, h: float, more: Dictionary) -> Dictionary:
	var r: Dictionary = {
		"box": [x, y, w, h], "thick": 0.8, "wall": "stone", "look": "study", "top": "slate"
	}
	r.merge(more, true)
	return r


func _plan(rooms: Array) -> Dictionary:
	var p: Dictionary = CastlePlan.fresh("stand")
	p["rooms"] = rooms
	p["people"] = [{"who": "odo", "at": [20.0, 0.0], "role": "stand"}]
	return p


func test_every_wall_under_every_roof() -> void:
	var walls: PackedStringArray = Catalogue.ids("walls")
	var tops: PackedStringArray = Catalogue.ids("tops")
	for i: int in walls.size():
		# All of them once each, side by side and on top of each other.
		var rooms: Array = []
		for k: int in tops.size():
			var m: Dictionary = {"wall": walls[i], "top": tops[(k + i) % tops.size()]}
			rooms.append(_room(24.0 + k * 4.0, 0.0, 4.0, 2.8, m))
			if k % 2 == 0:
				rooms.append(_room(24.0 + k * 4.0, 2.8 + CastlePlan.SLAB, 4.0, 2.6, m))
		assert_eq(await _moved(_plan(rooms)), PackedStringArray(), walls[i])


func test_thin_and_thick_high_and_wide() -> void:
	for thick: float in [0.4, 0.8, 1.6]:
		var rooms: Array = []
		var y: float = 0.0
		for k: int in 4:
			rooms.append(_room(24.0, y, 3.4, 2.6, {"thick": thick}))
			y += 2.6 + CastlePlan.SLAB
		rooms.append(_room(32.0, 0.0, 8.0, 5.0, {"thick": thick, "top": "battlements"}))
		rooms.append(_room(44.0, 0.0, 2.2, 2.1, {"thick": thick, "top": "spire"}))
		assert_eq(await _moved(_plan(rooms)), PackedStringArray(), str(thick))


func test_on_a_slope_and_on_a_crag() -> void:
	for look: String in ["gloom", "tempest"]:
		var p: Dictionary = _plan([_room(30.0, 6.0, 4.0, 2.8, {}), _room(34.0, 6.0, 4.0, 2.8, {})])
		p["look"] = look
		p["ground"] = CastlePlan.site("hill", 34.0, 36.0)
		var b := Blueprint.new()
		b.load_plan(CastlePlan.clean(p))
		b.begin()
		b.commit()
		assert_eq(await _moved(b.doc), PackedStringArray(), look)


func test_the_example_stands() -> void:
	assert_eq(await _moved(CastlePlan.example("x")), PackedStringArray())
