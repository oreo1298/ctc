# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Palace
extends RefCounted
## The stonework of Saffron Reach: ancestors, rams, vaults, domes and the
## furnishings of a tomb (docs/DESIGN.md §2).

const KNOWN: Array[String] = [
	"ancestor",
	"block_figure",
	"plinth",
	"ram",
	"sarcophagus",
	"gold_cap",
	"dome",
	"finial",
	"vault",
	"fin",
]
const SAND := Color(1.0, 0.96, 0.9)


static func build(b: Bundle, spec: Dictionary, z: Vector2) -> void:
	var s: Vector2 = spec["size"]
	match str(spec["style"]):
		"ancestor":
			ancestor(b, s.y, b.rng.randi() % 3)
		"block_figure":
			_block_figure(b, s)
		"plinth":
			_plinth(b, s)
		"ram":
			_ram(b, s)
		"sarcophagus":
			_sarcophagus(b, s)
		"gold_cap":
			_gold_cap(b, s)
		"dome":
			_dome(b, s)
		"finial":
			_finial(b, s)
		"vault":
			_vault(b, s, z)
		"fin":
			_fin(b, s, z)


# ------------------------------------------------------------------ people ---
## A crown for a stone head. They all wore it over one ear.
static func _crown(b: Bundle, at: Vector3, r: float, surface: String, tint: Color) -> void:
	var tip := Transform3D(Basis(Vector3(0, 0, 1), -0.2), at)
	b.place(surface, tip, tint).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.98, -r * 0.18),
				Vector2(r * 1.06, -r * 0.14),
				Vector2(r * 1.04, r * 0.3),
				Vector2(r * 0.94, r * 0.3)
			]
		),
		Vector3.ZERO,
		18
	)
	for i: int in 7:
		var a: float = TAU * i / 7.0
		var p := Vector3(sin(a), 0.0, cos(a)) * r
		b.place(surface, tip, tint).tube(
			PackedVector3Array([p + Vector3(0, r * 0.2, 0), p * 1.03 + Vector3(0, r * 0.72, 0)]),
			r * 0.2,
			6,
			0.12
		)
	b.move(Transform3D.IDENTITY)


## A head with the family nose. `r` is half its width.
static func head(b: Bundle, at: Vector3, r: float, beard: int) -> void:
	var k: MeshKit = b.on("stone", SAND, 0.0)
	k.lump(at, Vector3(r, r * 1.22, r * 1.02), 18, 0.9)
	k.lump(at + Vector3(0, -r * 0.08, r * 1.02), Vector3(r * 0.2, r * 0.36, r * 0.34), 9)
	k.lump(at + Vector3(0, -r * 0.3, r * 1.18), Vector3(r * 0.24, r * 0.17, r * 0.2), 9)
	k.box(
		at + Vector3(-r * 0.72, r * 0.2, r * 0.6),
		at + Vector3(r * 0.72, r * 0.36, r * 1.02),
		r * 0.08
	)
	for x: float in [-0.42, 0.42]:
		k.lump(at + Vector3(x * r, r * 0.02, r * 0.86), Vector3(r * 0.2, r * 0.12, r * 0.12), 8)
		k.lump(
			at + Vector3(signf(x) * r * 1.0, -r * 0.02, 0), Vector3(r * 0.14, r * 0.28, r * 0.2), 8
		)
	match beard:
		0:
			# Curled, oiled, and as long as his patience was not.
			for row: int in 5:
				for i: int in 5 - row / 2:
					var n: int = 5 - row / 2
					var x: float = (i - (n - 1) * 0.5) * r * 0.36
					k.lump(
						at + Vector3(x, -r * (0.78 + row * 0.3), r * (0.82 - absf(x) * 0.2)),
						Vector3.ONE * r * 0.22,
						7
					)
		1:
			k.tube(
				PackedVector3Array(
					[at + Vector3(0, -r * 1.0, r * 0.84), at + Vector3(0, -r * 2.3, r * 1.02)]
				),
				r * 0.24,
				8,
				0.8
			)
		_:
			k.lump(at + Vector3(0, -r * 0.92, r * 0.55), Vector3(r * 0.72, r * 0.4, r * 0.55), 12)
	for x: float in [-1.0, 1.0]:
		# Moustache, whoever it is.
		k.tube(
			PackedVector3Array(
				[
					at + Vector3(0.0, -r * 0.44, r * 1.06),
					at + Vector3(x * r * 0.4, -r * 0.54, r * 0.98),
					at + Vector3(x * r * 0.68, -r * 0.4, r * 0.8)
				]
			),
			r * 0.12,
			7,
			0.4
		)


