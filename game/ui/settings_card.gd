# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SettingsCard
extends Control
## Every setting, on one sheet with tabs. Changes count (and are saved) at
## once. Opened from the title and from the pause card.

signal done

var _waiting: String = ""
var _waiting_button: Button = null
var _box: VBoxContainer
var _tab: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tab = clampi(int(str(Game.cli.get("page", "0"))), 0, 5)
	_rebuild()


func _rebuild() -> void:
	for c: Node in get_children():
		c.queue_free()
	theme = Paper.theme(Settings.text_scale)
	var sheet := PanelContainer.new()
	sheet.add_theme_stylebox_override("panel", Paper.sheet(Vector2(44, 28)))
	sheet.set_anchors_preset(Control.PRESET_CENTER)
	sheet.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sheet.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(sheet)
	Handheld.keep(sheet)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_box.custom_minimum_size.x = 700
	sheet.add_child(_box)
	var t: Label = Paper.label(tr("Settings"), 38, Paper.INK, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(t)
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 10)
	_box.add_child(tabs)
	var pages: Array[Callable] = [_play, _access, _sound, _picture, _keys, _thanks]
	var names: Array[String] = [
		tr("Play"), tr("Comfort"), tr("Sound"), tr("Picture"), tr("Controls"), tr("Thanks")
	]
	for i: int in pages.size():
		var b := Button.new()
		b.text = names[i]
		b.theme_type_variation = "RedButton" if i == _tab else ""
		b.add_theme_font_size_override("font_size", roundi(19 * Settings.text_scale))
		b.pressed.connect(
			func() -> void:
				_tab = i
				_rebuild.call_deferred()
		)
		tabs.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 300
	scroll.follow_focus = true
	_box.add_child(scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	scroll.add_child(v)
	pages[_tab].call(v)
	var back := Button.new()
	back.text = tr("Done")
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(Foley.tap.bind("ui_press"))
	back.pressed.connect(func() -> void: done.emit())
	_box.add_child(back)
	back.grab_focus.call_deferred()


func _row(v: Control, text: String, c: Control, tip: String = "") -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l: Label = Paper.label(text, 21)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.tooltip_text = tip
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	h.add_child(l)
	c.size_flags_horizontal = Control.SIZE_SHRINK_END
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(c)
	v.add_child(h)


func _store(key: String, value: Variant) -> void:
	Settings.set(key, value)
	Settings.save_settings()


func _toggle(v: Control, text: String, key: String, tip: String = "") -> void:
	var c := CheckButton.new()
	c.button_pressed = bool(Settings.get(key))
	c.toggled.connect(func(on: bool) -> void: _store(key, on))
	_row(v, text, c, tip)


func _slider(v: Control, text: String, key: String, lo: float, hi: float, step: float) -> HSlider:
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(Settings.get(key))
	s.custom_minimum_size = Vector2(240, 32)
	s.value_changed.connect(func(x: float) -> void: _store(key, x))
	_row(v, text, s)
	return s


func _choice(
	v: Control, text: String, key: String, options: Array, names: Array, tip: String = ""
) -> void:
	var o := OptionButton.new()
	for i: int in options.size():
		o.add_item(str(names[i]), i)
		if options[i] == Settings.get(key):
			o.select(i)
	o.item_selected.connect(func(i: int) -> void: _store(key, options[i]))
	_row(v, text, o, tip)


# ------------------------------------------------------------------- pages ---
func _play(v: VBoxContainer) -> void:
	_choice(
		v,
		tr("Chalk arc while aiming"),
		"aim_guide",
		["short", "long", "off"],
		[tr("Short"), tr("All the way"), tr("None")],
		tr("Shows where a release right now would go. Takes effect at the next siege.")
	)
	_choice(
		v, tr("Swing speed"), "swing_speed", [1.0, 0.75, 0.5], [tr("Normal"), tr("75%"), tr("50%")]
	)
	_toggle(v, tr("Chalk marks of the last shot"), "show_ghost_trail")
	_toggle(v, tr("Vibration (phones and gamepads)"), "haptics")


func _access(v: VBoxContainer) -> void:
	_toggle(
		v,
		tr("One-button menus"),
		"one_button",
		tr("The highlight moves by itself; the fire button presses it.")
	)
	_toggle(v, tr("Screen shake"), "screen_shake")
	_toggle(v, tr("Slow motion on big hits"), "slow_motion")
	_toggle(v, tr("Reduce flashing"), "reduce_flashing")
	_toggle(v, tr("Calm camera"), "calm_camera")
	var s: HSlider = _slider(v, tr("Text size"), "text_scale", 0.8, 1.6, 0.1)
	s.drag_ended.connect(func(_c: bool) -> void: _rebuild.call_deferred())


func _sound(v: VBoxContainer) -> void:
	_slider(v, tr("Everything"), "master_volume", 0.0, 1.0, 0.05)
	_slider(v, tr("Effects and voices"), "sfx_volume", 0.0, 1.0, 0.05)
	_slider(v, tr("Music"), "music_volume", 0.0, 1.0, 0.05)
	_slider(v, tr("Voices"), "voice_volume", 0.0, 1.0, 0.05)


func _picture(v: VBoxContainer) -> void:
	_choice(
		v,
		tr("Quality"),
		"quality",
		["auto", "low", "medium", "high"],
		[tr("Automatic"), tr("Low"), tr("Medium"), tr("High")],
		tr("Takes effect at the next siege.")
	)
	_choice(
		v,
		tr("Sharpness"),
		"sharpness",
		["auto", "full", "high", "medium", "low"],
		[tr("Automatic"), tr("Full"), tr("High"), tr("Medium"), tr("Low")],
		tr("Automatic draws a coarser picture when a siege gets too much for the machine.")
	)
	if not Handheld.yes():
		var fs := CheckButton.new()
		fs.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		fs.toggled.connect(
			func(on: bool) -> void:
				DisplayServer.window_set_mode(
					(
						DisplayServer.WINDOW_MODE_FULLSCREEN
						if on
						else DisplayServer.WINDOW_MODE_WINDOWED
					)
				)
		)
		_row(v, tr("Fullscreen"), fs)
	var locales: PackedStringArray = TranslationServer.get_loaded_locales()
	if locales.size() > 1:
		var names: Array = []
		for l: String in locales:
			names.append(TranslationServer.get_locale_name(l))
		_choice(v, tr("Language"), "locale", Array(locales), names)
	v.add_child(
		Paper.label(
			tr("Renderer: %s") % RenderingServer.get_current_rendering_method(), 16, Paper.INK_SOFT
		)
	)


func _thanks(v: VBoxContainer) -> void:
	v.add_child(Thanks.new())


func _keys(v: VBoxContainer) -> void:
	var names: Dictionary = {
		"fire": tr("Swing, release, set off"),
		"restart": tr("Start again"),
		"pause": tr("Pause"),
		"ammo_next": tr("Next ammo"),
		"ammo_prev": tr("Previous ammo"),
		"load_more": tr("Heavier counterweight"),
		"load_less": tr("Lighter counterweight"),
		"look": tr("Look closer"),
	}
	for action: String in Controls.REMAPPABLE:
		var b := Button.new()
		b.text = Controls.describe(action)
		b.add_theme_font_size_override("font_size", roundi(17 * Settings.text_scale))
		b.pressed.connect(
			func() -> void:
				_waiting = action
				_waiting_button = b
				b.text = tr("Press a key…")
		)
		_row(v, str(names.get(action, action)), b)
	var r := Button.new()
	r.text = tr("Reset controls")
	r.pressed.connect(
		func() -> void:
			Controls.reset_all()
			_rebuild.call_deferred()
	)
	v.add_child(r)


func _input(event: InputEvent) -> void:
	if _waiting == "" or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventMouseButton:
		if not (event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_ESCAPE):
			Controls.rebind(_waiting, event)
		_waiting_button.text = Controls.describe(_waiting)
		_waiting = ""
		get_viewport().set_input_as_handled()
