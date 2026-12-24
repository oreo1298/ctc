# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Windsock
extends Control
## A striped sock on a pole for castles with wind: it hangs in a calm and
## stands straight out in a gust. Under it, a ribbon of the next few seconds,
## so that a gust can be seen coming.

const STRIPES: int = 5
const AHEAD: float = 6.0

var _castle: CastleData
var _tick: float = 0.0
var _t: float = 0.0
var _swing: float = 0.0
var _peak: float = 1.0
var _label: Label


func setup(castle: CastleData) -> void:
	_castle = castle
	custom_minimum_size = Vector2(172, 62)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top: float = absf(castle.wind + float(castle.gusts.get("speed", 0.0)))
	_peak = maxf(1.0, maxf(top, absf(castle.wind)))
	_label = Paper.on_picture(Paper.label("", 19, Paper.CREAM, true), 7)
	_label.position = Vector2(0, 2)
	_label.custom_minimum_size = Vector2(98, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_label)


func show_frame(dt: float, tick: float) -> void:
	_tick = tick
	_t += dt
	var now: float = _castle.wind_at(tick)
	_swing = lerpf(_swing, now / _peak, 1.0 - exp(-dt * 7.0))
	_label.text = tr("%d m/s") % roundi(absf(now))
	queue_redraw()


func _draw() -> void:
	if _castle == null:
		return
	var foot := Vector2(140, 48)
	var head := Vector2(140, 4)
	draw_line(foot + Vector2(1, 2), head + Vector2(1, 2), Color(0, 0, 0, 0.5), 4.0, true)
	draw_line(foot, head, Color(0.62, 0.5, 0.36), 3.0, true)
	var way: float = signf(_swing) if absf(_swing) > 0.02 else 1.0
	# Straight down in a calm, level in a gust.
	var lift: float = clampf(absf(_swing), 0.0, 1.0)
	var pitch: float = lerpf(1.45, 0.05, lift)
	var at: Vector2 = head + Vector2(way * 2.0, 3.0)
	var half: float = 7.5
	for i: int in STRIPES:
		var a: float = pitch + sin(_t * (3.0 + lift * 9.0) - i * 0.9) * (0.05 + 0.1 * lift)
		var d := Vector2(cos(a) * way, sin(a))
		var n := Vector2(-d.y, d.x)
		var next: Vector2 = at + d * 8.0
		var thin: float = half - 1.0
		var c: Color = Color(0.66, 0.16, 0.12) if i % 2 == 0 else Color(0.9, 0.84, 0.7)
		draw_colored_polygon(
			PackedVector2Array([at + n * half, next + n * thin, next - n * thin, at - n * half]), c
		)
		at = next
		half = thin
	# What is on its way, from now (left) to a few seconds off (right).
	var steps: int = 40
	var from := Vector2(8, 58)
	var line := PackedVector2Array()
	for i: int in steps + 1:
		var w: float = _castle.wind_at(_tick + i / float(steps) * AHEAD * Units.TICKS_PER_SECOND)
		line.append(from + Vector2(92.0 * i / steps, -20.0 * absf(w) / _peak))
	var under: PackedVector2Array = line.duplicate()
	under.append(from + Vector2(92, 1))
	under.append(from + Vector2(0, 1))
	draw_rect(Rect2(from + Vector2(-3, -24), Vector2(98, 28)), Color(0.08, 0.05, 0.04, 0.5))
	draw_colored_polygon(under, Color(0.79, 0.6, 0.36, 0.85))
	draw_polyline(line, Color(0.95, 0.84, 0.62), 1.5, true)
	draw_line(from + Vector2(0, 2), from + Vector2(0, -22), Color(0.95, 0.9, 0.8), 2.0)
