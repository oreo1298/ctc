# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name DrawingOffice
extends Node3D
## Where the player draws castles of their own (docs/DESIGN.md §5.4). What is
## drawn is the real thing, standing in the real weather; this scene turns
## mouse, fingers and keys into changes to the Blueprint, and keeps every
## change on the shelf.

const NAME_MOST: float = 250.0
const DRAG_PX: float = 7.0
const NEAR_MOUSE: float = 20.0
const NEAR_FINGER: float = 36.0
## Seconds after a change that it is written down.
const SAVE_AFTER: float = 0.8

var blueprint := Blueprint.new()
var board: Board
var overlay: DrawingOverlay
var drawer: Drawer
var inspector: Inspector
var cards: DrawingCards

var _ui: Control
var _curtain: Curtain
var _name: Button
var _undo: Button
var _redo: Button
var _slip: PanelContainer
var _slip_text: Label
var _slip_for: float = 0.0
var _top: Control
## "", "press", "pan", "grip", "move", "new" or "pinch".
var _drag: String = ""
var _side: String = ""
var _press: Vector2 = Vector2.ZERO
var _press_m: Vector2 = Vector2.ZERO
var _pointer: Vector2 = Vector2.ZERO
var _moved: bool = false
var _pending: bool = false
var _new: Array[String] = []
var _nudge: Vector2 = Vector2.ZERO
var _touches: Dictionary[int, Vector2] = {}
var _finger: bool = false
var _save_in: float = -1.0
var _faults: Array[Dictionary] = []
var _marked: float = 0.0
var _after_trial: float = -1.0
var _leaving: bool = false


func _ready() -> void:
	Quality.apply(get_viewport())
	board = Board.new()
	board.tier = Quality.tier()
	add_child(board)
	board.tried.connect(_on_tried)
	blueprint.load_plan(_first_plan())
	_interface()
	board.open(blueprint.doc)
	board.stage.effects.gentle = Settings.reduce_flashing
	blueprint.changed.connect(_on_changed)
	_judge()
	_refresh()
	_dev_options()
	_open.call_deferred()


func _first_plan() -> Dictionary:
	if not Game.plan.is_empty():
		return CastlePlan.clean(Game.plan)
	if not Game.cli.has("no-save"):
		for c: Dictionary in Shelf.list():
			if not bool(c["old"]):
				return Shelf.read(str(c["path"]))["plan"]
	return CastlePlan.clean(CastlePlan.example(Shelf.new_id()))


func _open() -> void:
	for i: int in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_curtain.set_shut(false)


func _exit_tree() -> void:
	_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save()


# ------------------------------------------------------------------ interface ---
func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = Paper.theme(Settings.text_scale)
	layer.add_child(_ui)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/vignette.gdshader")
	m.set_shader_parameter("dark", 0.45)
	shade.material = m
	_ui.add_child(shade)
	overlay = DrawingOverlay.new()
	overlay.board = board
	overlay.blueprint = blueprint
	_ui.add_child(overlay)
	var safe := Control.new()
	safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(safe)
	UiTheme.fit_safe_area(safe)
	_top_bar(safe)
	drawer = Drawer.new()
	drawer.anchor_bottom = 1.0
	drawer.offset_left = 12
	drawer.offset_top = 78
	drawer.offset_bottom = -12
	safe.add_child(drawer)
	drawer.picked.connect(_on_picked)
	drawer.pulled.connect(_on_pulled)
	drawer.sent.connect(_on_sent)
	drawer.opened.connect(_on_drawer)
	drawer.site.connect(blueprint.use_site)
	drawer.sky.connect(func(id: String) -> void: blueprint.set_plan("look", id))
	drawer.wind.connect(func(v: float) -> void: blueprint.set_plan("wind", v))
	inspector = Inspector.new()
	inspector.blueprint = blueprint
	inspector.set_anchors_preset(Control.PRESET_FULL_RECT)
	safe.add_child(inspector)
	inspector.house.connect(func(i: int) -> void: blueprint.choose({"kind": "house", "i": i}))
	_slip = PanelContainer.new()
	_slip.add_theme_stylebox_override("panel", Paper.sheet(Vector2(24, 10)))
	_slip.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_slip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_slip.offset_top = 84
	_slip.offset_left = 50
	_slip.offset_right = 50
	_slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip.visible = false
	safe.add_child(_slip)
	_slip_text = Paper.label("", 19)
	_slip.add_child(_slip_text)
	cards = DrawingCards.new()
	cards.blueprint = blueprint
	_ui.add_child(cards)
	cards.wants.connect(_on_wants)
	cards.besiege.connect(func(p: Dictionary) -> void: _besiege(p))
	cards.said.connect(func(t: String) -> void: say(t))
	# It would take the arrow keys away from whatever is being moved.
	if Settings.one_button:
		_ui.add_child(ButtonScan.new())
	_curtain = Curtain.new()
	layer.add_child(_curtain)
	_curtain.set_shut(true, true)


