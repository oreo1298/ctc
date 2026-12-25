# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Inspector
extends Control
## What can be done to the chosen thing, along the bottom of the drawing;
## what there is to choose from comes out on the right.

signal house(i: int)

const THICKS: Array[float] = [0.5, 0.8, 1.2, 1.6]

var blueprint: Blueprint

var _bar: HFlowContainer
var _more: PanelContainer
var _more_title: Label
var _scroll: ScrollContainer
var _more_box: HFlowContainer
var _what: String = ""
var _shown: String = ""
var _for: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more = PanelContainer.new()
	_more.add_theme_stylebox_override("panel", Paper.sheet(Vector2(20, 16)))
	_more.anchor_left = 1.0
	_more.anchor_right = 1.0
	_more.anchor_bottom = 1.0
	_more.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_more.offset_top = 78
	_more.offset_bottom = -126
	_more.offset_left = -12
	_more.offset_right = -12
	_more.visible = false
	add_child(_more)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_more.add_child(v)
	_more_title = Paper.label("", 22, Paper.INK, true)
	v.add_child(_more_title)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.x = Drawer.TILE.x * 2.0 + 24.0
	v.add_child(_scroll)
	_more_box = HFlowContainer.new()
	_more_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_more_box.add_theme_constant_override("h_separation", 6)
	_more_box.add_theme_constant_override("v_separation", 6)
	_scroll.add_child(_more_box)
	_bar = HFlowContainer.new()
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bar.offset_left = 380
	_bar.offset_right = -12
	_bar.offset_bottom = -12
	_bar.alignment = FlowContainer.ALIGNMENT_CENTER
	_bar.add_theme_constant_override("h_separation", 6)
	_bar.add_theme_constant_override("v_separation", 6)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)


## Call whenever something may have changed; it only builds itself anew when
## something did.
func refresh() -> void:
	var e: Dictionary = blueprint.chosen()
	var kind: String = str(blueprint.sel.get("kind", ""))
	var like: Dictionary = e.duplicate()
	like.erase("at")
	like.erase("box")
	like.erase("size")
	var now: String = str([kind, blueprint.sel.get("i", -1), like, blueprint.trying()])
	if now == _shown:
		return
	if _for != blueprint.sel:
		_for = blueprint.sel
		_what = ""
	_shown = now
	for c: Node in _bar.get_children():
		_bar.remove_child(c)
		c.queue_free()
	visible = kind != "" and not blueprint.trying()
	if not visible:
		return
	match kind:
		"room":
			_room(e)
		"house":
			_say(tr("All of it"))
			_act(tr("Tear down"), blueprint.remove, tr("Delete (Del)"))
		"piece":
			_piece(e)
		"person":
			_person(e)
		"point":
			if (blueprint.doc["ground"] as Array).size() > 2:
				_act(tr("Pull out"), blueprint.remove, tr("Delete (Del)"))
	_open(_what)


func _say(text: String) -> void:
	var l: Label = Paper.on_picture(Paper.label(text, 22, Paper.BONE, true))
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.custom_minimum_size.y = 46
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_bar.add_child(l)


func _act(text: String, cb: Callable, tip: String = "", on: bool = false) -> void:
	var b := Button.new()
	b.text = text
	b.tooltip_text = tip
	b.theme_type_variation = "RedButton" if on else ""
	b.custom_minimum_size = Vector2(48, 46)
	b.add_theme_font_size_override("font_size", roundi(17 * minf(Settings.text_scale, 1.2)))
	b.pressed.connect(Foley.tap.bind("ui_press"))
	b.pressed.connect(cb)
	_bar.add_child(b)


func _toggle(what: String) -> void:
	_what = "" if _what == what else what
	_for = blueprint.sel
	_shown = ""
	refresh.call_deferred()


func _name(section: String, id: String) -> String:
	return tr(str(Catalogue.find(section, id).get("name", id)))


