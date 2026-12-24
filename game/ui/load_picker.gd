# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name LoadPicker
extends Control
## The counterweight: five stones, more of them throws further.

signal picked(n: int)

const STONE: float = 38.0

var stones: int = 3

var _icon: Texture2D
var _hover: int = -1
var _pop: float = 0.0
var _font: Font


func _init() -> void:
	custom_minimum_size = Vector2(STONE * 5 + 10, 92)
	_icon = Paper.icon("stone")
	_font = UiTheme.heading_font(700)
	tooltip_text = tr("Counterweight: more stones throw further")


func show_load(n: int) -> void:
	stones = n
	_pop = 1.0


func _process(delta: float) -> void:
	if _pop > 0.0:
		_pop = maxf(0.0, _pop - delta * 4.0)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var m := event as InputEventMouse
	if m == null:
		return
	_hover = clampi(int((m.position.x - 5.0) / STONE), 0, 4) + 1
	queue_redraw()
	var b := event as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
		picked.emit(_hover)
		accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_hover = -1
		queue_redraw()


func _draw() -> void:
	var title: String = tr("Counterweight")
	var w: float = _font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
	draw_string(
		_font,
		Vector2((size.x - w) * 0.5, 22),
		title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		17,
		Paper.CREAM
	)
	for i: int in 5:
		var on: bool = i < stones
		var s: float = (
			STONE + (9.0 * _pop if i == stones - 1 else 0.0) + (3.0 if i + 1 == _hover else 0.0)
		)
		var c := Vector2(5.0 + STONE * (i + 0.5), 56.0 + (0.0 if i % 2 == 0 else -4.0))
		Paper.disc(self, c + Vector2(0, 3), STONE * 0.42, Color(0.1, 0.05, 0.03, 0.4))
		if on:
			draw_texture_rect(_icon, Rect2(c - Vector2(s, s) * 0.56, Vector2(s, s) * 1.12), false)
		else:
			draw_arc(c, STONE * 0.36, 0, TAU, 24, Color(Paper.CREAM, 0.45), 2.0, true)
