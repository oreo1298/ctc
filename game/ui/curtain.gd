# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Curtain
extends ColorRect
## The flaps of the king's tent, which hide every change of scene.

signal closed

## 0 = open, 1 = shut.
var amount: float = 0.0
var _goal: float = 0.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/curtain.gdshader")
	material = m
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS


func set_shut(shut: bool, at_once: bool = false) -> void:
	_goal = 1.0 if shut else 0.0
	if at_once:
		amount = _goal
	_push()


func _process(delta: float) -> void:
	if amount == _goal:
		return
	var real: float = delta / maxf(Engine.time_scale, 0.01)
	amount = move_toward(amount, _goal, minf(real, 0.05) * (3.4 if _goal > 0.5 else 1.9))
	_push()
	if amount == 1.0:
		closed.emit()


func _push() -> void:
	visible = amount > 0.0
	var k: float = amount
	k = k * k * (3.0 - 2.0 * k)
	var m := material as ShaderMaterial
	m.set_shader_parameter("shut", k)
	m.set_shader_parameter("aspect", size.x / maxf(1.0, size.y))
