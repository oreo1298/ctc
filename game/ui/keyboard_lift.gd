# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name KeyboardLift
extends Node
## Raises the page while somebody types on glass, so that the line being
## written stays above the keyboard.

const ROOM: float = 14.0

var _layer: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_delta: float) -> void:
	var field: Control = get_viewport().gui_get_focus_owner()
	lift(field, Handheld.keyboard(field, get_viewport().get_visible_rect().size))


## `tall` is how much of the bottom of the screen is keyboard.
func lift(field: Control, tall: float) -> void:
	var layer: CanvasLayer = null
	var up: float = 0.0
	if field != null and tall > 0.0:
		layer = field.get_canvas_layer_node()
		var free: float = field.get_viewport_rect().size.y - tall
		up = maxf(0.0, field.get_global_rect().end.y + ROOM - free)
	if is_instance_valid(_layer) and _layer != layer:
		_layer.offset.y = 0.0
	_layer = layer
	if _layer != null:
		_layer.offset.y = -up
