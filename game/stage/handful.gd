# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Handful
extends RefCounted
## Things people were holding when the siege began. The grip is at the
## origin; +y is up and +z ahead (see Person.hold).


static func of(what: String) -> Bundle:
	var b := Bundle.new()
	b.rng.seed = hash(what)
	match what:
		"goblet":
			Props.goblet(b, Vector3(0.0, -0.06, 0.0))
		"polearm":
			_polearm(b)
		"rod":
			_rod(b)
		"tankard":
			_tankard(b)
		"purse":
			_purse(b)
		"ledger":
			_open_book(b, Color(1.2, 0.62, 0.45), 0.17, 0.24)
		"psalter":
			_open_book(b, Color(0.5, 0.42, 0.42), 0.11, 0.17)
		"astrolabe":
			_astrolabe(b)
		"spyglass":
			_spyglass(b)
		"mallet":
			_mallet(b)
		"hammer":
			_hammer(b)
		"hourglass":
			_hourglass(b)
		"bouquet":
			_bouquet(b)
		"broom":
			_broom(b)
		"sceptre":
			_sceptre(b)
		"chisel":
			b.on("steel").tube(
				PackedVector3Array([Vector3(0, -0.04, 0), Vector3(0, -0.2, 0)]), 0.013, 6
			)
			b.on("wood").tube(
				PackedVector3Array([Vector3(0, -0.04, 0), Vector3(0, 0.07, 0)]), 0.017, 7
			)
		"candle":
			b.on("bronze").lathe(
				PackedVector2Array(
					[
						Vector2(0.0, 0.0),
						Vector2(0.06, 0.005),
						Vector2(0.065, 0.02),
						Vector2(0.014, 0.022)
					]
				),
				Vector3(0, -0.02, 0.03),
				14
			)
			# He has never lit it, and he never will.
			b.on("wax", Color(0.95, 0.92, 0.82), 0.0).tube(
				PackedVector3Array([Vector3(0, 0, 0.03), Vector3(0, 0.2, 0.03)]), 0.013, 8
			)
			b.on("cinder").tube(
				PackedVector3Array([Vector3(0, 0.2, 0.03), Vector3(0.004, 0.222, 0.03)]), 0.002, 4
			)
		"handkerchief":
			b.on("linen", Color(1.0, 0.99, 0.95), 0.0).lump(
				Vector3(0, -0.02, 0.05), Vector3(0.05, 0.045, 0.06), 9, 0.5
			)
			for k: int in 4:
				b.on("linen", Color(1.0, 0.99, 0.95), 0.05).tube(
					PackedVector3Array(
						[
							Vector3(0.0, -0.03, 0.05),
							Vector3(-0.04 + 0.03 * k, -0.12, 0.06 + 0.01 * (k % 2)),
							Vector3(-0.05 + 0.035 * k, -0.2 - 0.02 * (k % 2), 0.05)
						]
					),
					0.018,
					6,
					0.8
				)
		"rag":
			b.on("linen", Bazaar.MADDER).lump(
				Vector3(0, -0.03, 0.05), Vector3(0.07, 0.05, 0.1), 9, 0.6
			)
			b.on("linen", Bazaar.MADDER * 0.85).lump(
				Vector3(0.02, -0.12, 0.05), Vector3(0.045, 0.1, 0.03), 8, 0.6
			)
	return b


static func _broom(b: Bundle) -> void:
	b.on("wood").tube(PackedVector3Array([Vector3(0, -0.55, 0), Vector3(0, 0.72, 0)]), 0.014, 7)
	for i: int in 34:
		var a: float = b.rng.randf() * TAU
		var r: float = b.rng.randf_range(0.03, 0.1)
		b.on("thatch", Color(0.95, 0.85, 0.6), 0.2).tube(
			PackedVector3Array(
				[
					Vector3(cos(a) * 0.016, 0.62, sin(a) * 0.016),
					Vector3(cos(a) * r, 1.0 + b.rng.randf() * 0.08, sin(a) * r)
				]
			),
			0.007,
			4
		)
	b.on("rope").lathe(Props.ring(0.026, 0.68, 0.06, 0.006), Vector3.ZERO, 10)


## A crook, for a man with nothing to herd.
static func _sceptre(b: Bundle) -> void:
	var p := PackedVector3Array([Vector3(0, -0.34, 0), Vector3(0, 0.42, 0)])
	for i: int in 9:
		var a: float = PI - PI * 1.25 * i / 8.0
		p.append(Vector3(0, 0.44 + sin(a) * 0.09, 0.09 + cos(a) * 0.09))
	b.on("gold").tube(p, 0.017, 8)
	for i: int in 6:
		b.on("glaze", Bazaar.COBALT).lathe(
			Props.ring(0.019, -0.26 + i * 0.12, 0.05, 0.004), Vector3.ZERO, 9
		)


