# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Props
extends RefCounted
## Furniture and other things with a shape of their own. Each fills the box
## the simulation gives it, so what you see is what you hit.

const CRIMSON := Color(0.62, 0.09, 0.12)
const CREAM := Color(0.98, 0.92, 0.78)
const GOLD := Color(1.0, 0.95, 0.85)

const KNOWN: Array[String] = [
	"cask",
	"cask_wine",
	"table",
	"bench",
	"bed",
	"wardrobe",
	"rack",
	"bathtub",
	"bell",
	"chandelier",
	"awning",
	"tester",
]


static func knows(style: String) -> bool:
	return style in KNOWN


static func build(style: String, spec: Dictionary, eid: int) -> ArrayMesh:
	var b := Bundle.new()
	b.rng.seed = hash(eid * 31 + 7)
	var s: Vector2 = spec["size"]
	match style:
		"cask":
			_cask(b, s, true)
		"cask_wine":
			_cask(b, s, false)
		"table":
			_table(b, s)
		"bench":
			_throne(b, s)
		"bed":
			_bed(b, s)
		"wardrobe":
			_wardrobe(b, s)
		"rack":
			_rack(b, s)
		"bathtub":
			_bathtub(b, s)
		"bell":
			_bell(b, s)
		"chandelier":
			_chandelier(b, s)
		"awning":
			_awning(b, s)
		"tester":
			_tester(b, s)
	return b.commit()


static func ring(r: float, y: float, h: float, bulge: float = 0.012) -> PackedVector2Array:
	return PackedVector2Array(
		[
			Vector2(r, y),
			Vector2(r + bulge, y + h * 0.15),
			Vector2(r + bulge, y + h * 0.85),
			Vector2(r, y + h)
		]
	)


static func _cask(b: Bundle, s: Vector2, powder: bool) -> void:
	var h: float = s.y
	var r: float = s.x * 0.5
	var n: int = 12
	# Staves.
	for k: int in n:
		var w: MeshKit = b.on("cask" if powder else "oak", Color.WHITE, 0.13)
		w.turn_uv = true
		var a0: float = TAU * (k + 0.03) / n
		var a1: float = TAU * (k + 0.97) / n
		var rings: Array[PackedVector3Array] = []
		for i: int in 6:
			var t: float = i / 5.0
			var rr: float = r * (0.84 + 0.16 * sin(PI * t))
			var y: float = lerpf(-h * 0.5, h * 0.5, t)
			rings.append(
				PackedVector3Array(
					[Vector3(sin(a0) * rr, y, cos(a0) * rr), Vector3(sin(a1) * rr, y, cos(a1) * rr)]
				)
			)
		w.skin(rings, false)
	var lid: MeshKit = b.on("oak")
	lid.lathe(
		PackedVector2Array([Vector2(r * 0.8, h * 0.5 - 0.03), Vector2(0.0, h * 0.5 - 0.028)]),
		Vector3.ZERO,
		n
	)
	for y: float in [-0.4, -0.17, 0.14, 0.37]:
		var iron: MeshKit = b.on("iron")
		var t: float = y + 0.5
		var rr: float = r * (0.84 + 0.16 * sin(PI * t)) + 0.004
		iron.lathe(ring(rr, y * h, h * 0.055), Vector3.ZERO, n * 2)
	if powder:
		# A cream label with a black flame on it, and a fuse.
		var tag: MeshKit = b.on("linen", CREAM, 0.0)
		tag.slab(MeshKit.rect(-0.12, -0.11, 0.12, 0.1), r * 0.97, r + 0.014, 0.01)
		var ink: MeshKit = b.on("linen", Color(0.1, 0.07, 0.06), 0.0)
		ink.slab(
			PackedVector2Array(
				[
					Vector2(-0.05, -0.05),
					Vector2(0.0, -0.08),
					Vector2(0.05, -0.05),
					Vector2(0.055, 0.0),
					Vector2(0.01, 0.08),
					Vector2(-0.045, 0.01)
				]
			),
			r,
			r + 0.022,
			0.004
		)
		b.on("rope").tube(
			PackedVector3Array(
				[
					Vector3(0, h * 0.5 - 0.02, 0),
					Vector3(0.02, h * 0.5 + 0.06, 0.02),
					Vector3(0.09, h * 0.5 + 0.1, 0.05),
					Vector3(0.15, h * 0.5 + 0.06, 0.08)
				]
			),
			0.014
		)


