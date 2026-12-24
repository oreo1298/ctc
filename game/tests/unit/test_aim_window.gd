# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The promise that aiming is skill, not luck (docs/DESIGN.md §3.1).

const PROMISE_S: float = 0.050


func test_thirty_metres_has_a_human_window() -> void:
	var m := TrebuchetModel.from_dict(Data.trebuchet)
	var lobs: int = 0
	var flats: int = 0
	for stones: int in range(1, m.load_scales.size() + 1):
		for w: Dictionary in AimWindow.measure(m, stones, 30.0):
			if not w["banded"]:
				continue
			assert_gte(
				float(w["window"]), PROMISE_S, "%d stones at %.0f deg" % [stones, w["angle"]]
			)
			if float(w["angle"]) > 45.0:
				lobs += 1
			else:
				flats += 1
	assert_gt(lobs, 0, "at least one load can lob to 30 m")
	assert_gt(flats, 0, "at least one load can throw flat to 30 m")


func test_every_reachable_distance_has_a_good_load() -> void:
	var m := TrebuchetModel.from_dict(Data.trebuchet)
	for x: int in range(18, 68, 4):
		var best: float = 0.0
		for stones: int in range(1, m.load_scales.size() + 1):
			for w: Dictionary in AimWindow.measure(m, stones, float(x)):
				best = maxf(best, float(w["window"]))
		assert_gte(best, PROMISE_S, "%d m" % x)


func test_the_curve_is_continuous_and_reversible() -> void:
	var m := TrebuchetModel.from_dict(Data.trebuchet)
	var c := SwingCurve.make(m, m.load_scale(3))
	var last: float = -1.0
	for i: int in 200:
		var p: float = c.phase_at(c.duration * i / 199.0)
		assert_gt(p, last)
		last = p
	for p: float in [0.1, 0.5, 0.62, 0.9]:
		assert_almost_eq(c.phase_at(c.time_at(p)), p, 0.0005)