static func _polearm(b: Bundle) -> void:
	b.on("wood").tube(PackedVector3Array([Vector3(0, -0.92, 0), Vector3(0, 1.12, 0)]), 0.016, 8)
	b.on("steel").lump(Vector3(0, 1.24, 0), Vector3(0.032, 0.17, 0.011), 8)
	b.on("steel").lump(Vector3(0, 1.1, 0), Vector3(0.021, 0.05, 0.021), 8)


static func _rod(b: Bundle) -> void:
	b.on("wood").tube(
		PackedVector3Array([Vector3(0, -0.12, -0.2), Vector3(0, 0.34, 0.9), Vector3(0, 0.42, 1.8)]),
		0.016,
		7,
		0.4
	)
	b.on("rope").tube(PackedVector3Array([Vector3(0, 0.42, 1.8), Vector3(0, -1.6, 1.85)]), 0.005, 4)
	b.on("linen", Props.CRIMSON).lump(Vector3(0, -1.62, 1.85), Vector3.ONE * 0.04, 8)


static func _tankard(b: Bundle) -> void:
	b.on("oak", Color(1.1, 1.05, 1.0)).lathe(
		PackedVector2Array(
			[
				Vector2(0.075, -0.09),
				Vector2(0.066, 0.02),
				Vector2(0.062, 0.12),
				Vector2(0.054, 0.12),
				Vector2(0.054, 0.09)
			]
		),
		Vector3(0, 0, 0.075),
		12
	)
	for y: float in [-0.07, 0.07]:
		b.on("steel").lathe(Props.ring(0.069 - y * 0.06, y, 0.022, 0.004), Vector3(0, 0, 0.075), 14)
	b.on("oak").tube(
		PackedVector3Array(
			[
				Vector3(0, 0.07, 0.02),
				Vector3(0, 0.06, -0.02),
				Vector3(0, -0.05, -0.02),
				Vector3(0, -0.06, 0.01)
			]
		),
		0.012,
		7
	)
	for k: int in 7:
		var a: float = k * 2.4
		b.on("foam", Color(1.5, 1.45, 1.3)).lump(
			Vector3(cos(a) * 0.03, 0.125 + 0.008 * (k % 2), 0.075 + sin(a) * 0.03),
			Vector3(0.026, 0.02, 0.026),
			8
		)


static func _purse(b: Bundle) -> void:
	b.on("leather", Color(1.5, 1.15, 0.9)).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.2),
				Vector2(0.07, -0.18),
				Vector2(0.09, -0.12),
				Vector2(0.06, -0.05),
				Vector2(0.022, -0.02),
				Vector2(0.04, 0.03)
			]
		),
		Vector3.ZERO,
		14
	)
	b.on("rope").lathe(Props.ring(0.022, -0.03, 0.02, 0.006), Vector3.ZERO, 10)
	Furniture.coins(b, Vector3(0.0, 0.03, 0.0), 3, 0.02)


static func _open_book(b: Bundle, cover: Color, wide: float, tall: float) -> void:
	# Held open on the forearm, tipped towards its reader.
	for side: float in [-1.0, 1.0]:
		var page := Transform3D(
			Basis(Vector3(1, 0, 0), 0.75) * Basis(Vector3(0, 0, 1), side * 0.16),
			Vector3(side * wide * 0.5, 0.05, 0.05)
		)
		b.place("leather", page, cover).box(
			Vector3(-wide * 0.52, -0.012, -tall * 0.5),
			Vector3(wide * 0.52, 0.0, tall * 0.5),
			0.003,
			true
		)
		b.place("linen", page, Furniture.PAPER).box(
			Vector3(-wide * 0.48, 0.0, -tall * 0.47),
			Vector3(wide * 0.48, 0.022, tall * 0.47),
			0.005,
			true
		)
		for k: int in 7:
			b.place("cinder", page).box(
				Vector3(-wide * 0.36, 0.0215, -tall * 0.36 + k * tall * 0.11),
				Vector3(
					wide * (0.36 - 0.14 * (k % 3)), 0.0235, -tall * 0.36 + k * tall * 0.11 + 0.005
				),
				0.001
			)
	b.move(Transform3D.IDENTITY)


