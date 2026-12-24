# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TrimmingsFrost
extends RefCounted
## What his grandmother's side were persuaded to part with (docs/DESIGN.md
## §5.2). `Trimmings` asks here for anything the other two do not know.

const SNOW := Color(1.3, 1.34, 1.42)
const MADDER := Color(1.15, 0.3, 0.24)
const CREAM := Color(1.12, 1.04, 0.88)
const NIGHT := Color(0.3, 0.38, 0.52)
## The King's own colour, as Grandmother remembers it.
const PLUM := Color(0.62, 0.3, 0.6)


# ------------------------------------------------------------------ on top ---
static func top(id: String) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 61
	match id:
		"snow-king":
			_snow_king(b)
		"wooden-bear":
			_wooden_bear(b)
		"tea-cosy":
			_tea_cosy(b)
		_:
			return null
	return b.instance()


## The part of the likeness that rolled furthest.
static func _snow_king(b: Bundle) -> void:
	b.on("oak").box(Vector3(-0.42, 0.0, -0.34), Vector3(0.42, 0.08, 0.34), 0.02, true)
	Frostwork._lump(b, Vector3(0, 0.1, 0), Vector3(0.4, 0.09, 0.34), 2.4, 0.02, 7)
	# Drawn as big as he was, and brought home smaller.
	for s: String in ["packed", "bark", "bone", "ice", "cinder"]:
		b.on(s)
	b.move(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.42), Vector3(0, 0.52, 0)))
	Frostwork._head(b, 1.0)
	b.move(Transform3D.IDENTITY)
	var tip := Transform3D(Basis(Vector3(0, 0, 1), -0.24), Vector3(0.1, 0.9, 0))
	b.place("gold", tip).lathe(Props.ring(0.23, 0.0, 0.09, 0.02), Vector3.ZERO, 18)
	for k: int in 6:
		var a: float = TAU * k / 6.0
		b.place("gold", tip).tube(
			PackedVector3Array(
				[
					Vector3(sin(a) * 0.23, 0.07, cos(a) * 0.23),
					Vector3(sin(a) * 0.26, 0.27, cos(a) * 0.26)
				]
			),
			0.028,
			6,
			0.4
		)
	b.move(Transform3D.IDENTITY)


## Whittled over eleven winters by somebody who had one downstairs to look at.
static func _wooden_bear(b: Bundle) -> void:
	var fur := Color(0.62, 0.44, 0.3)
	b.on("oak").box(Vector3(-0.36, 0.0, -0.26), Vector3(0.36, 0.08, 0.26), 0.02, true)
	for e: Array in [
		# Sitting up, with his paws in his lap.
		[Vector3(0, 0.36, 0), Vector3(0.27, 0.3, 0.23), 11],
		[Vector3(0, 0.62, 0.01), Vector3(0.21, 0.2, 0.18), 10],
		[Vector3(0, 0.9, 0.04), Vector3(0.18, 0.165, 0.165), 11],
		[Vector3(0, 0.85, 0.2), Vector3(0.09, 0.075, 0.1), 9]
	]:
		b.on("wood", fur, 0.05).lump(e[0], e[1], e[2])
	for sx: float in [-1.0, 1.0]:
		b.on("wood", fur * 0.92, 0.05).lump(
			Vector3(sx * 0.2, 0.16, 0.16), Vector3(0.11, 0.1, 0.2), 9
		)
		b.on("wood", fur * 1.2, 0.05).lump(
			Vector3(sx * 0.21, 0.18, 0.35), Vector3(0.075, 0.09, 0.03), 8
		)
		b.on("wood", fur * 0.92, 0.05).tube(
			PackedVector3Array(
				[
					Vector3(sx * 0.19, 0.68, 0.03),
					Vector3(sx * 0.27, 0.5, 0.13),
					Vector3(sx * 0.1, 0.42, 0.24)
				]
			),
			0.075,
			8
		)
		b.on("wood", fur * 0.92, 0.05).lump(
			Vector3(sx * 0.135, 1.04, 0.02), Vector3(0.055, 0.06, 0.035), 8
		)
		# Shut. Carved with great care, and at great speed.
		b.on("cinder").box(
			Vector3(sx * 0.075 - 0.032, 0.925, 0.175),
			Vector3(sx * 0.075 + 0.032, 0.937, 0.202),
			0.0
		)
	b.on("cinder").lump(Vector3(0, 0.885, 0.293), Vector3(0.035, 0.026, 0.02), 8)
	# The pot was full when he was started.
	b.on("glaze", Color(1.1, 0.7, 0.3)).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(0.075, 0.0),
				Vector2(0.105, 0.07),
				Vector2(0.09, 0.15),
				Vector2(0.1, 0.17),
				Vector2(0.075, 0.165),
				Vector2(0.0, 0.1)
			]
		),
		Vector3(0, 0.36, 0.29),
		14
	)