## One of the family, robes to the ground. Half a metre wider at the
## shoulders than at the feet, which was considered majestic.
static func ancestor(b: Bundle, h: float, who: int) -> void:
	var y0: float = -h * 0.5
	var w: float = h * 0.118
	var robe := PackedVector2Array(
		[
			Vector2(h * 0.084, y0),
			Vector2(h * 0.088, y0 + h * 0.02),
			Vector2(h * 0.08, y0 + h * 0.05),
			Vector2(h * 0.088, y0 + h * 0.34),
			Vector2(h * 0.098, y0 + h * 0.46),
			Vector2(w * 0.94, y0 + h * 0.62),
			Vector2(w, y0 + h * 0.73),
			Vector2(w * 0.86, y0 + h * 0.79),
			Vector2(w * 0.4, y0 + h * 0.825)
		]
	)
	b.on("stone", SAND, 0.03).lathe(robe, Vector3.ZERO, 26, 0.86)
	# Folds.
	for i: int in 9:
		var a: float = lerpf(-1.25, 1.25, i / 8.0)
		var r: float = h * 0.083
		b.on("stone", SAND, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(sin(a) * r, y0 + h * 0.02, cos(a) * r * 0.86),
					Vector3(sin(a) * r * 1.02, y0 + h * 0.26, cos(a) * r * 0.9),
					Vector3(sin(a) * r * 1.1, y0 + h * 0.43, cos(a) * r * 0.92)
				]
			),
			h * 0.009,
			6,
			0.5
		)
	# Belt and collar, once painted.
	b.on("glaze", Bazaar.TURQUOISE).lathe(
		Props.ring(h * 0.096, y0 + h * 0.43, h * 0.026, h * 0.004), Vector3.ZERO, 26, 0.88
	)
	b.on("glaze", Bazaar.COBALT).lathe(
		PackedVector2Array(
			[
				Vector2(w * 1.02, y0 + h * 0.715),
				Vector2(w * 0.98, y0 + h * 0.75),
				Vector2(w * 0.66, y0 + h * 0.82)
			]
		),
		Vector3.ZERO,
		26,
		0.88
	)
	# Arms folded over what they left behind.
	for side: float in [-1.0, 1.0]:
		b.on("stone", SAND, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(side * w * 0.96, y0 + h * 0.72, 0.0),
					Vector3(side * w * 1.02, y0 + h * 0.58, h * 0.04),
					Vector3(side * w * 0.2, y0 + h * (0.6 + 0.02 * side), h * 0.115),
					Vector3(-side * w * 0.42, y0 + h * (0.66 + 0.02 * side), h * 0.112)
				]
			),
			h * 0.028,
			9,
			0.72
		)
	var held: Vector3 = Vector3(w * 0.42, y0 + h * 0.66, h * 0.13)
	match who:
		0:
			b.on("bronze", Bazaar.BRASS).tube(
				PackedVector3Array(
					[
						held - Vector3(h * 0.03, h * 0.2, 0),
						held + Vector3(h * 0.02, h * 0.09, 0),
						held + Vector3(h * 0.05, h * 0.12, 0),
						held + Vector3(h * 0.07, h * 0.09, 0)
					]
				),
				h * 0.009,
				7
			)
		1:
			# He died owing on this goblet.
			b.on("bronze", Bazaar.BRASS).lathe(
				PackedVector2Array(
					[
						Vector2(h * 0.02, 0.0),
						Vector2(h * 0.006, h * 0.012),
						Vector2(h * 0.006, h * 0.035),
						Vector2(h * 0.026, h * 0.055),
						Vector2(h * 0.028, h * 0.085),
						Vector2(h * 0.02, h * 0.07)
					]
				),
				held,
				12
			)
		_:
			b.on("stone", SAND * 0.95, 0.0).box(
				held - Vector3(h * 0.05, h * 0.03, 0.0),
				held + Vector3(h * 0.04, h * 0.05, h * 0.025),
				0.01
			)
	var r_head: float = w * 0.42
	var head := Vector3(0, y0 + h * 0.885, h * 0.012)
	b.on("stone", SAND, 0.0).tube(
		PackedVector3Array([Vector3(0, y0 + h * 0.8, 0), head]), r_head * 0.62, 10
	)
	# Headcloth.
	b.on("stone", SAND * 0.97, 0.0).lump(
		head + Vector3(0, r_head * 0.1, -r_head * 0.3),
		Vector3(r_head * 1.25, r_head * 1.32, r_head * 1.05),
		16,
		0.85
	)
	head(b, head, r_head, who)
	_crown(
		b,
		head + Vector3(r_head * 0.12, r_head * 1.12, 0),
		r_head * 1.0,
		"bronze" if h > 5.0 else "stone",
		Bazaar.BRASS if h > 5.0 else SAND * 0.96
	)


