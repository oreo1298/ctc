# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name OrdersCard
extends PanelContainer
## The sheet beside the map: whose castle this is, how it went last time, and
## the button that starts everything.

signal besiege
signal leave
signal yard
signal turned(by: int)

const WIDE: int = 372
## Screens of fewer units than this are low.
const LOW: float = 640.0

var _v: VBoxContainer
var _go: Button
var _slide: float = 0.0


func _ready() -> void:
	add_theme_stylebox_override("panel", Paper.sheet(Vector2(34, 26)))
	_v = VBoxContainer.new()
	_v.custom_minimum_size.x = WIDE
	_v.add_theme_constant_override("separation", 8)
	add_child(_v)


## `had` is the record so far, empty if there is none.
func show_castle(c: CastleData, number: int, open: bool, had: Dictionary) -> void:
	for n: Node in _v.get_children():
		_v.remove_child(n)
		n.queue_free()
	_slide = 0.0
	var top := HBoxContainer.new()
	_v.add_child(top)
	_arrow(top, "‹", -1)
	var given: Label = Paper.label(
		tr("%s, castle %d") % [tr(str(Campaign.realm_of(c.id).get("name", ""))), number],
		17,
		Paper.INK_SOFT
	)
	given.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	given.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top.add_child(given)
	_arrow(top, "›", 1)
	_wrapped(tr(c.name), 38, Paper.INK, true)
	_wrapped(tr(c.subtitle), 20, Paper.INK_SOFT)
	_v.add_child(_faces(c, not had.is_empty(), open))
	_v.add_child(_rule())
	if not open:
		_wrapped(tr("Not yet. One relative at a time."), 20, Paper.INK_SOFT)
	elif had.is_empty():
		_v.add_child(_row(tr("Still standing"), tr("Gold in %d") % int(c.par["gold"])))
	else:
		_v.add_child(_record(c, had))
	if open:
		_v.add_child(_supply(c))
	_go = _button(tr("Besiege it again") if not had.is_empty() else tr("Besiege"), "RedButton")
	_go.disabled = not open
	_go.pressed.connect(func() -> void: besiege.emit())
	var to_yard: Button = _button(tr("To the yard"), "")
	to_yard.pressed.connect(func() -> void: yard.emit())
	var out: Button = _button(tr("Leave the tent"), "")
	out.pressed.connect(func() -> void: leave.emit())
	if get_parent_control().size.y < LOW:
		_side_by_side([to_yard, out])
	if open:
		_aim.call_deferred()


## The next castle may have been picked before this one's button got its turn.
func _aim() -> void:
	if is_instance_valid(_go) and _go.is_inside_tree():
		_go.grab_focus()


## On a phone there is more room beside than below.
func _side_by_side(buttons: Array[Button]) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for b: Button in buttons:
		_v.remove_child(b)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", roundi(18 * Settings.text_scale))
		row.add_child(b)
	_v.add_child(row)


func _wrapped(text: String, size_px: int, color: Color, heading: bool = false) -> void:
	var l: Label = Paper.label(text, size_px, color, heading)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_v.add_child(l)


func _button(text: String, type: String) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = type
	b.pressed.connect(Foley.tap.bind("ui_press"))
	_v.add_child(b)
	return b


func _arrow(row: Control, text: String, by: int) -> void:
	var b := Button.new()
	b.text = text
	b.flat = true
	b.custom_minimum_size = Vector2(52, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 34)
	b.pressed.connect(func() -> void: turned.emit(by))
	row.add_child(b)


func _row(left: String, right: String) -> Control:
	var h := HBoxContainer.new()
	var l: Label = Paper.label(left, 22, Paper.INK, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(Paper.label(right, 20, Paper.CRIMSON, true))
	return h


func _record(c: CastleData, had: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var facts := VBoxContainer.new()
	facts.add_theme_constant_override("separation", -2)
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(facts)
	var n: int = int(had["best_shots"])
	facts.add_child(
		Paper.label(tr_n("Fell in %d shot", "Fell in %d shots", n) % n, 22, Paper.INK, true)
	)
	facts.add_child(Paper.label(tr("Gold in %d") % int(c.par["gold"]), 18, Paper.INK_SOFT))
	facts.add_child(
		Paper.label(
			tr("Best dispatch: %s") % ResultCard.grouped(int(had["best_score"])), 18, Paper.INK_SOFT
		)
	)
	var medal: String = str(had["medal"])
	h.add_child(_picture("seal_" + (medal if medal != "none" else "red"), 78))
	return h


## Large families stand closer together, as they do for a portrait.
func _faces(c: CastleData, beaten: bool, open: bool) -> Control:
	var h := HBoxContainer.new()
	var royals: Array[Dictionary] = c.actors.filter(
		func(a: Dictionary) -> bool: return a["kind"] == "royal"
	)
	var n: int = royals.size()
	var tall: int = 74 if n < 6 else 64
	h.add_theme_constant_override("separation", mini(4, (WIDE - tall * n) / maxi(1, n - 1)))
	for a: Dictionary in royals:
		var t: TextureRect = _picture(str(a["look"]) + ("_out" if beaten else ""), tall)
		t.tooltip_text = tr(str(a["name"]))
		t.mouse_filter = Control.MOUSE_FILTER_PASS
		if not open:
			t.modulate = Color(0.1, 0.07, 0.05, 0.55)
		h.add_child(t)
	return h


## What the wagon brings, apart from boulders, which are everywhere.
func _supply(c: CastleData) -> Control:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	for id: String in c.supply:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 4)
		one.add_child(_picture("ammo_" + id, 40))
		var n: int = int(c.supply[id])
		one.add_child(Paper.label("∞" if n < 0 else "×%d" % n, 19, Paper.INK_SOFT, true))
		h.add_child(one)
	return h


func _picture(icon: String, wide: int) -> TextureRect:
	var t := TextureRect.new()
	t.texture = Paper.icon(icon)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(wide, wide)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


func _rule() -> Control:
	var r := ColorRect.new()
	r.color = Color(Paper.INK_SOFT, 0.35)
	r.custom_minimum_size.y = 2
	return r


func _process(delta: float) -> void:
	_slide = minf(1.0, _slide + delta * 3.4)
	var k: float = 1.0 - pow(1.0 - _slide, 3.0)
	# Labels that wrap only know how tall they are once they have been laid out.
	size = Vector2.ZERO
	var area: Vector2 = get_parent_control().size
	position = Vector2(area.x - size.x - 40.0, (area.y - size.y) * 0.5)
	pivot_offset = size * 0.5
	scale = Vector2.ONE * Handheld.squeeze(size, area)
	rotation = lerpf(0.035, 0.0, k)
	modulate.a = clampf(_slide * 2.5, 0.0, 1.0)