func _top_bar(to: Control) -> void:
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_TOP_WIDE)
	h.offset_left = 12
	h.offset_right = -12
	h.offset_top = 12
	h.add_theme_constant_override("separation", 8)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	to.add_child(h)
	_top = h
	_button(h, tr("Back"), leave, tr("Everything is kept on the shelf (Esc)"))
	_name = _button(h, "", func() -> void: _paper(cards.orders), tr("Name, shots and speeches"))
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_undo = _button(h, "↶", blueprint.undo, tr("Undo (Ctrl+Z)"))
	_redo = _button(h, "↷", blueprint.redo, tr("Redo (Ctrl+Y)"))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(gap)
	_button(
		h,
		tr("Castles"),
		func() -> void: _paper(cards.shelf),
		tr("Your castles, and other people's")
	)
	_button(h, tr("Send"), func() -> void: _paper(cards.share), tr("A code for somebody else"))
	_button(h, tr("Will it stand?"), try_it, tr("Take the scaffolding away (T)"))
	var go: Button = _button(h, tr("Besiege it"), func() -> void: _besiege({}), tr("Play it (F5)"))
	go.theme_type_variation = "RedButton"
	Handheld.keep(h, Vector2.ZERO, 24.0)


## A long name must not push the other buttons off the screen.
func _show_name(text: String) -> void:
	_name.text = text
	_name.tooltip_text = "%s\n%s" % [text, tr("Name, shots and speeches")]
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var font: Font = _name.get_theme_font("font")
	var px: int = _name.get_theme_font_size("font_size")
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	wide += _name.get_theme_stylebox("normal").get_minimum_size().x + 2.0
	_name.custom_minimum_size.x = clampf(ceilf(wide), 50.0, NAME_MOST)


func _button(to: Control, text: String, cb: Callable, tip: String) -> Button:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(50, 50)
	b.add_theme_font_size_override("font_size", roundi(19 * minf(Settings.text_scale, 1.2)))
	b.pressed.connect(Foley.tap.bind("ui_press"))
	b.pressed.connect(cb)
	to.add_child(b)
	return b


func say(text: String, seconds: float = 3.6) -> void:
	_slip_text.text = text
	_slip.visible = text != ""
	_slip_for = seconds


func _paper(which: Callable) -> void:
	_drop()
	which.call()


# -------------------------------------------------------------------- changes ---
func _on_changed() -> void:
	board.show_plan(blueprint.doc, not blueprint.trying() or _drag == "")
	if not blueprint.trying():
		_judge()
		_save_in = SAVE_AFTER
	_refresh()


func _refresh() -> void:
	_show_name(str(blueprint.doc["name"]))
	_undo.disabled = not blueprint.can_undo()
	_redo.disabled = not blueprint.can_redo()
	inspector.refresh()
	overlay.busy = blueprint.trying()
	var who: Array[String] = []
	for p: Dictionary in blueprint.doc["people"]:
		if p["who"] != "knight":
			who.append(str(p["who"]))
	drawer.set_busy(who)
	drawer.set_land(str(blueprint.doc["look"]), float(blueprint.doc["wind"]))


func _judge() -> void:
	_faults = blueprint.faults()
	overlay.wrong = []
	for f: Dictionary in _faults:
		overlay.wrong.append_array(f["els"])
	if _faults.is_empty():
		if _slip_for > 900.0:
			say("")
	else:
		# Until it has been seen to.
		say(tr(str(_faults[0]["text"])), 999.0)


func _on_wants(plan: Dictionary) -> void:
	_save()
	cards.close()
	Game.plan = {}
	blueprint.load_plan(plan)
	board.overview()