## The next one. The sculptor starts at the crown and hopes for the best.
static func _block_figure(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var o: PackedVector2Array = MeshKit.rect(-hw, -hh, hw, -hh + s.y * 0.44)
	b.on("stone", SAND, 0.0).slab(o, -0.5, 0.52, 0.05, true)
	b.on("stone", SAND * 0.97, 0.0).slab(
		PackedVector2Array(
			[
				Vector2(-hw * 0.98, -hh + s.y * 0.42),
				Vector2(hw * 0.95, -hh + s.y * 0.42),
				Vector2(hw * 0.86, -hh + s.y * 0.58),
				Vector2(-hw * 0.78, -hh + s.y * 0.52)
			]
		),
		-0.46,
		0.34,
		0.08,
		true
	)
	# Chisel marks.
	for i: int in 26:
		var x: float = b.rng.randf_range(-hw * 0.9, hw * 0.8)
		var y: float = b.rng.randf_range(-hh + 0.1, -hh + s.y * 0.4)
		b.on("plaster", Color(1.0, 0.92, 0.8), 0.1).box(
			Vector3(x, y, 0.515), Vector3(x + 0.022, y + 0.12, 0.527), 0.004
		)
	var y1: float = -hh + s.y * 0.5
	b.on("stone", SAND * 1.03, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(hw * 0.7, y1),
				Vector2(hw * 0.78, y1 + s.y * 0.14),
				Vector2(hw * 0.66, y1 + s.y * 0.2),
				Vector2(hw * 0.3, y1 + s.y * 0.235)
			]
		),
		Vector3.ZERO,
		22,
		0.8
	)
	var r: float = hw * 0.36
	var head := Vector3(0.0, hh - r * 1.75, 0.04)
	b.on("stone", SAND, 0.0).tube(
		PackedVector3Array([Vector3(0, y1 + s.y * 0.2, 0), head]), r * 0.6, 10
	)
	head(b, head, r, 2)
	_crown(b, head + Vector3(r * 0.12, r * 1.05, 0), r, "stone", SAND * 0.98)
	# A string line, and a drawing it does not resemble.
	b.on("linen", Color(0.9, 0.84, 0.7)).box(
		Vector3(-0.17, -hh + 0.42, 0.53), Vector3(0.2, -hh + 0.94, 0.536), 0.003
	)
	_sketch(b, Vector3(0.015, -hh + 0.67, 0.538))


