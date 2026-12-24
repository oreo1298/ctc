# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Pace
extends RefCounted
## Slow motion. The world and the physics rate slow down together, so every
## simulation step stays exactly 1/60 s and no outcome ever changes.

const RATE: int = 60
const SLOWEST: int = 6
const FASTEST: int = 480

var allowed: bool = true

var _speed: float = 1.0
var _goal: float = 1.0
var _hold: float = 0.0
var _back: float = 3.0


## Drop to `speed` at once and stay for `seconds` of real time.
func slow(speed: float, seconds: float, back: float = 3.0) -> void:
	if not allowed:
		return
	if _hold > 0.0 and speed > _goal:
		return
	_goal = speed
	_hold = seconds
	_back = back


## `dt` is real time.
func step(dt: float) -> void:
	if _hold > 0.0:
		_hold -= dt
		_speed = lerpf(_speed, _goal, 1.0 - exp(-dt * 26.0))
	else:
		_speed = move_toward(_speed, 1.0, dt * _back * maxf(1.0, _speed * 4.0))
	_apply()


## Hurry through the dull parts of a replay (1 = normal).
func hurry(speed_: float) -> void:
	if _hold <= 0.0:
		_speed = speed_
		_apply()


func reset() -> void:
	_speed = 1.0
	_hold = 0.0
	_apply()


func speed() -> float:
	return _speed


func _apply() -> void:
	var ticks: int = clampi(roundi(RATE * _speed), SLOWEST, FASTEST)
	if Engine.physics_ticks_per_second != ticks:
		Engine.physics_ticks_per_second = ticks
		Engine.time_scale = float(ticks) / RATE
