# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SkyGauge
extends Control
## What one has to keep an eye on in Skyreach, in small: whether the rod still
## goes to earth, how much more the roof will take, or how long until
## everybody comes out. Reads what SkyView knows.

const RIM := Color(0.08, 0.05, 0.04, 0.55)
const GOLD := Color(0.93, 0.78, 0.46)
const BLUE := Color(0.62, 0.76, 1.0)
const RED := Color(0.93, 0.34, 0.24)
const KINDS: Array[String] = ["lightning", "roost", "clock"]

var _kind: String = ""
var _label: Label
var _t: float = 0.0
var _load: float = 0.0
var _shake: float = 0.0
var _was: String = ""
var _sky: SkyView


static func wanted(castle: CastleData) -> String:
	for k: String in KINDS:
		if castle.heights.has(k):
			return k
	return ""


func setup(kind: String) -> void:
	_kind = kind
	custom_minimum_size = Vector2(172, 74)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Paper.on_picture(Paper.label("", 19, Paper.CREAM, true), 7)
	_label.position = Vector2(-40, 50)
	_label.custom_minimum_size = Vector2(212, 0)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_label)


func show_frame(dt: float, sky: SkyView) -> void:
	_sky = sky
	if sky == null:
		return
	_t += dt
	_shake = maxf(0.0, _shake - dt * 1.4)
	_load = lerpf(_load, sky.nest_load, 1.0 - exp(-dt * 6.0))
	var says: String = _say()
	if says != _was:
		_was = says
		_label.text = says
		_shake = 1.0
	queue_redraw()


func _say() -> String:
	match _kind:
		"lightning":
			return tr("Earthed") if _sky.safe else tr("Not earthed")
		"roost":
			if _sky.nest_load >= 1.0:
				return tr("Too late")
			return tr("The roof is creaking") if _sky.nest_load > 0.45 else tr("The roof holds")
	if _sky.clock_stopped():
		return tr("Stopped")
	return tr("Everybody out") if _sky.clock_open() else tr("Everybody in")


func _draw() -> void:
	if _sky == null:
		return
	var off := Vector2(sin(_t * 57.0) * 2.5, 0.0) * _shake
	match _kind:
		"lightning":
			_draw_rod(off)
		"roost":
			_draw_roof(off)
		"clock":
			_draw_clock(Vector2(142, 24) + off)


func _draw_rod(off: Vector2) -> void:
	var c: Color = BLUE if _sky.safe else RED
	draw_circle(Vector2(142, 24) + off, 25.0, RIM)
	var bolt := PackedVector2Array(
		[
			Vector2(146, 4),
			Vector2(132, 25),
			Vector2(141, 25),
			Vector2(137, 44),
			Vector2(153, 20),
			Vector2(143, 20)
		]
	)
	for i: int in bolt.size():
		bolt[i] += off
	draw_colored_polygon(bolt, c)
	if not _sky.safe:
		# And struck out, for those who would rather not go by the colour.
		draw_line(Vector2(124, 42) + off, Vector2(160, 6) + off, Color(1, 1, 1, 0.9), 3.0, true)


func _draw_roof(off: Vector2) -> void:
	draw_rect(Rect2(64, 2, 108, 44), RIM)
	var sag: float = 13.0 * clampf(_load, 0.0, 1.0)
	var beam := PackedVector2Array()
	for k: int in 13:
		var u: float = k / 12.0
		beam.append(Vector2(lerpf(70.0, 166.0, u), 28.0 + sag * 4.0 * u * (1.0 - u)) + off)
	draw_polyline(beam, RED if _load > 0.7 else Color(0.78, 0.6, 0.4), 5.0, true)
	for x: float in [70.0, 166.0]:
		draw_line(Vector2(x, 26), Vector2(x, 44), Color(0.75, 0.74, 0.72), 6.0)
	var n: int = mini(roundi(_load * 6.0), 6)
	for k: int in n:
		var at := Vector2(118.0 + (k % 3 - 1) * 13.0, 21.0 + sag - 10.0 * (k / 3))
		draw_circle(at + off, 6.5, Color(0.86, 0.86, 0.84))


func _draw_clock(at: Vector2) -> void:
	draw_circle(at, 26.0, RIM)
	draw_circle(at, 22.0, Color(0.97, 0.92, 0.8))
	# Out from twelve until the end of this.
	var out: float = _sky.clock_share_open()
	var pie := PackedVector2Array([at])
	for k: int in 17:
		var a: float = TAU * out * k / 16.0 - PI * 0.5
		pie.append(at + Vector2(cos(a), sin(a)) * 22.0)
	draw_colored_polygon(pie, Color(0.86, 0.36, 0.22, 0.85))
	var way: float = TAU * _sky.clock_share() - PI * 0.5
	draw_line(at, at + Vector2(cos(way), sin(way)) * 19.0, Color(0.1, 0.08, 0.08), 3.5, true)
	draw_circle(at, 3.0, Color(0.1, 0.08, 0.08))
	draw_arc(at, 22.0, 0.0, TAU, 32, GOLD, 2.5, true)