## Knitted for the post. It gets the wind from both sides.
static func _tea_cosy(b: Bundle) -> void:
	var rows: int = 15
	for j: int in rows:
		var u: float = j / float(rows - 1)
		var r: float = 0.3 * sqrt(maxf(0.0, 1.0 - pow(maxf(0.0, u - 0.42) / 0.62, 2.0)))
		var y: float = 0.02 + u * 0.62
		var wool: Color = [MADDER, CREAM, MADDER, NIGHT, MADDER][int(j / 3.0)]
		var n: int = 26
		for k: int in n:
			var a: float = TAU * (k + 0.5 * (j % 2)) / n
			b.on("linen", wool, 0.08).lump(
				Vector3(sin(a) * r, y, cos(a) * r), Vector3(0.036, 0.03, 0.036), 5
			)
	b.on("linen", MADDER * 0.7).lathe(
		PackedVector2Array([Vector2(0.29, 0.0), Vector2(0.29, 0.3), Vector2(0.0, 0.62)]),
		Vector3.ZERO,
		16
	)
	for k: int in 40:
		var out: Vector3 = Vector3(b.rng.randfn(), b.rng.randfn(), b.rng.randfn()).normalized()
		b.on("linen", CREAM, 0.1).lump(
			Vector3(0, 0.72, 0) + out * 0.085, Vector3.ONE * b.rng.randf_range(0.03, 0.045), 5
		)
	# One ear hole. She did not say what for.
	for sz: float in [-1.0, 1.0]:
		b.on("linen", CREAM * 0.8).tube(
			PackedVector3Array(
				[
					Vector3(0.05, 0.05, sz * 0.31),
					Vector3(0.08, -0.16, sz * 0.36),
					Vector3(0.05, -0.38, sz * 0.35)
				]
			),
			0.018,
			5
		)


# --------------------------------------------------------------- in front ----
static func banner(id: String, b: Bundle, h: float) -> bool:
	match id:
		"danger-sign":
			_danger_sign(b, h)
		"the-gong":
			_gong(b, h)
		_:
			return false
	return true


