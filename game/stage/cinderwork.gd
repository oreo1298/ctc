# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Cinderwork
extends RefCounted
## What they build with in Cinderreach, and what they build: glass, iron,
## bronze, dough, and a dragon (docs/DESIGN.md §2).

const KNOWN: Array[String] = [
	"glass_wall",
	"glass_floor",
	"stones",
	"dough",
	"oven",
	"lodestone",
	"anvil",
	"great_anvil",
	"pan",
	"breastplate",
	"horseshoe",
	"hammer",
	"crucible",
	"molten",
	"mould",
	"great_beam",
	"corbel",
	"fire_pump",
	"water_tank",
	"blast_wall",
	"keg",
	"cart",
	"claw",
	"dragon_leg",
	"rib",
	"scale",
	"spike",
	"neck",
	"howdah",
	"dragon_head",
	"tail",
	"bellows",
]
const GREEN := Color(0.86, 1.0, 0.92)
const SOOT := Color(0.55, 0.5, 0.47)
## Red lead, which is what one paints a fire engine with, and has been since.
const LEAD := Color(0.66, 0.13, 0.08)
const COPPER := Color(1.25, 0.8, 0.58)


static func knows(style: String) -> bool:
	return style in KNOWN


static func build(b: Bundle, spec: Dictionary, o: PackedVector2Array, z: Vector2) -> void:
	var s: Vector2 = spec["size"]
	match str(spec["style"]):
		"glass_wall":
			_glass_wall(b, s)
		"glass_floor":
			_glass_floor(b, s)
		"stones":
			_stones(b, s)
		"dough":
			_dough(b, s)
		"oven":
			_oven(b, s)
		"lodestone":
			_lodestone(b, s)
		"anvil":
			_anvil(b, s)
		"great_anvil":
			_great_anvil(b, s)
		"pan":
			_pan(b, s)
		"breastplate":
			_breastplate(b, s)
		"horseshoe":
			_horseshoe(b, s)
		"hammer":
			_hammer(b, s)
		"crucible":
			_crucible(b, s)
		"molten":
			b.on("molten").lump(Vector3.ZERO, Vector3(s.x * 0.62, s.y * 0.56, s.x * 0.75), 9)
		"mould":
			_mould(b, s)
		"great_beam":
			_great_beam(b, s)
		"corbel":
			_corbel(b, s, z)
		"fire_pump":
			_fire_pump(b, s)
		"water_tank":
			_water_tank(b, s)
		"blast_wall":
			_blast_wall(b, s)
		"keg":
			Props._cask(b, s, true)
		"cart":
			_cart(b, s)
		_:
			Tinwork.build(b, spec, o)