static func _leg(b: Bundle, x: float, z: float, y0: float, y1: float, r: float) -> void:
	var h: float = y1 - y0
	b.on("wood").lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.9, y0),
				Vector2(r * 1.1, y0 + h * 0.06),
				Vector2(r * 0.6, y0 + h * 0.14),
				Vector2(r, y0 + h * 0.42),
				Vector2(r * 0.55, y0 + h * 0.62),
				Vector2(r * 1.05, y0 + h * 0.8),
				Vector2(r, y1)
			]
		),
		Vector3(x, 0, z),
		8
	)


static func _table(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for x: float in [-hw + 0.14, hw - 0.14]:
		for z: float in [-0.4, 0.42]:
			_leg(b, x, z, y0, top - 0.08, 0.075)
	for k: int in 4:
		var z0: float = -0.6 + k * 0.3
		b.on("wood", Color.WHITE, 0.12).box(
			Vector3(-hw, top - 0.09, z0 + 0.005), Vector3(hw, top - 0.015, z0 + 0.295), 0.014, true
		)
	# A runner down the middle, hanging over the ends' front edge.
	var cloth: MeshKit = b.on("linen", CRIMSON, 0.02)
	cloth.box(Vector3(-hw * 0.72, top - 0.016, -0.6), Vector3(hw * 0.72, top - 0.004, 0.61), 0.004)
	cloth.box(Vector3(-hw * 0.72, top - 0.26, 0.6), Vector3(hw * 0.72, top - 0.004, 0.615), 0.004)
	b.on("gold").box(
		Vector3(-hw * 0.72, top - 0.285, 0.6), Vector3(hw * 0.72, top - 0.25, 0.622), 0.006
	)
	# The feast. It is higher than the box on purpose: food may be hit.
	var y: float = top
	b.on("gold").lathe(
		PackedVector2Array([Vector2(0.1, y), Vector2(0.31, y + 0.03), Vector2(0.29, y + 0.035)]),
		Vector3(0.05, 0, 0.1),
		16
	)
	_roast(b, Vector3(0.05, y, 0.1))
	for p: Array in [[-0.55, 0.28, 0.1], [0.62, -0.2, 0.09]]:
		b.on("rubble", Color(0.62, 0.4, 0.2)).lathe(
			PackedVector2Array(
				[
					Vector2(0.08, y),
					Vector2(p[2], y + 0.07),
					Vector2(p[2] * 0.8, y + 0.1),
					Vector2(0.0, y + 0.12)
				]
			),
			Vector3(p[0], 0, p[1]),
			11
		)
	for p: Vector2 in [Vector2(-0.34, 0.35), Vector2(0.56, 0.36), Vector2(-0.66, -0.1)]:
		goblet(b, Vector3(p.x, y, p.y))
	for k: int in 22:
		var spread: float = sqrt(k / 22.0) * 0.1
		b.on("glaze", Color(0.13, 0.05, 0.1)).lump(
			Vector3(
				-0.36 + cos(k * 2.4) * spread * 1.5,
				y + 0.02 + 0.055 * (1.0 - spread * 9.0) + 0.012 * (k % 3),
				0.04 + sin(k * 2.4) * spread
			),
			Vector3.ONE * b.rng.randf_range(0.017, 0.024),
			7
		)


## A goose that was in the oven when the siege began, and stayed there.
static func _roast(b: Bundle, at: Vector3) -> void:
	var skin := Color(0.4, 0.19, 0.08)
	b.on("glaze", skin).lump(at + Vector3(0.0, 0.12, 0), Vector3(0.23, 0.115, 0.14), 18, 0.92)
	b.on("glaze", skin * 0.8).lump(at + Vector3(-0.08, 0.165, 0), Vector3(0.14, 0.085, 0.1), 14)
	for s: float in [-1.0, 1.0]:
		# Drumsticks, trussed, and the wings tucked in.
		b.on("glaze", skin * 0.9).tube(
			PackedVector3Array(
				[
					at + Vector3(0.02, 0.09, s * 0.11),
					at + Vector3(0.11, 0.1, s * 0.125),
					at + Vector3(0.21, 0.145, s * 0.075),
					at + Vector3(0.265, 0.165, s * 0.045)
				]
			),
			0.062,
			10,
			0.28
		)
		b.on("bone").lump(at + Vector3(0.285, 0.172, s * 0.038), Vector3(0.022, 0.016, 0.016), 7)
		b.on("glaze", skin * 0.7).tube(
			PackedVector3Array(
				[
					at + Vector3(-0.17, 0.15, s * 0.1),
					at + Vector3(-0.06, 0.12, s * 0.15),
					at + Vector3(-0.15, 0.09, s * 0.14)
				]
			),
			0.032,
			8,
			0.6
		)
	b.on("rope").tube(
		PackedVector3Array(
			[
				at + Vector3(0.23, 0.13, 0.09),
				at + Vector3(0.24, 0.2, 0.0),
				at + Vector3(0.23, 0.13, -0.09)
			]
		),
		0.007,
		5
	)
	for k: int in 7:
		var a: float = TAU * k / 7.0
		b.on("cloth", Color(0.5, 0.75, 0.3)).lump(
			at + Vector3(cos(a) * 0.27, 0.045, sin(a) * 0.17), Vector3(0.045, 0.012, 0.03), 6
		)


static func goblet(b: Bundle, at: Vector3) -> void:
	b.on("gold").lathe(
		PackedVector2Array(
			[
				Vector2(0.045, 0.0),
				Vector2(0.012, 0.02),
				Vector2(0.012, 0.07),
				Vector2(0.045, 0.1),
				Vector2(0.05, 0.16),
				Vector2(0.04, 0.15),
				Vector2(0.0, 0.12)
			]
		),
		at,
		10
	)


## Wendel's chair, far too grand for a cousin.
static func _throne(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var y1: float = s.y * 0.5
	for x: float in [-hw + 0.06, hw - 0.06]:
		for z: float in [-0.24, 0.3]:
			_leg(b, x, z, y0, y0 + 0.42, 0.055)
	b.on("wood").box(Vector3(-hw, y0 + 0.4, -0.3), Vector3(hw, y0 + 0.47, 0.36), 0.02, true)
	b.on("linen", CRIMSON).lump(
		Vector3(0.04, y0 + 0.5, 0.03), Vector3(hw * 0.85, 0.07, 0.29), 10, 0.55
	)
	b.on("wood").box(
		Vector3(-hw, y0 + 0.47, -0.32), Vector3(-hw + 0.09, y1 - 0.06, 0.36), 0.02, true
	)
	b.on("linen", CRIMSON).box(
		Vector3(-hw + 0.085, y0 + 0.54, -0.24), Vector3(-hw + 0.13, y1 - 0.16, 0.28), 0.02
	)
	for z: float in [-0.3, 0.33]:
		b.on("gold").lathe(
			PackedVector2Array(
				[Vector2(0.0, 0.0), Vector2(0.05, 0.03), Vector2(0.055, 0.07), Vector2(0.0, 0.12)]
			),
			Vector3(-hw + 0.045, y1 - 0.08, z),
			9
		)
	for z: float in [-0.29, 0.32]:
		b.on("wood").box(
			Vector3(-hw, y0 + 0.68, z - 0.035), Vector3(hw * 0.8, y0 + 0.74, z + 0.035), 0.02, true
		)


static func _bed(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = s.y * 0.5
	for x: float in [-hw + 0.06, hw - 0.06]:
		for z: float in [-0.5, 0.52]:
			_leg(b, x, z, y0, y0 + 0.25, 0.06)
	b.on("wood").box(Vector3(-hw, y0 + 0.2, -0.55), Vector3(hw, y0 + 0.36, 0.56), 0.025, true)
	b.on("linen", CREAM).lump(Vector3(0, top - 0.14, 0), Vector3(hw - 0.04, 0.14, 0.52), 14, 0.45)
	# Headboard to the left, carved like a sulking shell.
	var hb := PackedVector2Array(
		[
			Vector2(-hw - 0.02, y0 + 0.1),
			Vector2(-hw + 0.07, y0 + 0.1),
			Vector2(-hw + 0.07, top + 0.5),
			Vector2(-hw - 0.02, top + 0.55)
		]
	)
	b.on("wood").slab(hb, -0.56, 0.57, 0.03, true)
	for z: float in [-0.56, 0.57]:
		b.on("gold").lump(Vector3(-hw + 0.025, top + 0.58, z), Vector3.ONE * 0.055, 9)
	b.on("wood").box(
		Vector3(hw - 0.07, y0 + 0.1, -0.56), Vector3(hw + 0.02, top + 0.1, 0.57), 0.025, true
	)
	b.on("linen", CREAM).lump(
		Vector3(-hw + 0.28, top + 0.03, 0.05), Vector3(0.2, 0.09, 0.38), 12, 0.6
	)


## The roof of a four-poster, with its curtains tied back.
static func _tester(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("wood").box(Vector3(-hw, -hh, -0.62), Vector3(hw, hh, 0.62), 0.03, true)
	b.on("oak").box(
		Vector3(-hw - 0.03, hh - 0.05, -0.66), Vector3(hw + 0.03, hh + 0.02, 0.66), 0.015, true
	)
	var n: int = 7
	for k: int in n:
		var x0: float = lerpf(-hw, hw, k / float(n))
		var x1: float = lerpf(-hw, hw, (k + 1) / float(n))
		var scallop := PackedVector2Array([Vector2(x0, -hh + 0.02)])
		for i: int in 7:
			var t: float = i / 6.0
			scallop.append(Vector2(lerpf(x0, x1, t), -hh - 0.09 - 0.08 * sin(t * PI)))
		scallop.append(Vector2(x1, -hh + 0.02))
		b.on("linen", CRIMSON, 0.02).slab(scallop, 0.63, 0.655, 0.004, true)
		b.on("gold").lump(Vector3((x0 + x1) * 0.5, -hh - 0.19, 0.645), Vector3.ONE * 0.022, 7)
	for side: float in [-1.0, 1.0]:
		# Gathered at the waist by a gold cord.
		var fall := PackedVector2Array()
		for i: int in 9:
			var t: float = i / 8.0
			var waist: float = 1.0 - 0.62 * exp(-pow((t - 0.62) / 0.16, 2.0))
			fall.append(Vector2(0.15 * waist * (1.0 + 0.25 * t), -hh - 0.02 - t * 1.32))
		fall.reverse()
		for z: float in [0.58, -0.5]:
			var x: float = side * (hw - 0.17)
			b.on("linen", CRIMSON, 0.03).lathe(fall, Vector3(x, 0.0, z), 11, 0.55)
			b.on("gold").lathe(ring(0.066, -hh - 0.88, 0.05), Vector3(x, 0.0, z), 9, 0.7)


static func _wardrobe(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("wood").box(
		Vector3(-hw + 0.03, -hh + 0.06, -0.35), Vector3(hw - 0.03, hh - 0.08, 0.3), 0.02, true
	)
	b.on("wood").box(Vector3(-hw, -hh, -0.38), Vector3(hw, -hh + 0.12, 0.36), 0.025, true)
	b.on("wood").box(Vector3(-hw - 0.02, hh - 0.1, -0.4), Vector3(hw + 0.02, hh, 0.38), 0.03, true)
	for sx: float in [-1.0, 1.0]:
		var c: float = sx * hw * 0.46
		b.on("wood", Color(0.86, 0.86, 0.86)).box(
			Vector3(c - hw * 0.4, -hh + 0.17, 0.29), Vector3(c + hw * 0.4, hh - 0.15, 0.33), 0.018
		)
		b.on("oak").box(
			Vector3(c - hw * 0.26, -hh + 0.3, 0.32), Vector3(c + hw * 0.26, hh - 0.28, 0.345), 0.02
		)
		b.on("gold").lump(Vector3(sx * 0.035, 0.0, 0.36), Vector3.ONE * 0.025, 7)


static func _rack(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for x: float in [-hw + 0.04, hw - 0.04]:
		b.on("oak").box(Vector3(x - 0.04, -hh, -0.2), Vector3(x + 0.04, hh * 0.8, -0.1), 0.02, true)
		b.on("oak").box(
			Vector3(x - 0.05, -hh, -0.25), Vector3(x + 0.05, -hh + 0.08, 0.25), 0.02, true
		)
	for y: float in [-hh * 0.45, hh * 0.55]:
		b.on("oak").box(Vector3(-hw, y - 0.035, -0.12), Vector3(hw, y + 0.035, -0.02), 0.015, true)
	for k: int in 3:
		var x: float = lerpf(-hw + 0.1, hw - 0.1, k / 2.0)
		var lean := Basis(Vector3(1, 0, 0), -0.12)
		b.place("wood", Transform3D(lean, Vector3(x, -hh + 0.05, 0.14))).lathe(
			PackedVector2Array([Vector2(0.018, 0.0), Vector2(0.018, s.y * 1.02)]), Vector3.ZERO, 7
		)
		var head: MeshKit = b.place("steel", Transform3D(lean, Vector3(x, -hh + 0.05 + s.y, 0.0)))
		if k == 1:
			head.slab(
				PackedVector2Array(
					[
						Vector2(0.0, -0.12),
						Vector2(0.13, -0.16),
						Vector2(0.15, 0.02),
						Vector2(0.0, -0.02)
					]
				),
				-0.012,
				0.012,
				0.01,
				true
			)
		else:
			head.slab(
				PackedVector2Array(
					[
						Vector2(-0.045, 0.0),
						Vector2(0.0, -0.05),
						Vector2(0.045, 0.0),
						Vector2(0.0, 0.2)
					]
				),
				-0.014,
				0.014,
				0.012,
				true
			)
		b.move(Transform3D.IDENTITY)


static func _bathtub(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var y1: float = s.y * 0.5
	var n: int = 26
	var squash: float = 0.58
	for k: int in n:
		var w: MeshKit = b.on("wood", Color.WHITE, 0.14)
		w.turn_uv = true
		var a0: float = TAU * (k + 0.03) / n
		var a1: float = TAU * (k + 0.97) / n
		var lip: float = 0.035 * sin(a0 * 3.0) * 0.3
		var rings: Array[PackedVector3Array] = []
		for q: Vector2 in [
			Vector2(0.86, y0),
			Vector2(0.985, y1 - 0.02 + lip),
			Vector2(0.94, y1 + lip),
			Vector2(0.86, y1 - 0.2)
		]:
			rings.append(
				PackedVector3Array(
					[
						Vector3(sin(a0) * hw * q.x, q.y, cos(a0) * hw * q.x * squash),
						Vector3(sin(a1) * hw * q.x, q.y, cos(a1) * hw * q.x * squash)
					]
				)
			)
		w.skin(rings, false)
	for y: float in [0.16, 0.7]:
		var r: float = hw * lerpf(0.87, 0.98, y) + 0.004
		b.on("bronze").lathe(ring(r, y0 + s.y * y, 0.06), Vector3.ZERO, n, squash)
	# Grey water, thin suds, and a duck somebody carved for her.
	b.on("foam", Color(0.42, 0.44, 0.4), 0.0).lathe(
		PackedVector2Array([Vector2(hw * 0.93, y1 - 0.09), Vector2(0.0, y1 - 0.08)]),
		Vector3.ZERO,
		n,
		squash
	)
	for k: int in 150:
		# They gather round the rim, and round her.
		var a: float = floorf(b.rng.randf() * 9.0) * 0.7 + b.rng.randfn() * 0.16
		var r: float = clampf(0.8 - absf(b.rng.randfn()) * 0.16, 0.2, 0.86)
		var z: float = b.rng.randf_range(0.012, 0.045)
		b.on("foam", Color(0.8, 0.82, 0.8), 0.0).lump(
			Vector3(sin(a) * hw * r, y1 - 0.082 + z * 0.4, cos(a) * hw * r * squash),
			Vector3(z, z * 0.75, z),
			6
		)
	_duck(b, Vector3(hw * 0.6, y1 - 0.05, 0.22))


static func _duck(b: Bundle, at: Vector3) -> void:
	var paint := Color(1.25, 0.86, 0.3)
	b.on("wood", paint, 0.2).lump(at + Vector3(0, 0.035, 0), Vector3(0.085, 0.045, 0.045), 12)
	b.on("wood", paint, 0.2).tube(
		PackedVector3Array(
			[
				at + Vector3(-0.05, 0.05, 0),
				at + Vector3(-0.09, 0.075, 0),
				at + Vector3(-0.115, 0.1, 0)
			]
		),
		0.025,
		8,
		0.3
	)
	b.on("wood", paint, 0.2).lump(at + Vector3(0.055, 0.105, 0), Vector3.ONE * 0.036, 11)
	b.on("wood", Color(0.9, 0.35, 0.15), 0.1).lump(
		at + Vector3(0.1, 0.1, 0), Vector3(0.026, 0.009, 0.02), 7
	)


static func _bell(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var h: float = s.y
	b.on("bronze", Color.WHITE, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.8, y0 + 0.05),
				Vector2(r * 0.93, y0),
				Vector2(r, y0 + 0.03),
				Vector2(r * 0.97, y0 + h * 0.1),
				Vector2(r * 0.84, y0 + h * 0.2),
				Vector2(r * 0.7, y0 + h * 0.38),
				Vector2(r * 0.6, y0 + h * 0.6),
				Vector2(r * 0.55, y0 + h * 0.74),
				Vector2(r * 0.42, y0 + h * 0.84),
				Vector2(r * 0.16, y0 + h * 0.88),
				Vector2(0.0, y0 + h * 0.885)
			]
		),
		Vector3.ZERO,
		28
	)
	b.on("bronze", Color(0.4, 0.35, 0.3), 0.0).lathe(
		PackedVector2Array([Vector2(r * 0.55, y0 + h * 0.4), Vector2(r * 0.8, y0 + 0.05)]),
		Vector3.ZERO,
		28
	)
	for y: float in [0.115, 0.17, 0.66, 0.71]:
		var rr: float = r * lerpf(0.97, 0.57, clampf((y - 0.1) / 0.6, 0.0, 1.0)) + 0.012
		if y < 0.3:
			rr = r * (0.965 if y < 0.13 else 0.885) + 0.01
		b.on("bronze").lathe(ring(rr, y0 + h * y, 0.035, 0.016), Vector3.ZERO, 28)
	for a: float in [0.0, PI * 0.5]:
		b.place("bronze", Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)).tube(
			PackedVector3Array(
				[
					Vector3(-0.14, y0 + h * 0.87, 0),
					Vector3(-0.12, y0 + h * 0.97, 0),
					Vector3(0, y0 + h * 1.02, 0),
					Vector3(0.12, y0 + h * 0.97, 0),
					Vector3(0.14, y0 + h * 0.87, 0)
				]
			),
			0.04
		)
	b.move(Transform3D.IDENTITY)
	b.on("iron").tube(
		PackedVector3Array([Vector3(0, y0 + h * 0.6, 0), Vector3(0.03, y0 + 0.08, 0.05)]), 0.03
	)
	b.on("iron").lump(Vector3(0.03, y0 + 0.02, 0.05), Vector3.ONE * 0.1, 10)


static func _chandelier(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var squash: float = 0.62
	b.on("oak").lathe(
		PackedVector2Array(
			[
				Vector2(r - 0.13, y0 + 0.02),
				Vector2(r, y0),
				Vector2(r, y0 + 0.13),
				Vector2(r - 0.13, y0 + 0.13),
				Vector2(r - 0.13, y0 + 0.02)
			]
		),
		Vector3.ZERO,
		22,
		squash
	)
	b.on("iron").lathe(ring(r + 0.002, y0 + 0.035, 0.06), Vector3.ZERO, 22, squash)
	for a: float in [0.0, PI * 0.5]:
		(
			b
			. place(
				"oak", Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1, 1, squash)), Vector3.ZERO)
			)
			. box(
				Vector3(-r + 0.05, y0 + 0.03, -0.045),
				Vector3(r - 0.05, y0 + 0.11, 0.045),
				0.015,
				true
			)
		)
	b.move(Transform3D.IDENTITY)
	for k: int in 8:
		var a: float = TAU * (k + 0.5) / 8.0
		var p := Vector3(sin(a) * (r - 0.06), y0 + 0.13, cos(a) * (r - 0.06) * squash)
		b.on("iron").lathe(
			PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.075, 0.03), Vector2(0.07, 0.045)]),
			p,
			9
		)
		var tall: float = b.rng.randf_range(0.12, 0.2)
		b.on("wax", CREAM).lathe(
			PackedVector2Array(
				[Vector2(0.038, 0.02), Vector2(0.034, tall), Vector2(0.0, tall + 0.008)]
			),
			p,
			9
		)
		flame(b, p + Vector3(0, tall + 0.01, 0), 1.0)
	for k: int in 4:
		var a: float = TAU * k / 4.0 + 0.4
		b.on("iron").tube(
			PackedVector3Array(
				[
					Vector3(sin(a) * (r - 0.1), y0 + 0.12, cos(a) * (r - 0.1) * squash),
					Vector3(0, s.y * 0.5 + 0.35, 0)
				]
			),
			0.013,
			5
		)
	b.on("iron").lump(Vector3(0, s.y * 0.5 + 0.36, 0), Vector3.ONE * 0.05, 8)


