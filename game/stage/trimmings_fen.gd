# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TrimmingsFen
extends RefCounted
## What his wife's side left to him, or left behind (docs/DESIGN.md §5.2).
## `Trimmings` asks here last of all.

const CRAPE := Color(0.16, 0.15, 0.17)
const STARCH := Color(1.1, 1.07, 0.98)
const DELFT := Color(0.32, 0.42, 0.72)
const MOSS := Color(0.5, 0.62, 0.34)


# ------------------------------------------------------------------ on top ---
static func top(id: String) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 91
	match id:
		"little-mill":
			_little_mill(b)
		"brass-turtle":
			_brass_turtle(b)
		"black-plumes":
			_black_plumes(b)
		_:
			return null
	return b.instance()


## It pumps. It has been told there is nothing to pump, and it pumps.
static func _little_mill(b: Bundle) -> void:
	b.on("oak").box(Vector3(-0.36, 0.0, -0.36), Vector3(0.36, 0.07, 0.36), 0.02, true)
	b.on("brick", Color(1.0, 0.9, 0.85)).lathe(
		PackedVector2Array([Vector2(0.27, 0.07), Vector2(0.25, 0.3), Vector2(0.0, 0.3)]),
		Vector3.ZERO,
		8
	)
	b.on("thatch", Color(0.8, 0.75, 0.68)).lathe(
		PackedVector2Array(
			[Vector2(0.25, 0.3), Vector2(0.2, 0.55), Vector2(0.17, 0.82), Vector2(0.0, 0.82)]
		),
		Vector3.ZERO,
		8
	)
	b.on("wood", Color(0.9, 0.86, 0.78)).lathe(Props.ring(0.33, 0.29, 0.03), Vector3.ZERO, 16)
	b.on("thatch", Color(0.55, 0.5, 0.46)).lump(
		Vector3(0, 0.84, 0.0), Vector3(0.19, 0.15, 0.22), 10
	)
	var hub := Vector3(0, 0.87, 0.27)
	b.on("wood", Color(0.6, 0.5, 0.42)).tube(
		PackedVector3Array([Vector3(0, 0.86, 0.0), hub + Vector3(0, 0, 0.05)]), 0.03, 7
	)
	for k: int in 4:
		var turn := Transform3D(Basis(Vector3(0, 0, 1), 0.35 + PI * 0.5 * k), hub)
		b.place("wood", turn, Color(0.75, 0.62, 0.5)).box(
			Vector3(-0.014, 0.0, -0.012), Vector3(0.014, 0.66, 0.012), 0.004
		)
		for j: int in 7:
			var y: float = 0.16 + 0.08 * j
			b.place("wood", turn, Color(0.75, 0.62, 0.5)).box(
				Vector3(0.0, y, -0.006), Vector3(0.14, y + 0.012, 0.006), 0.0
			)
		# Canvas on three of them. The fourth is somebody's shirt.
		if k != 2:
			b.place("linen", turn, STARCH * 0.9).box(
				Vector3(0.012, 0.15, 0.007), Vector3(0.135, 0.65, 0.014), 0.003, true
			)
		else:
			b.place("linen", turn, DELFT).box(
				Vector3(0.012, 0.3, 0.007), Vector3(0.135, 0.65, 0.014), 0.003, true
			)
			b.place("linen", turn, DELFT).box(
				Vector3(0.1, 0.5, 0.007), Vector3(0.22, 0.6, 0.014), 0.003, true
			)
	b.move(Transform3D.IDENTITY)
	b.on("glass", Color(1.2, 0.9, 0.5)).box(
		Vector3(-0.045, 0.5, 0.2), Vector3(0.045, 0.6, 0.235), 0.004
	)
	b.on("oak").box(Vector3(-0.06, 0.07, 0.24), Vector3(0.06, 0.25, 0.275), 0.006, true)


