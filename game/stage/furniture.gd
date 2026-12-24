# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Furniture
extends RefCounted
## What the relatives own. Every piece fills the box the simulation gives it.

const PAPER := Color(1.15, 1.02, 0.78)
const KNOWN: Array[String] = [
	"chest",
	"strongbox",
	"counter",
	"desk",
	"shelves",
	"table_small",
	"cot",
	"chair",
	"throne_old",
	"sack",
	"copper",
	"cask_end",
	"altar",
	"cake",
	"organ",
	"rail",
	"hopper",
	"millstone",
]


static func build(b: Bundle, style: String, s: Vector2) -> void:
	match style:
		"chest":
			_chest(b, s, false)
		"strongbox":
			_chest(b, s, true)
		"counter":
			_counter(b, s)
		"desk":
			_desk(b, s)
		"shelves":
			_shelves(b, s)
		"table_small":
			_table(b, s)
		"cot":
			_cot(b, s)
		"chair":
			_chair(b, s)
		"throne_old":
			_old_throne(b, s)
		"sack":
			_sack(b, s)
		"copper":
			_copper(b, s)
		"cask_end":
			_cask_end(b, s)
		"altar":
			_altar(b, s)
		"cake":
			_cake(b, s)
		"organ":
			_organ(b, s)
		"rail":
			_rail(b, s)
		"hopper":
			_hopper(b, s)
		"millstone":
			_millstone(b, s)


# ----------------------------------------------------------------- small ---
static func coins(b: Bundle, at: Vector3, stacks: int, wide: float) -> void:
	for k: int in stacks:
		var a: float = k * 2.4
		var r: float = wide * sqrt((k + 0.3) / stacks)
		var h: float = b.rng.randf_range(0.02, 0.1) * (1.3 - r / maxf(wide, 0.01) * 0.6)
		b.on("gold").lathe(
			PackedVector2Array([Vector2(0.026, 0.0), Vector2(0.026, h), Vector2(0.0, h)]),
			at + Vector3(cos(a) * r, 0.0, sin(a) * r),
			10
		)


static func book(b: Bundle, at: Vector3, size: Vector3, cover: Color, turn: float = 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, turn), at)
	b.place("leather", xf, cover).box(
		Vector3(-size.x * 0.5, 0.0, -size.z * 0.5),
		Vector3(size.x * 0.5, size.y, size.z * 0.5),
		0.006,
		true
	)
	b.place("linen", xf, PAPER).box(
		Vector3(-size.x * 0.5 + 0.012, size.y * 0.12, -size.z * 0.5),
		Vector3(size.x * 0.5 + 0.004, size.y * 0.88, size.z * 0.5 + 0.004),
		0.004,
		true
	)
	b.move(Transform3D.IDENTITY)


static func cover_of(b: Bundle) -> Color:
	return [
		Color(1.3, 0.5, 0.42),
		Color(0.6, 0.85, 0.95),
		Color(0.75, 1.05, 0.6),
		Color(1.25, 1.0, 0.72),
		Color(0.62, 0.52, 0.5)
	][b.rng.randi() % 5]


static func candle(b: Bundle, at: Vector3, tall: float) -> void:
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.056, 0.012), Vector2(0.02, 0.03)]), at, 10
	)
	b.on("wax", Props.CREAM).lathe(
		PackedVector2Array([Vector2(0.02, 0.0), Vector2(0.018, tall), Vector2(0.0, tall + 0.005)]),
		at + Vector3(0, 0.012, 0),
		8
	)
	Props.flame(b, at + Vector3(0, tall + 0.02, 0), 0.8)


