# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimThrown
extends SimBody
## Something somebody else threw. It flies over everything in one clean arc
## and only minds the ground at the end of it.

const G: float = 9.8

var radius_m: float = 0.7
var landed: bool = false

var _from: Vector2 = Vector2.ZERO
var _to: Vector2 = Vector2.ZERO
var _speed: Vector2 = Vector2.ZERO
var _ticks: int = 0
var _lasts: float = 1.0


## `top` is the height (m) of the arc.
func aim(from_m: Vector2, to_m: Vector2, top: float, radius: float) -> void:
	radius_m = radius
	_from = from_m
	_to = to_m
	var up: float = sqrt(2.0 * G * (top - from_m.y))
	_lasts = up / G + sqrt(2.0 * (top - to_m.y) / G)
	_speed = Vector2((to_m.x - from_m.x) / _lasts, up)
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	position = Units.to_px(from_m)


func start_speed() -> Vector2:
	return _speed


func seconds() -> float:
	return _lasts


func tick_rules() -> void:
	_ticks += 1
	var t: float = minf(_ticks / float(Units.TICKS_PER_SECOND), _lasts)
	position = Units.to_px(_from + _speed * t + Vector2(0.0, -0.5 * G * t * t))
	rotation -= 0.09
	landed = t >= _lasts
