# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SiegeSound
extends Node
## STUB

func setup(_stage: Stage, _camera: StageCamera) -> void:
	pass
func swing_start() -> void:
	pass
func swing(_p: float, _stretch: float) -> void:
	pass
func release() -> void:
	pass
func whiff() -> void:
	pass
func winding(_k: float) -> void:
	pass
func breath() -> void:
	pass
func won() -> void:
	pass
func replay(_on: bool) -> void:
	pass
func ui(_name: String) -> void:
	pass
static func stamp() -> void:
	pass
func voice(_who: StringName, text: String, _line: StringName, _from: Node3D) -> float:
	return clampf(text.length() / 17.0, 0.5, 4.0)
func show_frame(_dt: float) -> void:
	pass
