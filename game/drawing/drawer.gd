# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Drawer
extends HBoxContainer
## Everything there is to build with, by kind, each with its picture. Take
## something out by dragging it, or tap it and then tap where it goes.

signal picked(kind: String, id: String)
## Pressed and pulled out: whoever listens takes over from here.
signal pulled(kind: String, id: String)
## Pressed without a pointer: with keys, a controller or a switch.
signal sent(kind: String, id: String)
signal opened(tab: String)
signal site(id: String)
signal sky(id: String)
signal wind(v: float)

const TABS: Array[String] = ["room", "masonry", "furniture", "mischief", "person", "land"]
const TILE := Vector2(100, 118)

## Open tab, or "".
var tab: String = ""
## What has been tapped and is waiting for its place.
var held: String = ""
## People who have already been invited.
var busy: Array[String] = []

var _buttons: Dictionary[String, Button] = {}
var _sheet: PanelContainer
var _title: Label
var _hint: Label
var _grid: HFlowContainer
var _scroll: ScrollContainer
var _tiles: Dictionary[String, PictureTile] = {}
var _look: String = ""
var _wind: float = 0.0
var _press: Vector2 = Vector2.INF
var _pressed: String = ""
var _pointed: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 8)
	var rail := VBoxContainer.new()
	rail.add_theme_constant_override("separation", 4)
	rail.alignment = BoxContainer.ALIGNMENT_CENTER
	rail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rail)
	var names: Dictionary = {
		"room": [tr("Rooms"), "build/room-throne"],
		"masonry": [tr("Stone and timber"), "build/piece-stone-block"],
		"furniture": [tr("Furniture"), "build/piece-chair"],
		"mischief": [tr("Mischief"), "build/piece-keg"],
		"person": [tr("Relatives"), "hortensia"],
		"land": [tr("Land and weather"), "build/site-hill"],
	}
	for t: String in TABS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(72, 72)
		b.icon = Paper.icon(str(names[t][1]))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 50)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.tooltip_text = str(names[t][0])
		b.focus_mode = Control.FOCUS_ALL
		b.pressed.connect(Foley.tap.bind("ui_press"))
		b.pressed.connect(func() -> void: open("" if tab == t else t))
		b.set_meta(&"name", names[t][0])
		rail.add_child(b)
		_buttons[t] = b
	_sheet = PanelContainer.new()
	_sheet.add_theme_stylebox_override("panel", Paper.sheet(Vector2(22, 18)))
	_sheet.size_flags_vertical = Control.SIZE_FILL
	add_child(_sheet)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_sheet.add_child(v)
	_title = Paper.label("", 26, Paper.INK, true)
	v.add_child(_title)
	_hint = Paper.label("", 15, Paper.INK_SOFT)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size.x = TILE.x * 2.0 + 6.0
	v.add_child(_hint)
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size.x = TILE.x * 2.0 + 24.0
	v.add_child(_scroll)
	_grid = HFlowContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	_scroll.add_child(_grid)
	_style()
	open("room")


func open(t: String) -> void:
	tab = t
	put_away()
	_sheet.visible = t != ""
	_style()
	if t != "":
		_fill()
	opened.emit(t)


func put_away() -> void:
	held = ""
	_mark()


func set_land(look: String, w: float) -> void:
	if look == _look and is_equal_approx(w, _wind):
		return
	_look = look
	_wind = w
	if tab == "land":
		_fill.call_deferred()


func set_busy(who: Array[String]) -> void:
	busy = who
	if tab == "person":
		_mark()


func _style() -> void:
	for t: String in _buttons:
		var on: bool = t == tab
		var box: StyleBoxTexture = Paper.box(
			Paper.CARD_ON if on else Paper.CARD, 40.0, Vector2(9, 9), 12.0
		)
		for s: String in ["normal", "pressed", "hover"]:
			var it: StyleBoxTexture = box
			if s == "hover" and not on:
				it = box.duplicate()
				it.modulate_color = Color(1.1, 1.08, 1.04)
			_buttons[t].add_theme_stylebox_override(s, it)