func _save() -> void:
	_save_in = -1.0
	var p: Dictionary = blueprint.doc
	if p.is_empty() or Game.cli.has("no-save"):
		return
	# A board nobody has drawn on is not a castle yet.
	if (p["rooms"] as Array).is_empty() and (p["pieces"] as Array).is_empty():
		if (p["people"] as Array).is_empty():
			return
	if (
		blueprint.can_undo()
		or p.has("par")
		or not FileAccess.file_exists(Shelf.path_of(str(p["id"])))
	):
		Shelf.save(CastlePlan.clean(p))


func try_it() -> void:
	_drop()
	blueprint.choose({})
	overlay.wrong = []
	say(tr("The scaffolding comes away…"), 9.0)
	board.overview()
	board.try_it(blueprint.doc)
	_after_trial = -1.0


func _on_tried(moved: Array[String]) -> void:
	if _after_trial >= 0.0:
		return
	_after_trial = 1.5 if not moved.is_empty() else 0.6
	if moved.is_empty():
		say(tr("It stands. The masons are as surprised as you are."), 4.0)
	else:
		say(tr("Not all of it. What moved is outlined in red."), 6.0)
	overlay.wrong = moved


## Off to the engine with this one, or with the one on the board.
func _besiege(plan: Dictionary) -> void:
	if _leaving:
		return
	if plan.is_empty():
		for f: Dictionary in _faults:
			if bool(f["stop"]):
				say(tr(str(f["text"])), 999.0)
				return
		plan = CastlePlan.clean(blueprint.doc)
	_save()
	await _go()
	Game.besiege_plan(plan, "board")


func leave() -> void:
	if _leaving:
		return
	_save()
	Game.plan = {}
	await _go()
	Game.goto_menu()


func _go() -> void:
	_leaving = true
	Foley.tap("curtain")
	_curtain.set_shut(true)
	await _curtain.closed


# --------------------------------------------------------------------- pointer ---
func _on_picked(kind: String, _id: String) -> void:
	blueprint.cancel()
	_drag = ""
	if kind != "":
		blueprint.choose({})


## Chosen without a pointer: it goes in the middle, to be moved from there.
func _on_sent(kind: String, id: String) -> void:
	_drop()
	if _is_full(kind):
		return
	blueprint.put(kind, id, board.middle)
	_set_down()
	get_viewport().gui_release_focus()


func _on_pulled(kind: String, id: String) -> void:
	if _is_full(kind):
		return
	_new = [kind, id]
	_drag = "new"
	_pending = false


func _on_drawer(t: String) -> void:
	var was: bool = overlay.pins
	overlay.pins = t == "land"
	if overlay.pins != was and board.castle != null:
		board.overview(false, false, blueprint.doc["ground"] if overlay.pins else [])
	if blueprint.sel.get("kind") == "point" and t != "land":
		blueprint.choose({})


func _is_full(kind: String) -> bool:
	var where: String = {"room": "rooms", "piece": "pieces", "person": "people"}[kind]
	if not blueprint.full(where):
		return false
	say(tr("That is as much as one castle can hold."))
	return true


## Whatever is going on, stop it.
func _drop() -> void:
	drawer.put_away()
	_new = []
	_drag = ""
	_pending = false
	_nudge = Vector2.ZERO
	blueprint.cancel()


func _near() -> float:
	return NEAR_FINGER if _finger else NEAR_MOUSE


## A thing on its way out of the drawer: the drawer still thinks the pointer
## is its own, so this listens before it does.
func _input(event: InputEvent) -> void:
	if _drag != "new":
		return
	if event is InputEventMouseMotion:
		_pointer = (event as InputEventMouseMotion).position
		_pending = true
	elif event is InputEventMouseButton and not event.is_pressed():
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_drag = ""
			if _over_drawer(_pointer) or not blueprint.trying():
				blueprint.cancel()
			else:
				_set_down()


func _over_drawer(px: Vector2) -> bool:
	return drawer.get_global_rect().has_point(px)


func _set_down() -> void:
	blueprint.commit()
	Foley.tap("place")


func _unhandled_input(event: InputEvent) -> void:
	if cards.is_open():
		if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			cards.close()
		return
	if board.trying():
		if event is InputEventMouseButton or event is InputEventKey:
			if event.is_pressed():
				_end_trial()
		return
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		_touch(event)
	elif event is InputEventMagnifyGesture:
		var g := event as InputEventMagnifyGesture
		board.zoom(1.0 / g.factor, g.position)
	elif event is InputEventPanGesture:
		board.pan((event as InputEventPanGesture).delta * -24.0)
	elif event is InputEventMouseButton:
		_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventKey:
		_key(event as InputEventKey)