## Two boards and a drawing, for those who cannot read and are already on it.
static func _danger_sign(b: Bundle, h: float) -> void:
	var y: float = h * 0.4 - 0.62
	var turn := Transform3D(Basis(Vector3(0, 0, 1), -0.09), Vector3(0, y, 1.05))
	for x: float in [-0.4, 0.4]:
		b.on("rope").tube(
			PackedVector3Array(
				[Vector3(x * 0.9, h * 0.46, 1.06), Vector3(x, y + 0.5 - x * 0.09, 1.06)]
			),
			0.02,
			6
		)
	for k: int in 4:
		var w: float = [0.62, 0.7, 0.66, 0.58][k]
		b.place("wood", turn, CREAM * [0.95, 1.0, 0.9, 0.97][k]).box(
			Vector3(-w, -0.5 + 0.25 * k, -0.03), Vector3(w, -0.26 + 0.25 * k, 0.03), 0.012, true
		)
	for x: float in [-0.44, 0.44]:
		b.place("wood", turn, Color(0.7, 0.6, 0.5)).box(
			Vector3(x - 0.05, -0.54, -0.07), Vector3(x + 0.05, 0.54, -0.03), 0.01, true
		)
	# The ice, with a hole in it, and a hat.
	var ink := "cinder"
	for e: Array in [[-0.56, -0.2, -0.2], [0.2, 0.54, -0.2], [-0.14, 0.14, -0.33]]:
		b.place(ink, turn).box(Vector3(e[0], e[2], 0.03), Vector3(e[1], e[2] + 0.035, 0.037), 0.0)
	for e: Array in [[-0.2, -0.2, -0.14, -0.33], [0.2, -0.2, 0.14, -0.33]]:
		var a := Vector2(e[0], e[1])
		var c := Vector2(e[2], e[3])
		(
			b
			. place(
				ink,
				turn * Transform3D(Basis(Vector3(0, 0, 1), (c - a).angle()), Vector3(a.x, a.y, 0))
			)
			. box(Vector3(0, -0.017, 0.03), Vector3((c - a).length(), 0.017, 0.037), 0.0)
		)
	b.place("cloth", turn, Color(1.2, 0.9, 0.9)).lump(
		Vector3(0.0, -0.1, 0.035), Vector3(0.1, 0.085, 0.012), 10
	)
	b.place("linen", turn, CREAM).box(
		Vector3(-0.13, -0.19, 0.03), Vector3(0.13, -0.145, 0.046), 0.004
	)
	b.place("linen", turn, CREAM).lump(Vector3(0.0, 0.0, 0.04), Vector3(0.035, 0.035, 0.015), 8)
	# One stroke and a dot. It needed no translating.
	b.place("cloth", turn, Color(1.3, 0.8, 0.75)).box(
		Vector3(-0.035, 0.24, 0.03), Vector3(0.035, 0.46, 0.04), 0.004
	)
	b.place("cloth", turn, Color(1.3, 0.8, 0.75)).lump(
		Vector3(0.0, 0.175, 0.034), Vector3(0.042, 0.042, 0.012), 9
	)
	b.move(Transform3D.IDENTITY)
	Frostwork.fringe(b, Vector3(-0.56, y - 0.47, 1.05), Vector3(0.56, y - 0.55, 1.05), 0.2)


## With a mitten over the beater, by order.
static func _gong(b: Bundle, h: float) -> void:
	var r: float = 0.56
	var y: float = h * 0.4 - r - 0.02
	Frostwork._gong(b, r, Transform3D(Basis.IDENTITY, Vector3(0, y, 1.08)))
	b.on("wood", Color(0.8, 0.6, 0.45)).tube(
		PackedVector3Array(
			[
				Vector3(0.74, h * 0.45, 1.1),
				Vector3(0.78, y + 0.3, 1.14),
				Vector3(0.74, y - 0.1, 1.15)
			]
		),
		0.022,
		7
	)
	b.on("linen", MADDER, 0.05).lump(Vector3(0.74, y - 0.2, 1.15), Vector3(0.1, 0.15, 0.08), 10)
	b.on("linen", MADDER, 0.05).lump(
		Vector3(0.645, y - 0.16, 1.16), Vector3(0.045, 0.075, 0.045), 8
	)
	b.on("linen", CREAM, 0.05).lathe(Props.ring(0.075, y - 0.08, 0.06), Vector3(0.74, 0, 1.15), 12)


# ----------------------------------------------------------------- the arm ---
static func arm(id: String, m: TrebuchetModel) -> Array[Node3D]:
	match id:
		"tuned-icicles":
			return _tuned_icicles()
		"her-scarf":
			return _her_scarf(m)
	return []