static func _chest(b: Bundle, s: Vector2, iron: bool) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var lid: float = s.y * 0.5 - s.y * 0.36
	var z: float = minf(0.42, hw * 1.2)
	var skin: String = "iron" if iron else "oak"
	b.on(skin, Color(1.5, 1.45, 1.4) if iron else Color.WHITE).box(
		Vector3(-hw + 0.015, y0, -z), Vector3(hw - 0.015, lid - 0.008, z), 0.018, true
	)
	# A round lid, stave by stave, closed on its contents and on the subject.
	var n: int = 5
	for k: int in n:
		var a0: float = PI * k / n
		var a1: float = PI * (k + 1) / n
		var h: float = s.y * 0.5 - lid
		b.on(skin, Color(1.4, 1.35, 1.3) if iron else Color.WHITE, 0.12).slab(
			PackedVector2Array(
				[
					Vector2(0, lid),
					Vector2(cos(a0) * hw, lid + sin(a0) * h),
					Vector2(cos(a1) * hw, lid + sin(a1) * h)
				]
			),
			-z,
			z,
			0.012,
			true
		)
	var straps: Array = [-0.72, 0.72] if s.x < 0.7 else [-0.8, 0.0, 0.8]
	for q: float in straps:
		var x: float = q * hw
		b.on("steel" if iron else "iron").box(
			Vector3(x - 0.028, y0, z), Vector3(x + 0.028, lid + 0.06, z + 0.014), 0.005
		)
	b.on("steel" if iron else "iron").box(
		Vector3(-hw, lid - 0.045, z), Vector3(hw, lid + 0.02, z + 0.012), 0.005
	)
	b.on("bronze").box(
		Vector3(-0.055, lid - 0.12, z + 0.01), Vector3(0.055, lid + 0.03, z + 0.035), 0.012
	)
	b.on("cinder").lump(Vector3(0, lid - 0.045, z + 0.036), Vector3(0.012, 0.02, 0.004), 7)
	if iron:
		for k: int in 9:
			for y: float in [y0 + 0.05, lid - 0.02]:
				b.on("steel").lump(
					Vector3(lerpf(-hw + 0.05, hw - 0.05, k / 8.0), y, z + 0.012),
					Vector3.ONE * 0.014,
					6
				)