func _fill() -> void:
	for c: Node in _grid.get_children():
		_grid.remove_child(c)
		c.queue_free()
	_tiles.clear()
	_scroll.scroll_vertical = 0
	_title.text = str(_buttons[tab].get_meta(&"name"))
	match tab:
		"room":
			_hint.text = tr("Drag one onto the drawing. Rooms share walls with their neighbours.")
			for e: Dictionary in Catalogue.list("rooms"):
				_tile("room", e, "build/room-" + str(e["id"]))
		"person":
			_hint.text = tr("Everybody is offended if invited twice. Guards do not mind.")
			var first: Array[String] = ["knight", "goat"]
			for id: String in first:
				_tile("person", Catalogue.find("people", id), id)
			for e: Dictionary in Catalogue.list("people"):
				if not str(e["id"]) in first:
					_tile("person", e, str(e["id"]))
		"land":
			_hint.text = tr("Drag the brass pins to shape the ground. Tap the ground for another.")
			_land()
		_:
			_hint.text = ({
				"masonry": tr("For whoever does not trust architects."),
				"furniture": tr("It all has to go somewhere, and it all falls down."),
				"mischief": tr("Please do not store these together.")
			}[tab])
			for e: Dictionary in Catalogue.list("pieces"):
				if str(e["group"]) == tab:
					_tile("piece", e, "build/piece-" + str(e["id"]))
	_mark()


func _tile(kind: String, e: Dictionary, pic: String) -> void:
	var b := PictureTile.new()
	b.setup(Paper.icon(pic), tr(str(e["name"])), TILE)
	var id: String = str(e["id"])
	b.pressed.connect(func() -> void: _on_tile(kind, id))
	b.gui_input.connect(_on_pull.bind(kind, id, b))
	_grid.add_child(b)
	_tiles[kind + ":" + id] = b


func _on_tile(kind: String, id: String) -> void:
	if _pressed == "gone":
		_pressed = ""
		return
	Foley.tap("ui_press")
	if not _pointed:
		sent.emit(kind, id)
		return
	_pointed = false
	var key: String = kind + ":" + id
	held = "" if held == key else key
	_mark()
	picked.emit(kind if held != "" else "", id)


## Sideways is out of the drawer; up and down is through it.
func _on_pull(event: InputEvent, kind: String, id: String, b: Button) -> void:
	if event is InputEventMouseButton:
		var m := event as InputEventMouseButton
		if m.button_index == MOUSE_BUTTON_LEFT:
			_press = m.global_position if m.pressed else Vector2.INF
			_pointed = true
			if m.pressed:
				_pressed = ""
	elif event is InputEventMouseMotion and _press.is_finite() and not b.disabled:
		var off: Vector2 = (event as InputEventMouseMotion).global_position - _press
		if off.x > 26.0 and off.x > absf(off.y):
			_press = Vector2.INF
			_pressed = "gone"
			put_away()
			pulled.emit(kind, id)


func _mark() -> void:
	for key: String in _tiles:
		_tiles[key].mark(key == held)
		_tiles[key].shut(key.begins_with("person:") and key.get_slice(":", 1) in busy)


# ------------------------------------------------------------------- weather ---
func _land() -> void:
	for e: Dictionary in Catalogue.list("sites"):
		var id: String = str(e["id"])
		_view("build/site-" + id, tr(str(e["name"])), false, func() -> void: site.emit(id))
	_line(Paper.label(tr("Weather"), 22, Paper.INK, true))
	for e: Dictionary in Catalogue.list("skies"):
		var id: String = str(e["id"])
		_view("build/sky-" + id, tr(str(e["name"])), id == _look, func() -> void: sky.emit(id))
	var l: Label = Paper.label(wind_words(_wind), 18)
	_line(l)
	var s := HSlider.new()
	s.min_value = -CastlePlan.WIND_MOST
	s.max_value = CastlePlan.WIND_MOST
	s.step = 1.0
	s.value = _wind
	s.custom_minimum_size = Vector2(TILE.x * 2.0, 40)
	s.value_changed.connect(func(v: float) -> void: l.text = wind_words(v))
	s.drag_ended.connect(
		func(changed: bool) -> void:
			if changed:
				_wind = s.value
				wind.emit(s.value)
	)
	_line(s)


func wind_words(v: float) -> String:
	if absf(v) < 0.5:
		return tr("No wind to speak of")
	if v > 0.0:
		return tr("Wind behind the King: %d m/s") % roundi(v)
	return tr("Wind in his face: %d m/s") % roundi(-v)


func _view(pic: String, text: String, on: bool, cb: Callable) -> void:
	var b := PictureTile.new()
	b.setup(Paper.icon(pic), text, TILE, true)
	b.mark(on)
	b.pressed.connect(Foley.tap.bind("ui_press"))
	b.pressed.connect(cb)
	_grid.add_child(b)


func _line(c: Control) -> void:
	c.custom_minimum_size.x = TILE.x * 2.0 + 6.0
	_grid.add_child(c)