static func flame(b: Bundle, at: Vector3, size: float) -> void:
	var k: MeshKit = b.on("fire", Color.WHITE, 0.0)
	k.uv_shift = Vector2.ZERO
	k.moss = size
	var from: int = k.verts.size()
	for c: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
		var o: Vector2 = c * Vector2(0.05, 0.17) * size
		k._v(at + Vector3(o.x, o.y - 0.004 * size, 0), Vector3.BACK, Vector3.RIGHT, c, 0.0)
	k.idx.append_array([from, from + 1, from + 2, from, from + 2, from + 3])


static func _awning(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var n: int = 9
	for k: int in n:
		var x0: float = lerpf(-hw, hw, k / float(n))
		var x1: float = lerpf(-hw, hw, (k + 1) / float(n))
		# Sun-bleached and never washed.
		var c: Color = CRIMSON * 0.75 if k % 2 == 0 else CREAM * 0.68
		var cloth: MeshKit = b.on("linen", c, 0.02)
		var rings: Array[PackedVector3Array] = []
		# Ridge at the back, scalloped valance at the front.
		for q: Vector2 in [
			Vector2(-1.0, 0.0), Vector2(-0.35, 0.2), Vector2(0.3, 0.12), Vector2(1.02, -0.02)
		]:
			rings.append(PackedVector3Array([Vector3(x0, q.y, q.x), Vector3(x1, q.y, q.x)]))
		rings.reverse()
		cloth.skin(rings, false)
		var m: float = (x0 + x1) * 0.5
		cloth.slab(
			PackedVector2Array(
				[
					Vector2(x0, -0.02),
					Vector2(x0, -0.17),
					Vector2(lerpf(x0, m, 0.5), -0.26),
					Vector2(m, -0.29),
					Vector2(lerpf(m, x1, 0.5), -0.26),
					Vector2(x1, -0.17),
					Vector2(x1, -0.02)
				]
			),
			1.0,
			1.025,
			0.005,
			true
		)
	for z: float in [-1.0, 1.0]:
		b.on("wood").box(Vector3(-hw, -0.06, z - 0.03), Vector3(hw, 0.0, z + 0.03), 0.015, true)
