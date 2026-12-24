# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ButtonScan
extends Node
## One-button play: the highlight walks along the buttons of whatever card
## this sits on, and the fire button presses the highlighted one.

const INTERVAL: float = 1.3

var _t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_first.call_deferred()


func _first() -> void:
	var all: Array[BaseButton] = _buttons()
	if is_inside_tree() and not all.is_empty():
		all[0].grab_focus()


func _buttons() -> Array[BaseButton]:
	var out: Array[BaseButton] = []
	_collect(get_parent(), out)
	return out


func _collect(n: Node, out: Array[BaseButton]) -> void:
	for c: Node in n.get_children():
		var b := c as BaseButton
		if (
			b != null
			and b.is_visible_in_tree()
			and not b.disabled
			and b.focus_mode != Control.FOCUS_NONE
		):
			out.append(b)
		_collect(c, out)


func _process(delta: float) -> void:
	if not Settings.one_button:
		return
	_t += delta / maxf(Engine.time_scale, 0.01)
	if _t < INTERVAL:
		return
	_t = 0.0
	var all: Array[BaseButton] = _buttons()
	if all.is_empty():
		return
	var i: int = all.find(get_viewport().gui_get_focus_owner() as BaseButton)
	all[(i + 1) % all.size()].grab_focus()


func _input(event: InputEvent) -> void:
	if (
		not Settings.one_button
		or not event.is_action_pressed("fire")
		or event is InputEventMouseButton
	):
		return
	var f := get_viewport().gui_get_focus_owner() as BaseButton
	if f != null and get_parent().is_ancestor_of(f):
		f.pressed.emit()
		get_viewport().set_input_as_handled()