## It points at cabbages, whatever the wind is doing.
static func _brass_turtle(b: Bundle) -> void:
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.03, 0.1), Vector2(0.025, 0.34)]),
		Vector3.ZERO,
		10
	)
	var y: float = 0.46
	var shell := PackedVector2Array()
	for i: int in 11:
		var a: float = PI * 0.5 * i / 10.0
		shell.append(Vector2(cos(a) * 0.42, sin(a) * 0.3))
	b.on("bronze", Color(0.82, 0.95, 0.8)).lathe(shell, Vector3(0, y, 0), 20)
	b.on("gold").lathe(Props.ring(0.43, y - 0.045, 0.06, 0.02), Vector3.ZERO, 24)
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.0, -0.07), Vector2(0.36, -0.04), Vector2(0.4, 0.0)]),
		Vector3(0, y, 0),
		20
	)
	# Plates: one in the middle, six round it.
	for k: int in 7:
		var a: float = TAU * k / 6.0
		var out := Vector3(sin(a), 0, cos(a)) * (0.0 if k == 6 else 0.25)
		var up: float = 0.3 * sqrt(maxf(0.0, 1.0 - pow(out.length() / 0.42, 2.0)))
		var n := Vector3(out.x / 0.176, up / 0.09, out.z / 0.176).normalized()
		var side: Vector3 = Vector3.RIGHT.slide(n).normalized()
		(
			b
			. place(
				"gold",
				Transform3D(
					Basis(side, n, side.cross(n)), Vector3(0, y, 0) + out + Vector3(0, up, 0)
				)
			)
			. lathe(
				PackedVector2Array(
					[Vector2(0.115, -0.02), Vector2(0.1, 0.014), Vector2(0.0, 0.022)]
				),
				Vector3.ZERO,
				6
			)
		)
	b.move(Transform3D.IDENTITY)
	b.on("bronze").tube(
		PackedVector3Array(
			[Vector3(0.34, y, 0), Vector3(0.52, y + 0.07, 0), Vector3(0.66, y + 0.2, 0)]
		),
		0.075,
		9,
		0.8
	)
	b.on("bronze").lump(Vector3(0.74, y + 0.24, 0), Vector3(0.14, 0.095, 0.1), 11)
	for sz: float in [-1.0, 1.0]:
		b.on("cinder").lump(Vector3(0.79, y + 0.28, sz * 0.085), Vector3(0.02, 0.02, 0.012), 7)
		for sx: float in [-1.0, 1.0]:
			b.on("bronze").lump(
				Vector3(sx * 0.27, y - 0.09, sz * 0.27), Vector3(0.12, 0.09, 0.1), 9
			)
	b.on("bronze").lump(Vector3(-0.47, y - 0.03, 0), Vector3(0.1, 0.03, 0.03), 7)
	# The reason it is out here at all.
	for k: int in 9:
		var a: float = TAU * k / 9.0 + (0.3 if k % 2 else 0.0)
		b.on("linen", MOSS * [0.9, 1.15, 1.0][k % 3]).lump(
			Vector3(1.02 + 0.06 * sin(a), y + 0.2 + 0.05 * cos(a * 2.0), 0.06 * cos(a)),
			Vector3(0.09, 0.1, 0.09),
			7
		)
	b.on("bronze").tube(
		PackedVector3Array([Vector3(0.36, y - 0.05, 0), Vector3(1.02, y + 0.1, 0)]), 0.012, 5
	)


## Ostrich. It had not expected to be asked either.
static func _black_plumes(b: Bundle) -> void:
	b.on("steel", Color(0.9, 0.88, 0.84)).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(0.15, 0.0),
				Vector2(0.17, 0.05),
				Vector2(0.07, 0.1),
				Vector2(0.06, 0.18),
				Vector2(0.13, 0.27),
				Vector2(0.0, 0.25)
			]
		),
		Vector3.ZERO,
		16
	)
	for k: int in 7:
		var a: float = TAU * k / 6.0 + 0.2
		var lean: float = 0.0 if k == 6 else 1.0
		var spine := PackedVector3Array()
		var tall: float = 0.95 if k == 6 else 0.74
		for i: int in 9:
			var u: float = i / 8.0
			var out: float = lean * (0.08 * u + 0.36 * pow(u, 3.0))
			spine.append(
				Vector3(sin(a) * out, 0.24 + tall * u - lean * 0.22 * pow(u, 4.0), cos(a) * out)
			)
		b.on("bone", CRAPE * 1.6).tube(spine, 0.009, 4)
		for i: int in range(1, 9):
			var wide: float = 0.17 * sin(PI * minf(1.0, 0.25 + 0.6 * i / 8.0))
			for j: int in 11:
				var t: float = TAU * j / 11.0 + i * 0.7
				var tip := Vector3(cos(t), -0.35, sin(t)) * wide
				b.on("linen", CRAPE, 0.2).tube(
					PackedVector3Array(
						[spine[i], spine[i] + tip * 0.6 + Vector3(0, 0.03, 0), spine[i] + tip]
					),
					0.034,
					4,
					0.35
				)


