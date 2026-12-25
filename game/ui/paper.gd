# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Paper
extends RefCounted
## Paper, planks, ribbon and wax: the look of everything flat in the game
## (docs/DESIGN.md §2.7). The textures come from tools/ui/paper.py.

const INK := Color("33241b")
const INK_SOFT := Color("6d5542")
const CRIMSON := Color("9c1f24")
const CREAM := Color("fbf1d8")
const GOLD := Color("d9a94a")
const BONE := Color("ece2cc")
const NIGHT := Color("120e0c")

const SHEET: Texture2D = preload("res://art/ui/paper.webp")
const CARD: Texture2D = preload("res://art/ui/card.webp")
const CARD_ON: Texture2D = preload("res://art/ui/card_on.webp")
const RED: Texture2D = preload("res://art/ui/button.webp")
const PLAIN: Texture2D = preload("res://art/ui/button_plain.webp")
const PLANK: Texture2D = preload("res://art/ui/plank.webp")
const DISC: Texture2D = preload("res://art/ui/disc.webp")
const RIBBON: Texture2D = preload("res://art/ui/ribbon.webp")


static func box(tex: Texture2D, edge: float, pad: Vector2, bleed: float = 18.0) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = tex
	s.set_texture_margin_all(edge)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	# The texture has room for its shadow; let that hang outside the box.
	s.set_expand_margin_all(bleed)
	return s


static func sheet(pad: Vector2 = Vector2(26, 20)) -> StyleBoxTexture:
	return box(SHEET, 44.0, pad)


static func icon(name: String) -> Texture2D:
	var path: String = "res://art/icons/%s.webp" % name
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func theme(scale: float) -> Theme:
	var t: Theme = UiTheme.build(scale)
	t.set_color("font_color", "Label", INK)
	for kind: Array in [["Button", PLAIN, INK], ["RedButton", RED, CREAM]]:
		var type: String = kind[0]
		if type != "Button":
			t.add_type(type)
			t.set_type_variation(type, "Button")
		var normal: StyleBoxTexture = box(kind[1], 40.0, Vector2(26, 12), 14.0)
		t.set_stylebox("normal", type, normal)
		var hover: StyleBoxTexture = normal.duplicate()
		hover.modulate_color = Color(1.12, 1.1, 1.06)
		t.set_stylebox("hover", type, hover)
		var pressed: StyleBoxTexture = normal.duplicate()
		pressed.modulate_color = Color(0.86, 0.84, 0.82)
		pressed.content_margin_top = 15
		pressed.content_margin_bottom = 9
		t.set_stylebox("pressed", type, pressed)
		var off: StyleBoxTexture = normal.duplicate()
		off.modulate_color = Color(1, 1, 1, 0.45)
		t.set_stylebox("disabled", type, off)
		var focus := StyleBoxFlat.new()
		focus.draw_center = false
		focus.border_color = GOLD
		focus.set_border_width_all(4)
		focus.set_corner_radius_all(16)
		focus.set_expand_margin_all(2)
		t.set_stylebox("focus", type, focus)
		for c: String in [
			"font_color",
			"font_hover_color",
			"font_pressed_color",
			"font_focus_color",
			"font_hover_pressed_color"
		]:
			t.set_color(c, type, kind[2])
		t.set_font("font", type, heading(640))
		t.set_font_size("font_size", type, roundi(24 * scale))
	t.set_stylebox("panel", "PanelContainer", sheet())
	_writing(t)
	var on: Texture2D = _small("toggle_on", 64)
	var off_pic: Texture2D = _small("toggle_off", 64)
	for state: String in [
		"checked", "checked_mirrored", "checked_disabled", "checked_disabled_mirrored"
	]:
		t.set_icon(state, "CheckButton", on)
		t.set_icon(state.replace("checked", "unchecked"), "CheckButton", off_pic)
	t.set_icon("arrow", "OptionButton", _small("arrow", 24))
	return t


## Something to write on: a paler strip, ruled underneath.
static func _writing(t: Theme) -> void:
	for kind: String in ["LineEdit", "TextEdit"]:
		for state: String in ["normal", "focus", "read_only"]:
			var b := StyleBoxFlat.new()
			b.bg_color = Color(1.0, 0.98, 0.9, 0.55)
			b.border_color = CRIMSON if state == "focus" else Color(INK_SOFT, 0.8)
			b.border_width_bottom = 3
			b.set_corner_radius_all(4)
			b.set_content_margin_all(8)
			b.content_margin_left = 12
			t.set_stylebox(state, kind, b)
		t.set_color("font_color", kind, INK)
		t.set_color("font_readonly_color", kind, INK)
		t.set_color("font_uneditable_color", kind, INK)
		t.set_color("font_placeholder_color", kind, Color(INK_SOFT, 0.75))
		t.set_color("caret_color", kind, CRIMSON)
		t.set_color("selection_color", kind, Color(GOLD, 0.5))


## A picture from art/ui, to be drawn `width` wide.
static func _small(name: String, width: int) -> Texture2D:
	var img: Image = (load("res://art/ui/%s.webp" % name) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	img.resize(
		width, roundi(width * img.get_height() / float(img.get_width())), Image.INTERPOLATE_LANCZOS
	)
	return ImageTexture.create_from_image(img)


## Fraunces with its corners left on: cut with a knife, not rolled.
static func heading(weight: int, size: int = 24) -> FontVariation:
	var f: FontVariation = UiTheme.heading_font(weight)
	var ts: TextServer = TextServerManager.get_primary_interface()
	var axes: Dictionary = f.variation_opentype
	axes[ts.name_to_tag("SOFT")] = 0
	axes[ts.name_to_tag("WONK")] = 0
	# Hairlines only where they are thick enough to see.
	axes[ts.name_to_tag("opsz")] = 144 if size > 44 else 26
	f.variation_opentype = axes
	return f


static func label(text: String, size: int, color: Color = INK, heading: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", roundi(size * Settings.text_scale))
	l.add_theme_color_override("font_color", color)
	if heading:
		l.add_theme_font_override("font", heading(660 if size > 44 else 700, size))
	return l


## Pale letters with a soft shadow, for text straight on the picture. `edge`
## is how far the shadow reaches.
static func on_picture(l: Label, edge: int = 9) -> Label:
	l.add_theme_color_override("font_color", BONE)
	l.add_theme_color_override("font_outline_color", Color(NIGHT, 0.55))
	l.add_theme_constant_override("outline_size", maxi(3, edge / 3))
	l.add_theme_color_override("font_shadow_color", Color(NIGHT, 0.5))
	l.add_theme_constant_override("shadow_outline_size", edge + 3)
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", maxi(2, edge / 5))
	return l


static func disc(on: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	on.draw_texture_rect(DISC, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, color)
