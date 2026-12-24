# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name HushGauge
extends Control
## How much noise may still be made: a shelf of snow that cracks and thins,
## or the Zs over a bear that is still asleep.

enum Kind { SNOW, BEAR }

var _kind: Kind = Kind.SNOW
## 0: silence. 1: it has come down.
var _noise: float = 0.0
var _shown: float = 0.0
var _shake: float = 0.0
var _t: float = 0.0
var _zs: int = 3
var _awake: bool = false
var _label: Label


func setup(kind: Kind, zs: int = 3) -> void:
	_kind = kind
	_zs = zs
	custom_minimum_size = Vector2(172, 62)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Paper.on_picture(Paper.label("", 19, Paper.CREAM, true), 7)
	_label.position = Vector2(-40, 32)
	_label.custom_minimum_size = Vector2(212, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_label)
	_say()


func heard(noise: float) -> void:
	if noise - _noise > 0.015:
		_shake = 1.0
	_noise = noise
	_say()


func stirred(left: int) -> void:
	_zs = left
	_shake = 1.0
	_say()


func woke() -> void:
	_zs = 0
	_awake = true
	_shake = 1.0
	_say()


func _say() -> void:
	if _kind == Kind.BEAR:
		_label.text = tr("Awake") if _awake else tr("Asleep")
	elif _noise >= 1.0:
		_label.text = tr("Too late")
	elif _noise >= 0.55:
		_label.text = tr("Hush!")
	else:
		_label.text = tr("Quiet, please")


func show_frame(dt: float) -> void:
	_t += dt
	_shake = maxf(0.0, _shake - dt * 1.4)
	_shown = lerpf(_shown, _noise, 1.0 - exp(-dt * 6.0))
	queue_redraw()


func _draw() -> void:
	if _kind == Kind.SNOW:
		_draw_snow()
	else:
		_draw_zs()


func _draw_snow() -> void:
	var off := Vector2(sin(_t * 61.0) * 2.5, 0.0) * _shake
	draw_rect(Rect2(4, 0, 168, 30), Color(0.08, 0.05, 0.04, 0.5))
	# The hill, and what lies on it.
	draw_colored_polygon(
		PackedVector2Array([Vector2(8, 28), Vector2(168, 28), Vector2(168, 20), Vector2(8, 25)]),
		Color(0.36, 0.3, 0.26)
	)
	var deep: float = 16.0 * (1.0 - _shown)
	if deep < 0.6:
		return
	var top := PackedVector2Array([Vector2(168, 20), Vector2(8, 25)])
	for k: int in 13:
		var x: float = lerpf(8.0, 168.0, k / 12.0)
		var y: float = lerpf(25.0, 20.0, k / 12.0) - deep * (0.86 + 0.14 * sin(k * 1.7))
		top.append(Vector2(x, y) + off)
	draw_colored_polygon(top, Color(0.9, 0.93, 0.98))
	var cracks: int = floori(_shown * 9.0)
	for k: int in cracks:
		var x: float = 22.0 + k * 17.0
		var at := Vector2(x, 23.0 - 0.03 * x)
		draw_polyline(
			PackedVector2Array(
				[
					at,
					at + Vector2(3, -deep * 0.4),
					at + Vector2(-1, -deep * 0.65),
					at + Vector2(4, -deep)
				]
			),
			Color(0.16, 0.2, 0.28),
			1.6,
			true
		)


func _draw_zs() -> void:
	var font: Font = _label.get_theme_font(&"font")
	for k: int in 3:
		var on: bool = k < _zs + (0 if _awake else 1)
		var bob: float = sin(_t * 1.6 - k * 0.8) * 2.5 if on and not _awake else 0.0
		var at := (
			Vector2(78 + k * 30, 28 - k * 1.5 + bob) + Vector2(sin(_t * 57.0 + k) * 3.0, 0) * _shake
		)
		var size_px: int = 22 + k * 5
		var c := Color(0.95, 0.92, 0.82) if on else Color(0.5, 0.46, 0.44, 0.45)
		draw_string_outline(
			font, at, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, 8, Color(0.08, 0.05, 0.04, 0.8)
		)
		draw_string(font, at, "Z", HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, c)
