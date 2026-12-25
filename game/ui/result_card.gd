# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ResultCard
extends Control
## The dispatch from the front: what you did, told properly, with a wax seal
## slammed on the end of it.

signal again
signal leave
signal replay

var _castle: CastleData
var _r: Dictionary = {}
var _sheet: PanelContainer
var _rows: Array[Control] = []
var _seal: TextureRect
var _t: float = 0.0
var _counted: int = 0
var _score: Label
var _stamped: bool = false


func setup(castle: CastleData, result: Dictionary) -> void:
	_castle = castle
	_r = result


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet = PanelContainer.new()
	_sheet.add_theme_stylebox_override("panel", Paper.sheet(Vector2(40, 30)))
	_sheet.anchor_left = 1.0
	_sheet.anchor_right = 1.0
	_sheet.anchor_top = 0.5
	_sheet.anchor_bottom = 0.5
	_sheet.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	_sheet.offset_right = -46
	add_child(_sheet)
	Handheld.keep(_sheet)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 470
	v.add_theme_constant_override("separation", 7)
	_sheet.add_child(v)
	v.add_child(Paper.label(tr("Dispatch from %s") % tr(_castle.name), 18, Paper.INK_SOFT))
	var head: Label = Paper.label(tr(str(_r["headline"])), 40, Paper.INK, true)
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(head)
	var verdict: Label = Paper.label(tr(_castle.verdict), 20, Paper.INK_SOFT)
	verdict.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(verdict)
	v.add_child(_rule())
	for line: Dictionary in _r["deeds"]:
		var h := HBoxContainer.new()
		var given: Label = Paper.label(tr(str(line["text"])), 23, Paper.INK, true)
		given.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(given)
		h.add_child(Paper.label("+%d" % int(line["points"]), 21, Paper.CRIMSON, true))
		h.modulate.a = 0.0
		v.add_child(h)
		_rows.append(h)
	v.add_child(_rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 18)
	v.add_child(foot)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 0)
	foot.add_child(facts)
	var n: int = int(_r["shots"])
	facts.add_child(Paper.label(tr_n("%d shot", "%d shots", n) % n, 27, Paper.INK, true))
	facts.add_child(
		Paper.label(
			tr("%d%% of the castle no longer standing") % roundi(float(_r["wrecked"]) * 100.0),
			18,
			Paper.INK_SOFT
		)
	)
	_score = Paper.label("0", 34, Paper.CRIMSON, true)
	facts.add_child(_score)
	if bool(_r.get("best", false)):
		facts.add_child(Paper.label(tr("Your best yet"), 18, Paper.CRIMSON, true))
	var space := Control.new()
	space.custom_minimum_size = Vector2(130, 120)
	foot.add_child(space)
	_seal = TextureRect.new()
	_seal.texture = Paper.icon("seal_" + (str(_r["medal"]) if _r["medal"] != "none" else "red"))
	_seal.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_seal.size = Vector2(136, 136)
	_seal.pivot_offset = Vector2(68, 68)
	_seal.position = Vector2(-4, -8)
	_seal.modulate.a = 0.0
	space.add_child(_seal)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	_button(row, tr("Onwards"), "RedButton", func() -> void: leave.emit())
	_button(row, tr("Again"), "", func() -> void: again.emit())
	_button(row, tr("Replay"), "", func() -> void: replay.emit())
	if not _r.has("code"):
		return
	var copy: Button = _button(row, tr("Copy code"), "", Callable())
	copy.tooltip_text = tr("A replay code. Paste it on the title screen to watch this siege.")
	copy.pressed.connect(
		func() -> void:
			DisplayServer.clipboard_set(str(_r["code"]))
			copy.text = tr("Copied")
	)


func _button(row: Control, text: String, type: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = type
	b.add_theme_font_size_override("font_size", roundi(20 * Settings.text_scale))
	if cb.is_valid():
		b.pressed.connect(Foley.tap.bind("ui_press"))
		b.pressed.connect(cb)
	row.add_child(b)
	return b


func _rule() -> Control:
	var c := ColorRect.new()
	c.color = Color(Paper.INK_SOFT, 0.35)
	c.custom_minimum_size.y = 2
	return c


func _process(delta: float) -> void:
	_t += minf(delta / maxf(Engine.time_scale, 0.01), 0.05)
	var k: float = clampf((_t - 0.25) / 0.5, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	_sheet.offset_left = 0.0
	_sheet.position.x = lerpf(
		size.x + 40.0, size.x - _sheet.size.x - 46.0 - Handheld.insets(size).z, k
	)
	_sheet.rotation = lerpf(0.07, 0.0, k)
	for i: int in _rows.size():
		var r: float = clampf((_t - 0.85 - i * 0.22) / 0.2, 0.0, 1.0)
		_rows[i].modulate.a = r
	var from: float = 0.95 + _rows.size() * 0.22
	_counted = roundi(float(_r["score"]) * clampf((_t - from) / 0.8, 0.0, 1.0))
	_score.text = grouped(_counted)
	var s: float = clampf((_t - from - 0.75) / 0.16, 0.0, 1.0)
	_seal.modulate.a = s
	_seal.scale = Vector2.ONE * lerpf(2.4, 1.0, s * s)
	_seal.rotation = lerpf(-0.5, -0.12, s)
	if s >= 1.0 and not _stamped:
		_stamped = true
		var full: Vector2 = _sheet.scale
		var tw: Tween = create_tween()
		tw.tween_property(_sheet, "scale", full * 0.985, 0.05)
		tw.tween_property(_sheet, "scale", full, 0.14)
		Foley.tap("stamp")


static func grouped(n: int) -> String:
	var s: String = str(n)
	var out: String = ""
	while s.length() > 3:
		out = "\u2009" + s.right(3) + out
		s = s.left(-3)
	return s + out
