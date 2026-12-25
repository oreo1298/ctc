# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name PauseCard
extends Control
## The siege is adjourned.

signal resume
signal restart
signal leave
signal menu

var _menu: PanelContainer
var _settings: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0.09, 0.04, 0.05, 0.55)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_menu = PanelContainer.new()
	_menu.add_theme_stylebox_override("panel", Paper.sheet(Vector2(56, 34)))
	_menu.set_anchors_preset(Control.PRESET_CENTER)
	_menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_menu)
	Handheld.keep(_menu)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.custom_minimum_size.x = 320
	_menu.add_child(v)
	var t: Label = Paper.label(tr("Tea break"), 46, Paper.INK, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var s: Label = Paper.label(tr("The siege is adjourned."), 20, Paper.INK_SOFT)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(s)
	_button(v, tr("Carry on"), "RedButton", func() -> void: resume.emit())
	_button(v, tr("Start again"), "", func() -> void: restart.emit())
	_button(v, tr("Settings"), "", open_settings)
	var where: String = tr("Back to the map")
	if not Game.plan.is_empty():
		where = tr("Back to the drawing") if Game.plan_from == "board" else tr("Leave it be")
	_button(v, where, "", func() -> void: leave.emit())
	_button(v, tr("Main menu"), "", func() -> void: menu.emit())


func _button(v: Control, text: String, type: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = type
	b.pressed.connect(Foley.tap.bind("ui_press"))
	b.pressed.connect(cb)
	v.add_child(b)


func open_settings() -> void:
	_menu.visible = false
	_settings = SettingsCard.new()
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	(_settings as SettingsCard).done.connect(back)
	add_child(_settings)


## Close the settings if they are open; false if there was nothing to close.
func back() -> bool:
	if _settings == null:
		return false
	_settings.queue_free()
	_settings = null
	_menu.visible = true
	(_menu.get_child(0).get_child(4) as Control).grab_focus()
	return true