# ----------------------------------------------------------------- glass ---
## Seen from the end a sheet of glass is a green line, so the iron that holds
## it does most of the work of being there.
static func _glass_wall(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	for y: float in [-h, h - 0.07]:
		b.on("iron", SOOT * 1.3).box(Vector3(-w, y, -1.15), Vector3(w, y + 0.07, 1.15), 0.015, true)
	b.on("pane", GREEN).box(
		Vector3(-w * 0.42, -h + 0.06, -1.1), Vector3(w * 0.42, h - 0.06, 1.1), 0.02, true
	)
	# Glazing bars: two uprights at the ends, one between, and a rail.
	for z: float in [-1.12, 0.0, 1.12]:
		b.on("iron", SOOT * 1.4).box(
			Vector3(-w * 0.62, -h, z - 0.028), Vector3(w * 0.62, h, z + 0.028), 0.01, true
		)
	for k: int in range(1, maxi(2, roundi(s.y / 0.85))):
		var y: float = lerpf(-h, h, k / float(maxi(2, roundi(s.y / 0.85))))
		b.on("iron", SOOT * 1.4).box(
			Vector3(-w * 0.56, y - 0.018, -1.13), Vector3(w * 0.56, y + 0.018, 1.13), 0.008, true
		)
	# Scrolls in the corners, because Aunt Dilys has standards.
	for sy: float in [-1.0, 1.0]:
		var curl := PackedVector3Array()
		for i: int in 12:
			var a: float = i / 11.0 * 4.6
			var r: float = 0.17 * (1.0 - i / 13.0)
			curl.append(Vector3(w * 0.5, sy * (h - 0.26 - sin(a) * r), 1.12 - 0.2 - cos(a) * r))
		b.on("iron", SOOT * 1.4).tube(curl, 0.012, 5)


static func _glass_floor(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("pane", GREEN).box(Vector3(-w, -h * 0.2, -1.12), Vector3(w, h, 1.12), 0.03, true)
	var n: int = maxi(2, roundi(s.x / 0.8))
	for k: int in n + 1:
		var x: float = lerpf(-w + 0.025, w - 0.025, k / float(n))
		b.on("iron", SOOT * 1.3).box(
			Vector3(x - 0.02, -h, -1.13), Vector3(x + 0.02, h * 0.3, 1.14), 0.008, true
		)
	for z: float in [-1.1, 1.1]:
		b.on("iron", SOOT * 1.5).box(
			Vector3(-w, -h, z - 0.03), Vector3(w, h * 0.35, z + 0.03), 0.01, true
		)


## For throwing. He keeps them sorted by relative.
static func _stones(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5
	# A log basket, long since given up to it.
	for k: int in 14:
		var a: float = TAU * k / 14.0
		var out := Vector3(cos(a) * w * 0.8, 0, sin(a) * 0.36)
		b.on("rope", Color(0.8, 0.66, 0.5), 0.15).tube(
			PackedVector3Array([out * 0.9 + Vector3(0, -h, 0), out + Vector3(0, h * 0.1, 0)]),
			0.02,
			5
		)
	for y: float in [-0.75, -0.4, 0.0]:
		var hoop := PackedVector3Array()
		for i: int in 19:
			var a: float = TAU * i / 18.0
			var r: float = lerpf(0.92, 1.0, (y + 0.8) / 0.8)
			hoop.append(Vector3(cos(a) * w * 0.84 * r, y * h, sin(a) * 0.39 * r))
		b.on("rope", Color(0.7, 0.58, 0.44), 0.1).tube(hoop, 0.028, 6)
	for k: int in 22:
		var up: float = float(k) / 22.0
		var a: float = k * 2.4
		var r: float = (1.0 - up * 0.75) * 0.78
		var at := Vector3(cos(a) * w * r, lerpf(-h * 0.3, h * 0.82, up), sin(a) * 0.34 * r)
		var v: float = b.rng.randf_range(0.62, 1.1)
		b.on("stone", Color(v, v * 0.98, v * 0.95)).rock(at, b.rng.randf_range(0.1, 0.16), b.rng, 9)


# ----------------------------------------------------------------- bread ---
## Since Monday. Somebody has laid a tea towel over it, as one should.
static func _dough(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var k: MeshKit = b.on("dough", Color.WHITE, 0.0)
	k.blob(Vector3(0, h - 1.55, 0.05), Vector3(w * 1.06, 1.6, 1.32), 2.8, 0.05, 5, 26)
	k.box(Vector3(-w, -h, -1.1), Vector3(w, h - 1.3, 1.1), 0.1, true)
	# It has been over the edge once or twice already.
	for q: Array in [
		[-0.62, -0.42, 0.62], [0.05, -0.3, 0.8], [0.66, -0.5, 0.6], [-0.2, -0.85, 0.7]
	]:
		b.on("dough", Color.WHITE, 0.0).blob(
			Vector3(w * float(q[0]), h + float(q[1]), 0.75),
			Vector3(0.62, 0.42, 0.55) * float(q[2]),
			2.2,
			0.06,
			int(absf(float(q[0])) * 100.0),
			12
		)
	# The towel, with a blue stripe, draped over the top.
	var rows: int = 9
	var cols: int = 12
	for i: int in cols:
		for stripe: bool in [i in [1, 2, 9, 10]]:
			var rings: Array[PackedVector3Array] = []
			for j: int in rows + 1:
				var v: float = j / float(rows)
				var row := PackedVector3Array()
				for e: int in 2:
					var u: float = (i + e) / float(cols)
					var x: float = lerpf(-0.62, 0.95, u) * w
					var z: float = lerpf(-0.9, 1.5, v)
					var fall: float = (
						pow(absf(x / w), 2.6) * 0.34 + pow(maxf(0.0, z / 1.3), 3.0) * 0.52
					)
					var fold: float = sin(u * 21.0 + v * 2.0) * 0.022 * (0.4 + v)
					row.append(Vector3(x + z * 0.08, h + 0.085 - fall + fold, minf(z, 1.42)))
				rings.append(row)
			var c := Color(0.32, 0.4, 0.62) if stripe else Color(1.0, 0.98, 0.92)
			b.on("linen", c, 0.02).skin(rings, false)


static func _oven(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("stone", Color(0.9, 0.86, 0.8)).box(
		Vector3(-w, -h, -0.7), Vector3(w, -h + 0.24, 0.72), 0.03, true
	)
	# A dome of brick, black round the mouth.
	var dome: Array[PackedVector3Array] = []
	for i: int in 8:
		var a: float = PI * 0.5 * i / 7.0
		var ring := PackedVector3Array()
		for k: int in 18:
			var t: float = TAU * k / 18.0
			var p := Vector2(cos(t), sin(t))
			ring.append(
				Vector3(
					p.x * w * 0.98 * cos(a), -h + 0.24 + (s.y - 0.26) * sin(a), p.y * 0.66 * cos(a)
				)
			)
		ring.reverse()
		dome.append(ring)
	b.on("brick", Color(0.95, 0.85, 0.78)).skin(dome)
	var mouth: float = w * 0.5
	for k: int in 9:
		var a: float = PI * k / 8.0
		var at := Vector3(cos(a) * mouth, -h + 0.42 + sin(a) * mouth * 0.95, 0.56)
		b.place("brick", Transform3D(Basis(Vector3(0, 0, 1), a - PI * 0.5), at), SOOT * 1.1).box(
			Vector3(-0.06, -0.05, -0.2), Vector3(0.06, 0.09, 0.14), 0.012, true
		)
	b.move(Transform3D.IDENTITY)
	b.on("cinder").box(
		Vector3(-mouth, -h + 0.26, 0.5), Vector3(mouth, -h + 0.42 + mouth * 0.7, 0.6), 0.02
	)
	b.on("molten", Color.WHITE, 0.0).lump(
		Vector3(0, -h + 0.36, 0.6), Vector3(mouth * 0.75, 0.11, 0.06), 9
	)
	Props.flame(b, Vector3(-mouth * 0.3, -h + 0.4, 0.6), 2.2)
	Props.flame(b, Vector3(mouth * 0.35, -h + 0.38, 0.6), 1.7)
	b.on("iron").box(
		Vector3(-mouth - 0.12, -h + 0.24, 0.58), Vector3(mouth + 0.12, -h + 0.29, 0.8), 0.01, true
	)
	# Yesterday's, on top, keeping warm.
	for k: int in 3:
		loaf(b, Vector3((k - 1) * 0.36, h - 0.04 - absf(k - 1.0) * 0.12, 0.12), 0.17, k)


static func loaf(b: Bundle, at: Vector3, r: float, n: int) -> void:
	b.on("crust", Color.WHITE, 0.16).lump(at, Vector3(r, r * 0.62, r * 0.8), 11, 1.0)
	for k: int in 3:
		var x: float = at.x + (k - 1) * r * 0.42
		(
			b
			. on("crust", Color(1.5, 1.45, 1.3), 0.05)
			. tube(
				PackedVector3Array(
					[
						Vector3(x - r * 0.1, at.y + r * 0.42, at.z + r * 0.55),
						Vector3(x + r * 0.04, at.y + r * 0.6, at.z + r * (0.06 + n * 0.02)),
					]
				),
				r * 0.07,
				5
			)
		)


# ------------------------------------------------------------------ iron ---
## Black, and hairy with filings all the way round.
static func _lodestone(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("cinder", Color(3.0, 3.1, 3.6), 0.0).blob(
		Vector3.ZERO, Vector3(w * 1.02, h * 1.02, 0.95), 3.4, 0.12, 31, 22
	)
	for k: int in 340:
		var a: float = b.rng.randf() * TAU
		var lift: float = b.rng.randf_range(-0.75, 0.9)
		var flat: float = sqrt(maxf(0.0, 1.0 - lift * lift))
		var n := Vector3(cos(a) * flat, sin(a) * flat, lift)
		# On the skin of a rounded box, near enough.
		var m: float = maxf(absf(n.x), maxf(absf(n.y), absf(n.z)))
		var q: Vector3 = n / lerpf(1.0, m, 0.62)
		var at := Vector3(q.x * w, q.y * h, q.z * 0.95) * 0.97
		# They stand on end at the poles and lie down in the middle.
		var along := Vector3(signf(n.x) * (0.3 + absf(n.x)), n.y * 0.7, n.z * 0.8).normalized()
		var tall: float = b.rng.randf_range(0.06, 0.19) * (0.5 + absf(n.x))
		b.on("steel", Color(0.75, 0.75, 0.8), 0.4).tube(
			PackedVector3Array([at, at + along * tall]), 0.012, 3, 0.2
		)
	# An iron cradle, which has not been needed for years.
	for x: float in [-w * 0.36, w * 0.36]:
		var hoop: PackedVector2Array = MeshKit.rect(-0.07, -h - 0.06, 0.07, h + 0.06)
		b.place("iron", Transform3D(Basis.IDENTITY, Vector3(x, 0, 0)), Color(1.2, 1.15, 1.1)).slab(
			hoop, 0.9, 1.02, 0.015, true
		)
		for sy: float in [-1.0, 1.0]:
			b.on("iron", Color(1.2, 1.15, 1.1)).box(
				Vector3(-0.07, sy * (h + 0.03) - 0.035, -0.95),
				Vector3(0.07, sy * (h + 0.03) + 0.035, 1.02),
				0.012,
				true
			)
		b.on("iron", Color(1.3, 1.25, 1.2)).lathe(
			Props.ring(0.1, h + 0.05, 0.09, 0.02), Vector3.ZERO, 12
		)
	b.move(Transform3D.IDENTITY)


## Beak to the left, heel to the right, and forty years of dents.
static func _anvil_shape(s: Vector2) -> PackedVector2Array:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	return PackedVector2Array(
		[
			Vector2(-w * 0.62, -h),
			Vector2(w * 0.66, -h),
			Vector2(w * 0.6, -h * 0.72),
			Vector2(w * 0.26, -h * 0.4),
			Vector2(w * 0.24, h * 0.1),
			Vector2(w * 0.95, h * 0.42),
			Vector2(w, h),
			Vector2(-w * 0.4, h),
			Vector2(-w, h * 0.8),
			Vector2(-w * 0.5, h * 0.34),
			Vector2(-w * 0.22, h * 0.1),
			Vector2(-w * 0.24, -h * 0.4),
			Vector2(-w * 0.56, -h * 0.72)
		]
	)


## An outline that is not convex, as slabs between two heights.
static func _cast(b: Bundle, surface: String, o: PackedVector2Array, z: float, tint: Color) -> void:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(o)
	for i: int in range(0, tris.size(), 3):
		var t := PackedVector2Array([o[tris[i]], o[tris[i + 1]], o[tris[i + 2]]])
		if MeshKit.area(t) < 0.0:
			t.reverse()
		b.on(surface, tint, 0.0).slab(t, -z, z, 0.0, true)


static func _anvil(b: Bundle, s: Vector2) -> void:
	_cast(b, "iron", _anvil_shape(s), 0.17, Color(1.5, 1.45, 1.4))
	b.on("steel", Color(0.9, 0.9, 0.92)).box(
		Vector3(-s.x * 0.2, s.y * 0.5 - 0.035, -0.18),
		Vector3(s.x * 0.5, s.y * 0.5, 0.18),
		0.012,
		true
	)
	b.on("iron", Color(1.2, 1.15, 1.1)).box(
		Vector3(-s.x * 0.33, -s.y * 0.5, -0.26), Vector3(s.x * 0.35, -s.y * 0.36, 0.26), 0.03, true
	)


## The one that matters.
static func _great_anvil(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", Color(0.7, 0.62, 0.55)).box(
		Vector3(-w, -h, -0.8), Vector3(w, -h + 0.2, 0.8), 0.04, true
	)
	for x: float in [-w * 0.8, w * 0.8]:
		b.on("iron").box(
			Vector3(x - 0.05, -h - 0.004, -0.82), Vector3(x + 0.05, -h + 0.215, 0.82), 0.01, true
		)
	var block: PackedVector2Array = PackedVector2Array(
		[
			Vector2(-w * 0.7, -h + 0.2),
			Vector2(w * 0.7, -h + 0.2),
			Vector2(w * 0.52, -h + 0.42),
			Vector2(w * 0.52, h - 0.22),
			Vector2(w * 0.92, h - 0.1),
			Vector2(w * 0.92, h),
			Vector2(-w * 0.92, h),
			Vector2(-w * 0.92, h - 0.1),
			Vector2(-w * 0.52, h - 0.22),
			Vector2(-w * 0.52, -h + 0.42)
		]
	)
	_cast(b, "iron", block, 0.6, Color(1.3, 1.25, 1.2))
	# Polished by a blow every five seconds since before the King was king.
	b.on("steel", Color(1.15, 1.13, 1.1)).lump(
		Vector3(0, h - 0.02, 0), Vector3(w * 0.7, 0.035, 0.5), 14
	)
	b.on("bronze").box(Vector3(-0.2, -0.12, 0.6), Vector3(0.2, 0.08, 0.63), 0.01)


static func _pan(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var xf := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	b.place("bronze", xf, COPPER).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.06),
				Vector2(r * 0.86, -0.06),
				Vector2(r, 0.1),
				Vector2(r * 0.93, 0.1),
				Vector2(r * 0.8, -0.03),
				Vector2(0.0, -0.03)
			]
		),
		Vector3.ZERO,
		20
	)
	b.move(Transform3D.IDENTITY)
	b.on("iron").tube(
		PackedVector3Array([Vector3(r * 0.7, r * 0.7, 0), Vector3(r * 1.35, r * 1.35, 0.02)]),
		0.03,
		6
	)


## The King's third best. He had wondered.
static func _breastplate(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var rings: Array[PackedVector3Array] = []
	for j: int in 9:
		var t: float = j / 8.0
		var y: float = lerpf(-h, h * 0.86, t)
		var wide: float = w * (0.74 + 0.26 * sin(t * 2.6)) * (1.0 if t < 0.85 else 0.86)
		var row := PackedVector3Array()
		for i: int in 11:
			var u: float = lerpf(-1.0, 1.0, i / 10.0)
			var ridge: float = 0.05 * (1.0 - absf(u))
			row.append(
				Vector3(
					u * wide, y - 0.1 * absf(u) * t, 0.3 * sqrt(1.0 - u * u * 0.93) + ridge - 0.1
				)
			)
		rings.append(row)
	b.on("steel", Color(0.95, 0.95, 1.0)).skin(rings, false)
	for y: float in [-0.7, -0.35]:
		var strip := PackedVector3Array()
		for i: int in 9:
			var u: float = lerpf(-0.95, 0.95, i / 8.0)
			strip.append(Vector3(u * w * 0.92, y * h, 0.3 * sqrt(1.0 - u * u * 0.93) - 0.06))
		b.on("steel", Color(0.7, 0.7, 0.75)).tube(strip, 0.018, 5)
	b.on("gold").lump(Vector3(0, h * 0.35, 0.25), Vector3(0.09, 0.09, 0.03), 10)


static func _horseshoe(b: Bundle, s: Vector2) -> void:
	var r: float = minf(s.x, s.y) * 0.5
	var long: float = maxf(s.x, s.y) - r
	var arc := PackedVector3Array()
	for i: int in 13:
		var a: float = lerpf(-0.5, PI + 0.5, i / 12.0)
		arc.append(Vector3(cos(a) * r * 0.82, sin(a) * r * 0.82 + long * 0.25, 0.0))
	if s.x > s.y:
		b.move(Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5), Vector3.ZERO))
	var turn := Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 if s.x > s.y else 0.0), Vector3.ZERO)
	b.place("iron", turn, Color(1.6, 1.5, 1.4)).tube(arc, 0.05, 6)
	b.move(Transform3D.IDENTITY)