## An octave and a bit. The low one is dripping.
static func _tuned_icicles() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k: int in 7:
		var b := Bundle.new()
		b.rng.seed = 70 + k
		var tall: float = 1.05 - 0.1 * k
		b.on("rope").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.24, 0)]), 0.011, 5)
		b.on("bronze").lathe(Props.ring(0.062, -0.29, 0.05, 0.012), Vector3.ZERO, 12)
		var profile := PackedVector2Array([Vector2(0.0, -0.24 - tall)])
		for i: int in range(1, 13):
			var t: float = i / 12.0
			var rib: float = 1.0 + 0.09 * sin(i * 2.3 + k) + b.rng.randf_range(-0.04, 0.04)
			profile.append(Vector2(0.078 * pow(t, 0.7) * rib, -0.24 - tall * (1.0 - t)))
		b.on("ice", Color.WHITE, 0.08).lathe(profile, Vector3.ZERO, 12)
		out.append(
			Trimmings._hang(b, 0.6 + 0.42 * k, 0.24 if k % 2 == 0 else -0.24, 0.8 + 0.08 * k)
		)
	return out


## Wound round it four times, with the end left out for the wind.
static func _her_scarf(m: TrebuchetModel) -> Array[Node3D]:
	var b := Bundle.new()
	b.rng.seed = 78
	var x0: float = 1.0
	var x1: float = minf(3.4, m.arm_long - 1.6)
	var turns: float = 5.0
	var n: int = 150
	var wide: float = 0.2
	for k: int in n:
		var u: float = k / float(n - 1)
		var a: float = u * turns * TAU
		var x: float = lerpf(x0, x1, u)
		var wool: Color = [PLUM, PLUM, PLUM, CREAM, MADDER, CREAM][int(u * 48.0) % 6]
		var turn := Transform3D(
			Basis(Vector3(1, 0, 0), a), Vector3(x, cos(a) * 0.205, sin(a) * 0.205)
		)
		b.place("linen", turn, wool).box(
			Vector3(-wide, -0.022, -0.026), Vector3(wide, 0.03, 0.026), 0.012, true
		)
	b.move(Transform3D.IDENTITY)
	var out: Array[Node3D] = [b.instance()]
	for end: int in 2:
		var t := Bundle.new()
		t.rng.seed = 79 + end
		var long: int = [15, 11][end]
		for j: int in long:
			var wool: Color = [PLUM, PLUM, CREAM, MADDER, CREAM, PLUM][j % 6]
			t.on("linen", wool, 0.06).box(
				Vector3(-0.19, -0.07 * (j + 1), -0.022 + 0.01 * sin(j * 0.9)),
				Vector3(0.19, -0.07 * j + 0.004, 0.022 + 0.01 * sin(j * 0.9)),
				0.01,
				true
			)
		for k: int in 9:
			var x: float = lerpf(-0.17, 0.17, k / 8.0)
			t.on("linen", CREAM, 0.1).tube(
				PackedVector3Array(
					[
						Vector3(x, -0.07 * long, 0.0),
						Vector3(x + t.rng.randf_range(-0.02, 0.02), -0.07 * long - 0.16, 0.0)
					]
				),
				0.012,
				4
			)
		out.append(Trimmings._hang(t, [x1 - 0.05, x1 - 0.32][end], [0.27, 0.31][end], 1.3))
	return out


# ------------------------------------------------------- the counterweight ---
static func holds(id: String) -> bool:
	return id in ["last-winter", "hot-stove"]


static func weight(id: String, b: Bundle, low: float, rim: float) -> void:
	if id == "last-winter":
		_last_winter(b, low, rim)
	else:
		_hot_stove(b, low, rim)


