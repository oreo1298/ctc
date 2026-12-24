# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name FaceFrame
extends Control
## A portrait on a scrap of card; crossed out once its owner has left.

var picture: Texture2D
## The same face, having had enough.
var beaten: Texture2D
var friend: bool = false

var _struck: float = -1.0


func strike() -> void:
	_struck = 0.0


func _process(delta: float) -> void:
	if _struck >= 0.0 and _struck < 1.0:
		_struck = minf(1.0, _struck + delta * 2.6)
		queue_redraw()


func _draw() -> void:
	var out: bool = _struck >= 0.0
	var r := Rect2(Vector2.ZERO, size)
	var b: StyleBoxTexture = Paper.box(Paper.CARD, 40.0, Vector2.ZERO, 12.0)
	if friend:
		b.modulate_color = Color(0.82, 0.95, 0.8)
	if out:
		b.modulate_color = Color(0.7, 0.68, 0.7)
	draw_style_box(b, r)
	if picture != null:
		draw_texture_rect(
			beaten if out and beaten != null else picture,
			Rect2(Vector2(3, 1), size - Vector2(6, 5)),
			false,
			Color(0.8, 0.78, 0.84) if out else Color.WHITE
		)
	if out:
		var k: float = _struck
		var a := size * 0.14
		var z := size * 0.86
		draw_line(a, a.lerp(z, minf(1.0, k * 2.0)), Color(Paper.CRIMSON, 0.9), 5.0, true)
		if k > 0.5:
			var p := Vector2(z.x, a.y)
			draw_line(
				p, p.lerp(Vector2(a.x, z.y), (k - 0.5) * 2.0), Color(Paper.CRIMSON, 0.9), 5.0, true
			)