func _mouse_button(e: InputEventMouseButton) -> void:
	get_viewport().set_input_as_handled()
	_pointer = e.position
	match e.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if e.pressed:
				board.zoom(1.0 / 1.12, e.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				board.zoom(1.12, e.position)
		MOUSE_BUTTON_MIDDLE, MOUSE_BUTTON_RIGHT:
			if e.pressed:
				_drag = "pan"
				_moved = false
			else:
				if e.button_index == MOUSE_BUTTON_RIGHT and not _moved:
					_back_out()
				_drag = ""
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				_finger = e.device == InputEvent.DEVICE_ID_EMULATION
				_down(e.position)
			else:
				_up()


func _down(px: Vector2) -> void:
	get_viewport().gui_release_focus()
	_end_nudge()
	_press = px
	_press_m = board.to_m(px)
	_moved = false
	_side = ""
	if drawer.held != "":
		_new = [drawer.held.get_slice(":", 0), drawer.held.get_slice(":", 1)]
		if not _is_full(_new[0]):
			blueprint.put(_new[0], _new[1], _press_m)
			_set_down()
		if not Input.is_key_pressed(KEY_SHIFT) or _new[0] == "person" and _new[1] != "knight":
			drawer.put_away()
		_drag = ""
		return
	_side = overlay.grip_at(px, _near())
	if _side != "":
		_drag = "grip"
		return
	if overlay.pins:
		var pin: Dictionary = blueprint.pick_point(_press_m, _near() * board.per_px())
		if pin.is_empty() and _on_ground():
			blueprint.begin()
			if blueprint.add_point(_press_m):
				blueprint.commit(true)
				pin = blueprint.sel
			else:
				blueprint.cancel()
		if not pin.is_empty():
			blueprint.choose(pin)
			_drag = "move"
			return
	var hit: Dictionary = blueprint.pick(_press_m, _near() * board.per_px())
	if hit.is_empty():
		_drag = "pan"
		return
	# Pulling at a building that is chosen as a whole moves all of it.
	if blueprint.sel.get("kind") == "house" and hit["kind"] == "room":
		if int(hit["i"]) in blueprint.house(int(blueprint.sel["i"])):
			_drag = "move"
			return
	blueprint.choose(hit)
	_drag = "move"


func _on_ground() -> bool:
	var y: float = CastlePlan.height_at(CastlePlan.ground_of(blueprint.doc), _press_m.x)
	return absf(y - _press_m.y) < maxf(0.3, _near() * board.per_px())


func _up() -> void:
	if _pending:
		_follow()
	if _drag in ["move", "grip"] and blueprint.trying():
		_drag = ""
		_set_down()
	elif _drag == "pan" and not _moved:
		blueprint.choose({})
	_drag = ""


func _mouse_motion(e: InputEventMouseMotion) -> void:
	_pointer = e.position
	if _drag in ["pan", "move", "grip"] and not _moved:
		if e.position.distance_to(_press) < DRAG_PX and _drag != "pan":
			return
		_moved = _moved or e.position.distance_to(_press) >= DRAG_PX * 0.5
	match _drag:
		"pan":
			board.pan(e.relative)
		"move", "grip":
			_pending = true
		"":
			if drawer.held != "":
				_pending = true
			else:
				overlay.hover = blueprint.pick(board.to_m(e.position), NEAR_MOUSE * board.per_px())


## Once a frame at most: bring what is being dragged to the pointer.
func _follow() -> void:
	_pending = false
	var at: Vector2 = board.to_m(_pointer)
	match _drag:
		"move":
			blueprint.drag(at - _press_m)
		"grip":
			blueprint.stretch(_side, at)
		"new":
			if _over_drawer(_pointer):
				blueprint.cancel()
			else:
				blueprint.put(_new[0], _new[1], at)
		"":
			if drawer.held != "" and not _over_drawer(_pointer):
				var kind: String = drawer.held.get_slice(":", 0)
				blueprint.put(kind, drawer.held.get_slice(":", 1), at)


func _touch(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		if t.pressed:
			_touches[t.index] = t.position
		else:
			_touches.erase(t.index)
		if _touches.size() == 2:
			blueprint.cancel()
			_pending = false
			_drag = "pinch"
		elif _drag == "pinch":
			_drag = ""
		return
	var d := e as InputEventScreenDrag
	if _drag == "pinch" and _touches.size() == 2 and _touches.has(d.index):
		var was: Array = _touches.values()
		_touches[d.index] = d.position
		var now: Array = _touches.values()
		var before: float = (was[0] as Vector2).distance_to(was[1])
		var after: float = (now[0] as Vector2).distance_to(now[1])
		var mid: Vector2 = ((now[0] as Vector2) + (now[1] as Vector2)) * 0.5
		if after > 8.0 and before > 8.0:
			board.zoom(before / after, mid)
		board.pan(mid - ((was[0] as Vector2) + (was[1] as Vector2)) * 0.5)
	else:
		_touches[d.index] = d.position


# ------------------------------------------------------------------------ keys ---
func _key(e: InputEventKey) -> void:
	if not e.pressed:
		if e.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			_end_nudge()
		return
	var ctrl: bool = e.is_command_or_control_pressed()
	var far: float = 1.0 if e.shift_pressed else 0.1
	var handled: bool = true
	match e.keycode:
		KEY_Z when ctrl:
			if e.shift_pressed:
				blueprint.redo()
			else:
				blueprint.undo()
		KEY_Y when ctrl:
			blueprint.redo()
		KEY_D when ctrl:
			blueprint.copy()
		KEY_DELETE, KEY_BACKSPACE:
			if not blueprint.sel.is_empty():
				blueprint.remove()
		KEY_Q:
			blueprint.turn_chosen(1)
		KEY_E:
			blueprint.turn_chosen(-1)
		KEY_F:
			blueprint.flip()
		KEY_T:
			try_it()
		KEY_F5:
			_besiege({})
		KEY_HOME:
			board.overview(false, e.shift_pressed)
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			var t: String = Drawer.TABS[e.keycode - KEY_1]
			drawer.open("" if drawer.tab == t else t)
		KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
			board.zoom(1.0 / 1.2, get_viewport().get_visible_rect().size * 0.5)
		KEY_MINUS, KEY_KP_SUBTRACT:
			board.zoom(1.2, get_viewport().get_visible_rect().size * 0.5)
		KEY_LEFT:
			_push(Vector2.LEFT * far)
		KEY_RIGHT:
			_push(Vector2.RIGHT * far)
		KEY_UP:
			_push(Vector2(0.0, far))
		KEY_DOWN:
			_push(Vector2(0.0, -far))
		KEY_ESCAPE:
			_back_out(true)
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


## Held keys add up, so that a room can be pushed away from its neighbour.
func _push(by: Vector2) -> void:
	if blueprint.sel.is_empty():
		board.pan(-by * Vector2(1.0, -1.0) * 300.0)
		return
	_nudge += by
	blueprint.drag(_nudge)


func _end_nudge() -> void:
	if _nudge != Vector2.ZERO:
		_nudge = Vector2.ZERO
		blueprint.commit()


func _back_out(may_leave: bool = false) -> void:
	if drawer.held != "" or blueprint.trying():
		_drop()
	elif not blueprint.sel.is_empty():
		blueprint.choose({})
	elif may_leave:
		leave()


func _end_trial() -> void:
	_after_trial = -1.0
	board.stop_trial()
	_refresh()


func _process(dt: float) -> void:
	if _pending:
		_follow()
	if _slip_for > 0.0 and _slip_for < 900.0:
		_slip_for -= dt
		if _slip_for <= 0.0:
			say("")
			_judge_again()
	if _save_in >= 0.0:
		_save_in -= dt
		if _save_in < 0.0:
			_save()
	if _after_trial >= 0.0 and board.trying():
		_after_trial -= dt
		if _after_trial < 0.0:
			_end_trial()


func _judge_again() -> void:
	if not _faults.is_empty() and not board.trying():
		say(tr(str(_faults[0]["text"])), 999.0)


## For pictures and tests: --plan=SF2… --tab=person --choose=room:1
## --paper=orders --stand
func _dev_options() -> void:
	if Game.cli.has("tab"):
		drawer.open(str(Game.cli["tab"]))
	if Game.cli.has("choose"):
		var c: String = str(Game.cli["choose"])
		blueprint.choose({"kind": c.get_slice(":", 0), "i": int(c.get_slice(":", 1))})
		if Game.cli.has("more"):
			inspector._toggle(str(Game.cli["more"]))
	if Game.cli.has("paper"):
		cards.call(str(Game.cli["paper"]))
	if Game.cli.has("stand"):
		get_tree().create_timer(0.6).timeout.connect(try_it)
