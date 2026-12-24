# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Bazaar
extends RefCounted
## What the relatives of Saffron Reach own, sell, sit on and set off:
## carpets, melons, jars, lamps and rockets (docs/DESIGN.md §2).

const KNOWN: Array[String] = [
	"awning",
	"stall",
	"melon",
	"carpet_roll",
	"jar",
	"divan",
	"lamp",
	"throne",
	"rocket",
	"rocket_big",
	"rocket_rack",
	"rocket_trough",
	"palm_mat",
	"screen",
	"hub",
	"wind_wheel",
	"mirror",
	"mirror_frame",
	"sand",
]
const TURQUOISE := Color(0.16, 0.46, 0.46)
const COBALT := Color(0.12, 0.19, 0.42)
const MADDER := Color(0.5, 0.11, 0.08)
const OCHRE := Color(0.66, 0.42, 0.13)
const INDIGO := Color(0.15, 0.17, 0.33)
const CREAM := Color(0.86, 0.77, 0.6)
const BRASS := Color(0.95, 0.8, 0.52)


static func build(b: Bundle, spec: Dictionary) -> void:
	var s: Vector2 = spec["size"]
	match str(spec["style"]):
		"awning":
			_awning(b, s)
		"stall":
			_stall(b, s)
		"melon":
			_melon(b, s.x * 0.5)
		"carpet_roll":
			_carpet_roll(b, s)
		"jar":
			_jar(b, s)
		"divan":
			_divan(b, s)
		"lamp":
			lamp(b, Vector3.ZERO, s)
		"throne":
			throne(b, s)
		"rocket":
			_rocket(b, s, false)
		"rocket_big":
			_rocket(b, s, true)
		"rocket_rack":
			_rack(b, s)
		"rocket_trough":
			_trough(b, s)
		"palm_mat":
			_palm_mat(b, s)
		"screen":
			_screen(b, s)
		"hub":
			b.on("iron").lump(Vector3(0, 0, 1.2), Vector3(0.2, 0.2, 0.16), 12)
			b.on("iron").tube(
				PackedVector3Array([Vector3(0, 0, -0.3), Vector3(0, 0, 1.3)]), 0.07, 8
			)
		"wind_wheel":
			_wind_wheel(b, s, float(spec.get("blade", 0.4)))
		"mirror":
			_mirror(b, s)
		"sand":
			_clod(b, s.x * 0.5)
		"mirror_frame":
			_mirror_frame(b, Forge._outline(spec), s)


## Sand in the air; in a heap it is SandHeap's.
static func _clod(b: Bundle, r: float) -> void:
	for i: int in 5:
		var at := Vector3(b.rng.randf_range(-0.4, 0.4), b.rng.randf_range(-0.4, 0.4), 0.0) * r
		at.z = lerpf(-0.9, 0.9, i / 4.0) + b.rng.randf_range(-0.1, 0.1)
		b.on("sand", Color.WHITE, 0.08).rock(at, r * b.rng.randf_range(0.45, 0.72), b.rng, 9)


