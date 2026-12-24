# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name AmmoCard
extends BaseButton
## One slot of the ammo rack: a picture, how many are left, and its key.

const SIZE := Vector2(86, 92)

var ammo: String = ""
var count: int = -1
var key: int = 1
var chosen: bool = false

var _lift: float = 0.0
var _icon: Texture2D
var _on: StyleBoxTexture
var _off: StyleBoxTexture
var _font: Font
var _bump: float = 0.0


func setup(id: String, n: int, hotkey: int) -> void:
	ammo = id
	count = n
	key = hotkey
	_icon = Paper.icon("ammo_" + id)
	_font = UiTheme.heading_font(760)
	_on = Paper.box(Paper.CARD_ON, 40.0, Vector2.ZERO, 15.0)
	_off = Paper.box(Paper.CARD, 40.0, Vector2.ZERO, 15.0)
	custom_minimum_size = SIZE
	focus_mode = Control.FOCUS_NONE
	tooltip_text = (
		"%s\n%s"
		% [
			tr(str(Data.ammo_def(id).get("name", id))),
			tr(str(Data.ammo_def(id).get("description", "")))
		]
	)


func set_count(n: int) -> void:
	if n != count:
		_bump = 1.0
	count = n
	disabled = n == 0
	queue_redraw()


func _process(delta: float) -> void:
	var goal: float = 1.0 if chosen else (0.35 if is_hovered() and not disabled else 0.0)
	if _bump <= 0.0 and is_equal_approx(_lift, goal):
		return
	_lift = lerpf(_lift, goal, 1.0 - exp(-delta * 16.0))
	if absf(_lift - goal) < 0.004:
		_lift = goal
	_bump = maxf(0.0, _bump - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var up := Vector2(0.0, -13.0 * _lift)
	var r := Rect2(up, SIZE)
	var fade: float = 0.42 if disabled else 1.0
	var b: StyleBoxTexture = _on if chosen else _off
	b.modulate_color = Color(1, 1, 1, 0.75 if disabled else 1.0)
	draw_style_box(b, r)
	if _icon != null:
		var s: float = 66.0 + 6.0 * _lift
		var at: Vector2 = up + Vector2(SIZE.x * 0.5, 41.0) - Vector2(s, s) * 0.5
		draw_texture_rect(_icon, Rect2(at, Vector2(s, s)), false, Color(1, 1, 1, fade))
	draw_string(
		_font,
		up + Vector2(8, 18),
		str(key),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Color(Paper.INK_SOFT, 0.7)
	)
	var c: Vector2 = up + Vector2(SIZE.x - 16.0, SIZE.y - 15.0)
	var rad: float = 14.0 + 5.0 * _bump
	Paper.disc(self, c + Vector2(0, 1.5), rad + 1.5, Color(0, 0, 0, 0.25))
	Paper.disc(self, c, rad, Paper.CRIMSON if count > 0 else Paper.INK)
	if count < 0:
		_draw_endless(c)
	else:
		var t: String = str(count)
		var w: float = _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string(
			_font, c + Vector2(-w * 0.5, 6.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Paper.CREAM
		)


## A lying-down eight: the font has none.
func _draw_endless(c: Vector2) -> void:
	var pts := PackedVector2Array()
	for i: int in 33:
		var a: float = TAU * i / 32.0
		var d: float = 1.0 + sin(a) * sin(a)
		pts.append(c + Vector2(cos(a) / d, sin(a) * cos(a) / d) * 9.5)
	draw_polyline(pts, Paper.CREAM, 2.6, true)
