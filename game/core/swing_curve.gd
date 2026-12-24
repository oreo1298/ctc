# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SwingCurve
extends RefCounted
## How fast the swing advances (docs/DESIGN.md §3.1).
##
## The arm's path is a fixed function of the swing phase. This decides how
## long each part of that path takes. While a release would land somewhere
## worth aiming at, time stretches so that the landing point crosses the
## ground no faster than `SWEEP`; the rest of the swing is quick. That gives
## every aim point the same, human-sized release window.

## Landing point speed limit, m/s. Two metres at this speed is the window.
const SWEEP: float = 34.0
## Outside these launch angles a shot is a joke or a grounder, and the swing
## does not slow down for it.
const STEEPEST: float = 70.0
const FLATTEST: float = 4.0
const STEPS: int = 1600
## Phases per second away from the useful band, before and after it.
const WINDUP_RATE: float = 0.62
const FOLLOW_RATE: float = 1.6
## Over the top of the arc the distance hardly changes; do not rush it.
const BAND_RATE: float = 0.17

## Phases where time is stretched.
var band_start: float = 0.0
var band_end: float = 1.0
var duration: float = 0.0

## Seconds at phase i / STEPS.
var _time: PackedFloat64Array = PackedFloat64Array()


static func make(model: TrebuchetModel, speed_scale: float) -> SwingCurve:
	var c := SwingCurve.new()
	var ranges := PackedFloat64Array()
	var in_band := PackedByteArray()
	ranges.resize(STEPS + 1)
	in_band.resize(STEPS + 1)
	var first: int = -1
	var last: int = -1
	for i: int in STEPS + 1:
		var p: float = float(i) / STEPS
		ranges[i] = model.ideal_range(p, speed_scale)
		var v: Vector2 = model.launch_velocity(p, speed_scale)
		var angle: float = rad_to_deg(v.angle())
		if v.x > 0.5 and angle < STEEPEST and angle > FLATTEST:
			in_band[i] = 1
			if first < 0:
				first = i
			last = i
	c.band_start = float(first) / STEPS
	c.band_end = float(last) / STEPS
	# Fastest allowed rate at each step, then eased so it never jerks.
	var limit := PackedFloat64Array()
	limit.resize(STEPS + 1)
	for i: int in STEPS + 1:
		var free: float = WINDUP_RATE if i < first else FOLLOW_RATE
		limit[i] = free
		if in_band[i] == 1:
			var a: int = maxi(0, i - 1)
			var b: int = mini(STEPS, i + 1)
			var slope: float = absf(ranges[b] - ranges[a]) / (float(b - a) / STEPS)
			limit[i] = minf(SWEEP / maxf(slope, 0.001), BAND_RATE)
	var rate: PackedFloat64Array = _ease(limit)
	c._time.resize(STEPS + 1)
	c._time[0] = 0.0
	for i: int in STEPS:
		var r: float = (rate[i] + rate[i + 1]) * 0.5
		c._time[i + 1] = c._time[i] + 1.0 / STEPS / r
	c.duration = c._time[STEPS]
	return c


## Rates may only change so much per step, and never exceed the limit.
static func _ease(limit: PackedFloat64Array) -> PackedFloat64Array:
	var out: PackedFloat64Array = limit.duplicate()
	var grow: float = 1.0 + 9.0 / STEPS * 4.0
	for i: int in range(1, out.size()):
		out[i] = minf(out[i], out[i - 1] * grow)
	for i: int in range(out.size() - 2, -1, -1):
		out[i] = minf(out[i], out[i + 1] * grow)
	return out


func phase_at(seconds: float) -> float:
	if seconds <= 0.0:
		return 0.0
	if seconds >= duration:
		return 1.0
	var i: int = _time.bsearch(seconds) - 1
	i = clampi(i, 0, STEPS - 1)
	var f: float = inverse_lerp(_time[i], _time[i + 1], seconds)
	return (i + f) / STEPS


func time_at(phase: float) -> float:
	var x: float = clampf(phase, 0.0, 1.0) * STEPS
	var i: int = mini(int(x), STEPS - 1)
	return lerpf(_time[i], _time[i + 1], x - i)


func in_band(phase: float) -> bool:
	return phase >= band_start and phase <= band_end


## 0 at full speed, 1 when time is stretched as far as it goes.
func stretch(phase: float) -> float:
	var i: int = clampi(int(phase * STEPS), 0, STEPS - 1)
	var r: float = 1.0 / STEPS / (_time[i + 1] - _time[i])
	return clampf(1.0 - r / WINDUP_RATE, 0.0, 1.0)