## Charcoal on linen: a king as a child would draw him, which is to say
## flatteringly.
static func _sketch(b: Bundle, at: Vector3) -> void:
	var ink: MeshKit = b.on("cinder", Color.WHITE, 0.0)
	for line: Array in [
		[Vector2(0, 0.06), Vector2(0, -0.06)],
		[Vector2(0, -0.06), Vector2(-0.05, -0.19)],
		[Vector2(0, -0.06), Vector2(0.055, -0.185)],
		[Vector2(0, 0.03), Vector2(-0.09, 0.09), Vector2(-0.11, 0.15)],
		[Vector2(0, 0.03), Vector2(0.09, 0.0), Vector2(0.115, 0.06)],
		[Vector2(-0.05, 0.155), Vector2(-0.055, 0.215), Vector2(-0.025, 0.18), Vector2(0, 0.225)],
		[Vector2(0, 0.225), Vector2(0.025, 0.18), Vector2(0.055, 0.215), Vector2(0.05, 0.155)],
	]:
		var path := PackedVector3Array()
		for p: Vector2 in line:
			path.append(at + Vector3(p.x, p.y, 0.0))
		ink.tube(path, 0.0065, 4)
	var ring := PackedVector3Array()
	for i: int in 13:
		var a: float = i * TAU / 12.0
		ring.append(at + Vector3(cos(a) * 0.042, 0.108 + sin(a) * 0.046, 0.0))
	ink.tube(ring, 0.0065, 4)