# --------------------------------------------------------------- in front ----
static func banner(id: String, b: Bundle, h: float) -> bool:
	if id == "the-wreath":
		_wreath(b, h)
		return true
	return false


## She has been hung where she can see what they are doing.
static func painted_aunt(h: float) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 94
	Likeness.board(b, Vector2(0.5, 1.6), "griet", false)
	var aunt: MeshInstance3D = b.instance()
	aunt.transform = Transform3D(Basis(Vector3(0, 0, 1), 0.05), Vector3(0, h * 0.4 - 0.75, 1.08))
	b = Bundle.new()
	for x: float in [-0.2, 0.2]:
		b.on("rope").tube(
			PackedVector3Array(
				[Vector3(x * 1.4, h * 0.46, 1.06), Vector3(x * 0.6, h * 0.4 - 0.05, 1.07)]
			),
			0.018,
			6
		)
	var n := Node3D.new()
	n.add_child(aunt)
	n.add_child(b.instance())
	return n


## From all of them. They went in together.
static func _wreath(b: Bundle, h: float) -> void:
	var r: float = 0.52
	var at := Vector3(0, h * 0.4 - r - 0.06, 1.08)
	b.on("rope").tube(
		PackedVector3Array([Vector3(0, h * 0.46, 1.06), at + Vector3(0, r, 0)]), 0.02, 6
	)
	for k: int in 110:
		var a: float = TAU * k / 110.0
		var o := Vector3(sin(a), cos(a), 0) * (r + b.rng.randf_range(-0.09, 0.09))
		var way := Vector3(cos(a), -sin(a), 0) * 0.14
		way += Vector3(sin(a), cos(a), 0) * b.rng.randf_range(-0.11, 0.11)
		way.z = b.rng.randf_range(0.0, 0.07)
		var leaf: Color = MOSS * b.rng.randf_range(0.45, 0.8)
		b.on("linen", leaf, 0.1).tube(
			PackedVector3Array([at + o, at + o + way * 0.6 + Vector3(0, 0, 0.03), at + o + way]),
			0.032,
			4,
			0.15
		)
	# White lilies, and a sprig of something that says "with regards".
	for k: int in 7:
		var a: float = [0.3, 0.62, 2.4, 3.5, 3.85, 5.2, 5.6][k]
		var o: Vector3 = at + Vector3(sin(a), cos(a), 0) * r + Vector3(0, 0, 0.09)
		for j: int in 5:
			var t: float = TAU * j / 5.0 + a
			b.on("linen", STARCH, 0.04).lump(
				o + Vector3(cos(t), sin(t), 0) * 0.05, Vector3(0.045, 0.045, 0.018), 7
			)
		b.on("gold").lump(o + Vector3(0, 0, 0.02), Vector3(0.018, 0.018, 0.02), 6)
	# The ribbon. It has been used before; the name has been altered.
	for sx: float in [-1.0, 1.0]:
		b.on("linen", CRAPE, 0.0).slab(
			TrimmingsSaffron._wound(
				[
					Vector2(sx * 0.02, at.y - r + 0.05),
					Vector2(sx * 0.17, at.y - r + 0.05),
					Vector2(sx * 0.34, at.y - r - 0.5),
					Vector2(sx * 0.25, at.y - r - 0.44),
					Vector2(sx * 0.17, at.y - r - 0.52)
				]
			),
			at.z + 0.06,
			at.z + 0.072,
			0.003,
			true
		)
		b.on("linen", CRAPE).lump(
			at + Vector3(sx * 0.12, -r + 0.05, 0.09), Vector3(0.13, 0.075, 0.03), 10
		)
		for k: int in 4:
			var u: float = 0.2 + 0.18 * k
			b.on("gold").box(
				Vector3(sx * lerpf(0.1, 0.24, u) - 0.045, at.y - r - 0.5 * u, at.z + 0.072),
				Vector3(sx * lerpf(0.1, 0.24, u) + 0.045, at.y - r - 0.5 * u + 0.018, at.z + 0.078),
				0.0
			)
	b.on("linen", CRAPE).lump(at + Vector3(0, -r + 0.05, 0.1), Vector3(0.05, 0.055, 0.035), 9)


# ----------------------------------------------------------------- the arm ---
static func arm(id: String, _m: TrebuchetModel) -> Array[Node3D]:
	match id:
		"canary":
			return [_canary()]
		"hired-towels":
			return _hired_towels()
	return []


