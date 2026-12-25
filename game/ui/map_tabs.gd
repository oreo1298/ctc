# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name MapTabs
extends HFlowContainer
## The other maps, by their labels. A realm nobody has reached yet keeps its
## seal on, but the King likes to know what is coming.

signal picked(realm: String)
## Once there is nobody left to besiege.
signal supper


func _init() -> void:
	add_theme_constant_override("h_separation", 8)
	add_theme_constant_override("v_separation", 6)


func show_realms(now: String) -> void:
	for n: Node in get_children():
		remove_child(n)
		n.queue_free()
	var all: Array = Campaign.realms()
	visible = all.size() > 1
	for r: Dictionary in all:
		var id: String = str(r["id"])
		var b: Button = _tab(tr(str(r["name"])), func() -> void: picked.emit(id))
		if id == now:
			b.theme_type_variation = "RedButton"
		b.disabled = not Campaign.reached(id, Game.save)
		b.tooltip_text = tr("Not yet. One relative at a time.") if b.disabled else ""
	if Campaign.finished(Game.save):
		_tab(tr("Supper"), func() -> void: supper.emit())


func _tab(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 46)
	b.add_theme_font_size_override("font_size", 19)
	b.pressed.connect(cb)
	add_child(b)
	return b
