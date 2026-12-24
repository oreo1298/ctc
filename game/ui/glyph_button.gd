# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name GlyphButton
extends Button
## A small paper button with a drawn sign on it.

var glyph: String = "pause"


func _ready() -> void:
	for s: String in ["normal", "hover", "pressed"]:
		var b: StyleBoxTexture = Paper.box(Paper.CARD, 36.0, Vector2.ZERO, 10.0)
		b.modulate_color = {
			"normal": Color.WHITE,
			"hover": Color(1.1, 1.08, 1.02),
			"pressed": Color(0.85, 0.83, 0.8)
		}[s]
		add_theme_stylebox_override(s, b)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var k: float = size.x / 52.0
	match glyph:
		"pause":
			for x: float in [-6.5, 6.5]:
				draw_line(c + Vector2(x, -9) * k, c + Vector2(x, 9) * k, Paper.INK, 6.0 * k, true)
		"look":
			draw_arc(c + Vector2(-3, -3) * k, 9.0 * k, 0, TAU, 28, Paper.INK, 3.6 * k, true)
			draw_line(c + Vector2(4, 4) * k, c + Vector2(12, 12) * k, Paper.INK, 5.0 * k, true)