static func _plinth(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var d: float = maxf(0.5, hw)
	b.on("stone", SAND * 0.92).box(Vector3(-hw, -hh, -d), Vector3(hw, -hh + 0.1, d), 0.02, true)
	b.on("stone", SAND * 0.98).box(
		Vector3(-hw + 0.05, -hh + 0.1, -d + 0.05),
		Vector3(hw - 0.05, hh - 0.08, d - 0.05),
		0.01,
		true
	)
	b.on("stone", SAND * 0.94).box(Vector3(-hw, hh - 0.08, -d), Vector3(hw, hh, d), 0.02, true)
	b.on("bronze", Bazaar.BRASS).box(
		Vector3(-hw * 0.5, -0.09, d - 0.05), Vector3(hw * 0.5, 0.09, d - 0.03), 0.008
	)
	# A name, and under it what he was famous for. Long, and all of it worn.
	for i: int in 2:
		var x: float = -hw * 0.4
		while x < hw * 0.4:
			var w: float = b.rng.randf_range(0.03, 0.075)
			b.on("cinder").box(
				Vector3(x, 0.022 - i * 0.058, d - 0.03),
				Vector3(minf(x + w, hw * 0.42), 0.046 - i * 0.05, d - 0.027),
				0.001
			)
			x += w + 0.02


## A ram, lying down, in the way: guardian of the road for two thousand years
## and never yet asked to do anything.
static func _ram(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("stone", SAND * 0.95).box(
		Vector3(-hw, -hh, -0.95), Vector3(hw, -hh + 0.13, 0.95), 0.02, true
	)
	for z: float in [-0.5, 0.45]:
		var y: float = -hh + 0.13
		var k: MeshKit = b.on("stone", SAND, 0.03)
		k.lump(Vector3(hw * 0.28, y + 0.22, z), Vector3(hw * 0.7, 0.27, 0.27), 16, 0.75)
		k.lump(Vector3(hw * 0.55, y + 0.17, z), Vector3(hw * 0.42, 0.22, 0.33), 12, 0.8)
		for side: float in [-0.17, 0.17]:
			k.box(
				Vector3(-hw * 0.98, y, z + side - 0.06),
				Vector3(hw * 0.1, y + 0.1, z + side + 0.06),
				0.03
			)
		k.tube(
			PackedVector3Array(
				[
					Vector3(-hw * 0.02, y + 0.26, z),
					Vector3(-hw * 0.34, y + 0.44, z),
					Vector3(-hw * 0.46, y + 0.52, z)
				]
			),
			0.17,
			11,
			0.8
		)
		k.lump(Vector3(-hw * 0.62, y + 0.5, z), Vector3(0.19, 0.12, 0.115), 12, 0.85)
		k.lump(Vector3(-hw * 0.88, y + 0.46, z), Vector3(0.07, 0.075, 0.085), 9)
		for side: float in [-1.0, 1.0]:
			var horn := PackedVector3Array()
			for i: int in 13:
				var t: float = i / 12.0
				var a: float = lerpf(1.9, -3.4, t)
				var r: float = lerpf(0.15, 0.05, t)
				horn.append(
					Vector3(
						-hw * 0.42 - cos(a) * r, y + 0.52 + sin(a) * r, z + side * (0.1 + 0.07 * t)
					)
				)
			b.on("stone", SAND * 0.9, 0.0).tube(horn, 0.05, 8, 0.35)


# -------------------------------------------------------------------- tombs ---
## The lid is a portrait. He sat for it twice, to be sure.
static func _sarcophagus(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var top: float = -hh + s.y * 0.55
	b.on("stone", SAND * 0.9).box(
		Vector3(-hw, -hh, -0.52), Vector3(hw, -hh + 0.09, 0.56), 0.02, true
	)
	b.on("stone", SAND * 0.97).box(
		Vector3(-hw + 0.04, -hh + 0.09, -0.48), Vector3(hw - 0.04, top, 0.5), 0.015, true
	)
	# Relatives in a row, bringing things. All of them bring the same jar.
	for i: int in 8:
		var x: float = lerpf(-hw + 0.2, hw - 0.18, i / 7.0)
		var y: float = -hh + 0.12
		var robe: Color = [Bazaar.MADDER, Bazaar.TURQUOISE, Bazaar.OCHRE][i % 3]
		b.on("glaze", robe, 0.05).slab(
			PackedVector2Array(
				[
					Vector2(x - 0.055, y),
					Vector2(x + 0.05, y),
					Vector2(x + 0.03, y + 0.17),
					Vector2(x - 0.03, y + 0.17)
				]
			),
			0.5,
			0.512,
			0.003
		)
		b.on("tile").lump(Vector3(x - 0.01, y + 0.205, 0.505), Vector3(0.026, 0.03, 0.01), 7)
		b.on("tile").box(Vector3(x - 0.09, y + 0.12, 0.5), Vector3(x, y + 0.135, 0.512), 0.002)
		b.on("glaze", Bazaar.COBALT).box(
			Vector3(x - 0.115, y + 0.12, 0.5), Vector3(x - 0.08, y + 0.18, 0.514), 0.003
		)
	b.on("gold").box(
		Vector3(-hw + 0.02, top, -0.5), Vector3(hw - 0.02, top + 0.05, 0.53), 0.01, true
	)
	# Feet to the right, head to the left.
	var y2: float = top + 0.05
	var rows: int = 15
	for i: int in rows:
		var t: float = i / float(rows - 1)
		var x: float = lerpf(-hw * 0.38, hw * 0.78, t)
		var fat: float = lerpf(0.34, 0.2, t) + (0.02 if i % 2 == 0 else 0.0)
		(
			b
			. on(
				"gold" if i % 2 == 0 else "glaze", Color.WHITE if i % 2 == 0 else Bazaar.COBALT, 0.0
			)
			. lump(Vector3(x, y2 + 0.06, 0.0), Vector3(hw * 0.055, fat * 0.62, fat), 14, 0.8)
		)
	b.on("gold").lump(Vector3(hw * 0.86, y2 + 0.12, 0), Vector3(0.09, 0.17, 0.2), 12, 0.8)
	var head := Vector3(-hw * 0.62, y2 + 0.13, 0.0)
	b.on("glaze", Bazaar.COBALT).lump(
		head + Vector3(0.02, -0.03, 0), Vector3(0.24, 0.16, 0.3), 14, 0.8
	)
	b.on("gold").lump(head + Vector3(0, 0.06, 0), Vector3(0.17, 0.13, 0.15), 14)
	b.on("gold").lump(head + Vector3(0.01, 0.19, 0.0), Vector3(0.055, 0.05, 0.03), 8)
	b.on("glaze", Bazaar.COBALT).tube(
		PackedVector3Array([head + Vector3(0.14, 0.12, 0), head + Vector3(0.34, 0.16, 0)]), 0.035, 7
	)


static func _gold_cap(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var courses: int = 7
	for i: int in courses:
		var a: float = i / float(courses)
		var c: float = (i + 1.0) / courses
		var w0: float = hw * (1.0 - a)
		var w1: float = maxf(0.012, hw * (1.0 - c))
		var y0: float = lerpf(-hh, hh, a)
		var y1: float = lerpf(-hh, hh, c) - 0.012
		var tone: Color = Color(1.0, 0.94, 0.8) * (0.9 if i % 2 == 0 else 1.04)
		for q: int in 4:
			b.place("gold", Transform3D(Basis(Vector3.UP, q * PI * 0.5), Vector3.ZERO), tone).quad(
				Vector3(-w0, y0, w0), Vector3(w0, y0, w0), Vector3(w1, y1, w1), Vector3(-w1, y1, w1)
			)
	b.move(Transform3D.IDENTITY)
	# His mark: an eye, open, looking for the catch.
	var lean := Transform3D(
		Basis(Vector3(1, 0, 0), -atan2(hw, s.y)), Vector3(0, -hh * 0.35, hw * 0.69)
	)
	b.place("glaze", lean, Bazaar.CREAM).lump(Vector3.ZERO, Vector3(0.3, 0.12, 0.03), 14)
	b.place("glaze", lean, Bazaar.COBALT).lump(Vector3(0, 0, 0.02), Vector3(0.1, 0.1, 0.03), 12)
	b.place("cinder", lean).tube(
		PackedVector3Array(
			[Vector3(-0.32, 0.13, 0.02), Vector3(0, 0.2, 0.02), Vector3(0.32, 0.13, 0.02)]
		),
		0.03,
		6
	)
	b.move(Transform3D.IDENTITY)


# ------------------------------------------------------------------ building ---
## Half the width of a dome that is 1 wide at its foot, `t` of the way up.
static func _onion(t: float) -> float:
	return maxf(0.03, (1.0 + 0.1 * sin(minf(t * 1.6, 1.0) * PI)) * pow(1.0 - pow(t, 2.6), 0.62))


## One of three rings of a glazed dome, told apart by their width.
static func _dome(b: Bundle, s: Vector2) -> void:
	var which: int = 0 if s.x > 6.0 else (1 if s.x > 5.0 else 2)
	var t0: float = [0.0, 0.345, 0.69][which]
	var t1: float = [0.345, 0.69, 1.0][which]
	var foot: float = 3.12
	var rows: int = 5
	for i: int in rows:
		var a: float = lerpf(t0, t1, i / float(rows))
		var c: float = lerpf(t0, t1, (i + 1) / float(rows))
		var y0: float = lerpf(-s.y * 0.5, s.y * 0.5, i / float(rows))
		var y1: float = lerpf(-s.y * 0.5, s.y * 0.5, (i + 1) / float(rows)) - 0.01
		var r0: float = foot * _onion(a)
		var r1: float = foot * _onion(c)
		var n: int = 40
		var row: int = which * rows + i
		for k: int in n:
			# Twisting ribs of lighter tile.
			var stripe: int = (k + row) % 5
			var tone: Color = Bazaar.TURQUOISE
			if stripe == 0:
				tone = Bazaar.CREAM * 0.95
			elif stripe == 2:
				tone = Bazaar.COBALT * 1.15
			var u0: float = TAU * k / n + 0.004
			var u1: float = TAU * (k + 1) / n - 0.004
			var p := func(u: float, r: float, y: float) -> Vector3:
				return Vector3(sin(u) * r, y, cos(u) * r * 0.52)
			b.on("glaze", tone, 0.16).quad(
				p.call(u0, r0, y0), p.call(u1, r0, y0), p.call(u1, r1, y1), p.call(u0, r1, y1)
			)
	if which == 0:
		b.on("stone", SAND).lathe(
			Props.ring(foot * 1.02, -s.y * 0.5 - 0.02, 0.16, 0.05), Vector3.ZERO, 36, 0.54
		)
	# What the inside looks like when it is lying about.
	b.on("plaster", Color(0.7, 0.62, 0.52), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(foot * _onion(t1) * 0.96, s.y * 0.5 - 0.02),
				Vector2(foot * _onion(t0) * 0.96, -s.y * 0.5 + 0.02)
			]
		),
		Vector3.ZERO,
		24,
		0.5
	)


static func _finial(b: Bundle, s: Vector2) -> void:
	var hh: float = s.y * 0.5
	b.on("gold").lathe(
		PackedVector2Array(
			[
				Vector2(0.3, -hh),
				Vector2(0.12, -hh + 0.1),
				Vector2(0.05, -hh + 0.24),
				Vector2(0.15, -hh + 0.36),
				Vector2(0.15, -hh + 0.42),
				Vector2(0.04, -hh + 0.54),
				Vector2(0.03, hh * 0.5)
			]
		),
		Vector3.ZERO,
		14
	)
	_crown(b, Vector3(0.0, hh * 0.62, 0.0), 0.2, "gold", Color.WHITE)


## A flat lid on two arches, the arches being for show.
static func _vault(b: Bundle, s: Vector2, z: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var n: int = maxi(3, roundi(s.x / 0.62))
	for i: int in n:
		var x0: float = lerpf(-hw, hw, i / float(n)) + 0.004
		var x1: float = lerpf(-hw, hw, (i + 1) / float(n)) - 0.004
		b.on("stone", SAND, 0.08).box(
			Vector3(x0, -hh, z.x), Vector3(x1, hh - 0.17, z.y), 0.018, true
		)
	b.on("stone", SAND * 0.96, 0.02).box(
		Vector3(-hw, hh - 0.07, z.x - 0.06), Vector3(hw, hh, z.y + 0.08), 0.02, true
	)
	# A band of glazed tile, with one or two that are not the right one.
	var tiles: int = maxi(4, roundi(s.x / 0.17))
	for i: int in tiles:
		var x0: float = lerpf(-hw, hw, i / float(tiles)) + 0.004
		var x1: float = lerpf(-hw, hw, (i + 1) / float(tiles)) - 0.004
		var tone: Color = Bazaar.TURQUOISE if i % 2 == 0 else Bazaar.COBALT
		if b.rng.randf() < 0.06:
			tone = Bazaar.MADDER
		b.on("glaze", tone, 0.14).box(
			Vector3(x0, hh - 0.17, z.x), Vector3(x1, hh - 0.07, z.y + 0.015), 0.006
		)
	# Pointed arches between the columns.
	var span: float = hw - 0.27
	if span < 0.6:
		return
	var rise: float = minf(0.72, span * 0.62)
	var steps: int = 9
	for side: float in [-1.0, 1.0]:
		var curve := PackedVector2Array()
		for i: int in steps + 1:
			var t: float = i / float(steps)
			curve.append(Vector2(side * span * (1.0 - t), -hh - rise * pow(1.0 - t, 2.2)))
		for i: int in steps:
			var p: Vector2 = curve[i]
			var q: Vector2 = curve[i + 1]
			if -hh - minf(p.y, q.y) < 0.012:
				continue
			var poly := PackedVector2Array([p, q, Vector2(q.x, -hh), Vector2(p.x, -hh)])
			if MeshKit.area(poly) < 0.0:
				poly.reverse()
			for q2: Vector2 in [Vector2(z.y - 0.42, z.y - 0.1), Vector2(z.x + 0.1, z.x + 0.42)]:
				b.on("stone", SAND * 0.98, 0.05).slab(poly, q2.x, q2.y, 0.0, true)


static func _fin(b: Bundle, s: Vector2, z: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("plaster", Color(1.0, 0.95, 0.88), 0.05).box(
		Vector3(-hw, -hh, z.x), Vector3(hw, hh, z.y), 0.05, true
	)
	b.on("stone", SAND).box(
		Vector3(-hw - 0.03, -hh, z.x - 0.03), Vector3(hw + 0.03, -hh + 0.16, z.y + 0.03), 0.02, true
	)
	for y: float in [-hh * 0.45, hh * 0.25, hh * 0.72]:
		b.on("bark", Color(1.2, 1.1, 1.0), 0.1).tube(
			PackedVector3Array(
				[Vector3(0, y, z.x - 0.3), Vector3(b.rng.randf_range(-0.02, 0.02), y, z.y + 0.34)]
			),
			0.05,
			7,
			0.9
		)