## A block from the bottom of the icehouse, and what somebody left in it.
static func _last_winter(b: Bundle, low: float, rim: float) -> void:
	b.on("glacier", Color.WHITE, 0.04).box(
		Vector3(-0.8, low, -0.5), Vector3(0.8, rim, 0.5), 0.07, true
	)
	Frostwork._lump(b, Vector3(0.06, rim + 0.01, 0.0), Vector3(0.74, 0.09, 0.47), 2.6, 0.03, 8)
	Frostwork.fringe(b, Vector3(-0.72, low + 0.03, 0.42), Vector3(0.72, low + 0.03, 0.42), 0.34)
	for x: float in [-0.52, 0.52]:
		b.on("rope").box(
			Vector3(x - 0.045, low - 0.03, -0.53), Vector3(x + 0.045, rim + 0.05, 0.53), 0.03, true
		)
	# The herring is from October.
	var mid: float = (low + rim) * 0.5
	var fish := Transform3D(Basis(Vector3(0, 0, 1), 0.22), Vector3(0.02, mid, 0.505))
	var skin := Color(0.62, 0.72, 0.78)
	b.place("steel", fish, skin).lump(Vector3.ZERO, Vector3(0.27, 0.085, 0.02), 14)
	for sy: float in [-1.0, 1.0]:
		b.place("steel", fish, skin * 0.85).slab(
			TrimmingsSaffron._wound(
				[Vector2(-0.23, 0.0), Vector2(-0.39, sy * 0.12), Vector2(-0.33, 0.0)]
			),
			-0.008,
			0.008,
			0.003,
			true
		)
	b.place("bone", fish).lump(Vector3(0.18, 0.02, 0.018), Vector3(0.022, 0.022, 0.008), 8)
	b.place("cinder", fish).lump(Vector3(0.18, 0.02, 0.024), Vector3(0.011, 0.011, 0.006), 6)
	b.move(Transform3D.IDENTITY)


## Still lit. Pip sits on the lee side of it.
static func _hot_stove(b: Bundle, low: float, rim: float) -> void:
	var tall: float = rim - low
	var hw: float = 0.76
	b.on("iron").box(Vector3(-hw, low, -0.48), Vector3(hw, low + 0.09, 0.48), 0.02, true)
	b.on("iron").box(
		Vector3(-hw * 0.94, low + 0.06, -0.44), Vector3(hw * 0.94, rim - 0.05, 0.44), 0.05, true
	)
	b.on("iron").box(Vector3(-hw, rim - 0.08, -0.48), Vector3(hw, rim, 0.48), 0.02, true)
	var y0: float = low + tall * 0.24
	var y1: float = low + tall * 0.68
	var d: float = 0.36
	b.on("flame", Color(0.42, 0.13, 0.03)).box(Vector3(-d, y0, 0.42), Vector3(d, y1, 0.447), 0.004)
	for k: int in 6:
		var x: float = lerpf(-d, d, k / 5.0)
		b.on("iron").box(Vector3(x - 0.026, y0, 0.44), Vector3(x + 0.026, y1, 0.47), 0.006)
	for y: float in [y0 - 0.02, y1 + 0.02]:
		b.on("iron").box(
			Vector3(-d - 0.06, y - 0.03, 0.44), Vector3(d + 0.06, y + 0.03, 0.48), 0.008
		)
	# Cast in the side: a reindeer, or a table. It is an old casting.
	for sx: float in [-1.0, 1.0]:
		for k: int in 3:
			b.on("iron").lump(
				Vector3(sx * 0.58, lerpf(y0, y1, k / 2.0), 0.44), Vector3(0.05, 0.05, 0.03), 8
			)
	b.on("bronze").lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(0.15, 0.0),
				Vector2(0.18, 0.08),
				Vector2(0.11, 0.19),
				Vector2(0.03, 0.21),
				Vector2(0.03, 0.26),
				Vector2(0.0, 0.27)
			]
		),
		Vector3(0.34, rim, 0.1),
		14
	)
	b.on("bronze").tube(
		PackedVector3Array(
			[
				Vector3(0.48, rim + 0.09, 0.1),
				Vector3(0.6, rim + 0.13, 0.1),
				Vector3(0.64, rim + 0.2, 0.1)
			]
		),
		0.026,
		7,
		0.6
	)
	b.on("iron").lathe(
		PackedVector2Array(
			[Vector2(0.09, rim), Vector2(0.09, rim + 0.34), Vector2(0.0, rim + 0.34)]
		),
		Vector3(-0.42, 0, -0.14),
		10
	)