## Three brass draws, up to the eye and a little to one side of it.
static func _spyglass(b: Bundle) -> void:
	var from := Vector3(0.0, 0.03, -0.1)
	var along: Vector3 = Vector3(0.0, 0.16, 1.0).normalized()
	for k: int in 3:
		var a: Vector3 = from + along * (0.13 * k)
		var r: float = 0.017 + 0.007 * k
		var draw: String = "leather" if k == 2 else "bronze"
		b.on(draw).tube(PackedVector3Array([a, a + along * 0.14]), r, 14)
		b.on("gold").tube(
			PackedVector3Array([a + along * 0.125, a + along * 0.143]), r + 0.0035, 14
		)
	var far: Vector3 = from + along * 0.4
	b.on("glass").tube(PackedVector3Array([far, far + along * 0.004]), 0.028, 14)


static func _astrolabe(b: Bundle) -> void:
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, -0.13, 0.03))
	b.place("gold", face).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.008),
				Vector2(0.1, -0.008),
				Vector2(0.106, 0.0),
				Vector2(0.1, 0.012),
				Vector2(0.084, 0.012),
				Vector2(0.082, 0.004),
				Vector2(0.0, 0.004)
			]
		),
		Vector3.ZERO,
		30
	)
	b.move(Transform3D.IDENTITY)
	for a: float in [0.5, 2.1]:
		b.place("bronze", Transform3D(Basis(Vector3(0, 0, 1), a), Vector3(0, -0.13, 0.04))).box(
			Vector3(-0.08, -0.006, 0.0), Vector3(0.08, 0.006, 0.006), 0.002, true
		)
	b.move(Transform3D.IDENTITY)
	b.on("gold").tube(
		PackedVector3Array(
			[Vector3(-0.012, -0.03, 0.03), Vector3(0, 0.02, 0.02), Vector3(0.012, -0.03, 0.03)]
		),
		0.005,
		6
	)


static func _mallet(b: Bundle) -> void:
	b.on("wood").tube(PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.26, 0)]), 0.016, 8)
	b.on("oak").lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.2),
				Vector2(0.055, 0.2),
				Vector2(0.068, 0.33),
				Vector2(0.055, 0.345),
				Vector2(0.0, 0.345)
			]
		),
		Vector3.ZERO,
		12
	)


## It was turned over when they laid the foundation stone.
static func _hourglass(b: Bundle) -> void:
	for y: float in [-0.13, 0.13]:
		b.on("wood").lathe(
			PackedVector2Array(
				[
					Vector2(0.0, y - 0.012),
					Vector2(0.07, y - 0.012),
					Vector2(0.07, y + 0.012),
					Vector2(0.0, y + 0.012)
				]
			),
			Vector3(0, 0, 0.04),
			14
		)
	for k: int in 3:
		var a: float = TAU * k / 3.0
		b.on("wood").tube(
			PackedVector3Array(
				[
					Vector3(cos(a) * 0.058, -0.12, 0.04 + sin(a) * 0.058),
					Vector3(cos(a) * 0.058, 0.12, 0.04 + sin(a) * 0.058)
				]
			),
			0.006,
			6
		)
	b.on("glaze", Color(1.5, 1.6, 1.6)).lathe(
		PackedVector2Array(
			[
				Vector2(0.044, -0.118),
				Vector2(0.044, -0.07),
				Vector2(0.006, 0.0),
				Vector2(0.044, 0.07),
				Vector2(0.044, 0.118)
			]
		),
		Vector3(0, 0, 0.04),
		14
	)


static func _bouquet(b: Bundle) -> void:
	b.on("linen", Props.CREAM).lathe(
		PackedVector2Array([Vector2(0.012, -0.1), Vector2(0.02, 0.0), Vector2(0.05, 0.08)]),
		Vector3.ZERO,
		10
	)
	for k: int in 26:
		var a: float = k * 2.4
		var r: float = 0.085 * sqrt(k / 26.0)
		var c: Color = [Color(1.4, 1.35, 1.25), Color(1.3, 0.5, 0.5), Color(0.5, 0.65, 0.35)][k % 3]
		b.on("linen", c).lump(
			Vector3(cos(a) * r, 0.13 - r * 0.6, sin(a) * r), Vector3(0.024, 0.02, 0.024), 7
		)


static func _hammer(b: Bundle) -> void:
	b.on("wood", Color(0.8, 0.62, 0.46)).tube(
		PackedVector3Array([Vector3(0, -0.1, 0), Vector3(0, 0.36, 0)]), 0.016, 7
	)
	b.on("steel", Color(0.8, 0.76, 0.74)).box(
		Vector3(-0.08, 0.31, -0.035), Vector3(0.07, 0.39, 0.035), 0.012, true
	)
