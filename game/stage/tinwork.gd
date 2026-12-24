# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Tinwork
extends RefCounted
## One dragon, in tin, over a wooden frame, by several hands. Great-Aunt
## Bronwen did the head herself (docs/DESIGN.md §4.6).

## What is still tin when it is in pieces.
const PLATED: Array[String] = ["scale", "spike", "neck", "dragon_head", "tail"]
const BELLY := Color(1.15, 0.95, 0.7)
const OLD := Color(0.78, 0.76, 0.7)
const AMBER := Color(1.3, 0.72, 0.2)

## Up along a body that lies down: to the left, and to the right.
const LEFT := Basis(Vector3(0, 1, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1))
const RIGHT := Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1))


static func build(b: Bundle, spec: Dictionary, o: PackedVector2Array) -> void:
	var s: Vector2 = spec["size"]
	match str(spec["style"]):
		"claw":
			_claw(b, s)
		"dragon_leg":
			_leg(b, s)
		"rib":
			_rib(b, s)
		"scale":
			_plates(b, s)
		"spike":
			_spike(b, o)
		"neck":
			_neck(b, s)
		"howdah":
			_howdah(b, s)
		"dragon_head":
			_head(b, s)
		"tail":
			_tail(b, s)
		"bellows":
			_bellows(b, s)


# ----------------------------------------------------------------- tools ---
## A body with an oval section. Each row: how far along, its middle, half its
## height, half its width.
static func body(
	b: Bundle, surface: String, xf: Transform3D, rows: Array, tint: Color, sides: int = 18
) -> void:
	var rings: Array[PackedVector3Array] = []
	for r: Array in rows:
		var ring := PackedVector3Array()
		for k: int in sides:
			var a: float = TAU * k / sides
			ring.append(
				Vector3(float(r[1]) + sin(a) * float(r[2]), float(r[0]), cos(a) * float(r[3]))
			)
		rings.append(ring)
	b.place(surface, xf, tint).skin(rings)
	b.move(Transform3D.IDENTITY)


## One scale: a shield of tin, riveted at the top, curling at the point.
static func scale(b: Bundle, xf: Transform3D, w: float, h: float, tint: Color) -> void:
	var o := PackedVector2Array(
		[
			Vector2(-w * 0.5, 0.0),
			Vector2(-w * 0.46, -h * 0.55),
			Vector2(0.0, -h),
			Vector2(w * 0.46, -h * 0.55),
			Vector2(w * 0.5, 0.0)
		]
	)
	b.place("tin", xf, tint).slab(o, -0.012, 0.012, 0.01, false, 0.02)
	b.place("iron", xf, Color(1.6, 1.5, 1.4)).lump(
		Vector3(0, -h * 0.12, 0.022), Vector3.ONE * 0.014, 5
	)
	b.move(Transform3D.IDENTITY)


static func _tint(b: Bundle) -> Color:
	# Green, where the green is still on.
	var v: float = b.rng.randf_range(0.72, 1.18)
	if b.rng.randf() < 0.13:
		return Color(1.5, 0.8, 0.55) * v
	return Color(1.0, 1.5, 1.05) * v


## Rows of them over a flat front.
static func hide(b: Bundle, lo: Vector2, hi: Vector2, z: float, w: float) -> void:
	var h: float = w * 1.15
	var rows: int = maxi(1, ceili((hi.y - lo.y) / (h * 0.55)))
	for j: int in rows:
		var y: float = lo.y + (j + 1) * (hi.y - lo.y) / rows
		var n: int = maxi(1, roundi((hi.x - lo.x) / w))
		for i: int in n + (j % 2):
			var x: float = lerpf(lo.x, hi.x, (i + (0.5 if j % 2 == 0 else 0.0)) / n)
			var tilt := (
				Basis(Vector3(1, 0, 0), -0.13) * Basis(Vector3(0, 0, 1), b.rng.randfn() * 0.04)
			)
			scale(
				b,
				Transform3D(tilt, Vector3(clampf(x, lo.x + w * 0.4, hi.x - w * 0.4), y, z + 0.02)),
				w * 1.06,
				h,
				_tint(b)
			)