## The size of a cow. It has been measured against the cow.
static func _hammer(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("iron", Color(1.25, 1.2, 1.15), 0.0).box(
		Vector3(-w, -h + 0.16, -0.7), Vector3(w, h - 0.3, 0.7), 0.09, true
	)
	b.on("steel", Color(0.9, 0.88, 0.86)).box(
		Vector3(-w * 0.9, -h, -0.62), Vector3(w * 0.9, -h + 0.18, 0.62), 0.05, true
	)
	b.on("iron").box(Vector3(-w * 0.72, h - 0.32, -0.5), Vector3(w * 0.72, h, 0.5), 0.05, true)
	for x: float in [-w * 0.62, w * 0.62]:
		b.on("iron", Color(1.5, 1.4, 1.3)).box(
			Vector3(x - 0.07, -h + 0.14, -0.73), Vector3(x + 0.07, h - 0.28, 0.73), 0.015, true
		)
		for y: float in [-0.28, 0.0, 0.26]:
			b.on("iron", Color(1.8, 1.7, 1.6)).lump(Vector3(x, y, 0.73), Vector3.ONE * 0.045, 7)
	# The shaft it runs on goes up and out of the picture.
	b.on("oak", Color(0.75, 0.66, 0.58)).box(
		Vector3(-0.17, h, -0.17), Vector3(0.17, h + 7.5, 0.17), 0.03, true
	)
	for y: float in [1.2, 2.9, 4.6, 6.3]:
		b.on("iron").box(Vector3(-0.2, h + y, -0.2), Vector3(0.2, h + y + 0.12, 0.2), 0.01, true)
	# Her name, in brass: ANGHARAD'S BABY would not fit.
	b.on("bronze", Color(1.3, 1.2, 1.0)).box(
		Vector3(-0.36, -0.13, 0.7), Vector3(0.36, 0.17, 0.725), 0.01
	)


# ---------------------------------------------------------------- bronze ---
static func _crucible(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("cinder", Color(1.9, 1.7, 1.5), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -h),
				Vector2(r * 0.55, -h),
				Vector2(r * 0.82, -h * 0.62),
				Vector2(r * 0.94, -h * 0.05),
				Vector2(r * 0.96, h * 0.7),
				Vector2(r, h),
				Vector2(r * 0.86, h),
				Vector2(r * 0.84, h * 0.66)
			]
		),
		Vector3.ZERO,
		26
	)
	b.on("molten", Color.WHITE, 0.0).lathe(
		PackedVector2Array([Vector2(r * 0.86, h * 0.72), Vector2(0.0, h * 0.76)]), Vector3.ZERO, 22
	)
	for y: float in [-0.1, 0.55]:
		b.on("iron", Color(1.3, 1.2, 1.1)).lathe(
			Props.ring(r * 0.95, y * h, 0.09, 0.02), Vector3.ZERO, 26
		)
	# It has dribbled before.
	for k: int in 5:
		var a: float = 0.4 + k * 0.55
		var out := Vector3(cos(a), 0, sin(a)) * r * 0.99
		(
			b
			. on("molten", Color(0.75, 0.7, 0.7), 0.0)
			. tube(
				PackedVector3Array(
					[
						out + Vector3(0, h, 0),
						out * 1.01 + Vector3(0, h * (0.4 - 0.25 * (k % 3)), 0),
					]
				),
				0.026,
				5,
				0.5
			)
		)
	for sx: float in [-1.0, 1.0]:
		b.on("iron", Color(1.4, 1.3, 1.2)).lump(
			Vector3(sx * r * 0.92, h * 0.62, 0), Vector3(0.12, 0.12, 0.14), 9
		)