static func _counter(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	b.on("wood").box(
		Vector3(-hw + 0.05, y0, -0.34), Vector3(hw - 0.05, top - 0.07, 0.3), 0.02, true
	)
	var n: int = maxi(2, roundi(s.x / 0.42))
	for k: int in n:
		var x0: float = lerpf(-hw + 0.07, hw - 0.07, k / float(n))
		var x1: float = lerpf(-hw + 0.07, hw - 0.07, (k + 1) / float(n))
		b.on("oak").box(
			Vector3(x0 + 0.03, y0 + 0.1, 0.3), Vector3(x1 - 0.03, top - 0.14, 0.325), 0.022
		)
	b.on("wood", Color(0.85, 0.85, 0.85)).box(
		Vector3(-hw, y0, -0.36), Vector3(hw, y0 + 0.08, 0.34), 0.015, true
	)
	b.on("wood").box(Vector3(-hw, top - 0.07, -0.42), Vector3(hw, top, 0.4), 0.018, true)
	coins(b, Vector3(hw * 0.35, top, 0.12), 11, 0.17)
	book(b, Vector3(-hw * 0.4, top, 0.12), Vector3(0.24, 0.05, 0.32), Color(1.2, 0.6, 0.45), 0.3)
	candle(b, Vector3(-hw * 0.82, top, 0.0), 0.14)


static func _desk(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for x: float in [-hw + 0.06, hw - 0.06]:
		for z: float in [-0.3, 0.32]:
			Props._leg(b, x, z, y0, top - 0.2, 0.05)
	b.on("wood").box(
		Vector3(-hw + 0.02, top - 0.24, -0.36), Vector3(hw - 0.02, top - 0.1, 0.38), 0.02, true
	)
	# The writing slope, and a page nobody has finished adding up.
	b.on("wood").slab(
		PackedVector2Array(
			[
				Vector2(-hw, top - 0.1),
				Vector2(hw, top - 0.1),
				Vector2(hw, top - 0.03),
				Vector2(-hw, top - 0.085)
			]
		),
		-0.38,
		0.4,
		0.01,
		true
	)
	var tilt := Transform3D(Basis(Vector3(0, 0, 1), 0.06), Vector3(0.02, top - 0.052, 0.02))
	for sz: float in [-1.0, 1.0]:
		b.place("linen", tilt, PAPER).slab(
			PackedVector2Array(
				[Vector2(-0.17, 0.0), Vector2(0.17, 0.0), Vector2(0.17, 0.02), Vector2(-0.17, 0.02)]
			),
			minf(0.0, sz * 0.24),
			maxf(0.0, sz * 0.24),
			0.008,
			true
		)
		for k: int in 6:
			b.place("cinder", tilt).box(
				Vector3(-0.13 + k * 0.045, 0.0195, sz * 0.125 - 0.09),
				Vector3(-0.122 + k * 0.045, 0.0215, sz * 0.125 + 0.08 - 0.03 * (k % 3)),
				0.001
			)
	b.move(Transform3D.IDENTITY)
	var ink := Vector3(hw - 0.1, top - 0.035, -0.2)
	b.on("glaze", Color(0.25, 0.25, 0.32)).lathe(
		PackedVector2Array(
			[Vector2(0.034, 0.0), Vector2(0.04, 0.03), Vector2(0.02, 0.055), Vector2(0.0, 0.055)]
		),
		ink,
		10
	)
	b.on("linen", Color(1.3, 1.3, 1.25)).tube(
		PackedVector3Array(
			[
				ink + Vector3(0, 0.05, 0),
				ink + Vector3(0.03, 0.17, 0.01),
				ink + Vector3(0.1, 0.27, 0.02)
			]
		),
		0.012,
		5,
		0.4
	)


static func _shelves(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for x: float in [-hw + 0.025, hw - 0.025]:
		b.on("wood").box(Vector3(x - 0.025, -hh, -0.3), Vector3(x + 0.025, hh, 0.24), 0.01, true)
	b.on("wood", Color(0.6, 0.6, 0.6)).box(
		Vector3(-hw, -hh, -0.32), Vector3(hw, hh, -0.28), 0.01, true
	)
	var n: int = maxi(3, roundi(s.y / 0.42))
	for k: int in n + 1:
		var y: float = lerpf(-hh + 0.04, hh - 0.02, k / float(n))
		b.on("wood").box(
			Vector3(-hw + 0.02, y - 0.02, -0.3), Vector3(hw - 0.02, y, 0.23), 0.008, true
		)
		if k == n:
			break
		var room: float = (s.y - 0.06) / n - 0.05
		var x: float = -hw + 0.07
		while x < hw - 0.13:
			var w: float = b.rng.randf_range(0.03, 0.065)
			var what: float = b.rng.randf()
			if what < 0.72:
				var h: float = room * b.rng.randf_range(0.66, 0.96)
				var lean: float = 0.16 if b.rng.randf() < 0.12 else 0.0
				var at := Transform3D(
					Basis(Vector3(0, 0, 1), -lean), Vector3(x + lean * 0.05, y, 0)
				)
				b.place("leather", at, cover_of(b)).box(
					Vector3(0, 0, -0.16), Vector3(w, h, b.rng.randf_range(0.12, 0.19)), 0.008
				)
				if b.rng.randf() < 0.4:
					b.place("gold", at).box(
						Vector3(0.004, h * 0.68, 0.0), Vector3(w - 0.004, h * 0.74, 0.194), 0.002
					)
				b.move(Transform3D.IDENTITY)
				x += w + 0.006 + lean * 0.4
			elif what < 0.88:
				# Scrolls, on their sides.
				(
					b
					. place(
						"linen",
						Transform3D(
							Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(x + 0.05, y + 0.045, -0.1)
						),
						PAPER
					)
					. lathe(
						PackedVector2Array(
							[
								Vector2(0.0, 0.0),
								Vector2(0.042, 0.0),
								Vector2(0.042, 0.3),
								Vector2(0.0, 0.3)
							]
						),
						Vector3.ZERO,
						10
					)
				)
				b.move(Transform3D.IDENTITY)
				x += 0.11
			else:
				x += 0.09


static func _table(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for x: float in [-hw + 0.1, hw - 0.1]:
		for z: float in [-0.28, 0.3]:
			b.on("wood").tube(
				PackedVector3Array(
					[Vector3(x * 1.06, y0, z * 1.1), Vector3(x * 0.96, top - 0.05, z)]
				),
				0.04,
				7,
				0.85
			)
	for k: int in 3:
		var z0: float = -0.42 + k * 0.28
		b.on("wood", Color.WHITE, 0.14).box(
			Vector3(-hw, top - 0.06, z0 + 0.004), Vector3(hw, top, z0 + 0.276), 0.012, true
		)
	# Supper: a loaf with the end gone, a cheese, a jug and one candle.
	b.on("rubble", Color(0.72, 0.46, 0.24)).lump(
		Vector3(-hw * 0.45, top + 0.05, 0.12), Vector3(0.15, 0.065, 0.085), 14, 0.85
	)
	b.on("wax", Color(1.15, 0.9, 0.5)).lathe(
		PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.09, 0.07), Vector2(0.0, 0.072)]),
		Vector3(hw * 0.12, top, 0.18),
		14
	)
	b.on("glaze", Color(0.62, 0.42, 0.28)).lathe(
		PackedVector2Array(
			[
				Vector2(0.05, 0.0),
				Vector2(0.085, 0.07),
				Vector2(0.045, 0.16),
				Vector2(0.055, 0.2),
				Vector2(0.0, 0.18)
			]
		),
		Vector3(hw * 0.6, top, 0.05),
		14
	)
	candle(b, Vector3(hw * 0.2, top, -0.16), 0.12)


static func _cot(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for x: float in [-hw + 0.05, hw - 0.05]:
		for z: float in [-0.42, 0.44]:
			var tall: float = top + (0.34 if x < 0.0 else 0.06)
			b.on("wood").box(
				Vector3(x - 0.04, y0, z - 0.04), Vector3(x + 0.04, tall, z + 0.04), 0.012, true
			)
	for y: float in [top + 0.06, top + 0.2]:
		b.on("wood").box(
			Vector3(-hw + 0.03, y, -0.42), Vector3(-hw + 0.07, y + 0.09, 0.44), 0.01, true
		)
	b.on("wood").box(
		Vector3(-hw + 0.05, y0 + s.y * 0.42, 0.4), Vector3(hw - 0.05, y0 + s.y * 0.66, 0.46), 0.012
	)
	# A straw mattress and whichever blanket was left.
	b.on("linen", Color(1.0, 0.9, 0.7)).lump(
		Vector3(0, top - 0.1, 0.01), Vector3(hw - 0.05, 0.1, 0.42), 16, 0.4
	)
	b.on("linen", Color(1.1, 1.05, 0.95)).lump(
		Vector3(-hw + 0.24, top + 0.02, 0.0), Vector3(0.16, 0.07, 0.3), 12, 0.6
	)
	b.on("linen", Color(0.62, 0.42, 0.36)).lump(
		Vector3(hw * 0.35, top - 0.05, 0.03), Vector3(hw * 0.58, 0.1, 0.45), 14, 0.42
	)


static func _chair(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var seat: float = y0 + s.y * 0.48
	for x: float in [-hw + 0.04, hw - 0.04]:
		for z: float in [-0.2, 0.22]:
			Props._leg(b, x, z, y0, seat, 0.034)
	b.on("wood").box(Vector3(-hw, seat - 0.03, -0.24), Vector3(hw, seat + 0.02, 0.26), 0.012, true)
	b.on("linen", Props.CRIMSON).lump(
		Vector3(0, seat + 0.04, 0.01), Vector3(hw * 0.86, 0.045, 0.21), 12, 0.5
	)
	for x: float in [-hw + 0.03, hw - 0.03]:
		b.on("wood").tube(
			PackedVector3Array([Vector3(x, seat, -0.22), Vector3(x, s.y * 0.5, -0.27)]), 0.024, 8
		)
	for k: int in 3:
		var y: float = lerpf(seat + 0.14, s.y * 0.5 - 0.06, k / 2.0)
		b.on("wood").box(Vector3(-hw + 0.03, y, -0.265), Vector3(hw - 0.03, y + 0.05, -0.235), 0.01)


## Lord Humphrey's great-grandfather was going to sit on it.
static func _old_throne(b: Bundle, s: Vector2) -> void:
	Props._throne(b, s)
	var hw: float = s.x * 0.5
	var top: float = s.y * 0.5
	# A dust sheet, thrown over the back and mostly slipped off.
	b.on("linen", Color(1.05, 1.02, 0.95)).lump(
		Vector3(-hw + 0.06, top - 0.16, 0.05), Vector3(0.1, 0.24, 0.42), 14, 0.6
	)
	b.on("linen", Color(1.0, 0.97, 0.9)).lump(
		Vector3(-hw + 0.3, -s.y * 0.02, 0.2), Vector3(0.3, 0.05, 0.24), 12, 0.7
	)
	for k: int in 7:
		b.on("plaster", Color(1.5, 1.5, 1.4)).lump(
			Vector3(-hw + 0.04 + k * 0.012, top - 0.03 - 0.03 * k, 0.1 + 0.05 * (k % 3)),
			Vector3(0.022, 0.03, 0.014),
			6
		)


static func _sack(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var weave := Color(1.12, 1.0, 0.78)
	for z: float in [0.32, -0.36]:
		var fat: float = b.rng.randf_range(0.94, 1.0)
		b.on("linen", weave, 0.1).lump(
			Vector3(b.rng.randf_range(-0.02, 0.02), -0.02, z),
			Vector3(hw * fat, hh * 0.96, 0.34),
			18,
			0.62
		)
		# The neck, tied, lying to one side.
		var way: float = -1.0 if b.rng.randf() < 0.5 else 1.0
		b.on("linen", weave, 0.08).tube(
			PackedVector3Array(
				[
					Vector3(way * hw * 0.5, hh * 0.5, z + 0.12),
					Vector3(way * hw * 0.72, hh * 0.78, z + 0.18),
					Vector3(way * hw * 0.9, hh * 0.82, z + 0.26)
				]
			),
			0.07,
			9,
			0.8
		)
		b.on("rope").tube(
			PackedVector3Array(
				[
					Vector3(way * hw * 0.66, hh * 0.68, z + 0.235),
					Vector3(way * hw * 0.7, hh * 0.86, z + 0.2),
					Vector3(way * hw * 0.78, hh * 0.92, z + 0.14)
				]
			),
			0.014,
			6
		)


# ------------------------------------------------------------------ large ---
## A brewing copper over its own fire.
static func _copper(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var ledge: float = y0 + s.y * 0.44
	var n: int = 9
	for row: int in 3:
		for k: int in n:
			var a0: float = TAU * (k + 0.5 * (row % 2) + 0.02) / n
			var a1: float = TAU * (k + 0.5 * (row % 2) + 0.98) / n
			var m: float = (a0 + a1) * 0.5
			if row < 2 and absf(wrapf(m, -PI, PI)) < 0.36:
				continue
			var h0: float = lerpf(y0, ledge, row / 3.0)
			var h1: float = lerpf(y0, ledge, (row + 1) / 3.0) - 0.012
			var o: float = r * b.rng.randf_range(0.96, 1.0)
			b.on("rubble", Color(1.0, 0.72, 0.58), 0.14).skin(
				[
					PackedVector3Array(
						[
							Vector3(sin(a0) * o, h0, cos(a0) * o),
							Vector3(sin(a1) * o, h0, cos(a1) * o)
						]
					),
					PackedVector3Array(
						[
							Vector3(sin(a0) * o, h1, cos(a0) * o),
							Vector3(sin(a1) * o, h1, cos(a1) * o)
						]
					),
					PackedVector3Array(
						[
							Vector3(sin(a0) * o * 0.8, h1 + 0.01, cos(a0) * o * 0.8),
							Vector3(sin(a1) * o * 0.8, h1 + 0.01, cos(a1) * o * 0.8)
						]
					)
				],
				false
			)
	b.on("cinder").lathe(
		PackedVector2Array([Vector2(r * 0.86, y0), Vector2(r * 0.86, ledge - 0.03)]),
		Vector3.ZERO,
		18
	)
	for k: int in 4:
		Props.flame(b, Vector3(-0.15 + k * 0.1, y0 + 0.12, r * 0.88), [2.0, 3.0, 2.6, 1.8][k])
	b.on("bronze", Color(1.9, 1.15, 0.8)).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.66, ledge - 0.05),
				Vector2(r * 0.8, ledge + s.y * 0.1),
				Vector2(r * 0.83, ledge + s.y * 0.26),
				Vector2(r * 0.88, ledge + s.y * 0.28),
				Vector2(r * 0.88, ledge + s.y * 0.31),
				Vector2(r * 0.76, ledge + s.y * 0.35),
				Vector2(r * 0.5, ledge + s.y * 0.47),
				Vector2(r * 0.2, ledge + s.y * 0.53),
				Vector2(r * 0.14, ledge + s.y * 0.56),
				Vector2(0.0, ledge + s.y * 0.56)
			]
		),
		Vector3.ZERO,
		30
	)
	for k: int in 18:
		var a: float = TAU * k / 18.0
		b.on("bronze", Color(2.1, 1.3, 0.9)).lump(
			Vector3(sin(a) * r * 0.845, ledge + s.y * 0.22, cos(a) * r * 0.845),
			Vector3.ONE * 0.016,
			6
		)
	b.on("bronze", Color(1.8, 1.1, 0.78)).tube(
		PackedVector3Array(
			[
				Vector3(0.0, ledge + s.y * 0.5, 0.0),
				Vector3(-0.02, s.y * 0.5 + 0.16, 0.0),
				Vector3(-0.16, s.y * 0.5 + 0.28, 0.0),
				Vector3(-0.4, s.y * 0.5 + 0.24, -0.05),
				Vector3(-0.6, s.y * 0.5 + 0.06, -0.1)
			]
		),
		0.055,
		12,
		0.55
	)


## A great tun on its side: the audience sees the end with the tap in it.
static func _cask_end(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var long: float = 0.92
	var lie := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	var n: int = 20
	for k: int in n:
		var w: MeshKit = b.place("oak", lie)
		var v: float = b.rng.randf_range(0.84, 1.12)
		w.tint = Color(v, v * 0.98, v * 0.95)
		w.turn_uv = true
		var a0: float = TAU * (k + 0.03) / n
		var a1: float = TAU * (k + 0.97) / n
		var rings: Array[PackedVector3Array] = []
		for i: int in 7:
			var t: float = i / 6.0
			var rr: float = r * (0.86 + 0.14 * sin(PI * t))
			var y: float = lerpf(-long, long, t)
			rings.append(
				PackedVector3Array(
					[Vector3(sin(a0) * rr, y, cos(a0) * rr), Vector3(sin(a1) * rr, y, cos(a1) * rr)]
				)
			)
		w.skin(rings, false)
	for q: float in [-0.94, -0.62, -0.3, 0.3, 0.62, 0.94]:
		var rr: float = r * (0.86 + 0.14 * cos(q * PI * 0.5)) + 0.002
		b.place("iron", lie).lathe(
			Props.ring(rr, q * long - 0.035, 0.07, 0.01), Vector3.ZERO, n * 2
		)
	b.move(Transform3D.IDENTITY)
	# The head: boards inside a chime.
	var face: float = long - 0.07
	var inner: float = r * 0.845
	for k: int in 6:
		var x0: float = lerpf(-inner, inner, k / 6.0) + 0.004
		var x1: float = lerpf(-inner, inner, (k + 1) / 6.0) - 0.004
		var poly := PackedVector2Array()
		for i: int in 5:
			var x: float = lerpf(x0, x1, i / 4.0)
			poly.append(Vector2(x, -sqrt(maxf(0.0, inner * inner - x * x))))
		for i: int in 5:
			var x: float = lerpf(x1, x0, i / 4.0)
			poly.append(Vector2(x, sqrt(maxf(0.0, inner * inner - x * x))))
		var w: MeshKit = b.on("oak", Color(1.12, 1.08, 1.0), 0.12)
		w.turn_uv = true
		w.slab(poly, face - 0.05, face, 0.01)
	b.on("oak", Color(0.9, 0.88, 0.85)).box(
		Vector3(-inner * 0.94, -0.07, face), Vector3(inner * 0.94, 0.07, face + 0.035), 0.012
	)
	# Three chalk strokes, a tap, and a drip.
	for k: int in 3:
		b.on("plaster", Color(1.7, 1.7, 1.65)).box(
			Vector3(-0.13 + k * 0.11, r * 0.36, face),
			Vector3(-0.11 + k * 0.11, r * 0.6, face + 0.004),
			0.002
		)
	b.on("wood").tube(
		PackedVector3Array(
			[
				Vector3(0, -r * 0.58, face - 0.02),
				Vector3(0, -r * 0.58, face + 0.13),
				Vector3(0, -r * 0.68, face + 0.15)
			]
		),
		0.032,
		8
	)
	b.on("wood").box(
		Vector3(-0.045, -r * 0.55, face + 0.08), Vector3(0.045, -r * 0.5, face + 0.1), 0.008, true
	)


static func _altar(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	b.on("stone").box(Vector3(-hw, y0, -0.6), Vector3(hw, y0 + 0.12, 0.62), 0.03, true)
	b.on("stone", Color(1.06, 1.05, 1.02)).box(
		Vector3(-hw + 0.07, y0 + 0.12, -0.54), Vector3(hw - 0.07, top - 0.1, 0.56), 0.02, true
	)
	b.on("stone").box(Vector3(-hw, top - 0.1, -0.6), Vector3(hw, top - 0.015, 0.62), 0.03, true)
	var cloth: MeshKit = b.on("linen", Color(1.3, 1.26, 1.15), 0.02)
	cloth.box(Vector3(-hw * 0.72, top - 0.016, -0.6), Vector3(hw * 0.72, top, 0.635), 0.004)
	cloth.box(Vector3(-hw * 0.72, top - 0.46, 0.62), Vector3(hw * 0.72, top, 0.64), 0.006)
	b.on("gold").box(
		Vector3(-hw * 0.72, top - 0.49, 0.62), Vector3(hw * 0.72, top - 0.44, 0.646), 0.006
	)
	b.on("gold").box(Vector3(-0.022, top - 0.38, 0.64), Vector3(0.022, top - 0.12, 0.65), 0.004)
	b.on("gold").box(Vector3(-0.08, top - 0.22, 0.64), Vector3(0.08, top - 0.18, 0.65), 0.004)
	for z: float in [-0.42, 0.44]:
		candle(b, Vector3(hw * 0.5, top, z), 0.3)
	book(b, Vector3(-hw * 0.3, top, 0.02), Vector3(0.26, 0.06, 0.36), Color(1.3, 0.45, 0.4), 0.15)


## Four tiers. Uncle Barnaby has already had some of the back.
static func _cake(b: Bundle, s: Vector2) -> void:
	var y: float = -s.y * 0.5
	var hw: float = s.x * 0.5
	var icing := Color(1.35, 1.3, 1.18)
	b.on("wood").lathe(
		PackedVector2Array([Vector2(hw, y), Vector2(hw, y + 0.05), Vector2(0.0, y + 0.05)]),
		Vector3.ZERO,
		22
	)
	y += 0.05
	var tall: float = (s.y - 0.05 - 0.2) / 4.0
	for k: int in 4:
		var r: float = hw * [0.94, 0.72, 0.51, 0.31][k]
		b.on("wax", icing, 0.02).lathe(
			PackedVector2Array(
				[
					Vector2(r, y),
					Vector2(r, y + tall - 0.03),
					Vector2(r - 0.03, y + tall),
					Vector2(0.0, y + tall)
				]
			),
			Vector3.ZERO,
			30
		)
		var n: int = maxi(9, roundi(TAU * r / 0.065))
		for i: int in n:
			var a: float = TAU * i / n
			b.on("wax", icing * 1.05, 0.02).lump(
				Vector3(sin(a) * r, y + 0.02, cos(a) * r), Vector3(0.03, 0.024, 0.026), 7
			)
			# Swags, drooping between every third pearl.
			b.on("wax", Color(1.2, 0.72, 0.66), 0.03).lump(
				Vector3(
					sin(a) * r, y + tall * 0.72 - 0.035 * sin(PI * (i % 3 + 0.5) / 3.0), cos(a) * r
				),
				Vector3(0.024, 0.016, 0.014),
				6
			)
		y += tall
	# The happy couple. He is the one with the visor.
	for side: float in [-1.0, 1.0]:
		var at := Vector3(side * 0.045, y, 0.0)
		b.on("steel" if side > 0.0 else "wax", icing if side < 0.0 else Color.WHITE).lathe(
			PackedVector2Array(
				[
					Vector2(0.04 if side < 0.0 else 0.026, 0.0),
					Vector2(0.018, 0.08),
					Vector2(0.026, 0.11),
					Vector2(0.01, 0.13)
				]
			),
			at,
			10
		)
		b.on("steel" if side > 0.0 else "skin").lump(
			at + Vector3(0, 0.15, 0), Vector3(0.02, 0.025, 0.02), 9
		)


## Seven generations of Greenmantles have been married, buried and deafened.
static func _organ(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	var desk: float = y0 + 0.95
	b.on("wood").box(Vector3(-hw, y0, -0.7), Vector3(hw * 0.62, desk, 0.7), 0.025, true)
	b.on("oak").box(Vector3(-hw + 0.1, y0 + 0.14, 0.7), Vector3(hw * 0.5, desk - 0.14, 0.725), 0.02)
	# Keys towards the player, on the right.
	b.on("wood").box(
		Vector3(hw * 0.5, desk - 0.12, -0.5), Vector3(hw, desk - 0.05, 0.5), 0.012, true
	)
	for k: int in 22:
		b.on("bone" if k % 3 != 1 else "cinder", Color(1.3, 1.25, 1.15)).box(
			Vector3(hw * 0.66, desk - 0.052, -0.46 + k * 0.042),
			Vector3(hw * (0.98 if k % 3 != 1 else 0.86), desk - 0.034, -0.422 + k * 0.042),
			0.003,
			true
		)
	b.on("wood").box(Vector3(-hw, desk, -0.74), Vector3(hw * 0.66, desk + 0.09, 0.74), 0.02, true)
	# Pipes: tall in the middle, and two rows of them.
	for row: int in 2:
		var n: int = 9
		for k: int in n:
			var z: float = lerpf(-0.6, 0.6, k / float(n - 1))
			var tall: float = (
				(top - desk - 0.25) * (1.0 - 0.42 * absf(z) / 0.6) * (1.0 - 0.14 * row)
			)
			var x: float = -hw * 0.45 + row * 0.34
			var r: float = lerpf(0.062, 0.045, absf(z) / 0.6)
			var at := Vector3(x, desk + 0.09, z)
			b.on("steel", Color(1.25, 1.22, 1.15)).lathe(
				PackedVector2Array(
					[
						Vector2(r * 0.35, 0.0),
						Vector2(r, 0.16),
						Vector2(r, tall),
						Vector2(r * 0.86, tall),
						Vector2(r * 0.86, tall - 0.1)
					]
				),
				at,
				12
			)
			b.on("cinder").box(
				at + Vector3(-r * 0.5, 0.18, r * 0.9), at + Vector3(r * 0.5, 0.215, r * 1.02), 0.003
			)
	for z: float in [-0.72, 0.68]:
		b.on("wood").box(
			Vector3(-hw, desk + 0.08, z), Vector3(-hw + 0.14, top - 0.12, z + 0.05), 0.015, true
		)
		b.on("gold").lump(Vector3(-hw + 0.07, top - 0.06, z + 0.025), Vector3.ONE * 0.06, 10)
	b.on("wood").box(
		Vector3(-hw, top - 0.42, -0.72), Vector3(-hw + 0.05, top - 0.3, 0.73), 0.015, true
	)


static func _rail(b: Bundle, s: Vector2) -> void:
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for k: int in 6:
		var z: float = lerpf(-1.0, 1.0, k / 5.0)
		Props._leg(b, 0.0, z, y0, top - 0.09, 0.045)
	b.on("wood").box(Vector3(-0.09, top - 0.1, -1.1), Vector3(0.09, top, 1.12), 0.025, true)
	b.on("wood").box(Vector3(-0.07, y0, -1.1), Vector3(0.07, y0 + 0.06, 1.12), 0.015, true)


static func _hopper(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for x: float in [-hw + 0.04, hw - 0.04]:
		for z: float in [-0.4, 0.42]:
			b.on("wood").box(
				Vector3(x - 0.035, y0, z - 0.035),
				Vector3(x + 0.035, top - 0.08, z + 0.035),
				0.01,
				true
			)
	# Four boards leaning in on each other, as they do.
	var mouth: float = hw * 0.24
	for k: int in 4:
		var turn := Transform3D(Basis(Vector3.UP, k * PI * 0.5), Vector3.ZERO)
		b.place("oak", turn).skin(
			[
				PackedVector3Array(
					[Vector3(-mouth, y0 + 0.14, mouth), Vector3(mouth, y0 + 0.14, mouth)]
				),
				PackedVector3Array([Vector3(-hw, top, hw), Vector3(hw, top, hw)]),
				PackedVector3Array(
					[Vector3(-hw + 0.03, top, hw - 0.03), Vector3(hw - 0.03, top, hw - 0.03)]
				),
				PackedVector3Array(
					[Vector3(-mouth, y0 + 0.2, mouth * 0.8), Vector3(mouth, y0 + 0.2, mouth * 0.8)]
				)
			],
			false
		)
	b.move(Transform3D.IDENTITY)
	b.on("linen", Color(1.35, 1.2, 0.85)).lump(
		Vector3(0, top - 0.12, 0), Vector3(hw * 0.86, 0.14, hw * 0.86), 14, 0.7
	)
	b.on("wood").box(
		Vector3(-0.04, y0 + 0.02, -0.05), Vector3(hw * 0.9, y0 + 0.1, 0.05), 0.01, true
	)


static func _millstone(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var mid: float = y0 + s.y * 0.44
	b.on("stone", Color(0.92, 0.9, 0.88)).lathe(
		PackedVector2Array(
			[
				Vector2(r, y0),
				Vector2(r, mid - 0.03),
				Vector2(r - 0.03, mid - 0.012),
				Vector2(0, mid)
			]
		),
		Vector3.ZERO,
		30
	)
	b.on("stone", Color(1.12, 1.1, 1.06)).lathe(
		PackedVector2Array(
			[
				Vector2(r - 0.05, mid + 0.02),
				Vector2(r - 0.02, mid + 0.05),
				Vector2(r - 0.02, s.y * 0.5 - 0.05),
				Vector2(r - 0.07, s.y * 0.5),
				Vector2(0.16, s.y * 0.5),
				Vector2(0.14, s.y * 0.5 - 0.08),
				Vector2(0.0, s.y * 0.5 - 0.08)
			]
		),
		Vector3.ZERO,
		30
	)
	b.on("iron").lathe(Props.ring(r - 0.016, mid + 0.07, 0.06, 0.008), Vector3.ZERO, 30)
	# Flour, in a ring where it comes out, and none of it in the scales yet.
	for k: int in 40:
		var a: float = TAU * k / 40.0 + b.rng.randf() * 0.1
		b.on("plaster", Color(1.7, 1.66, 1.55)).lump(
			Vector3(sin(a) * r * 1.0, y0 + 0.02, cos(a) * r * 1.0),
			Vector3(0.09, b.rng.randf_range(0.02, 0.06), 0.09),
			6
		)
