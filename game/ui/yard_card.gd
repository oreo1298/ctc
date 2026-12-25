# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name YardCard
extends PanelContainer
## The engineer's list: what the trebuchet could wear, slot by slot, and what
## that would cost.

## Somebody looks at an item; "" is the plain one.
signal tried(slot: String, id: String)
signal changed
signal leave

const WIDE: float = 440.0
const LIST: float = 262.0

var _save: SaveGame
var _v: VBoxContainer
var _roll: ScrollContainer
var _slot: String = "top"
var _pick: String = ""
var _slide: float = 0.0


func setup(save: SaveGame, slot: String = "top") -> void:
	_save = save
	_slot = slot


func _ready() -> void:
	add_theme_stylebox_override("panel", Paper.sheet(Vector2(34, 24)))
	_v = VBoxContainer.new()
	_v.custom_minimum_size.x = WIDE
	_v.add_theme_constant_override("separation", 8)
	add_child(_v)
	open(_slot)


func open(slot: String) -> void:
	_slot = slot
	_pick = str(Workshop.fitted(_save).get(slot, ""))
	_write()


func pick(id: String) -> void:
	_pick = id
	tried.emit(_slot, id)
	_write()


func _write() -> void:
	# The sheet is written afresh each time; the finger stays where it was.
	var had: Control = get_viewport().gui_get_focus_owner()
	var spot: String = str(had.get_meta(&"spot", "")) if had != null and is_ancestor_of(had) else ""
	for n: Node in _v.get_children():
		_v.remove_child(n)
		n.queue_free()
	var top := HBoxContainer.new()
	_v.add_child(top)
	var given: Label = Paper.label(tr("The yard"), 36, Paper.INK, true)
	given.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(given)
	var n: int = Workshop.purse(_save)
	var coins: Label = Paper.label(
		tr_n("%s groat", "%s groats", n) % ResultCard.grouped(n), 22, Paper.CRIMSON, true
	)
	top.add_child(coins)
	_v.add_child(_tabs())
	var worn: String = str(Workshop.fitted(_save).get(_slot, ""))
	_roll = ScrollContainer.new()
	_roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_roll.custom_minimum_size = Vector2(WIDE, LIST)
	_roll.follow_focus = true
	_v.add_child(_roll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 2)
	_roll.add_child(list)
	if _slot != Workshop.CREW:
		list.add_child(
			_line("", tr("As it came"), tr("Plain, and none the worse for it."), "", worn == "")
		)
	for i: Dictionary in Workshop.items(_slot):
		var id: String = str(i["id"])
		var mark: String = ""
		if not Workshop.owns(_save, id):
			mark = tr("%d gr.") % int(i["price"]) if i.has("price") else tr("a trophy")
		else:
			mark = tr("done") if _slot == Workshop.CREW else tr("yours")
		list.add_child(_line(id, tr(str(i["name"])), tr(str(i["blurb"])), mark, id == worn))
	_v.add_child(_deed(worn))
	var out := Button.new()
	out.text = tr("Back to the tent")
	out.pressed.connect(Foley.tap.bind("ui_press"))
	out.pressed.connect(func() -> void: leave.emit())
	_v.add_child(out)
	if spot != "":
		_focus(spot)


func _focus(spot: String) -> void:
	for b: Button in _v.find_children("*", "Button", true, false):
		if str(b.get_meta(&"spot", "")) == spot and not b.disabled:
			b.grab_focus()
			return


func _tabs() -> Control:
	var f := GridContainer.new()
	f.columns = 3
	f.add_theme_constant_override("h_separation", 5)
	f.add_theme_constant_override("v_separation", 5)
	for s: Dictionary in Workshop.slots():
		var b := Button.new()
		b.text = tr(str(s["name"]))
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size.y = 40
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.set_meta(&"spot", "tab " + str(s["id"]))
		b.theme_type_variation = "" if str(s["id"]) != _slot else "RedButton"
		b.pressed.connect(Foley.tap.bind("ui_pick"))
		b.pressed.connect(
			func() -> void:
				var was: String = _slot
				open(str(s["id"]))
				# What was only tried on goes back on its hook.
				tried.emit(was, str(Workshop.fitted(_save).get(was, "")))
		)
		f.add_child(b)
	return f


func _line(id: String, given: String, blurb: String, mark: String, worn: bool) -> Control:
	var b := Button.new()
	b.flat = id != _pick
	b.set_meta(&"spot", "item " + id)
	b.custom_minimum_size = Vector2(WIDE - 14.0, 62)
	b.pressed.connect(Foley.tap.bind("ui_pick"))
	b.pressed.connect(pick.bind(id))
	var h := HBoxContainer.new()
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 16
	h.offset_right = -16
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_theme_constant_override("separation", -4)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(t)
	t.add_child(Paper.label(given, 21, Paper.INK, true))
	var small: Label = Paper.label(blurb, 16, Paper.INK_SOFT)
	small.clip_text = true
	small.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.add_child(small)
	var m: Label = Paper.label(
		tr("fitted") if worn else mark, 17, Paper.CRIMSON if worn else Paper.INK_SOFT, true
	)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(m)
	return b


## The one button that does something, for whatever is picked.
func _deed(worn: String) -> Control:
	var i: Dictionary = Workshop.item(_pick)
	var b := Button.new()
	b.theme_type_variation = "RedButton"
	b.set_meta(&"spot", "deed")
	b.pressed.connect(_do)
	if _slot == Workshop.CREW and (i.is_empty() or Workshop.owns(_save, _pick)):
		b.text = tr("Nothing left to pay for") if not i.is_empty() else tr("Pick something")
		b.disabled = true
	elif _pick == worn:
		b.text = tr("Fitted")
		b.disabled = true
	elif _pick == "" or Workshop.owns(_save, _pick):
		b.text = tr("Fit it") if _pick != "" else tr("Take it off")
	elif i.has("from"):
		var c: CastleData = CastleData.load_file("res://data/castles/%s.json" % i["from"])
		b.text = tr("Still at %s") % tr(c.name)
		b.disabled = true
	else:
		b.text = tr("Pay %d groats") % int(i["price"])
		b.disabled = not Workshop.can_buy(_save, _pick)
	return b


func _do() -> void:
	if _pick == "":
		Workshop.take_off(_save, _slot)
		Foley.tap("wood_small")
	elif Workshop.owns(_save, _pick):
		Workshop.fit(_save, _pick)
		Foley.tap("wood_medium")
	elif Workshop.buy(_save, _pick):
		Foley.tap("stamp")
	changed.emit()
	tried.emit(_slot, str(Workshop.fitted(_save).get(_slot, "")))
	_write()


func _process(delta: float) -> void:
	_slide = minf(1.0, _slide + delta * 3.4)
	var k: float = 1.0 - pow(1.0 - _slide, 3.0)
	var area: Vector2 = get_parent_control().size
	var rest: float = get_combined_minimum_size().y - _roll.custom_minimum_size.y
	_roll.custom_minimum_size.y = clampf(area.y - rest - 12.0, 120.0, LIST)
	size = Vector2.ZERO
	position = Vector2(area.x - size.x - 40.0, (area.y - size.y) * 0.5)
	pivot_offset = size * 0.5
	scale = Vector2.ONE * Handheld.squeeze(size, area)
	rotation = lerpf(0.035, 0.0, k)
	modulate.a = clampf(_slide * 2.5, 0.0, 1.0)