# ---------------------------------------------------------------- the market ---
## Two colours of stripe, chosen by whoever had cloth left over.
static func _awning(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var dye: Color = [MADDER, INDIGO, OCHRE * 0.9, TURQUOISE * 0.75][b.rng.randi() % 4]
	var n: int = maxi(5, roundi(s.x / 0.42) | 1)
	for k: int in n:
		var x0: float = lerpf(-hw, hw, k / float(n))
		var x1: float = lerpf(-hw, hw, (k + 1) / float(n))
		var c: Color = dye if k % 2 == 0 else CREAM * 0.86
		var rings: Array[PackedVector3Array] = []
		# Stretched from pole to pole, so it hardly sags.
		for q: Vector2 in [
			Vector2(-1.15, 0.06),
			Vector2(-0.6, 0.02),
			Vector2(0.0, 0.0),
			Vector2(0.6, 0.02),
			Vector2(1.15, 0.06)
		]:
			var row := PackedVector3Array()
			for j: int in 3:
				var x: float = lerpf(x0, x1, j * 0.5)
				var sag: float = -0.05 * (1.0 - pow(x / hw, 2.0))
				row.append(Vector3(x, q.y + sag, q.x))
			rings.append(row)
		var cloth: MeshKit = b.on("linen", c, 0.03)
		rings.reverse()
		cloth.skin(rings, false)
		rings.reverse()
		b.on("linen", c * 0.8, 0.0).skin(rings, false)
		var m: float = (x0 + x1) * 0.5
		var sag2: float = -0.05 * (1.0 - pow(m / hw, 2.0))
		b.on("linen", c, 0.02).slab(
			PackedVector2Array(
				[
					Vector2(x0, 0.05 + sag2),
					Vector2(x0, -0.14 + sag2),
					Vector2(m, -0.27 + sag2),
					Vector2(x1, -0.14 + sag2),
					Vector2(x1, 0.05 + sag2)
				]
			),
			1.15,
			1.17,
			0.004,
			true
		)
		b.on("linen", OCHRE).lump(Vector3(m, -0.3 + sag2, 1.16), Vector3(0.022, 0.045, 0.022), 6)
	for x: float in [-hw, hw]:
		b.on("rope").tube(
			PackedVector3Array(
				[Vector3(x, 0.05, -1.16), Vector3(x, 0.0, 0), Vector3(x, 0.05, 1.16)]
			),
			0.028,
			6
		)


static func _stall(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var k: MeshKit = b.on("oak", Color.WHITE, 0.1)
	k.box(Vector3(-hw, hh - 0.09, -0.85), Vector3(hw, hh, 0.85), 0.02, true)
	for x: float in [-hw + 0.1, hw - 0.1]:
		for z: float in [-0.7, 0.7]:
			b.on("oak", Color.WHITE, 0.1).box(
				Vector3(x - 0.05, -hh, z - 0.05),
				Vector3(x + 0.05, hh - 0.09, z + 0.05),
				0.012,
				true
			)
	# A cloth over the front that hides what the melons are standing on.
	var folds: int = 15
	var rows: Array[PackedVector3Array] = []
	for y: float in [hh + 0.012, hh - 0.2, -0.05, -hh + 0.12]:
		var row := PackedVector3Array()
		for i: int in folds + 1:
			var x: float = lerpf(-hw - 0.02, hw + 0.02, i / float(folds))
			var out: float = 0.87 + 0.035 * sin(i * 2.3) * (hh - y)
			row.append(Vector3(x, y, out))
		rows.append(row)
	rows.reverse()
	b.on("linen", MADDER, 0.0).skin(rows, false)
	b.on("linen", MADDER, 0.0).box(
		Vector3(-hw - 0.02, hh, -0.3), Vector3(hw + 0.02, hh + 0.012, 0.87), 0.004
	)
	b.on("linen", OCHRE, 0.0).box(
		Vector3(-hw - 0.02, -hh + 0.12, 0.88), Vector3(hw + 0.02, -hh + 0.19, 0.91), 0.004
	)
	# Spice in open sacks, by the heap.
	var heaps: Array[Color] = [
		Color(0.78, 0.4, 0.06),
		Color(0.5, 0.09, 0.04),
		Color(0.6, 0.5, 0.12),
		Color(0.24, 0.13, 0.07)
	]
	for i: int in 4:
		var at := Vector3(lerpf(-hw + 0.22, hw - 0.2, i / 3.0), -hh, 1.16 + 0.07 * (i % 2))
		b.on("linen", Color(0.86, 0.72, 0.5), 0.1).lathe(
			PackedVector2Array(
				[
					Vector2(0.15, 0.0),
					Vector2(0.21, 0.1),
					Vector2(0.2, 0.26),
					Vector2(0.225, 0.3),
					Vector2(0.2, 0.31),
					Vector2(0.18, 0.27)
				]
			),
			at,
			14
		)
		b.on("earth", heaps[i] * 2.0, 0.05).lathe(
			PackedVector2Array([Vector2(0.19, 0.27), Vector2(0.1, 0.38), Vector2(0.0, 0.45)]),
			at,
			14
		)


## Three deep, because a stall with one row of melons looks desperate.
static func _melon(b: Bundle, r: float) -> void:
	for z: float in [-0.46, -0.02, 0.42]:
		var at := Vector3(b.rng.randf_range(-0.015, 0.015), 0.0, z)
		var turn: float = b.rng.randf() * TAU
		var ripe: float = b.rng.randf_range(0.85, 1.15)
		b.on("glaze", Color(0.3, 0.4, 0.16) * ripe, 0.03).lump(at, Vector3(r, r, r * 1.08), 16)
		for i: int in 8:
			var a: float = turn + TAU * i / 8.0
			var path := PackedVector3Array()
			for j: int in 9:
				var u: float = lerpf(0.25, PI - 0.25, j / 8.0)
				var wob: float = a + 0.09 * sin(j * 2.4 + i)
				path.append(
					at + Vector3(cos(wob) * sin(u) * r, sin(wob) * sin(u) * r, cos(u) * r * 1.08)
				)
			b.on("glaze", Color(0.09, 0.15, 0.06), 0.0).tube(path, r * 0.085, 5)


## Rolled round itself and tied with string. The good side is inside; ask.
static func _carpet_roll(b: Bundle, s: Vector2) -> void:
	var r: float = s.y * 0.5
	var wide := Basis().scaled(Vector3(s.x / s.y, 1.0, 1.0))
	var dyes: Array[Color] = [MADDER, INDIGO, OCHRE, CREAM * 0.8, TURQUOISE * 0.8]
	var first: int = b.rng.randi() % 3
	var lie := Transform3D(wide * Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	b.place("linen", lie, dyes[first] * 0.9).lathe(
		PackedVector2Array(
			[Vector2(r * 0.96, -1.0), Vector2(r, -0.97), Vector2(r, 0.97), Vector2(r * 0.96, 1.0)]
		),
		Vector3.ZERO,
		18
	)
	# The end of the roll: turn after turn of pile and backing.
	var turns: int = 6
	for i: int in turns:
		var r0: float = r * 0.97 * (1.0 - i / float(turns))
		var r1: float = r * 0.97 * (1.0 - (i + 0.82) / float(turns))
		b.place("linen", lie, dyes[(first + i) % 5] * (0.95 if i % 2 == 0 else 0.5)).lathe(
			PackedVector2Array([Vector2(r0, 1.0 + 0.004 * i), Vector2(r1, 1.004 + 0.004 * i)]),
			Vector3.ZERO,
			18
		)
	for z: float in [-0.55, 0.5]:
		b.place("rope", lie).lathe(Props.ring(r + 0.004, z, 0.045, 0.018), Vector3.ZERO, 18)
	# Fringe.
	for i: int in 22:
		var a: float = PI * (0.15 + 0.7 * i / 21.0)
		var root := Vector3(cos(a) * r * s.x / s.y, sin(a) * r, 0.97)
		b.place("linen", Transform3D.IDENTITY, CREAM * 0.8).tube(
			PackedVector3Array([root, root + Vector3(cos(a) * 0.01, sin(a) * 0.01 - 0.02, 0.07)]),
			0.007,
			4
		)


static func jar_at(b: Bundle, at: Vector3, r: float, h: float, tone: Color, glazed: Color) -> void:
	var y0: float = -h * 0.5
	var body := PackedVector2Array(
		[
			Vector2(r * 0.42, y0),
			Vector2(r * 0.62, y0 + h * 0.1),
			Vector2(r * 0.97, y0 + h * 0.4),
			Vector2(r, y0 + h * 0.56),
			Vector2(r * 0.78, y0 + h * 0.74),
			Vector2(r * 0.44, y0 + h * 0.84),
			Vector2(r * 0.42, y0 + h * 0.92),
			Vector2(r * 0.6, y0 + h),
			Vector2(r * 0.48, y0 + h),
			Vector2(r * 0.3, y0 + h * 0.86)
		]
	)
	b.on("tile", tone, 0.12).lathe(body, at, 18)
	for q: Array in [[0.62, 0.985], [0.68, 0.9], [0.34, 0.92]]:
		b.on("glaze", glazed, 0.04).lathe(
			Props.ring(r * float(q[1]) + 0.008, y0 + h * float(q[0]), h * 0.035, 0.006), at, 18
		)
	for side: float in [-1.0, 1.0]:
		b.on("tile", tone, 0.05).tube(
			PackedVector3Array(
				[
					at + Vector3(side * r * 0.42, y0 + h * 0.9, 0),
					at + Vector3(side * r * 0.86, y0 + h * 0.92, 0),
					at + Vector3(side * r * 0.9, y0 + h * 0.76, 0),
					at + Vector3(side * r * 0.72, y0 + h * 0.72, 0)
				]
			),
			r * 0.1,
			7
		)


static func _jar(b: Bundle, s: Vector2) -> void:
	var glazed: Color = [TURQUOISE, COBALT, TURQUOISE * 0.7][b.rng.randi() % 3]
	for z: float in [-0.52, 0.12]:
		var at := Vector3(b.rng.randf_range(-0.02, 0.02), 0.0, z)
		jar_at(b, at, s.x * 0.5, s.y, Color(1.05, 0.92, 0.78), glazed)


# ---------------------------------------------------------------- the palace ---
static func cushion(b: Bundle, at: Vector3, size: Vector3, dye: Color, lean: float = 0.0) -> void:
	var xf := Transform3D(Basis(Vector3(0, 0, 1), lean), at)
	b.place("linen", xf, dye).lump(Vector3.ZERO, size, 14, 0.62)
	for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.place("linen", xf, OCHRE).lump(
			Vector3(c.x * size.x * 0.92, c.y * size.y * 0.6, size.z * 0.55), Vector3.ONE * 0.026, 6
		)
	b.move(Transform3D.IDENTITY)


static func _divan(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("oak", Color(0.8, 0.7, 0.62)).box(
		Vector3(-hw, -hh + 0.08, -0.45), Vector3(hw, -0.04, 0.5), 0.025, true
	)
	for x: float in [-hw + 0.08, hw - 0.08]:
		for z: float in [-0.38, 0.43]:
			b.on("bronze", BRASS).lump(Vector3(x, -hh + 0.06, z), Vector3(0.06, 0.06, 0.06), 9)
	# Inlay along the front.
	var n: int = 11
	for i: int in n:
		var x: float = lerpf(-hw + 0.1, hw - 0.1, i / float(n - 1))
		var k: MeshKit = b.place(
			"glaze",
			Transform3D(Basis(Vector3(0, 0, 1), PI * 0.25), Vector3(x, -hh * 0.45, 0.5)),
			TURQUOISE if i % 2 == 0 else CREAM
		)
		k.box(Vector3(-0.038, -0.038, 0.0), Vector3(0.038, 0.038, 0.012), 0.004)
	b.move(Transform3D.IDENTITY)
	b.on("linen", MADDER, 0.02).lump(
		Vector3(0.0, 0.06, 0.02), Vector3(hw * 0.99, 0.17, 0.5), 22, 0.5
	)
	cushion(b, Vector3(-hw + 0.2, 0.26, 0.05), Vector3(0.13, 0.2, 0.36), TURQUOISE * 0.8, 0.16)
	cushion(b, Vector3(hw - 0.2, 0.25, 0.08), Vector3(0.13, 0.19, 0.34), OCHRE, -0.14)
	cushion(b, Vector3(-hw + 0.47, 0.22, 0.2), Vector3(0.12, 0.15, 0.2), CREAM * 0.9, 0.3)


## A pierced brass lantern: more hole than lamp.
static func lamp(b: Bundle, at: Vector3, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var h: float = s.y
	b.on("bronze", BRASS).lathe(
		PackedVector2Array(
			[
				Vector2(0.03, h * 0.72),
				Vector2(0.05, h * 0.62),
				Vector2(r * 0.4, h * 0.5),
				Vector2(r * 0.92, h * 0.34),
				Vector2(r, h * 0.27),
				Vector2(r * 0.95, h * 0.22)
			]
		),
		at,
		16
	)
	b.on("bronze", BRASS).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.96, -h * 0.2),
				Vector2(r, -h * 0.26),
				Vector2(r * 0.6, -h * 0.42),
				Vector2(0.05, -h * 0.5),
				Vector2(0.0, -h * 0.62)
			]
		),
		at,
		16
	)
	var n: int = 10
	for i: int in n:
		var a: float = TAU * i / n
		var c: float = TAU * (i + 1) / n
		var p := Vector3(cos(a), 0, sin(a)) * r * 0.95
		var q := Vector3(cos(c), 0, sin(c)) * r * 0.95
		b.on("bronze", BRASS).tube(
			PackedVector3Array(
				[at + p + Vector3(0, -h * 0.22, 0), at + p + Vector3(0, h * 0.24, 0)]
			),
			0.014,
			5
		)
		for way: float in [-1.0, 1.0]:
			b.on("bronze", BRASS).tube(
				PackedVector3Array(
					[at + p + Vector3(0, way * h * 0.2, 0), at + q - Vector3(0, way * h * 0.2, 0)]
				),
				0.008,
				4
			)
	var panes: Array[Color] = [
		Color(0.9, 0.42, 0.1), Color(0.75, 0.13, 0.06), Color(0.86, 0.6, 0.18)
	]
	b.on("glass", panes[b.rng.randi() % 3]).lathe(
		PackedVector2Array([Vector2(r * 0.84, -h * 0.2), Vector2(r * 0.84, h * 0.24)]), at, 14
	)
	Props.flame(b, at + Vector3(0, 0.02, r * 0.3), 1.2)


## The Peacock Throne. The peacock was consulted afterwards.
static func throne(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var seat: float = -hh + 0.52
	b.on("gold").box(Vector3(-hw, -hh, -0.5), Vector3(hw, -hh + 0.12, 0.62), 0.03, true)
	b.on("oak", Color(0.6, 0.5, 0.45)).box(
		Vector3(-hw + 0.08, -hh + 0.12, -0.42), Vector3(hw - 0.08, seat - 0.05, 0.46), 0.02, true
	)
	b.on("linen", COBALT * 1.2).lump(
		Vector3(0, seat, 0.05), Vector3(hw * 0.84, 0.11, 0.46), 18, 0.5
	)
	for x: float in [-hw + 0.07, hw - 0.07]:
		b.on("gold").box(
			Vector3(x - 0.05, seat - 0.05, -0.4), Vector3(x + 0.05, seat + 0.3, 0.44), 0.02, true
		)
		b.on("gold").lump(Vector3(x, seat + 0.34, 0.42), Vector3(0.085, 0.085, 0.1), 10)
	# The fan: three ranks of feathers with an eye in each.
	var root := Vector3(0, seat + 0.1, -0.34)
	for rank: int in 3:
		var n: int = [13, 11, 8][rank]
		var long: float = [1.42, 1.12, 0.82][rank]
		for i: int in n:
			var a: float = lerpf(-1.18, 1.18, i / float(n - 1)) + PI * 0.5
			var d := Vector3(cos(a), sin(a), 0.0)
			var tip: Vector3 = root + d * long + Vector3(0, 0, 0.05 * rank)
			b.on("gold", Color(0.8, 0.9, 0.7)).tube(
				PackedVector3Array([root + Vector3(0, 0, 0.05 * rank), tip]), 0.013, 4
			)
			b.on("glaze", Color(0.16, 0.36, 0.2), 0.12).lump(tip, Vector3(0.12, 0.13, 0.02), 10)
			b.on("glaze", Color(0.62, 0.4, 0.1), 0.05).lump(
				tip + Vector3(0, 0.01, 0.014), Vector3(0.075, 0.08, 0.016), 9
			)
			b.on("glaze", TURQUOISE).lump(
				tip + Vector3(0, 0.0, 0.026), Vector3(0.05, 0.052, 0.012), 8
			)
			b.on("glaze", COBALT * 0.7).lump(
				tip + Vector3(0, -0.006, 0.036), Vector3(0.026, 0.028, 0.008), 7
			)
	b.on("glaze", COBALT, 0.0).tube(
		PackedVector3Array(
			[
				root + Vector3(0, 0.1, 0.16),
				root + Vector3(0, 0.45, 0.22),
				root + Vector3(0.03, 0.7, 0.24)
			]
		),
		0.075,
		9,
		0.7
	)
	b.on("glaze", COBALT, 0.0).lump(
		root + Vector3(0.03, 0.75, 0.27), Vector3(0.06, 0.065, 0.085), 10
	)
	b.on("gold").tube(
		PackedVector3Array([root + Vector3(0.03, 0.74, 0.33), root + Vector3(0.03, 0.72, 0.41)]),
		0.02,
		5,
		0.2
	)


## A folding screen, seen from the end: what privacy there is.
static func _screen(b: Bundle, s: Vector2) -> void:
	var hh: float = s.y * 0.5
	var t: float = s.x * 0.5
	for z: float in [-1.05, 0.0, 1.05]:
		b.on("oak", Color(0.72, 0.56, 0.46), 0.05).box(
			Vector3(-t, -hh, z - 0.05), Vector3(t, hh, z + 0.05), 0.012, true
		)
	for y: float in [-hh + 0.05, -0.1, hh - 0.05]:
		b.on("oak", Color(0.72, 0.56, 0.46), 0.05).box(
			Vector3(-t, y - 0.05, -1.05), Vector3(t, y + 0.05, 1.05), 0.012, true
		)
	for i: int in 14:
		var z: float = lerpf(-0.98, 0.98, i / 13.0)
		b.on("wood", Color(0.95, 0.76, 0.58), 0.05).box(
			Vector3(-0.012, -hh + 0.05, z - 0.012),
			Vector3(0.012, hh - 0.05, z + 0.012),
			0.004,
			true
		)
	for i: int in 13:
		var y: float = lerpf(-hh + 0.12, hh - 0.12, i / 12.0)
		b.on("wood", Color(0.95, 0.76, 0.58), 0.05).box(
			Vector3(-0.02, y - 0.012, -1.0), Vector3(0.02, y + 0.012, 1.0), 0.004, true
		)


static func _palm_mat(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var n: int = roundi(s.x / 0.09)
	for i: int in n:
		var x: float = lerpf(-hw, hw, (i + 0.5) / n)
		var over: float = b.rng.randf_range(1.1, 1.38)
		var k: MeshKit = b.on("thatch", Color(0.86, 0.84, 0.62), 0.16)
		k.turn_uv = true
		k.tube(
			PackedVector3Array(
				[
					Vector3(x, b.rng.randf_range(-0.02, 0.05), -1.15),
					Vector3(x + 0.01, 0.05, 0.0),
					Vector3(x + b.rng.randf_range(-0.05, 0.05), -0.02, 1.05),
					Vector3(x + b.rng.randf_range(-0.09, 0.09), -0.14, over)
				]
			),
			0.05,
			5,
			0.72
		)
	for z: float in [-0.7, 0.75]:
		b.on("bark", Color(1.2, 1.1, 1.0)).tube(
			PackedVector3Array([Vector3(-hw, -0.06, z), Vector3(hw, -0.06, z)]), 0.045, 7
		)


# --------------------------------------------------------------- the machines ---
## Eight copper vanes in a hoop, to tell a tower what it already knows.
static func _wind_wheel(b: Bundle, s: Vector2, blade: float) -> void:
	var far: float = s.x * 0.5
	var z: float = 1.36
	for k: int in 8:
		var turn := Transform3D(Basis(Vector3(0, 0, 1), k * PI * 0.25), Vector3(0, 0, z))
		var long: float = far if k % 2 == 0 else far * 0.92
		b.place("iron", turn).box(
			Vector3(0.0, -0.022, -0.02), Vector3(long - 0.03, 0.022, 0.02), 0.006, true
		)
		var rows: Array[PackedVector3Array] = []
		for i: int in 6:
			var t: float = i / 5.0
			var x: float = lerpf(0.42, long - 0.06, t)
			var half: float = lerpf(0.09, blade * 0.62, t)
			var row := PackedVector3Array()
			for j: int in 4:
				var u: float = j / 3.0
				row.append(
					Vector3(x, lerpf(-half, half, u), 0.03 + 0.09 * (u - 0.5) + 0.05 * u * u)
				)
			row.reverse()
			rows.append(row)
		var worn: Color = Color(0.72, 0.95, 0.82) if k % 3 == 0 else Color(1.05, 0.85, 0.62)
		b.place("bronze", turn, worn).skin(rows, false)
		rows.reverse()
		b.place("bronze", turn, worn * 0.7).skin(rows, false)
	b.move(Transform3D.IDENTITY)
	for r: float in [far * 0.42, far - 0.03]:
		var hoop := PackedVector3Array()
		for i: int in 33:
			var a: float = TAU * i / 32.0
			hoop.append(Vector3(cos(a) * r, sin(a) * r, z))
		b.on("iron").tube(hoop, 0.02, 5)
	b.on("bronze", BRASS).lump(Vector3(0, 0, z + 0.04), Vector3(0.17, 0.17, 0.14), 12)


## A paper tube, a stick, a fuse, and a face, because Florian names them.
static func _rocket(b: Bundle, s: Vector2, big: bool) -> void:
	var r: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var dye: Color = [MADDER, INDIGO, OCHRE][b.rng.randi() % 3] if not big else MADDER
	var y0: float = -hh * (0.1 if not big else 0.45)
	var nose: float = hh * (0.62 if not big else 0.52)
	var k: MeshKit = b.on("bark", Color(1.4, 1.25, 1.05))
	k.tube(
		PackedVector3Array(
			[
				Vector3(r * 0.95, -hh - (0.8 if not big else 0.7), 0),
				Vector3(r * 0.95, nose * 0.6, 0)
			]
		),
		0.022 if not big else 0.04,
		6
	)
	b.on("linen", dye).lathe(
		PackedVector2Array([Vector2(r * 0.86, y0), Vector2(r, y0 + 0.03), Vector2(r, nose)]),
		Vector3.ZERO,
		16
	)
	b.on("cinder").lathe(
		PackedVector2Array([Vector2(r * 0.4, y0 + 0.06), Vector2(r * 0.86, y0)]), Vector3.ZERO, 14
	)
	for t: float in [0.12, 0.5, 0.9]:
		b.on("linen", CREAM * 0.9).lathe(
			Props.ring(r + 0.003, lerpf(y0, nose, t), 0.05 if not big else 0.075, 0.006),
			Vector3.ZERO,
			16
		)
	b.on("gold" if big else "linen", Color.WHITE if big else OCHRE).lathe(
		PackedVector2Array(
			[Vector2(r * 1.16, nose), Vector2(r * 1.02, nose + 0.04), Vector2(0.0, hh)]
		),
		Vector3.ZERO,
		16
	)
	b.on("rope").tube(
		PackedVector3Array(
			[
				Vector3(0, y0 + 0.05, 0),
				Vector3(-r * 0.6, y0 - 0.1, 0.03),
				Vector3(-r * 1.5, y0 - 0.12, 0.08)
			]
		),
		0.012,
		5
	)
	if not big:
		return
	# Whoever paints them has met the King.
	var y: float = lerpf(y0, nose, 0.7)
	for x: float in [-0.055, 0.055]:
		b.on("linen", Color(0.95, 0.9, 0.8)).lump(
			Vector3(x, y, r * 0.93), Vector3(0.036, 0.042, 0.03), 8
		)
		b.on("cinder").lump(Vector3(x + 0.01, y - 0.006, r * 0.93 + 0.026), Vector3.ONE * 0.014, 6)
	b.on("cinder").tube(
		PackedVector3Array(
			[
				Vector3(-0.08, y - 0.13, r * 0.9),
				Vector3(0.0, y - 0.09, r * 1.02),
				Vector3(0.08, y - 0.13, r * 0.9)
			]
		),
		0.012,
		5
	)
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var fin := Transform3D(Basis(Vector3.UP, a), Vector3(0, y0, 0))
		b.place("wood", fin, OCHRE * 1.2).slab(
			PackedVector2Array(
				[
					Vector2(r * 0.9, 0.0),
					Vector2(r * 2.1, -0.16),
					Vector2(r * 2.1, 0.06),
					Vector2(r * 0.9, 0.42)
				]
			),
			-0.012,
			0.012,
			0.004,
			true
		)
	b.move(Transform3D.IDENTITY)


static func _rack(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for z: float in [-0.8, 0.8]:
		b.on("oak", Color.WHITE, 0.1).box(
			Vector3(-hw, -hh, z - 0.05), Vector3(-hw + 0.1, hh, z + 0.05), 0.012, true
		)
		b.on("oak", Color.WHITE, 0.1).box(
			Vector3(hw - 0.1, -hh, z - 0.05), Vector3(hw, hh * 0.7, z + 0.05), 0.012, true
		)
	for y: float in [-hh + 0.12, 0.05, hh * 0.6]:
		b.on("oak", Color.WHITE, 0.1).box(
			Vector3(-hw, y, -0.85), Vector3(hw, y + 0.06, 0.85), 0.012, true
		)
	# The small stock, filed by loudness.
	for i: int in 7:
		var at := Vector3(b.rng.randf_range(-0.06, 0.06), 0.42, lerpf(-0.68, 0.68, i / 6.0))
		b.on("linen", [MADDER, OCHRE, INDIGO][i % 3]).tube(
			PackedVector3Array([at + Vector3(0, -0.28, 0), at + Vector3(0, 0.12, 0)]), 0.055, 9
		)
		b.on("linen", CREAM).tube(
			PackedVector3Array([at + Vector3(0, 0.12, 0), at + Vector3(0, 0.26, 0)]), 0.062, 9, 0.05
		)


static func _trough(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for z: float in [-1.0, 1.0]:
		b.on("oak", Color(0.9, 0.85, 0.8), 0.1).box(
			Vector3(-hw, -hh, z * 0.34 - 0.03), Vector3(hw, hh, z * 0.34 + 0.03), 0.012, true
		)
	b.on("oak", Color(0.8, 0.75, 0.7), 0.1).box(
		Vector3(-hw, -hh, -0.36), Vector3(hw, -hh + 0.06, 0.36), 0.012, true
	)
	b.on("earth", Color(2.0, 1.8, 1.5)).box(
		Vector3(-hw + 0.04, -hh + 0.05, -0.32), Vector3(hw - 0.04, hh - 0.08, 0.32), 0.03
	)
	for x: float in [-hw + 0.06, hw - 0.06]:
		b.on("iron").box(Vector3(x - 0.03, -hh, -0.38), Vector3(x + 0.03, hh, 0.385), 0.008, true)


## Turned a little to the audience: she would want it seen.
static func _mirror(b: Bundle, s: Vector2) -> void:
	var r: float = s.y * 0.5
	# The dish faces -x in the simulation.
	var face := Transform3D(
		Basis(Vector3.UP, 0.62) * Basis(Vector3(0, 0, 1), PI * 0.5), Vector3.ZERO
	)
	var dish := PackedVector2Array()
	for i: int in 9:
		var t: float = i / 8.0
		dish.append(Vector2(r * 0.9 * (1.0 - t), -0.17 * t * (2.0 - t) + 0.1))
	b.place("mirror", face).lathe(dish, Vector3.ZERO, 40)
	# Beaten out of twelve trays, and the seams show.
	for i: int in 12:
		var e: float = TAU * i / 12.0
		var out := Vector3(cos(e), 0.0, sin(e)) * r
		b.place("bronze", face, BRASS * 1.2).tube(
			PackedVector3Array(
				[
					out * 0.28 + Vector3(0, -0.045, 0),
					out * 0.6 + Vector3(0, 0.0, 0),
					out * 0.9 + Vector3(0, 0.11, 0)
				]
			),
			0.016,
			5
		)
	b.place("bronze", face, BRASS).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.2),
				Vector2(r * 0.5, -0.17),
				Vector2(r * 0.96, 0.0),
				Vector2(r, 0.07),
				Vector2(r * 0.97, 0.14),
				Vector2(r * 0.9, 0.1)
			]
		),
		Vector3.ZERO,
		40
	)
	for i: int in 20:
		var a: float = TAU * i / 20.0
		var d := Vector3(cos(a), 0.0, sin(a))
		b.place("gold", face).tube(
			PackedVector3Array(
				[
					d * r * 0.97 + Vector3(0, 0.08, 0),
					d * r * (1.17 if i % 2 == 0 else 1.09) + Vector3(0, 0.08, 0)
				]
			),
			0.05,
			5,
			0.1
		)
	for i: int in 8:
		var a: float = TAU * i / 8.0
		var d := Vector3(cos(a), 0.0, sin(a))
		b.place("bronze", face, BRASS * 0.8).tube(
			PackedVector3Array(
				[
					Vector3(0, -0.24, 0),
					d * r * 0.5 + Vector3(0, -0.21, 0),
					d * r * 0.95 + Vector3(0, -0.02, 0)
				]
			),
			0.035,
			6
		)
	b.move(Transform3D.IDENTITY)
	b.on("iron").tube(
		PackedVector3Array([Vector3(0.05, 0, -1.55), Vector3(0.05, 0, 1.55)]), 0.06, 9
	)


static func _mirror_frame(b: Bundle, o: PackedVector2Array, s: Vector2) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in o:
		lo = lo.min(p)
		hi = hi.max(p)
	for z: float in [-1.45, 1.45]:
		for x: float in [lo.x, hi.x]:
			Works.bar(
				b,
				"oak",
				Vector2(x, lo.y),
				Vector2(lerpf(lo.x, hi.x, 0.32), hi.y),
				0.14,
				z - 0.09,
				z + 0.09
			)
		b.on("iron").lump(Vector3(lerpf(lo.x, hi.x, 0.3), hi.y, z), Vector3(0.15, 0.15, 0.12), 10)
		b.on("oak").box(
			Vector3(lo.x - 0.1, lo.y, z - 0.13),
			Vector3(hi.x + 0.1, lo.y + 0.14, z + 0.13),
			0.02,
			true
		)
	for x: float in [lo.x, hi.x]:
		b.on("oak").box(
			Vector3(x - 0.08, lo.y, -1.5), Vector3(x + 0.08, lo.y + 0.14, 1.5), 0.02, true
		)
	# A second-best sceptre, holding the whole thing up.
	var foot := Vector3(hi.x - 0.1, lo.y + 0.1, 0.9)
	var top := Vector3(lerpf(lo.x, hi.x, 0.34), hi.y - 0.2, 1.3)
	b.on("gold").tube(PackedVector3Array([foot, top]), 0.045, 9)
	for t: float in [0.2, 0.5, 0.86]:
		b.on("gold").lump(foot.lerp(top, t), Vector3.ONE * 0.08, 10)
	b.on("glaze", MADDER * 1.3).lump(top, Vector3.ONE * 0.1, 10)
	b.on("wood", Color.WHITE).box(
		Vector3(lo.x, lo.y + 0.1, -0.6), Vector3(hi.x, lo.y + 0.14 + 0.0 * s.x, 0.6), 0.01
	)
