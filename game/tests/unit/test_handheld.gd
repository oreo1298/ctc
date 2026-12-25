# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## On a phone everything is drawn larger, stays clear of the notch and still
## fits on the screen.

## In points: iPhone SE (2016), SE (2022), 15, 16 Pro Max, iPad mini, iPad Pro.
const SCREENS: Array[Vector2] = [
	Vector2(568, 320),
	Vector2(667, 375),
	Vector2(852, 393),
	Vector2(956, 440),
	Vector2(1133, 744),
	Vector2(1376, 1032),
]


func after_each() -> void:
	Game.cli.erase("phone")


## What is left of the canvas on such a screen, inside the safe area.
func _room(points: Vector2) -> Vector2:
	Game.cli["phone"] = "%dx%d" % [int(points.x), int(points.y)]
	var unit: float = minf(points.x / 1280.0, points.y / 720.0) * Handheld.enlarge(points)
	var canvas: Vector2 = points / unit
	var edge: Vector4 = Handheld.insets(canvas)
	return canvas - Vector2(edge.x + edge.z, edge.y + edge.w)


func test_small_text_can_be_read() -> void:
	for p: Vector2 in SCREENS:
		var unit: float = minf(p.x / 1280.0, p.y / 720.0) * Handheld.enlarge(p)
		assert_gt(17.0 * unit, 9.7, "%s: the smallest text, in points" % p)
	assert_eq(Handheld.enlarge(SCREENS[5]), 1.0, "a tablet needs no help")


func test_a_desk_is_left_alone() -> void:
	assert_eq(Handheld.insets(Vector2(1280, 720)), Vector4.ZERO)
	assert_eq(Handheld.squeeze(Vector2(400, 600), Vector2(1280, 720)), 1.0)


func test_every_card_fits_every_screen() -> void:
	for p: Vector2 in SCREENS:
		var room: Vector2 = _room(p)
		for i: int in 5:
			var screen := Control.new()
			screen.size = room
			add_child_autofree(screen)
			var c: Control = _card(i, screen)
			await wait_physics_frames(3)
			# The dispatch comes in from the side, at a slant.
			for k: int in 20 if i == 4 else 0:
				c.get_parent()._process(0.05)
			var box: Rect2 = c.get_global_rect()
			var at: String = "%s on %s: %s" % [c.name, p, box]
			assert_gt(box.position.y, -1.0, at)
			assert_lt(box.end.y, room.y + 1.0, at)
			assert_gt(box.position.x, -1.0, at)
			assert_gt(c.scale.x, 0.85, "%s, and hardly shrinks" % at)
			screen.free()


func _card(which: int, screen: Control) -> Control:
	screen.theme = Paper.theme(1.0)
	var home: CastleData = CastleData.load_file("res://data/castles/home.json")
	match which:
		0:
			var c := OrdersCard.new()
			c.name = "orders"
			screen.add_child(c)
			c.show_castle(home, 8, true, {})
			return c
		1:
			var y := YardCard.new()
			y.name = "yard"
			y.setup(SaveGame.new())
			screen.add_child(y)
			return y
		2:
			var s := SettingsCard.new()
			s.size = screen.size
			screen.add_child(s)
			return _sheet_of(s, "settings")
		3:
			var t := PauseCard.new()
			t.size = screen.size
			screen.add_child(t)
			return _sheet_of(t, "pause")
	var deeds: Array[Dictionary] = []
	for i: int in 5:
		deeds.append({"text": "Fifty-two pick-up", "points": 500})
	var result: Dictionary = {
		"headline": "Nobody is at home",
		"deeds": deeds,
		"score": 9400,
		"medal": "gold",
		"shots": 7,
		"wrecked": 0.6,
		"best": true,
		"code": "SR1",
	}
	var r := ResultCard.new()
	r.setup(home, result)
	r.size = screen.size
	screen.add_child(r)
	return _sheet_of(r, "result")


func _sheet_of(c: Control, what: String) -> Control:
	var s: Control = c.find_children("*", "PanelContainer", false, false)[0]
	s.name = what
	return s


func test_the_page_rises_above_the_keyboard() -> void:
	var layer := CanvasLayer.new()
	add_child_autofree(layer)
	var line := LineEdit.new()
	layer.add_child(line)
	line.position = Vector2(100, 500)
	line.size = Vector2(300, 40)
	var l := KeyboardLift.new()
	add_child_autofree(l)
	l.set_process(false)
	var tall: float = line.get_viewport_rect().size.y - 300.0
	l.lift(line, tall)
	assert_almost_eq(layer.offset.y, 300.0 - KeyboardLift.ROOM - line.get_rect().end.y, 0.1)
	l.lift(line, 0.0)
	assert_eq(layer.offset.y, 0.0, "and comes down again")


## The largest castle there is: eight kinds of ammunition, seven relatives.
func test_every_button_is_on_the_screen() -> void:
	var home: CastleData = CastleData.load_file("res://data/castles/home.json")
	var sim := Simulation.new()
	add_child_autofree(sim)
	sim.build(home)
	for p: Vector2 in SCREENS:
		var glass: SubViewport = _glass(p)
		var hud := SiegeHud.new()
		glass.add_child(hud)
		hud.setup(home, sim)
		hud.show_controls(true)
		await wait_seconds(0.8)
		_assert_inside(glass, "the siege on %s" % p)
		glass.free()


func test_every_tool_is_on_the_screen() -> void:
	Game.plan = CastlePlan.example("test")
	Game.plan["name"] = "Wolfenbuttelshausen Castle, Lower Annexe"
	for p: Vector2 in SCREENS:
		var glass: SubViewport = _glass(p)
		glass.add_child((load("res://drawing/drawing.tscn") as PackedScene).instantiate())
		await wait_seconds(0.4)
		_assert_inside(glass, "the drawing office on %s" % p)
		glass.free()
	Game.plan = {}


## A screen of so many points, with the notch.
func _glass(p: Vector2) -> SubViewport:
	_room(p)
	var glass := SubViewport.new()
	var unit: float = minf(p.x / 1280.0, p.y / 720.0) * Handheld.enlarge(p)
	glass.size = Vector2i((p / unit).round())
	add_child_autofree(glass)
	return glass


func _assert_inside(glass: SubViewport, where: String) -> void:
	# A thumb needs a little room at the sides.
	var all := Rect2(8.0, 0.0, glass.size.x - 16.0, glass.size.y)
	var seen: int = 0
	for n: Node in glass.find_children("*", "Control", true, false):
		var c := n as Control
		if not (c is BaseButton or c is LoadPicker) or not c.is_visible_in_tree():
			continue
		# What scrolls may well be out of sight.
		var up: Node = c.get_parent()
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		if up != null:
			continue
		seen += 1
		var box: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
		assert_true(all.encloses(box), "%s: %s %s" % [where, c, box])
	assert_gt(seen, 6, where)
