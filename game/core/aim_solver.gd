# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name AimSolver
extends RefCounted
## Where a release lands, without running the simulation: the maths behind
## the predicted arc, the bot and the aim tests.

const DT: float = 1.0 / 60.0
const G: float = Units.GRAVITY_M


## Points (metres, one per `every` ticks) of a shot from `p0` at `v0`, under
## the same stepping the physics engine uses, until it drops below `floor_y`.
static func arc(
	p0: Vector2, v0: Vector2, wind_accel: float, floor_y: float, seconds: float, every: int = 1
) -> PackedVector2Array:
	var out := PackedVector2Array([p0])
	var p: Vector2 = p0
	var v: Vector2 = v0
	for i: int in int(seconds / DT):
		v += Vector2(wind_accel, -G) * DT
		p += v * DT
		if i % every == every - 1:
			out.append(p)
		if p.y < floor_y and v.y < 0.0:
			break
	return out


## Height of the shot when it crosses `x`, or -INF if it never does.
static func height_at(p0: Vector2, v0: Vector2, wind_accel: float, x: float) -> float:
	var t: float = 0.0
	if absf(wind_accel) < 0.001:
		if v0.x < 0.01:
			return -INF
		t = (x - p0.x) / v0.x
	else:
		var disc: float = v0.x * v0.x + 2.0 * wind_accel * (x - p0.x)
		if disc < 0.0:
			return -INF
		t = (-v0.x + sqrt(disc)) / wind_accel
	if t <= 0.0:
		return -INF
	# Semi-implicit Euler falls half a step further than the parabola.
	return p0.y + v0.y * t - 0.5 * G * t * (t + DT)


## Release phases that pass through `target` with this load, steepest first:
## [{"phase", "angle", "speed"}].
static func phases_through(
	model: TrebuchetModel, origin: Vector2, scale: float, wind_accel: float, target: Vector2
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var last_f: float = NAN
	var last_p: float = 0.0
	for i: int in range(700, 1701):
		var p: float = i / 2000.0
		var f: float = _miss(model, origin, scale, wind_accel, target, p)
		if is_finite(f) and is_finite(last_f) and signf(f) != signf(last_f):
			var a: float = last_p
			var b: float = p
			for k: int in 24:
				var mid: float = (a + b) * 0.5
				if signf(_miss(model, origin, scale, wind_accel, target, mid)) == signf(last_f):
					a = mid
				else:
					b = mid
			var v: Vector2 = model.launch_velocity(a, scale)
			out.append({"phase": a, "angle": rad_to_deg(v.angle()), "speed": v.length()})
		last_f = f
		last_p = p
	return out


static func _miss(
	m: TrebuchetModel, origin: Vector2, scale: float, wind: float, target: Vector2, p: float
) -> float:
	var h: float = height_at(
		origin + m.projectile_pos(p), m.launch_velocity(p, scale), wind, target.x
	)
	return h - target.y if is_finite(h) else NAN
