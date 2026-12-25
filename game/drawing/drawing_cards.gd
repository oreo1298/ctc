# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name DrawingCards
extends Control
## The papers that lie on top of the drawing: the orders for the siege, the
## shelf with the other castles, and the code to send to a friend.

signal closed
signal wants(plan: Dictionary)
signal besiege(plan: Dictionary)
signal said(text: String)

var blueprint: Blueprint

var _box: VBoxContainer
var _dialog: FileDialog


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	# Nothing behind a paper is to be touched.
	mouse_filter = Control.MOUSE_FILTER_STOP


func is_open() -> bool:
	return visible


func close() -> void:
	if not visible:
		return
	visible = false
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	_dialog = null
	closed.emit()


func _sheet(title: String, wide: float) -> VBoxContainer:
	for c: Node in get_children():
		remove_child(c)
		c.queue_free()
	visible = true
	var shade := ColorRect.new()
	shade.color = Color(Paper.NIGHT, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Paper.sheet(Vector2(40, 26)))
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(p)
	Handheld.keep(p)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = wide
	v.add_theme_constant_override("separation", 10)
	p.add_child(v)
	var t: Label = Paper.label(title, 34, Paper.INK, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_box = v
	return v


func _button(text: String, cb: Callable, red: bool = false) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = "RedButton" if red else ""
	b.add_theme_font_size_override("font_size", roundi(20 * Settings.text_scale))
	b.pressed.connect(Foley.tap.bind("ui_press"))
	b.pressed.connect(cb)
	return b


func _row(buttons: Array[Button], to: Control = null) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	for b: Button in buttons:
		h.add_child(b)
	(to if to != null else _box).add_child(h)
	return h


func _field(label: String, text: String, hint: String, most: int, done: Callable) -> LineEdit:
	var l: Label = Paper.label(label, 18, Paper.INK_SOFT)
	_box.add_child(l)
	var e := LineEdit.new()
	e.text = text
	e.placeholder_text = hint
	e.max_length = most
	e.text_changed.connect(func(t: String) -> void: done.call(t))
	_box.add_child(e)
	return e


# --------------------------------------------------------------------- orders ---
func orders() -> void:
	_sheet(tr("Orders for the siege"), 640.0)
	var plan: Dictionary = blueprint.doc
	_field(
		tr("Name of the castle"),
		str(plan["name"]),
		tr("My Castle"),
		40,
		func(t: String) -> void:
			var given: String = CastlePlan.words(t, 40)
			blueprint.set_plan("name", given if given != "" else "My Castle")
	)
	var lines: Array = plan["lines"]
	_field(
		tr("Why it has to go, in the King's words"),
		str(lines[0]) if not lines.is_empty() else "",
		tr("They know what they did."),
		120,
		func(t: String) -> void:
			var given: String = CastlePlan.words(t, 120)
			blueprint.set_plan("lines", [given] if given != "" else [])
	)
	_field(
		tr("And what he says when it is gone"),
		str(plan["verdict"]),
		tr("Much better."),
		120,
		func(t: String) -> void: blueprint.set_plan("verdict", CastlePlan.words(t, 120))
	)
	_box.add_child(Paper.label(tr("What he may throw at it"), 18, Paper.INK_SOFT))
	var grid := HFlowContainer.new()
	grid.alignment = FlowContainer.ALIGNMENT_CENTER
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	_box.add_child(grid)
	for a: Dictionary in Data.ammo:
		var id: String = str(a["id"])
		if id != "boulder":
			_shots(grid, id, tr(str(a["name"])))
	_row([_button(tr("Done"), close, true)])


func _shots(grid: Control, id: String, what: String) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	grid.add_child(v)
	var pic := TextureRect.new()
	pic.texture = Paper.icon("ammo_" + id)
	pic.custom_minimum_size = Vector2(64, 64)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.tooltip_text = what
	v.add_child(pic)
	var h := HBoxContainer.new()
	v.add_child(h)
	var n: Label = Paper.label("", 22, Paper.INK, true)
	n.custom_minimum_size.x = 24
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var show_n := func() -> void: n.text = str(int(blueprint.doc["supply"].get(id, 0)))
	for by: int in [-1, 1]:
		var b: Button = _button(
			"−" if by < 0 else "+",
			func() -> void:
				var now: int = int(blueprint.doc["supply"].get(id, 0))
				blueprint.supply(id, clampi(now + by, 0, CastlePlan.SUPPLY_MOST))
				show_n.call()
		)
		b.custom_minimum_size = Vector2(44, 44)
		b.add_theme_font_size_override("font_size", roundi(26 * minf(Settings.text_scale, 1.2)))
		var tints: Dictionary[String, Color] = {
			"normal": Color("b99f78"), "hover": Color("cdb48c"), "pressed": Color("a0875f")
		}
		for s: String in tints:
			var box: StyleBoxTexture = Paper.box(Paper.DISC, 0.0, Vector2.ZERO, 4.0)
			box.modulate_color = tints[s]
			b.add_theme_stylebox_override(s, box)
		h.add_child(b)
		if by < 0:
			h.add_child(n)
	show_n.call()


# ---------------------------------------------------------------------- shelf ---
func shelf() -> void:
	_sheet(tr("Your castles"), 760.0)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 300
	_box.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	scroll.add_child(v)
	for c: Dictionary in Shelf.list():
		_castle(v, c)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	_box.add_child(line)
	var code := LineEdit.new()
	code.placeholder_text = tr("A castle code from somebody else")
	code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code.max_length = ShareCode.MAX_CODE_CHARS
	line.add_child(code)
	line.add_child(_button(tr("Open it"), func() -> void: open_code(code.text)))
	var row: Array[Button] = [
		_button(tr("A new one"), func() -> void: wants.emit(CastlePlan.fresh(Shelf.new_id())))
	]
	if OS.has_feature("pc"):
		row.append(_button(tr("From a file…"), _ask_file.bind(true)))
	row.append(_button(tr("Back"), close, true))
	_row(row)


func _castle(v: Control, c: Dictionary) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_constant_override("separation", 0)
	h.add_child(t)
	var here: bool = str(c["id"]) == str(blueprint.doc.get("id", "")) and not bool(c["old"])
	# What a player typed is never translated.
	var n: Label = Paper.label(str(c["name"]), 23, Paper.CRIMSON if here else Paper.INK, true)
	n.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	n.clip_text = true
	n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(n)
	var about: String = tr("Rooms: %d · People: %d") % [int(c["rooms"]), int(c["people"])]
	var par: Dictionary = c["par"]
	if not par.is_empty():
		about += " · " + tr("Gold in %d") % int(par["gold"])
	if bool(c["old"]):
		about += " · " + tr("from the classic game")
	t.add_child(Paper.label(about, 16, Paper.INK_SOFT))
	h.add_child(_button(tr("Draw"), _take.bind(c)))
	h.add_child(
		_button(tr("Besiege"), func() -> void: besiege.emit(Shelf.read(str(c["path"]))["plan"]))
	)
	h.add_child(_button("✕", _sure.bind(c)))


func _take(c: Dictionary) -> void:
	var p: Dictionary = Shelf.read(str(c["path"]))["plan"]
	if bool(c["old"]):
		p["id"] = Shelf.new_id()
	wants.emit(p)


func _sure(c: Dictionary) -> void:
	_sheet(tr("Throw it away?"), 480.0)
	var l: Label = Paper.label(tr("“%s” will be gone for good.") % str(c["name"]), 21)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	_row([_button(tr("Keep it"), shelf), _button(tr("Throw away"), _throw_away.bind(c), true)])


func _throw_away(c: Dictionary) -> void:
	Shelf.throw_away(str(c["path"]))
	if str(c["id"]) == str(blueprint.doc.get("id", "")) and not bool(c["old"]):
		wants.emit(CastlePlan.fresh(Shelf.new_id()))
	shelf()


func open_code(text: String) -> void:
	var r: Dictionary = PlanCode.decode(text)
	if str(r["error"]) != "":
		said.emit(tr(str(r["error"])))
		return
	wants.emit(Shelf.adopt(r["plan"]))


# ---------------------------------------------------------------------- share ---
func share() -> void:
	_sheet(tr("Send it to somebody"), 640.0)
	var plan: Dictionary = CastlePlan.clean(blueprint.doc)
	var code: String = PlanCode.encode(plan)
	var t := TextEdit.new()
	t.text = code
	t.editable = false
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.custom_minimum_size.y = 150
	t.add_theme_font_size_override("font_size", 15)
	_box.add_child(t)
	var tip: String = tr("The whole castle is in there. No account, no server, no internet.")
	if not plan.has("par"):
		tip = tr("Win against it yourself first, and it comes with medals to aim for.")
	var l: Label = Paper.label(tip, 18, Paper.INK_SOFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	var row: Array[Button] = [_button(tr("Copy code"), _copy.bind(code), true)]
	if OS.has_feature("pc"):
		row.append(_button(tr("Save as a file…"), _ask_file.bind(false)))
	row.append(_button(tr("Back"), close))
	_row(row)


func _copy(code: String) -> void:
	DisplayServer.clipboard_set(code)
	said.emit(tr("Copied. Paste it into a message."))
	close()


func _ask_file(open_one: bool) -> void:
	_dialog = FileDialog.new()
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.use_native_dialog = true
	_dialog.file_mode = (
		FileDialog.FILE_MODE_OPEN_FILE if open_one else FileDialog.FILE_MODE_SAVE_FILE
	)
	_dialog.filters = PackedStringArray(["*.json ; " + tr("Siegefall castle")])
	if not open_one:
		_dialog.current_file = CastlePlan.slug(str(blueprint.doc["name"])) + ".json"
	_dialog.file_selected.connect(_on_file.bind(open_one))
	add_child(_dialog)
	_dialog.popup_centered(Vector2i(820, 560))


func _on_file(path: String, open_one: bool) -> void:
	if open_one:
		var r: Dictionary = Shelf.read(path)
		if str(r["error"]) != "":
			said.emit(tr(str(r["error"])))
		else:
			wants.emit(Shelf.adopt(r["plan"]))
		return
	if not path.ends_with(".json"):
		path += ".json"
	if Shelf.write(path, CastlePlan.clean(blueprint.doc)):
		said.emit(tr("Saved as %s.") % path.get_file())
		close()
	else:
		said.emit(tr("It cannot be saved there. Another folder, perhaps?"))
