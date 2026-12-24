# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SpeechBubble
extends Control
## What somebody is saying (in their own language; we get the words), on a
## scrap of paper that points at them.

const WIDE: float = 330.0

## Screen position of the speaker's mouth.
var target: Vector2 = Vector2.ZERO
var speaking: bool = false
## To the left of the speaker instead of above, where a face would be covered.
var beside: bool = false
## Nothing above this line: something louder is being said there.
var ceiling: float = 74.0

## Kept free on the right, for a sheet that lies there.
var margin: float = 26.0

var _box: PanelContainer
var _name: Label
var _text: Label
var _left: float = 0.0
var _typed: float = 0.0
var _speed: float = 34.0
var _pop: float = 0.0
var _ceiling: float = 74.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func _ready() -> void:
	_box = PanelContainer.new()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_stylebox_override("panel", Paper.box(Paper.SHEET, 40.0, Vector2(18, 9), 15.0))
	add_child(_box)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", -3)
	_box.add_child(v)
	_name = Paper.label("", 15, Paper.CRIMSON, true)
	v.add_child(_name)
	_text = Paper.label("", 22, Paper.INK)
	_text.add_theme_font_override("font", UiTheme.body_font(750))
	v.add_child(_text)


## `seconds` is how long the voice takes; the words keep pace with it.
func speak(who: String, words: String, seconds: float) -> void:
	_name.text = who
	_text.text = words
	_text.autowrap_mode = TextServer.AUTOWRAP_OFF
	_text.custom_minimum_size = Vector2.ZERO
	var one_line: float = (
		_text
		. get_theme_font("font")
		. get_string_size(
			words, HORIZONTAL_ALIGNMENT_LEFT, -1, _text.get_theme_font_size("font_size")
		)
		. x
	)
	if one_line > WIDE:
		_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_text.custom_minimum_size.x = clampf(one_line * 0.56, 180.0, WIDE)
	_text.visible_characters = 0
	_typed = 0.0
	_speed = maxf(18.0, words.length() / maxf(0.35, seconds * 0.92))
	_left = maxf(seconds, words.length() / 26.0) + 1.15
	_pop = 0.0
	speaking = true
	visible = true
	_box.reset_size()


## All the words at once. False if they were all there already.
func finish_typing() -> bool:
	if _text.visible_characters < 0 or _typed >= _text.text.length():
		return false
	_typed = _text.text.length()
	return true


func hush() -> void:
	speaking = false


func step(dt: float) -> void:
	if not visible:
		return
	_left -= dt
	if _left < 0.0:
		speaking = false
	_typed += dt * _speed
	_text.visible_characters = -1 if _typed >= _text.text.length() else int(_typed)
	_pop = move_toward(_pop, 1.0 if speaking else 0.0, dt * (7.0 if speaking else 9.0))
	if _pop <= 0.0 and not speaking:
		visible = false
		return
	var area: Vector2 = get_viewport_rect().size
	var s: Vector2 = _box.size
	var at: Vector2 = target + Vector2(-s.x * 0.32, -s.y - 34.0)
	if beside:
		at = target + Vector2(-s.x - area.y * 0.13, -s.y * 0.5)
	at.x = clampf(at.x, 26.0, area.x - s.x - margin)
	_ceiling = move_toward(_ceiling, ceiling, dt * 420.0)
	at.y = clampf(at.y, 30.0 if beside else _ceiling, area.y - s.y - 170.0)
	var k: float = 1.0 - pow(1.0 - _pop, 3.0)
	_box.position = at
	_box.pivot_offset = target - at
	_box.scale = Vector2.ONE * lerpf(0.55, 1.0, k + 0.12 * sin(k * PI))
	_box.modulate.a = k
	queue_redraw()


func _draw() -> void:
	if _pop <= 0.05:
		return
	var s: Vector2 = _box.size
	if beside:
		var from: Vector2 = _box.position + Vector2(s.x - 1.0, s.y * 0.5)
		draw_colored_polygon(
			PackedVector2Array(
				[from + Vector2(-2, -11), from + Vector2(24, 2), from + Vector2(-2, 11)]
			),
			Color(Paper.CREAM.darkened(0.06), _pop)
		)
		return
	var top: Vector2 = (
		_box.position + Vector2(clampf(target.x - _box.position.x, 34.0, s.x - 34.0), s.y - 1.0)
	)
	var dir: Vector2 = target - top
	if dir.y < 6.0 or dir.length() > 300.0:
		return
	var tip: Vector2 = top + dir.limit_length(26.0)
	var a := Color(Paper.CREAM.darkened(0.06), _pop)
	draw_colored_polygon(
		PackedVector2Array([top + Vector2(-12, -2), top + Vector2(12, -2), tip]), a
	)
	draw_polyline(
		PackedVector2Array([top + Vector2(-12, 0), tip, top + Vector2(12, 0)]),
		Color(0.55, 0.38, 0.22, 0.8 * _pop),
		2.0,
		true
	)