# ------------------------------------------------------------------ feet ---
static func _claw(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("stone", Color(0.62, 0.64, 0.58)).blob(
		Vector3(w * 0.2, -h * 0.1, 0), Vector3(w * 0.8, h * 1.05, 1.1), 3.0, 0.05, 3, 14
	)
	for k: int in 3:
		var z: float = (k - 1) * 0.72
		var fore := Vector3(-w * 0.72, -h * 0.35, z)
		b.on("stone", Color(0.62, 0.64, 0.58)).blob(
			fore, Vector3(w * 0.42, h * 0.66, 0.3), 2.4, 0.05, 5 + k, 10
		)
		b.on("steel", Color(0.8, 0.76, 0.66)).tube(
			PackedVector3Array(
				[
					fore + Vector3(-w * 0.26, h * 0.12, 0),
					fore + Vector3(-w * 0.46, h * 0.02, 0),
					fore + Vector3(-w * 0.58, -h * 0.6, 0)
				]
			),
			0.1,
			8,
			0.15
		)
	for k: int in 3:
		var x: float = lerpf(-w * 0.2, w * 0.75, k / 2.0)
		b.on("steel", Color(0.8, 0.76, 0.66)).tube(
			PackedVector3Array(
				[
					Vector3(x, -h * 0.2, 1.0),
					Vector3(x - 0.02, -h * 0.3, 1.26),
					Vector3(x - 0.03, -h * 0.98, 1.38)
				]
			),
			0.085,
			7,
			0.15
		)


static func _leg(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("stone", Color(0.6, 0.6, 0.56)).box(Vector3(-w, -h, -1.1), Vector3(w, h, 1.04), 0.09, true)
	hide(b, Vector2(-w, -h - 0.12), Vector2(w, h), 1.05, 0.35)
	for sx: float in [-1.0, 1.0]:
		var side := Transform3D(Basis(Vector3.UP, sx * PI * 0.5), Vector3(sx * w, 0, 0))
		for j: int in 4:
			for i: int in 5:
				var at := Vector3(
					(i - 2) * 0.42 + (0.21 if j % 2 == 0 else 0.0), h - j * s.y * 0.25, 0.02
				)
				if absf(at.x) < 1.0:
					scale(b, side * Transform3D(Basis.IDENTITY, at), 0.42, 0.48, _tint(b))


# ----------------------------------------------------------------- frame ---
## Oak, steamed and bent, with a peg wherever two people disagreed.
static func _rib(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	for z: float in [-0.95, 0.0, 0.95]:
		var k: MeshKit = b.on("oak", Color(0.86, 0.76, 0.66), 0.1)
		k.turn_uv = true
		k.box(Vector3(-w * 0.8, -h, z - 0.16), Vector3(w * 0.8, h, z + 0.16), 0.05, true)
	for y: float in [-h * 0.72, h * 0.72]:
		b.on("oak", Color(0.7, 0.6, 0.52)).box(
			Vector3(-w, y - 0.08, -1.1), Vector3(w, y + 0.08, 1.12), 0.025, true
		)
		for x: float in [-w * 0.5, w * 0.5]:
			b.on("oak", Color(1.1, 0.95, 0.8)).lump(Vector3(x, y, 1.13), Vector3.ONE * 0.035, 6)


static func _plates(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = maxi(1, roundi(s.x / 0.7))
	for i: int in n:
		var x0: float = lerpf(-w, w, i / float(n))
		var x1: float = lerpf(-w, w, (i + 1) / float(n))
		b.on("tin", _tint(b), 0.02).box(
			Vector3(x0, -h * 0.5, -1.2), Vector3(x1 + 0.03, h, 1.2), 0.05, true
		)
		for z: float in [-0.9, -0.3, 0.3, 0.9]:
			b.on("iron", Color(1.6, 1.5, 1.4)).lump(
				Vector3(x1 - 0.05, h, z), Vector3(0.03, 0.018, 0.03), 6
			)
	b.on("oak", Color(0.8, 0.7, 0.6)).box(
		Vector3(-w, -h, -1.1), Vector3(w, -h * 0.4, 1.1), 0.02, true
	)
	# The hem of its coat.
	var m: int = maxi(2, roundi(s.x / 0.42))
	for row: int in 2:
		for i: int in m:
			var x: float = lerpf(-w, w, (i + 0.5 * (1 + row % 2)) / float(m) - 0.25 / m)
			if absf(x) > w - 0.1:
				continue
			scale(
				b,
				Transform3D(
					Basis(Vector3(1, 0, 0), -0.18),
					Vector3(x, h - 0.03 - row * 0.2, 1.24 - row * 0.03)
				),
				0.44,
				0.44,
				_tint(b)
			)


static func _spike(b: Bundle, o: PackedVector2Array) -> void:
	b.on("tin", _tint(b)).slab(o, -0.09, 0.09, 0.05, true, 0.03)
	var top := Vector2(0, -INF)
	for p: Vector2 in o:
		if p.y > top.y:
			top = p
	b.on("gold", Color(0.8, 0.68, 0.5)).lump(
		Vector3(top.x, top.y - 0.08, 0), Vector3(0.06, 0.12, 0.09), 7
	)


# ------------------------------------------------------------------ neck ---
static func _neck(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	# Longer than it is: the joints are hidden, and the shoulder.
	var n: int = 8
	for k: int in n:
		var y0: float = lerpf(-h - 0.75, h + 0.3, k / float(n))
		var y1: float = lerpf(-h - 0.75, h + 0.3, (k + 1) / float(n)) + 0.05
		var tint: Color = _tint(b)
		b.on("tin", tint).lathe(
			PackedVector2Array(
				[
					Vector2(w * 0.86, y0),
					Vector2(w * 1.04, y0 + 0.02),
					Vector2(w * 1.0, (y0 + y1) * 0.5),
					Vector2(w * 0.88, y1)
				]
			),
			Vector3.ZERO,
			20
		)
		# Belly plates to the front, a ridge behind.
		b.on("bronze", BELLY).box(
			Vector3(-w * 1.07, y0 + 0.03, -0.34), Vector3(-w * 0.8, y1 - 0.05, 0.34), 0.03, true
		)
		b.on("tin", tint * 0.9).slab(
			PackedVector2Array(
				[
					Vector2(w * 0.86, y0 + 0.02),
					Vector2(w * 1.32, (y0 + y1) * 0.5 + 0.1),
					Vector2(w * 0.86, y1 - 0.04)
				]
			),
			-0.05,
			0.05,
			0.02,
			true
		)
		for a: float in [0.35, 0.85, -0.2]:
			b.on("iron", Color(1.6, 1.5, 1.4)).lump(
				Vector3(sin(a) * w * 1.03, y0 + 0.06, cos(a) * w * 1.03), Vector3.ONE * 0.022, 5
			)


## Where one sits, when one is a dragon.
static func _howdah(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", Color(0.8, 0.68, 0.56)).box(Vector3(-w, -h, -0.7), Vector3(w, h, 0.7), 0.03, true)
	b.on("linen", Color(0.42, 0.07, 0.07)).box(
		Vector3(-w * 0.94, h - 0.02, -0.72), Vector3(w * 0.94, h + 0.02, 0.74), 0.01, true
	)
	var n: int = maxi(3, roundi(s.x / 0.3))
	for i: int in n:
		var x: float = lerpf(-w * 0.9, w * 0.9, i / float(n - 1))
		b.on("gold", Color(0.85, 0.74, 0.56)).lump(
			Vector3(x, -h - 0.02, 0.73), Vector3(0.04, 0.07, 0.03), 6
		)
	# A rail at the back. There is not one at the front.
	for x: float in [w * 0.35, w * 0.92]:
		b.on("oak", Color(0.7, 0.58, 0.48)).lathe(
			PackedVector2Array(
				[
					Vector2(0.05, h),
					Vector2(0.03, h + 0.35),
					Vector2(0.05, h + 0.6),
					Vector2(0.0, h + 0.68)
				]
			),
			Vector3(x, 0, -0.6),
			8
		)
	b.on("oak", Color(0.7, 0.58, 0.48)).box(
		Vector3(w * 0.3, h + 0.5, -0.64), Vector3(w * 0.97, h + 0.58, -0.56), 0.015, true
	)


# ------------------------------------------------------------------ head ---
## Looking at us. It is looking at us in particular.
static func _head(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var turn := Transform3D(LEFT, Vector3.ZERO)
	var skin: Color = Color(1.05, 1.5, 1.05)
	# Skull, brow and snout.
	body(
		b,
		"tin",
		turn,
		[
			[-w, 0.18, 0.02, 0.02],
			[-w * 0.98, 0.18, h * 0.5, 0.42],
			[-w * 0.6, 0.24, h * 0.66, 0.6],
			[-w * 0.2, 0.26, h * 0.62, 0.62],
			[w * 0.1, 0.2, h * 0.42, 0.52],
			[w * 0.45, 0.14, h * 0.32, 0.42],
			[w * 0.8, 0.17, h * 0.35, 0.44],
			[w * 0.98, 0.14, h * 0.24, 0.34],
			[w * 1.02, 0.12, 0.01, 0.01]
		],
		skin,
		22
	)
	# The jaw hangs open. It is on a spring, and the spring has gone.
	var jaw := Transform3D(Basis(Vector3(0, 0, 1), 0.3) * LEFT, Vector3(w * 0.55, -h * 0.36, 0))
	body(
		b,
		"tin",
		jaw,
		[
			[-0.1, 0.0, 0.02, 0.02],
			[-0.06, 0.0, 0.2, 0.42],
			[w * 0.7, -0.02, 0.13, 0.44],
			[w * 1.3, 0.0, 0.11, 0.36],
			[w * 1.48, 0.04, 0.02, 0.05]
		],
		skin * 0.85,
		18
	)
	# What is at the back of its throat is a copper pipe.
	(
		b
		. place(
			"bronze", turn * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0, 0)), Color(1.2, 0.8, 0.6)
		)
		. lathe(
			PackedVector2Array(
				[
					Vector2(0.17, -0.3),
					Vector2(0.17, 0.42),
					Vector2(0.24, 0.52),
					Vector2(0.19, 0.5),
					Vector2(0.0, 0.3)
				]
			),
			Vector3.ZERO,
			14
		)
	)
	b.place("molten", turn * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.46, 0))).lump(
		Vector3.ZERO, Vector3(0.13, 0.05, 0.13), 8
	)
	b.move(Transform3D.IDENTITY)
	# Teeth, from every shop in the valley.
	for z: float in [-1.0, 1.0]:
		for k: int in 6:
			var t: float = k / 5.0
			var x: float = lerpf(-w * 0.95, -w * 0.05, t)
			var out: float = z * lerpf(0.26, 0.42, t)
			b.on("bone", OLD * 1.3).tube(
				PackedVector3Array(
					[
						Vector3(x, -0.04 + 0.06 * t, out),
						Vector3(x - 0.03, -0.27 - 0.05 * (k % 2), out * 0.95)
					]
				),
				0.045,
				6,
				0.12
			)
			var low: Vector3 = (
				jaw * Vector3(0.08, lerpf(w * 1.36, w * 0.4, t), z * lerpf(0.24, 0.38, t))
			)
			b.on("bone", OLD * 1.3).tube(
				PackedVector3Array([low, low + Vector3(0.0, 0.19, 0)]), 0.038, 6, 0.12
			)
	# Eyes: two lanterns with a slit.
	for z: float in [-1.0, 1.0]:
		var at := Vector3(-w * 0.02, 0.46, z * 0.47)
		b.on("bronze", Color(0.9, 0.7, 0.55)).lump(at, Vector3(0.21, 0.19, 0.12), 12)
		b.on("glass", AMBER, 0.0).lump(
			at + Vector3(-0.02, 0, z * 0.05), Vector3(0.155, 0.135, 0.1), 12
		)
		b.on("cinder").lump(at + Vector3(-0.04, 0, z * 0.13), Vector3(0.026, 0.115, 0.035), 7)
		# Cross about something.
		var brow := Transform3D(Basis(Vector3(0, 0, 1), 0.34), at + Vector3(-0.02, 0.17, z * 0.03))
		b.place("tin", brow, skin * 0.72).box(
			Vector3(-0.28, -0.03, -0.1), Vector3(0.28, 0.06, 0.12), 0.025, true
		)
		b.move(Transform3D.IDENTITY)
		b.on("cinder").lump(Vector3(-w * 0.86, 0.36, z * 0.24), Vector3(0.07, 0.045, 0.05), 7)
		# Horns, and one ear left.
		b.on("bronze", BELLY).tube(
			PackedVector3Array(
				[
					Vector3(w * 0.4, h * 0.62, z * 0.4),
					Vector3(w * 0.8, h * 1.05, z * 0.56),
					Vector3(w * 1.28, h * 1.22, z * 0.6),
					Vector3(w * 1.6, h * 1.08, z * 0.52)
				]
			),
			0.12,
			9,
			0.12
		)
	b.on("tin", skin * 0.8).slab(
		PackedVector2Array([Vector2(w * 0.5, 0.2), Vector2(w * 1.15, 0.02), Vector2(w * 0.9, 0.5)]),
		0.56,
		0.6,
		0.02,
		true
	)
	# Down the middle.
	for k: int in 5:
		var x: float = lerpf(-w * 0.35, w * 0.8, k / 4.0)
		var y: float = 0.2 + h * lerpf(0.42, 0.66, k / 4.0)
		b.on("tin", skin * 0.7).slab(
			PackedVector2Array(
				[Vector2(x - 0.13, y), Vector2(x + 0.13, y), Vector2(x + 0.12, y + 0.27)]
			),
			-0.04,
			0.04,
			0.015,
			true
		)
	# Rivets round the cheek.
	for k: int in 9:
		var a: float = lerpf(-0.6, 2.4, k / 8.0)
		b.on("iron", Color(1.7, 1.6, 1.5)).lump(
			Vector3(w * 0.42 + cos(a) * 0.36, 0.1 + sin(a) * 0.34, 0.6), Vector3.ONE * 0.026, 5
		)


static func _tail(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = 4
	var turn := Transform3D(RIGHT, Vector3.ZERO)
	for k: int in n:
		var x0: float = lerpf(-w, w, k / float(n))
		var x1: float = lerpf(-w, w, (k + 1) / float(n)) + 0.05
		var r0: float = lerpf(1.0, 0.84, k / float(n))
		var r1: float = lerpf(1.0, 0.84, (k + 1) / float(n))
		body(
			b,
			"tin",
			turn,
			[
				[x0, 0.0, h * r0 * 0.92, h * r0 * 1.0],
				[x0 + 0.03, 0.0, h * r0, h * r0 * 1.12],
				[x1, 0.0, h * r1 * 0.93, h * r1 * 1.02]
			],
			_tint(b)
		)
		var x: float = (x0 + x1) * 0.5
		b.on("tin", _tint(b) * 0.85).slab(
			PackedVector2Array(
				[
					Vector2(x - 0.16, h * 0.8),
					Vector2(x + 0.18, h * 0.76),
					Vector2(x + 0.2, h * 0.8 + 0.18 + h * 0.34)
				]
			),
			-0.05,
			0.05,
			0.02,
			true
		)
	if h < 0.3:
		# The point of it.
		b.on("tin", Color(1.1, 0.7, 0.5)).slab(
			PackedVector2Array(
				[
					Vector2(w * 0.7, -h * 0.4),
					Vector2(w * 0.95, -h * 0.9),
					Vector2(w * 1.75, 0.0),
					Vector2(w * 0.95, h * 1.9),
					Vector2(w * 0.7, h * 0.5)
				]
			),
			-0.05,
			0.05,
			0.02,
			true
		)


# --------------------------------------------------------------- bellows ---
static func _bellows(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	# Pleats, wide and narrow by turns, opening to the right.
	var rings: Array[PackedVector3Array] = []
	var n: int = 13
	for j: int in n:
		var t: float = j / float(n - 1)
		var deep: float = 0.0 if j % 2 == 0 else 0.11
		var ring := PackedVector3Array()
		for q: Vector2 in [
			Vector2(-1, -0.5),
			Vector2(-0.4, -0.95),
			Vector2(0.7, -1),
			Vector2(1, -0.7),
			Vector2(1, 0.7),
			Vector2(0.7, 1),
			Vector2(-0.4, 0.95),
			Vector2(-1, 0.5)
		]:
			var open: float = lerpf(0.42, 1.0, (q.x + 1.0) * 0.5)
			ring.append(
				Vector3(
					q.x * (w * 0.92 - deep), -h + 0.24 + (s.y - 0.4) * t * open, q.y * (0.78 - deep)
				)
			)
		ring.reverse()
		rings.append(ring)
	b.on("leather", Color(0.72, 0.46, 0.34)).skin(rings, true, true)
	b.on("oak", Color(0.8, 0.66, 0.54)).box(
		Vector3(-w, -h, -0.86), Vector3(w, -h + 0.26, 0.86), 0.04, true
	)
	var lid := Transform3D(
		Basis(Vector3(0, 0, 1), atan2((s.y - 0.4) * 0.58, w * 1.84)),
		Vector3(0, h - 0.16 - (s.y - 0.4) * 0.29, 0)
	)
	b.place("oak", lid, Color(0.8, 0.66, 0.54)).box(
		Vector3(-w * 1.04, -0.02, -0.86), Vector3(w * 1.08, 0.11, 0.86), 0.03, true
	)
	b.move(Transform3D.IDENTITY)
	for k: int in 9:
		var x: float = lerpf(-w * 0.9, w * 0.9, k / 8.0)
		b.on("gold", Color(0.8, 0.7, 0.5)).lump(Vector3(x, -h + 0.2, 0.86), Vector3.ONE * 0.025, 6)
	b.on("bronze", Color(1.2, 0.8, 0.6)).tube(
		PackedVector3Array(
			[
				Vector3(-w * 0.9, -h + 0.3, 0),
				Vector3(-w * 1.25, -h + 0.36, 0),
				Vector3(-w * 1.5, -h + 0.8, -0.3),
				Vector3(-w * 1.6, h + 0.9, -0.6)
			]
		),
		0.13,
		10
	)
