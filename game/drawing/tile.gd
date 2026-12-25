# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name PictureTile
extends Button
## A small card with a picture and its name under it.

var _name: Label


func setup(pic: Texture2D, what: String, size_px: Vector2, wide: bool = false) -> void:
	custom_minimum_size = size_px
	tooltip_text = what
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 7
	v.offset_right = -7
	v.offset_top = 7
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 1)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	var p := TextureRect.new()
	p.texture = pic
	p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_COVERED
		if wide
		else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(p)
	_name = Label.new()
	_name.text = what
	_name.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name.max_lines_visible = 2
	_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font: Font = UiTheme.body_font(680)
	_name.add_theme_font_override("font", font)
	_name.add_theme_font_size_override("font_size", 14)
	# With lines set this close, a label takes less room than it then needs.
	if font.get_string_size(what, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > size_px.x - 14.0:
		_name.custom_minimum_size.y = font.get_height(14) * 2.0
	_name.add_theme_constant_override("line_spacing", -4)
	_name.add_theme_color_override("font_color", Paper.INK)
	v.add_child(_name)
	mark(false)


func mark(on: bool) -> void:
	var box: StyleBoxTexture = Paper.box(
		Paper.CARD_ON if on else Paper.CARD, 40.0, Vector2.ZERO, 17.0
	)
	add_theme_stylebox_override("normal", box)
	add_theme_stylebox_override("pressed", box)
	var warm: StyleBoxTexture = box.duplicate()
	warm.modulate_color = Color(1.1, 1.08, 1.04)
	add_theme_stylebox_override("hover", warm)
	add_theme_stylebox_override("disabled", box)


## Not to be had just now.
func shut(on: bool) -> void:
	disabled = on
	modulate.a = 0.42 if on else 1.0