## Off duty. He still faints from time to time, out of habit.
static func _canary() -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 95
	b.on("rope").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.5, 0)]), 0.014, 5)
	var y: float = -1.12
	for e: Array in [[0.25, 0.0], [0.25, 0.4], [0.17, 0.56]]:
		b.on("bronze").lathe(Props.ring(e[0], y + e[1], 0.022, 0.008), Vector3.ZERO, 20)
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.0, y), Vector2(0.25, y), Vector2(0.25, y + 0.02)]),
		Vector3.ZERO,
		20
	)
	for k: int in 14:
		var a: float = TAU * k / 14.0
		var o := Vector3(sin(a), 0, cos(a))
		b.on("bronze").tube(
			PackedVector3Array(
				[
					o * 0.25 + Vector3(0, y, 0),
					o * 0.25 + Vector3(0, y + 0.4, 0),
					o * 0.17 + Vector3(0, y + 0.56, 0),
					Vector3(0, y + 0.64, 0)
				]
			),
			0.007,
			4
		)
	b.on("wood").tube(
		PackedVector3Array([Vector3(-0.24, y + 0.2, 0), Vector3(0.24, y + 0.2, 0)]), 0.012, 5
	)
	var bird := Color(1.5, 1.05, 0.2)
	b.on("linen", bird, 0.03).lump(Vector3(0, y + 0.29, 0), Vector3(0.09, 0.075, 0.065), 10)
	b.on("linen", bird, 0.03).lump(Vector3(0.075, y + 0.375, 0), Vector3(0.055, 0.052, 0.05), 9)
	b.on("linen", bird * 0.8, 0.03).tube(
		PackedVector3Array([Vector3(-0.07, y + 0.28, 0), Vector3(-0.2, y + 0.21, 0)]), 0.028, 5, 0.4
	)
	b.on("wax", Color(1.2, 0.6, 0.3)).tube(
		PackedVector3Array([Vector3(0.12, y + 0.37, 0), Vector3(0.16, y + 0.36, 0)]), 0.014, 5, 0.2
	)
	for sz: float in [-1.0, 1.0]:
		b.on("cinder").lump(Vector3(0.095, y + 0.39, sz * 0.043), Vector3(0.011, 0.011, 0.008), 6)
	return Trimmings._hang(b, 1.5, 0.0, 1.1)


## Due back on Thursday.
static func _hired_towels() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k: int in 5:
		var b := Bundle.new()
		b.rng.seed = 96 + k
		var long: int = [14, 11, 15, 9, 13][k]
		var w: float = [0.2, 0.17, 0.21, 0.15, 0.19][k]
		for sx: float in [-1.0, 1.0]:
			b.on("wood", Color(1.1, 0.95, 0.75)).box(
				Vector3(sx * w * 0.75 - 0.012, -0.07, -0.03),
				Vector3(sx * w * 0.75 + 0.012, 0.05, 0.03),
				0.003
			)
		for j: int in long:
			var stripe: bool = j % 5 in [1, 2] and k != 3 or k == 3 and j > long - 3
			b.on("linen", DELFT if stripe else STARCH, 0.03).box(
				Vector3(-w, -0.065 * (j + 1), -0.014 + 0.012 * sin(j * 0.8 + k)),
				Vector3(w, -0.065 * j + 0.004, 0.014 + 0.012 * sin(j * 0.8 + k)),
				0.006,
				true
			)
		out.append(Trimmings._hang(b, 0.75 + 0.55 * k, 0.24 if k % 2 == 0 else -0.24, 1.2))
	return out


# ------------------------------------------------------- the counterweight ---
static func holds(id: String) -> bool:
	return id in ["spare-anchor", "ground-floor"]


static func weight(id: String, b: Bundle, low: float, rim: float) -> void:
	if id == "spare-anchor":
		_spare_anchor(b, low, rim)
	else:
		_ground_floor(b, low, rim)


