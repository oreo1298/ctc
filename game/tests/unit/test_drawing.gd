# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The drawing office, driven with real input events: out of the drawer, onto
## the board, pulled about, tried out, written down, and besieged.

var d: DrawingOffice


func before_each() -> void:
	Shelf.root = "user://test_drawing"
	_wipe()
	Game.plan = {}
	Game.cli.erase("no-save")
	d = (load("res://drawing/drawing.tscn") as PackedScene).instantiate()
	add_child_autofree(d)
	await wait_physics_frames(2)
	d.blueprint.load_plan(CastlePlan.fresh("test"))
	d.board.middle = Vector2(33.0, 5.0)
	d.board.tall = 17.0
	d.board.look(true)


func after_each() -> void:
	Game.plan = {}
	_wipe()
	Shelf.root = ""


func _wipe() -> void:
	for c: Dictionary in Shelf.list():
		Shelf.throw_away(str(c["path"]))


func _mouse(px: Vector2, down: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = down
	e.position = px
	d._input(e)
	d._unhandled_input(e)


func _click(m: Vector2) -> void:
	_mouse(d.board.to_px(m), true)
	_mouse(d.board.to_px(m), false)


func _drag(from: Vector2, to: Vector2) -> void:
	_mouse(from, true)
	var last: Vector2 = from
	for k: int in range(1, 6):
		var e := InputEventMouseMotion.new()
		e.position = from.lerp(to, k / 5.0)
		e.relative = e.position - last
		last = e.position
		d._unhandled_input(e)
		d._process(0.0)
	_mouse(to, false)


func _key(code: Key, ctrl: bool = false) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.pressed = down
		e.ctrl_pressed = ctrl
		d._unhandled_input(e)


func _tap_tile(key: String) -> void:
	d.drawer._pointed = true
	d.drawer._on_tile(key.get_slice(":", 0), key.get_slice(":", 1))


func test_from_the_drawer_to_the_board() -> void:
	_tap_tile("room:hall")
	_click(Vector2(33.0, 3.0))
	assert_eq((d.blueprint.doc["rooms"] as Array).size(), 1)
	assert_eq(str(d.blueprint.sel["kind"]), "room")
	assert_eq(d.board.castle.rooms.size(), 1, "and there it stands")
	_tap_tile("person:odo")
	_click(Vector2(33.0, 1.0))
	assert_true(d.drawer.busy.has("odo"), "he is here already")
	assert_eq(d._faults.size(), 0)


func test_pulled_straight_out() -> void:
	d.drawer.pulled.emit("piece", "keg")
	var e := InputEventMouseMotion.new()
	e.position = d.board.to_px(Vector2(35.0, 2.0))
	d._input(e)
	d._process(0.0)
	assert_true(d.blueprint.trying(), "still in the air")
	_mouse(e.position, false)
	assert_eq((d.blueprint.doc["pieces"] as Array).size(), 1)
	assert_almost_eq(float(d.blueprint.doc["pieces"][0]["at"][1]), 0.42, 0.02, "on the ground")


func test_pulling_things_about() -> void:
	_tap_tile("room:hall")
	_click(Vector2(33.0, 3.0))
	_click(Vector2(25.0, 8.0))
	assert_eq(d.blueprint.sel, {}, "a tap on nothing lets go")
	var at: Vector2 = d.board.to_px(Vector2(33.0, 1.0))
	_drag(at, at + Vector2(120, 0))
	var b: Rect2 = CastlePlan.box(d.blueprint.doc["rooms"][0])
	assert_gt(b.position.x, 32.0)
	# By its right wall.
	var side: Vector2 = Vector2.ZERO
	for g: Dictionary in d.overlay.grips():
		if g["side"] == "right":
			side = g["at"]
	_drag(side, side + Vector2(60, 0))
	assert_gt(CastlePlan.box(d.blueprint.doc["rooms"][0]).size.x, b.size.x + 0.5)
	_key(KEY_Z, true)
	assert_almost_eq(CastlePlan.box(d.blueprint.doc["rooms"][0]).size.x, b.size.x, 0.01)


func test_keys_push_a_room_away_from_its_neighbour() -> void:
	for x: float in [31.0, 35.2]:
		_tap_tile("room:store")
		_click(Vector2(x, 2.0))
	var was: float = CastlePlan.box(d.blueprint.doc["rooms"][1]).position.x
	for k: int in 9:
		var e := InputEventKey.new()
		e.keycode = KEY_RIGHT
		e.pressed = true
		d._unhandled_input(e)
	_key(KEY_RIGHT)
	assert_gt(CastlePlan.box(d.blueprint.doc["rooms"][1]).position.x, was + 0.6)
	_key(KEY_DELETE)
	assert_eq((d.blueprint.doc["rooms"] as Array).size(), 1)


func test_pins_shape_the_ground() -> void:
	d.drawer.open("land")
	d.board.look(true)
	var n: int = (d.blueprint.doc["ground"] as Array).size()
	var at: Vector2 = d.board.to_px(Vector2(30.0, 0.0))
	_drag(at, at + Vector2(0, -80))
	assert_eq((d.blueprint.doc["ground"] as Array).size(), n + 1)
	assert_gt(CastlePlan.height_at(CastlePlan.ground_of(d.blueprint.doc), 30.0), 1.0)


func test_everything_is_kept_on_the_shelf() -> void:
	_tap_tile("room:hall")
	_click(Vector2(33.0, 3.0))
	d._process(1.0)
	assert_eq(Shelf.list().size(), 1)
	assert_eq(int(Shelf.list()[0]["rooms"]), 1)


func test_what_stands_and_what_does_not() -> void:
	watch_signals(d.board)
	d.blueprint.load_plan(CastlePlan.clean(CastlePlan.example("test")))
	d.try_it()
	await wait_for_signal(d.board.tried, 12.0)
	assert_eq(get_signal_parameters(d.board, "tried")[0], [] as Array[String])
	d._end_trial()
	var bad: Dictionary = CastlePlan.fresh("test")
	bad["pieces"] = [{"kind": "post", "at": [34.0, 1.1], "size": [0.28, 2.2], "rot": 15.0}]
	d.blueprint.load_plan(CastlePlan.clean(bad))
	d.try_it()
	await wait_for_signal(d.board.tried, 12.0)
	assert_eq(get_signal_parameters(d.board, "tried")[0], ["piece:0"] as Array[String])


func test_nobody_at_home_is_no_siege() -> void:
	d._besiege({})
	assert_false(d._leaving)
	assert_true(d._slip.visible)


## The first finger comes as a mouse too, and that comes first.
func _finger(n: int, px: Vector2, down: bool) -> void:
	if n == 0:
		_mouse(px, down)
	var e := InputEventScreenTouch.new()
	e.index = n
	e.position = px
	e.pressed = down
	d._unhandled_input(e)


func test_two_fingers_look_around_and_move_nothing() -> void:
	_tap_tile("room:hall")
	_click(Vector2(33.0, 3.0))
	var was: Dictionary = d.blueprint.doc.duplicate(true)
	var tall: float = d.board.tall
	var a: Vector2 = d.board.to_px(Vector2(33.0, 1.0))
	_finger(0, a, true)
	_finger(1, a + Vector2(100, 0), true)
	var e := InputEventScreenDrag.new()
	e.index = 1
	e.position = a + Vector2(200, 0)
	d._unhandled_input(e)
	d._process(0.0)
	_finger(0, a, false)
	_finger(1, a + Vector2(200, 0), false)
	assert_almost_eq(d.board.tall, tall * 0.5, tall * 0.1, "twice as near")
	assert_eq(d.blueprint.doc, was)
	assert_eq(d._drag, "")
	assert_eq(str(d.blueprint.sel["kind"]), "room", "and it is still chosen")
