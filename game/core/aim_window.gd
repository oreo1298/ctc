# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name AimWindow
extends RefCounted
## How long the player has to hit a point: the measure behind
## `make aim-table` and test_aim_window (docs/DESIGN.md §3.1).

const STEP_S: float = 0.0002


## Release windows (seconds) for landing within `tolerance` m of `target` m
## on flat ground, one per arc, as {"window", "phase", "angle"}.
static func measure(
	model: TrebuchetModel, stones: int, target: float, tolerance: float = 1.0
) -> Array[Dictionary]:
	var scale: float = model.load_scale(stones)
	var curve := SwingCurve.make(model, scale)
	var out: Array[Dictionary] = []
	var start: float = -1.0
	var t: float = 0.0
	while t <= curve.duration + STEP_S:
		var p: float = curve.phase_at(t)
		var v: Vector2 = model.launch_velocity(p, scale)
		var hit: bool = v.x > 0.0 and absf(model.ideal_range(p, scale) - target) <= tolerance
		if hit and start < 0.0:
			start = t
		elif not hit and start >= 0.0:
			var mid: float = curve.phase_at((start + t) * 0.5)
			(
				out
				. append(
					{
						"window": t - start,
						"phase": mid,
						"angle": rad_to_deg(model.launch_velocity(mid, scale).angle()),
						"banded": curve.in_band(mid),
					}
				)
			)
			start = -1.0
		t += STEP_S
	return out