## Tomorrow's bell, today, in clay.
static func _mould(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("plaster", Color(0.62, 0.44, 0.32)).lathe(
		PackedVector2Array(
			[
				Vector2(r, -h),
				Vector2(r * 0.98, -h + 0.12),
				Vector2(r * 0.8, -h + 0.3),
				Vector2(r * 0.66, 0.05),
				Vector2(r * 0.58, h - 0.22),
				Vector2(r * 0.3, h - 0.08),
				Vector2(r * 0.2, h),
				Vector2(0.0, h)
			]
		),
		Vector3.ZERO,
		22
	)
	for q: Array in [[-0.72, 0.92], [-0.25, 0.71], [0.45, 0.62]]:
		b.on("iron").lathe(
			Props.ring(r * float(q[1]) + 0.005, h * float(q[0]), 0.05, 0.012), Vector3.ZERO, 22
		)
	b.on("oak").box(Vector3(-r, -h, -0.5), Vector3(r, -h + 0.07, 0.62), 0.01, true)


static func _great_beam(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	for z: float in [-0.42, 0.42]:
		var k: MeshKit = b.on("oak", Color(0.8, 0.72, 0.64), 0.08)
		k.box(Vector3(-w, -h, z - 0.27), Vector3(w, h, z + 0.27), 0.05, true)
	var n: int = maxi(2, roundi(s.x / 2.2))
	for i: int in n + 1:
		var x: float = lerpf(-w + 0.22, w - 0.22, i / float(n))
		b.on("iron").box(
			Vector3(x - 0.06, -h - 0.02, -0.72), Vector3(x + 0.06, h + 0.02, 0.72), 0.012, true
		)
		for y: float in [-h * 0.5, h * 0.5]:
			b.on("iron", Color(1.4, 1.35, 1.3)).lump(Vector3(x, y, 0.72), Vector3.ONE * 0.035, 6)


## A ledge for a floor to lie on. The floor is not fastened to it.
static func _corbel(b: Bundle, s: Vector2, z: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("stone", Color(0.92, 0.88, 0.82), 0.05).box(
		Vector3(-w, -h, z.x), Vector3(w, h, z.y + 0.05), 0.03, true
	)


# ----------------------------------------------------------------- water ---
## Two handles, one long lever, a brass dome, and a hose that goes indoors.
static func _fire_pump(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", LEAD * 1.5, 0.03).box(
		Vector3(-w, -h + 0.22, -0.42), Vector3(w, -h + 0.68, 0.42), 0.03, true
	)
	b.on("gold", Color(1.0, 0.92, 0.75)).box(
		Vector3(-w * 0.9, -h + 0.29, 0.42), Vector3(w * 0.9, -h + 0.32, 0.435), 0.004
	)
	b.on("gold", Color(1.0, 0.92, 0.75)).box(
		Vector3(-w * 0.9, -h + 0.59, 0.42), Vector3(w * 0.9, -h + 0.62, 0.435), 0.004
	)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.46, 0.46]:
			wheel(b, Vector3(sx * w * 0.66, -h + 0.22, z), 0.22)
	b.on("bronze", COPPER).lathe(
		PackedVector2Array(
			[
				Vector2(0.24, -h + 0.68),
				Vector2(0.25, -h + 0.95),
				Vector2(0.2, -h + 1.14),
				Vector2(0.08, -h + 1.24),
				Vector2(0.0, -h + 1.26)
			]
		),
		Vector3.ZERO,
		20
	)
	b.on("gold").lathe(Props.ring(0.25, -h + 0.7, 0.05), Vector3.ZERO, 20)
	for sx: float in [-1.0, 1.0]:
		b.on("bronze").lathe(
			PackedVector2Array(
				[Vector2(0.1, -h + 0.68), Vector2(0.1, -h + 0.98), Vector2(0.0, -h + 0.98)]
			),
			Vector3(sx * 0.42, 0, 0),
			12
		)
		b.on("steel").tube(
			PackedVector3Array([Vector3(sx * 0.42, -h + 0.95, 0), Vector3(sx * 0.42, h - 0.18, 0)]),
			0.025,
			6
		)
	# The lever rocks in the engine's own time: CinderView turns it.
	b.on("iron", Color(1.4, 1.35, 1.3)).box(
		Vector3(-0.05, h - 0.4, -0.05), Vector3(0.05, h - 0.1, 0.05), 0.01, true
	)
	b.on("leather", Color(0.5, 0.42, 0.36)).tube(
		PackedVector3Array(
			[
				Vector3(-w, -h + 0.42, 0.1),
				Vector3(-w - 0.4, -h + 0.2, 0.2),
				Vector3(-w - 1.0, -h + 0.06, 0.4),
				Vector3(-w - 1.7, -h + 0.05, 0.2),
				Vector3(-w - 2.3, -h - 0.36, 0.3)
			]
		),
		0.065,
		8
	)


static func wheel(b: Bundle, at: Vector3, r: float) -> void:
	var xf := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), at)
	b.place("oak", xf, Color(0.8, 0.7, 0.6)).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.8, -0.03),
				Vector2(r * 0.95, -0.035),
				Vector2(r * 0.95, 0.035),
				Vector2(r * 0.8, 0.03),
				Vector2(r * 0.8, -0.03)
			]
		),
		Vector3.ZERO,
		18
	)
	b.place("iron", xf).lathe(Props.ring(r * 0.95, -0.035, 0.07, 0.01), Vector3.ZERO, 18)
	b.place("oak", xf).lump(Vector3.ZERO, Vector3(r * 0.2, 0.06, r * 0.2), 9)
	b.move(Transform3D.IDENTITY)
	for k: int in 6:
		var a: float = TAU * k / 6.0
		b.on("oak", Color(0.8, 0.7, 0.6)).tube(
			PackedVector3Array([at, at + Vector3(cos(a), sin(a), 0) * r * 0.85]), r * 0.07, 5
		)


