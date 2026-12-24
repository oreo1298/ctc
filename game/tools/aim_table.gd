# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends SceneTree
## `make aim-table`: how long the release window is, for every counterweight
## load and distance (docs/DESIGN.md §3.1).


func _init() -> void:
	var d: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/trebuchet.json")
	)
	var m := TrebuchetModel.from_dict(d)
	print("Release window for landing within 1 m of a point on flat ground, boulder, default speed")
	print("")
	print("stones  speed    reach    swing  slow part   window at each distance, lob / flat (ms)")
	var targets: Array[float] = [20.0, 25.0, 30.0, 35.0, 40.0, 45.0, 50.0, 60.0]
	var head: String = " ".repeat(44)
	for x: float in targets:
		head += "%11s" % ("%d m" % x)
	print(head)
	for s: int in range(1, m.load_scales.size() + 1):
		var scale: float = m.load_scale(s)
		var c := SwingCurve.make(m, scale)
		var reach: float = 0.0
		for i: int in 1000:
			reach = maxf(reach, m.ideal_range(i / 1000.0, scale))
		var line: String = (
			"%4d   %5.1f m/s %5.1f m  %4.2f s  %4.2f s  "
			% [
				s,
				m.launch_speed * scale,
				reach,
				c.duration,
				c.time_at(c.band_end) - c.time_at(c.band_start)
			]
		)
		for x: float in targets:
			var cell := PackedStringArray()
			for w: Dictionary in AimWindow.measure(m, s, x):
				cell.append(("%d" if w["banded"] else "(%d)") % roundi(float(w["window"]) * 1000.0))
			line += "%11s" % (" / ".join(cell) if not cell.is_empty() else "-")
		print(line)
	print("")
	print(
		(
			"(n) = steeper than %d or flatter than %d degrees: a trick shot, not slowed down for."
			% [SwingCurve.STEEPEST, SwingCurve.FLATTEST]
		)
	)
	quit()