func _room(e: Dictionary) -> void:
	_act(
		_name("rooms", str(e["look"])),
		_toggle.bind("look"),
		tr("What sort of room"),
		_what == "look"
	)
	_act(
		_name("walls", str(e["wall"])),
		_toggle.bind("wall"),
		tr("What the walls are of"),
		_what == "wall"
	)
	_act(_name("tops", str(e["top"])), _toggle.bind("top"), tr("What is on top"), _what == "top")
	var t: float = float(e["thick"])
	var i: int = 0
	while i < THICKS.size() - 1 and THICKS[i] < t - 0.05:
		i += 1
	var names: Array[String] = [
		tr("Thin walls"), tr("Sound walls"), tr("Thick walls"), tr("Very thick walls")
	]
	_act(
		names[i],
		func() -> void: blueprint.set_field("thick", THICKS[(i + 1) % THICKS.size()]),
		tr("How thick the walls are")
	)
	var dark: bool = e.has("dark")
	_act(
		tr("In the dark") if dark else tr("Lit"),
		func() -> void: blueprint.set_field("dark", null if dark else true),
		tr("Windows and lamps, or neither")
	)
	_act(
		tr("All of it"),
		func() -> void: house.emit(int(blueprint.sel["i"])),
		tr("Move the whole building")
	)
	_act(tr("Copy"), blueprint.copy, tr("Copy (Ctrl+D)"))
	_act(tr("Remove"), blueprint.remove, tr("Delete (Del)"))


func _piece(e: Dictionary) -> void:
	var old: bool = e["kind"] == CastlePlan.OLD
	_say(tr("An old block") if old else _name("pieces", str(e["kind"])))
	_act("⟲", blueprint.turn_chosen.bind(1), tr("Turn left (Q)"))
	_act("⟳", blueprint.turn_chosen.bind(-1), tr("Turn right (E)"))
	var nailed: bool = e.has("nailed")
	_act(
		tr("Nailed down") if nailed else tr("Loose"),
		func() -> void: blueprint.set_field("nailed", null if nailed else true),
		tr("Nailed down it stays where it is, even in the air, and nothing breaks it"),
		nailed
	)
	_act(tr("Copy"), blueprint.copy, tr("Copy (Ctrl+D)"))
	_act(tr("Remove"), blueprint.remove, tr("Delete (Del)"))


func _person(e: Dictionary) -> void:
	_say(_name("people", str(e["who"])))
	if e["who"] != "goat":
		_act(
			_name("roles", str(e["role"])),
			_toggle.bind("role"),
			tr("What they are up to"),
			_what == "role"
		)
	_act(tr("Turn round"), blueprint.flip, tr("Face the other way (F)"))
	if e["who"] == "knight":
		_act(tr("Copy"), blueprint.copy, tr("Copy (Ctrl+D)"))
	_act(tr("Send home"), blueprint.remove, tr("Delete (Del)"))


# ------------------------------------------------------------------- choosing ---
func _open(what: String) -> void:
	for c: Node in _more_box.get_children():
		_more_box.remove_child(c)
		c.queue_free()
	_more.visible = what != ""
	if what == "":
		return
	var section: String = {"look": "rooms", "wall": "walls", "top": "tops", "role": "roles"}[what]
	var pic: String = {"look": "room", "wall": "wall", "top": "top", "role": ""}[what]
	var now: String = str(blueprint.chosen().get(what, ""))
	_more_title.text = {
		"look": tr("What sort of room"),
		"wall": tr("What the walls are of"),
		"top": tr("What is on top"),
		"role": tr("What they are up to")
	}[what]
	for e: Dictionary in Catalogue.list(section):
		var id: String = str(e["id"])
		var b: Button
		if pic == "":
			b = Button.new()
			b.text = tr(str(e["name"]))
			b.theme_type_variation = "RedButton" if id == now else ""
			b.custom_minimum_size = Vector2(Drawer.TILE.x * 2.0 + 6.0, 42)
			b.add_theme_font_size_override("font_size", 16)
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		else:
			b = PictureTile.new()
			(b as PictureTile).setup(
				Paper.icon("build/%s-%s" % [pic, id]), tr(str(e["name"])), Drawer.TILE
			)
			(b as PictureTile).mark(id == now)
			b.tooltip_text = tr(str(e.get("blurb", e["name"])))
		b.pressed.connect(Foley.tap.bind("ui_press"))
		b.pressed.connect(func() -> void: blueprint.set_field(what, id))
		_more_box.add_child(b)