static func _water_tank(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = 22
	for k: int in n:
		var a0: float = TAU * (k + 0.02) / n
		var a1: float = TAU * (k + 0.98) / n
		var w: MeshKit = b.on("oak", Color(0.72, 0.66, 0.6), 0.16)
		w.turn_uv = true
		var rings: Array[PackedVector3Array] = []
		for y: float in [-h, h * 0.94 + b.rng.randf() * 0.05 * h]:
			var rr: float = r * (1.0 if y < 0.0 else 0.95) * 0.99
			rings.append(
				PackedVector3Array(
					[Vector3(sin(a0) * rr, y, cos(a0) * rr), Vector3(sin(a1) * rr, y, cos(a1) * rr)]
				)
			)
		w.skin(rings, false)
	for y: float in [-0.82, -0.4, 0.1, 0.62]:
		b.on("iron", Color(1.2, 1.1, 1.0)).lathe(
			Props.ring(r * lerpf(1.0, 0.955, (y + 1.0) * 0.5), y * h, 0.055), Vector3.ZERO, 30
		)
	b.on("slate", Color(0.5, 0.6, 0.66)).lathe(
		PackedVector2Array([Vector2(r * 0.93, h * 0.8), Vector2(0.0, h * 0.8)]), Vector3.ZERO, 22
	)
	# Wet where it leaks, and it leaks.
	b.on("oak", Color(0.35, 0.33, 0.32)).box(
		Vector3(0.1, -h, r * 0.9), Vector3(0.26, h * 0.3, r * 0.99), 0.02
	)


# ---------------------------------------------------------------- powder ---
## A yard thick, and battered at the foot like a sea wall.
static func _blast_wall(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var rows: int = maxi(1, roundi(s.y / 0.44))
	for j: int in rows:
		var y0: float = lerpf(-h, h, j / float(rows))
		var y1: float = lerpf(-h, h, (j + 1) / float(rows)) - 0.012
		var cuts: int = maxi(1, roundi(s.x / 1.1))
		for i: int in cuts:
			var x0: float = lerpf(-w, w, i / float(cuts)) + (0.0 if i == 0 else 0.006)
			var x1: float = lerpf(-w, w, (i + 1) / float(cuts)) - (0.0 if i == cuts - 1 else 0.006)
			b.on("stone", Color(0.84, 0.8, 0.76), 0.14).box(
				Vector3(x0, y0, -1.3),
				Vector3(x1, y1, 1.24 + b.rng.randf_range(0.0, 0.07)),
				0.05,
				true
			)
	# Tied through with iron, plates on the outside.
	if s.y > 1.0 and s.x < 1.6:
		for sy: float in [-0.5, 0.5]:
			var at := Vector3(0, sy * h, 1.3)
			for a: float in [0.6, -0.6]:
				(
					b
					. place(
						"iron", Transform3D(Basis(Vector3(0, 0, 1), a), at), Color(1.3, 1.1, 1.0)
					)
					. box(Vector3(-0.27, -0.045, 0.0), Vector3(0.27, 0.045, 0.035), 0.01)
				)
		b.move(Transform3D.IDENTITY)


static func _cart(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	Works.boards(b, "oak", MeshKit.rect(-w, h - 0.14, w, h), -0.62, 0.62, 0.14, false)
	for z: float in [-0.6, 0.6]:
		b.on("oak", Color(0.8, 0.7, 0.6)).box(
			Vector3(-w, h - 0.26, z - 0.04), Vector3(w + 0.7, h - 0.14, z + 0.04), 0.012, true
		)
	for x: float in [-w * 0.55, w * 0.55]:
		for z: float in [-0.72, 0.72]:
			wheel(b, Vector3(x, -h + 0.27, z), 0.27)
	# NO SMOKING, in a language that has not got a word for it yet.
	b.on("linen", Color(0.9, 0.2, 0.14), 0.0).box(
		Vector3(-0.3, h - 0.42, 0.66), Vector3(0.3, h - 0.2, 0.675), 0.005
	)