## The house has not been the right way up since.
static func _spare_anchor(b: Bundle, low: float, rim: float) -> void:
	b.on("oak").box(Vector3(-0.8, low, -0.5), Vector3(0.8, low + 0.12, 0.5), 0.03, true)
	var mid: float = (low + rim) * 0.5
	var turn := Transform3D(Basis(Vector3(0, 0, 1), 0.5), Vector3(-0.12, mid + 0.06, 0.52))
	var k: MeshKit = b.place("iron", turn)
	k.tube(PackedVector3Array([Vector3(0, -0.62, 0), Vector3(0, 0.62, 0)]), 0.07, 9)
	k = b.place("iron", turn)
	var bow := PackedVector3Array()
	for i: int in 13:
		var a: float = lerpf(-1.15, 1.15, i / 12.0)
		bow.append(Vector3(sin(a) * 0.56, -0.62 + 0.56 * (1.0 - cos(a)), 0))
	k.tube(bow, 0.065, 9)
	for sx: float in [-1.0, 1.0]:
		b.place("iron", turn).slab(
			TrimmingsSaffron._wound(
				[
					Vector2(sx * 0.62, -0.06),
					Vector2(sx * 0.32, -0.24),
					Vector2(sx * 0.5, -0.42),
					Vector2(sx * 0.62, -0.32)
				]
			),
			-0.05,
			0.05,
			0.015,
			true
		)
	b.place("wood", turn, Color(0.7, 0.6, 0.5)).tube(
		PackedVector3Array([Vector3(-0.42, 0.46, 0.0), Vector3(0.42, 0.46, 0.0)]), 0.06, 8
	)
	b.move(Transform3D.IDENTITY)
	# The rest of its rope, and what came up with it.
	for j: int in 4:
		b.on("rope").lathe(
			Props.ring(0.42 - 0.03 * j, low + 0.13 + 0.11 * j, 0.1, 0.04),
			Vector3(0.22, 0, -0.06),
			22
		)
	for j: int in 9:
		var x: float = b.rng.randf_range(-0.6, 0.6)
		var y: float = b.rng.randf_range(mid, rim)
		b.on("linen", MOSS * 0.55, 0.15).tube(
			PackedVector3Array(
				[
					Vector3(x, y, 0.37),
					Vector3(x + 0.03, y - 0.2, 0.42),
					Vector3(x - 0.02, y - 0.42, 0.4)
				]
			),
			0.018,
			4,
			0.4
		)


## And under it, the one before.
static func _ground_floor(b: Bundle, low: float, rim: float) -> void:
	var tall: float = rim - low
	b.on("brick", Color(1.0, 0.92, 0.88), 0.0).box(
		Vector3(-0.8, low, -0.5), Vector3(0.8, rim - 0.1, 0.5), 0.02, true
	)
	b.on("stone", Color(0.95, 0.92, 0.85)).box(
		Vector3(-0.85, rim - 0.12, -0.54), Vector3(0.85, rim, 0.54), 0.02, true
	)
	b.on("stone", Color(0.7, 0.75, 0.6)).box(
		Vector3(-0.83, low - 0.02, -0.53), Vector3(0.83, low + 0.12, 0.53), 0.02, true
	)
	# The front door. People still knock.
	b.on("stone").box(
		Vector3(-0.27, low + 0.1, 0.48), Vector3(0.27, low + tall * 0.78, 0.53), 0.01, true
	)
	b.on("wood", Color(0.35, 0.55, 0.45), 0.0).box(
		Vector3(-0.2, low + 0.1, 0.5), Vector3(0.2, low + tall * 0.7, 0.55), 0.01, true
	)
	b.on("bronze").lathe(
		Props.ring(0.045, -0.012, 0.024, 0.008), Vector3(0, low + tall * 0.44, 0.57), 12
	)
	b.on("bronze").lump(Vector3(0.14, low + tall * 0.34, 0.565), Vector3(0.025, 0.025, 0.02), 8)
	for sx: float in [-1.0, 1.0]:
		var x: float = sx * 0.54
		b.on("glass", Color(0.8, 0.9, 1.0)).box(
			Vector3(x - 0.13, low + tall * 0.36, 0.49),
			Vector3(x + 0.13, low + tall * 0.68, 0.51),
			0.0
		)
		for e: Array in [[-0.15, -0.13], [-0.01, 0.01], [0.13, 0.15]]:
			b.on("wood", STARCH).box(
				Vector3(x + e[0], low + tall * 0.34, 0.5),
				Vector3(x + e[1], low + tall * 0.7, 0.53),
				0.003
			)
		b.on("stone").box(
			Vector3(x - 0.18, low + tall * 0.3, 0.48),
			Vector3(x + 0.18, low + tall * 0.35, 0.56),
			0.008
		)
		# The tide marks: one for every year it was still the ground floor.
	for j: int in 3:
		b.on("linen", MOSS * (0.4 + 0.1 * j)).box(
			Vector3(-0.803, low + 0.12 + 0.07 * j, -0.3),
			Vector3(0.803, low + 0.135 + 0.07 * j, 0.503),
			0.0
		)
