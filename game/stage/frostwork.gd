# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Frostwork
extends RefCounted
## What they build with in Frostfang: pond ice, packed snow, whole trees, and
## one very well kept siege engine (docs/DESIGN.md §2).

const KNOWN: Array[String] = [
	"snow_step",
	"snow_dome",
	"firewood",
	"stove",
	"icicle",
	"floe",
	"logs",
	"snow_roof",
	"roof",
	"cabinet",
	"dais",
	"runners",
	"bollard",
	"cornice_snow",
	"ledge",
	"snow",
	"gong",
	"snow_belly",
	"snow_chest",
	"snow_head",
	"snow_crown",
	"wedge",
	"scaffold",
	"her_engine",
	"her_beam",
]
const SNOW := Color(1.3, 1.34, 1.42)
const COAL := Color(0.35, 0.34, 0.34)
## Grandmother has knitted something for it.
const WOOL: Array[Color] = [
	Color(0.62, 0.16, 0.14), Color(0.86, 0.82, 0.72), Color(0.2, 0.26, 0.34)
]


static func knows(style: String, material_id: String) -> bool:
	return style in KNOWN or material_id in ["glacier", "ice"]


static func build(
	b: Bundle, spec: Dictionary, material_id: String, o: PackedVector2Array, z: Vector2
) -> void:
	var s: Vector2 = spec["size"]
	var r: float = float(spec.get("radius", s.x * 0.5))
	match str(spec.get("style", "")):
		"ice_slab":
			_ice_slab(b, s, z)
		"merlon":
			_ice_blocks(b, s, z, material_id)
			_cap(b, s, z, 0.13)
		"icicle":
			_icicle(b, o)
		"floe":
			_floe(b, s)
		"snow_step":
			_lump(b, Vector3.ZERO, Vector3(s.x * 0.52, s.y * 0.54, 1.15), 5.0, 0.05)
		"snow_dome", "snow":
			_lump(b, Vector3.ZERO, Vector3.ONE * r * 1.03, 2.2, r * 0.1, 9 if r > 0.8 else 5)
		"firewood":
			_firewood(b, s)
		"stove":
			_stove(b, s)
		"logs":
			_logs(b, s, z)
		"snow_roof":
			_snow_roof(b, o)
		"roof":
			Works._roof(b, o, Vector2(-1.3, 1.3), false)
			if float(Data.look.get("snow", 0.0)) > 0.0:
				snowed_in(b, o, Vector2(-1.5, 1.5), 0.26)
		"cabinet":
			_cabinet(b, s)
		"dais":
			_dais(b, s)
		"runners":
			_runners(b, o)
		"bollard":
			_bollard(b, s)
		"cornice_snow":
			_lip(b, s)
		"ledge":
			for k: int in 4:
				b.on("rubble", Color.WHITE, 0.12).rock(
					Vector3(b.rng.randf_range(-0.1, 0.1), 0, lerpf(-0.9, 0.9, k / 3.0)),
					s.x * 0.62,
					b.rng
				)
		"gong":
			_gong(b, r)
		"snow_belly":
			_belly(b, r)
		"snow_chest":
			_chest(b, r)
		"snow_head":
			_head(b, r)
		"snow_crown":
			_crown(b, s)
		"wedge":
			_wedge(b, s)
		"scaffold":
			_scaffold(b, s)
		"her_engine":
			_trestle(b, s)
		"her_beam":
			_gantry(b, s)
		_:
			_ice_blocks(b, s, z, material_id)


# -------------------------------------------------------------------- snow ---
static func _lump(
	b: Bundle, at: Vector3, half: Vector3, square: float, rough: float, n: int = 7
) -> void:
	b.on("packed", SNOW, 0.03).blob(at, half, square, rough, b.rng.randi() % 9999, n)


## What has settled on top of something `s` big since October.
static func _cap(b: Bundle, s: Vector2, z: Vector2, thick: float) -> void:
	_lump(
		b,
		Vector3(0, s.y * 0.5 + thick * 0.35, (z.x + z.y) * 0.5),
		Vector3(s.x * 0.52, thick, (z.y - z.x) * 0.52),
		4.0,
		thick * 0.6,
		5
	)


## A quilt of snow over a slope, thicker at the eaves, where it has slid to.
static func quilt(b: Bundle, lo: Vector2, hi: Vector2, z: Vector2, thick: float) -> void:
	var d: Vector2 = hi - lo
	var long: float = d.length()
	d /= long
	var n := Vector2(-d.y, d.x)
	if n.y < 0.0:
		n = -n
	var bumps := FastNoiseLite.new()
	bumps.seed = b.rng.randi() % 9999
	bumps.frequency = 0.55
	var along: int = maxi(6, roundi(long / 0.22))
	var rings: Array[PackedVector3Array] = []
	const ACROSS: int = 12
	for i: int in along + 1:
		var t: float = i / float(along)
		var ring := PackedVector3Array()
		# The rounded lip at the bottom hangs over the edge.
		var round_off: float = sqrt(clampf(t * long / 0.22, 0.0, 1.0))
		var tall: float = thick * lerpf(1.25, 0.8, t) * round_off
		var from: Vector2 = lo + d * (t * long - 0.1 * (1.0 - t))
		for k: int in ACROSS + 1:
			var a: float = PI * k / ACROSS
			var q: float = -cos(a)
			var up: float = pow(sin(a), 0.32) * tall
			up *= 1.0 + 0.45 * bumps.get_noise_2d(t * long * 2.0, q * 3.0)
			var at: Vector2 = from + n * (up - 0.03)
			var sag: float = maxf(0.0, absf(q) - 0.9) * 0.6
			ring.append(Vector3(at.x, at.y - sag * thick, lerpf(z.x, z.y, q * 0.5 + 0.5)))
		if d.x > 0.0:
			ring.reverse()
		rings.append(ring)
	# Smooth over the whole of it: one sheet, not a flight of steps.
	_sheet(b.on("packed", SNOW, 0.02), rings)


## Rings of points as one smooth surface.
static func _sheet(kit: MeshKit, rings: Array[PackedVector3Array]) -> void:
	var i0: int = kit.verts.size()
	var n: int = rings[0].size()
	for r: int in rings.size():
		for k: int in n:
			var along: Vector3 = rings[r][mini(k + 1, n - 1)] - rings[r][maxi(k - 1, 0)]
			var over: Vector3 = rings[mini(r + 1, rings.size() - 1)][k] - rings[maxi(r - 1, 0)][k]
			var p: Vector3 = rings[r][k]
			kit._v(
				p, along.cross(over).normalized(), along.normalized(), Vector2(p.z, p.x + p.y), 0.0
			)
	for r: int in rings.size() - 1:
		for k: int in n - 1:
			var a: int = i0 + r * n + k
			kit.idx.append_array([a, a + n, a + 1, a + 1, a + n, a + n + 1])


## Icicles along an edge, as they come: one long, several short, a gap.
static func fringe(b: Bundle, a: Vector3, c: Vector3, longest: float) -> void:
	var n: int = roundi(a.distance_to(c) / 0.13)
	for k: int in n:
		if b.rng.randf() < 0.3:
			continue
		var h: float = longest * pow(b.rng.randf(), 2.2) + 0.05
		var at: Vector3 = a.lerp(c, (k + b.rng.randf()) / n)
		b.on("ice").lathe(
			PackedVector2Array(
				[
					Vector2(0.002, -h),
					Vector2(0.012, -h * 0.6),
					Vector2(0.024, -h * 0.2),
					Vector2(0.036, 0.02)
				]
			),
			at,
			6
		)


static func _lip(b: Bundle, s: Vector2) -> void:
	# It has crept out over its own edge, and curls.
	_lump(b, Vector3.ZERO, Vector3(s.x * 0.56, s.y * 0.52, 1.16), 3.6, 0.13, 10)
	_lump(b, Vector3(-s.x * 0.32, s.y * 0.36, 0.0), Vector3(0.42, 0.34, 1.12), 2.8, 0.12, 8)
	var foot := -s.y * 0.38
	fringe(b, Vector3(-s.x * 0.5, foot, 1.05), Vector3(-s.x * 0.5, foot + 0.9, 1.05), 0.3)


# --------------------------------------------------------------------- ice ---
## Sawn blocks, bedded in snow because there is plenty of it.
static func _ice_blocks(b: Bundle, s: Vector2, z: Vector2, surface: String) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	if minf(s.x, s.y) > 0.3:
		_lump(b, Vector3(0, 0, -0.04), Vector3(hw, hh, (z.y - z.x) * 0.5 - 0.02), 14.0, 0.02, 4)
	var rows: int = maxi(1, roundi(s.y / 0.5))
	for r: int in rows:
		var y0: float = lerpf(-hh, hh, r / float(rows)) + 0.016
		var y1: float = lerpf(-hh, hh, (r + 1) / float(rows)) - 0.016
		var cols: int = maxi(1, roundi(s.x / 1.0))
		for c: int in cols:
			var x0: float = lerpf(-hw, hw, c / float(cols)) + 0.012
			var x1: float = lerpf(-hw, hw, (c + 1) / float(cols)) - 0.012
			var j: Callable = func() -> float: return b.rng.randf_range(-0.012, 0.012)
			b.on(surface, Color.WHITE, 0.09).slab(
				PackedVector2Array(
					[
						Vector2(x0 + j.call(), y0 + j.call()),
						Vector2(x1 + j.call(), y0 + j.call()),
						Vector2(x1 + j.call(), y1 + j.call()),
						Vector2(x0 + j.call(), y1 + j.call())
					]
				),
				z.x,
				z.y + b.rng.randf_range(-0.03, 0.05),
				0.04
			)


static func _ice_slab(b: Bundle, s: Vector2, z: Vector2) -> void:
	var n: int = maxi(1, roundi(s.x / 1.5))
	for k: int in n:
		var x0: float = lerpf(-s.x * 0.5, s.x * 0.5, k / float(n)) + 0.01
		var x1: float = lerpf(-s.x * 0.5, s.x * 0.5, (k + 1) / float(n)) - 0.01
		b.on("glacier", Color.WHITE, 0.08).box(
			Vector3(x0, -s.y * 0.5, z.x),
			Vector3(x1, s.y * 0.5 - 0.02, z.y + b.rng.randf_range(0.02, 0.09)),
			0.05
		)
	var y: float = -s.y * 0.5 + 0.02
	fringe(b, Vector3(-s.x * 0.48, y, z.y + 0.02), Vector3(s.x * 0.48, y, z.y + 0.02), 0.3)


static func _icicle(b: Bundle, o: PackedVector2Array) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p: Vector2 in o:
		lo = lo.min(p)
		hi = hi.max(p)
	var h: float = hi.y - lo.y
	var spots: Array[Vector3] = [
		Vector3(0, 0, 0.1), Vector3(0.09, 0, 0.62), Vector3(-0.08, 0, -0.45), Vector3(0.05, 0, -0.9)
	]
	for k: int in spots.size():
		var tall: float = h * [1.0, 0.62, 0.8, 0.5][k]
		var wide: float = (hi.x - lo.x) * [0.56, 0.4, 0.46, 0.34][k]
		var rings: int = 11
		var profile := PackedVector2Array([Vector2(0.0, hi.y - tall)])
		for i: int in range(1, rings + 1):
			var t: float = i / float(rings)
			# Ribbed: it froze a drop at a time.
			var rib: float = 1.0 + 0.1 * sin(i * 2.3 + k) + b.rng.randf_range(-0.05, 0.05)
			profile.append(
				Vector2(
					wide * pow(t, 0.72) * rib * (1.0 + 0.9 * pow(t, 9.0)), hi.y - tall * (1.0 - t)
				)
			)
		b.on("ice", Color.WHITE, 0.1).lathe(profile, spots[k], 12)
	b.on("ice").blob(Vector3(0, hi.y - 0.02, -0.1), Vector3(0.24, 0.07, 1.05), 3.0, 0.03, 3, 5)


## A piece of lake, with a season's snow blown into one corner of it.
static func _floe(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var edge := PackedVector2Array(
		[
			Vector2(-hw + 0.004, -hh + b.rng.randf() * 0.05),
			Vector2(-hw * 0.3, -hh - b.rng.randf() * 0.05),
			Vector2(hw * 0.4, -hh + b.rng.randf() * 0.04),
			Vector2(hw - 0.004, -hh + b.rng.randf() * 0.05),
			Vector2(hw - 0.004, hh - 0.015),
			Vector2(-hw + 0.004, hh - 0.015)
		]
	)
	b.on("ice", Color.WHITE, 0.05).slab(edge, -2.7, 1.3, 0.03, true)
	for k: int in 3:
		var at := Vector3(b.rng.randf_range(-0.5, 0.5) * hw, hh - 0.035, [0.75, -0.5, -1.9][k])
		_lump(b, at, Vector3(hw * b.rng.randf_range(0.7, 0.98), 0.05, 0.5), 2.4, 0.03, 5)


# ------------------------------------------------------------------ timber ---
## A trunk along z, seen from its sawn end.
static func _trunk(b: Bundle, at: Vector2, r: float, z0: float, z1: float) -> void:
	var rim := PackedVector2Array()
	var heart := PackedVector2Array()
	var turn: float = b.rng.randf() * TAU
	for k: int in 14:
		var a: float = TAU * k / 14.0
		var q: float = r * (1.0 + 0.05 * sin(a * 2.0 + turn) + 0.03 * sin(a * 5.0 + turn))
		rim.append(at + Vector2(cos(a), sin(a)) * q)
		heart.append(at + Vector2(cos(a), sin(a)) * (q - 0.022))
	b.on("bark", Color.WHITE, 0.12).slab(rim, z0, z1, 0.015)
	b.on("wood", Color(1.05, 0.98, 0.88), 0.14).slab(heart, z1 - 0.02, z1 + 0.012, 0.008)
	# Rings, and the split it got when it dried.
	for q: float in [0.36, 0.66]:
		b.on("oak", Color(0.55, 0.48, 0.42), 0.05).slab(
			_annulus(at, r * q, 0.008, 0.0), z1, z1 + 0.014, 0.002
		)
		b.on("oak", Color(0.55, 0.48, 0.42), 0.05).slab(
			_annulus(at, r * q, 0.008, PI), z1, z1 + 0.014, 0.002
		)
	var out := Vector2(cos(turn), sin(turn))
	var side: Vector2 = out.orthogonal() * 0.012
	b.on("cinder").slab(
		_ccw(PackedVector2Array([at, at + out * r * 0.9 - side, at + out * r * 0.9 + side])),
		z1,
		z1 + 0.016,
		0.001
	)


static func _ccw(p: PackedVector2Array) -> PackedVector2Array:
	if MeshKit.area(p) < 0.0:
		p.reverse()
	return p


## Half a ring; thin enough that a convex fan does not show.
static func _annulus(at: Vector2, r: float, w: float, from: float) -> PackedVector2Array:
	var a := Vector2(cos(from + 0.9), sin(from + 0.9))
	var c := Vector2(cos(from + 1.7), sin(from + 1.7))
	return _ccw(PackedVector2Array([at + a * r, at + a * (r + w), at + c * (r + w), at + c * r]))


## A log wall end on: trunks that run away from us, and between them the
## stubs of the front wall, notched over each other.
static func _logs(b: Bundle, s: Vector2, z: Vector2) -> void:
	var rows: int = maxi(2, roundi(s.y / 0.3))
	var h: float = s.y / rows
	for r: int in rows:
		var y: float = -s.y * 0.5 + h * (r + 0.5)
		if r % 2 == 0:
			var n: int = maxi(1, roundi(s.x / (h * 1.05)))
			var w: float = s.x / n
			for k: int in n:
				_trunk(
					b,
					Vector2(-s.x * 0.5 + w * (k + 0.5), y),
					minf(w, h) * 0.52,
					z.x,
					z.y + b.rng.randf_range(0.0, 0.09)
				)
		else:
			b.on("oak").box(
				Vector3(-s.x * 0.44, y - h * 0.5, z.x), Vector3(s.x * 0.44, y + h * 0.5, z.y - 0.3)
			)
			var out: float = s.x * 0.5 + b.rng.randf_range(0.04, 0.1)
			for sz: float in [z.y - 0.16, z.x + 0.2]:
				b.on("bark", Color.WHITE, 0.12).tube(
					PackedVector3Array([Vector3(-out, y, sz), Vector3(out, y, sz)]), h * 0.52, 9
				)
				for sx: float in [-1.0, 1.0]:
					b.on("wood", Color(1.05, 0.98, 0.88)).lump(
						Vector3(sx * out, y, sz), Vector3(0.012, h * 0.48, h * 0.48), 9
					)
		# Moss in the seams, frozen stiff.
		b.on("thatch", Color(0.5, 0.52, 0.4), 0.1).box(
			Vector3(-s.x * 0.45, y + h * 0.45, z.x), Vector3(s.x * 0.45, y + h * 0.55, z.y - 0.1)
		)


## Last summer, split and stacked.
static func _firewood(b: Bundle, s: Vector2) -> void:
	var y: float = -s.y * 0.5
	var row: int = 0
	while y < s.y * 0.5 - 0.06:
		var h: float = minf(0.2, s.y * 0.5 - y)
		var x: float = -s.x * 0.5 + b.rng.randf() * 0.03
		while x < s.x * 0.5 - 0.05:
			var w: float = minf(b.rng.randf_range(0.16, 0.26), s.x * 0.5 - x)
			var a := PackedVector2Array()
			if b.rng.randf() < 0.5:
				# A quarter, bark side up or down.
				var flip: bool = b.rng.randf() < 0.5
				for q: Vector2 in [
					Vector2(0.5, 0),
					Vector2(1, 0.62),
					Vector2(0.78, 0.94),
					Vector2(0.22, 0.94),
					Vector2(0, 0.62)
				]:
					a.append(Vector2(x + q.x * w, y + (1.0 - q.y if flip else q.y) * h))
			else:
				for k: int in 9:
					var t: float = TAU * k / 9.0
					a.append(Vector2(x + w * (0.5 + 0.49 * cos(t)), y + h * (0.5 + 0.49 * sin(t))))
			_ccw(a)
			var z1: float = 0.72 + b.rng.randf_range(-0.07, 0.07)
			b.on("bark", Color(1.1, 1.05, 1.0), 0.2).slab(a, -0.75, z1, 0.012, true)
			b.on("wood", Color(1.15, 1.02, 0.86), 0.2).slab(
				MeshKit.inset(a, 0.012), z1 - 0.01, z1 + 0.01, 0.006
			)
			x += w + 0.008
		y += h * 0.94
		row += 1


## Poles and rope. It has held up so far.
static func _scaffold(b: Bundle, s: Vector2) -> void:
	var hh: float = s.y * 0.5
	for sz: float in [-0.8, 0.82]:
		var lean: float = b.rng.randf_range(-0.03, 0.03)
		b.on("bark", Color(1.25, 1.15, 1.0), 0.15).tube(
			PackedVector3Array(
				[Vector3(-lean, -hh, sz), Vector3(lean * 0.3, 0, sz), Vector3(lean, hh, sz)]
			),
			s.x * 0.36,
			8,
			0.92
		)
		for k: int in 4:
			b.on("rope", Color.WHITE, 0.12).lathe(
				Props.ring(s.x * 0.37, hh - 0.2 + k * 0.035, 0.032, 0.012), Vector3(lean, 0, sz), 9
			)


static func _dais(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("oak").box(Vector3(-hw + 0.06, -hh, -0.7), Vector3(hw - 0.06, hh - 0.08, 0.7), 0.02, true)
	Works.boards(b, "wood", MeshKit.rect(-hw, hh - 0.08, hw, hh), -0.76, 0.78, 0.24, true)
	b.on("oak").box(Vector3(-hw * 0.6, -hh, 0.7), Vector3(hw * 0.6, -hh * 0.1, 0.96), 0.02)


## Glass doors, four shelves, and her favourites.
static func _cabinet(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("oak").box(Vector3(-hw, -hh, -0.3), Vector3(hw, hh, -0.24), 0.01, true)
	for sx: float in [-1.0, 1.0]:
		b.on("wood").box(
			Vector3(sx * hw - (0.06 if sx > 0.0 else 0.0), -hh, -0.28),
			Vector3(sx * hw + (0.0 if sx > 0.0 else 0.06), hh, 0.28),
			0.012,
			true
		)
	for k: int in 4:
		var y: float = lerpf(-hh, hh - 0.05, k / 3.0)
		b.on("wood").box(Vector3(-hw, y, -0.28), Vector3(hw, y + 0.045, 0.27), 0.008, true)
		if k == 0:
			continue
		var n: int = 5
		for i: int in n:
			var h: float = lerpf(0.1, 0.27, b.rng.randf())
			b.on("ice").lathe(
				PackedVector2Array(
					[Vector2(0.0, -h), Vector2(0.02, -h * 0.4), Vector2(0.036, 0.0)]
				),
				Vector3(lerpf(-hw + 0.13, hw - 0.13, i / float(n - 1)), y, 0.12),
				7
			)
	b.on("oak").box(Vector3(-hw - 0.05, hh, -0.32), Vector3(hw + 0.05, hh + 0.07, 0.33), 0.02, true)
	b.on("gold").lump(Vector3(0.0, 0.0, 0.3), Vector3.ONE * 0.02, 7)


## A straw roof under half a metre of snow.
static func _snow_roof(b: Bundle, o: PackedVector2Array) -> void:
	Forge._thatch(b.on("thatch"), o, Vector2(-1.45, 1.42), b.rng)
	snowed_in(b, o, Vector2(-1.55, 1.56), 0.52)


## Snow on every slope of an outline, and icicles where it ends.
static func snowed_in(b: Bundle, o: PackedVector2Array, z: Vector2, thick: float) -> void:
	for k: int in o.size():
		var a: Vector2 = o[k]
		var c: Vector2 = o[(k + 1) % o.size()]
		if c.x > a.x - 0.05 or absf((c.y - a.y) / (c.x - a.x)) > 2.6:
			continue
		var lo: Vector2 = a if a.y <= c.y else c
		var hi: Vector2 = c if a.y <= c.y else a
		quilt(b, lo, hi, z, thick)
		var out: float = signf(lo.x - hi.x) * 0.04
		fringe(
			b, Vector3(lo.x + out, lo.y + 0.03, z.x), Vector3(lo.x + out, lo.y + 0.03, z.y), 0.34
		)
		fringe(
			b,
			Vector3(lo.x, lo.y + 0.02, z.y - 0.06),
			Vector3(lerpf(lo.x, hi.x, 0.9), lo.y + 0.02, z.y - 0.06),
			0.22
		)


# --------------------------------------------------------------- the sledge ---
static func _runners(b: Bundle, o: PackedVector2Array) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p: Vector2 in o:
		lo = lo.min(p)
		hi = hi.max(p)
	var under: Callable = func(x: float) -> float: return Forge._span(_turned(o), x).x
	# The deck.
	Works.boards(b, "wood", MeshKit.rect(lo.x, hi.y - 0.16, hi.x, hi.y), -1.3, 1.34, 0.42, true)
	b.on("oak").box(
		Vector3(lo.x - 0.1, hi.y - 0.42, 1.0), Vector3(hi.x, hi.y - 0.16, 1.2), 0.03, true
	)
	b.on("oak").box(
		Vector3(lo.x - 0.1, hi.y - 0.42, -1.2), Vector3(hi.x, hi.y - 0.16, -1.0), 0.03, true
	)
	for sz: float in [-1.08, 1.12]:
		# Whole trunks, shod with iron and turned up at the front.
		var path := PackedVector3Array()
		var shoe := PackedVector3Array()
		for k: int in 4:
			var t: float = k / 3.0
			var x: float = lo.x - 0.55 * (1.0 - t)
			var y: float = under.call(lo.x + 0.01) + 0.17 + 0.75 * pow(1.0 - t, 2.0)
			path.append(Vector3(x, y, sz))
			shoe.append(Vector3(x - 0.05 * (1.0 - t), y - 0.16, sz))
		for k: int in range(1, 9):
			var x: float = lerpf(lo.x, hi.x, k / 8.0)
			var y: float = under.call(clampf(x, lo.x + 0.01, hi.x - 0.01)) + 0.17
			path.append(Vector3(x, y, sz))
			shoe.append(Vector3(x, y - 0.14, sz))
		b.on("bark", Color(1.2, 1.1, 1.0)).tube(path, 0.17, 10)
		b.on("iron").tube(shoe, 0.055, 6)
		# Posts and braces, taller the further down the hill.
		var n: int = 7
		for k: int in n:
			var x: float = lerpf(lo.x + 0.25, hi.x - 0.3, k / float(n - 1))
			var y: float = under.call(x) + 0.25
			var top: float = hi.y - 0.42
			if top - y < 0.1:
				continue
			b.on("oak", Color.WHITE, 0.12).box(
				Vector3(x - 0.09, y, sz - 0.1), Vector3(x + 0.09, top, sz + 0.1), 0.02, true
			)
			if k < n - 1 and top - y > 0.6:
				var x1: float = lerpf(lo.x + 0.25, hi.x - 0.3, (k + 1) / float(n - 1))
				Works.bar(
					b,
					"wood",
					Vector2(x + 0.08, y + 0.05),
					Vector2(x1 - 0.08, top - 0.06),
					0.11,
					sz - 0.05,
					sz + 0.05
				)
	# What eleven winters have left hanging off it.
	fringe(b, Vector3(lo.x, hi.y - 0.42, 1.2), Vector3(hi.x - 1.0, hi.y - 0.42, 1.2), 0.45)
	b.on("rope").tube(
		PackedVector3Array(
			[
				Vector3(lo.x - 0.5, under.call(lo.x + 0.01) + 0.85, 1.12),
				Vector3(lo.x - 0.75, under.call(lo.x + 0.01) + 0.45, 0.0),
				Vector3(lo.x - 0.5, under.call(lo.x + 0.01) + 0.85, -1.08)
			]
		),
		0.035,
		6
	)


## x and y swapped, so that Forge._span can be asked about a column.
static func _turned(o: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in o:
		out.append(Vector2(p.y, p.x))
	return out


static func _bollard(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.42
	var hh: float = s.y * 0.5
	b.on("stone", Color(0.86, 0.88, 0.92)).lathe(
		PackedVector2Array(
			[
				Vector2(r * 1.12, -hh),
				Vector2(r * 1.05, -hh * 0.4),
				Vector2(r * 0.86, hh * 0.5),
				Vector2(r * 0.98, hh * 0.72),
				Vector2(r * 0.8, hh * 0.94),
				Vector2(0.0, hh)
			]
		),
		Vector3.ZERO,
		11
	)
	for k: int in 7:
		b.on("rope", Color.WHITE, 0.15).lathe(
			Props.ring(r * 0.9, hh * 0.3 + k * 0.062, 0.058, 0.028), Vector3.ZERO, 12
		)
	_lump(b, Vector3(0, hh, 0), Vector3(r * 0.9, 0.12, r * 0.9), 2.4, 0.05, 5)


# --------------------------------------------------------------- household ---
static func _stove(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	var top: float = y0 + minf(1.15, s.y * 0.78)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-0.3, 0.32]:
			b.on("iron").box(
				Vector3(sx * hw * 0.8 - 0.04, y0, z - 0.04),
				Vector3(sx * hw * 0.8 + 0.04, y0 + 0.16, z + 0.04),
				0.01,
				true
			)
	b.on("iron").box(Vector3(-hw * 0.94, y0 + 0.14, -0.4), Vector3(hw * 0.94, top, 0.4), 0.04, true)
	b.on("iron").box(Vector3(-hw, top, -0.45), Vector3(hw, top + 0.06, 0.45), 0.02, true)
	b.on("iron").box(Vector3(-hw, y0 + 0.12, -0.44), Vector3(hw, y0 + 0.19, 0.44), 0.02, true)
	# The door, and what can be seen round it.
	var d: float = hw * 0.58
	b.on("flame", Color(1.0, 0.5, 0.18)).box(
		Vector3(-d, y0 + 0.3, 0.38), Vector3(d, y0 + 0.72, 0.405), 0.004
	)
	for k: int in 5:
		var x: float = lerpf(-d, d, k / 4.0)
		b.on("iron").box(
			Vector3(x - 0.026, y0 + 0.28, 0.4), Vector3(x + 0.026, y0 + 0.74, 0.43), 0.006
		)
	for y: float in [y0 + 0.27, y0 + 0.5, y0 + 0.73]:
		b.on("iron").box(
			Vector3(-d - 0.04, y - 0.024, 0.4), Vector3(d + 0.04, y + 0.024, 0.44), 0.006
		)
	b.on("iron").lathe(
		PackedVector2Array([Vector2(0.1, top), Vector2(0.1, s.y * 0.5), Vector2(0.0, s.y * 0.5)]),
		Vector3(0, 0, -0.18),
		10
	)
	b.on("bronze").lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(0.13, 0.0),
				Vector2(0.16, 0.07),
				Vector2(0.1, 0.17),
				Vector2(0.03, 0.19),
				Vector2(0.03, 0.23),
				Vector2(0.0, 0.24)
			]
		),
		Vector3(hw * 0.45, top + 0.06, 0.1),
		12
	)


## Hammered bronze as wide as a table, hung on two ropes.
static func _gong(b: Bundle, r: float, at := Transform3D.IDENTITY) -> void:
	var front: Transform3D = at * Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	b.place("bronze", front, Color(1.1, 0.92, 0.7)).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.96, -0.1),
				Vector2(r, 0.0),
				Vector2(r * 0.94, 0.05),
				Vector2(r * 0.78, 0.055),
				Vector2(r * 0.75, 0.035),
				Vector2(r * 0.42, 0.045),
				Vector2(r * 0.36, 0.11),
				Vector2(r * 0.2, 0.15),
				Vector2(0.0, 0.16)
			]
		),
		Vector3.ZERO,
		32
	)
	b.place("bronze", front, Color(0.7, 0.6, 0.48)).lathe(
		PackedVector2Array([Vector2(0.0, -0.09), Vector2(r * 0.96, -0.1)]), Vector3.ZERO, 32
	)
	b.on("rope")
	b.move(at)
	for k: int in 16:
		var a: float = TAU * k / 16.0
		b.on("bronze", Color(1.2, 1.0, 0.74)).lump(
			Vector3(cos(a) * r * 0.86, sin(a) * r * 0.86, 0.055), Vector3(0.03, 0.03, 0.02), 7
		)
	for sx: float in [-1.0, 1.0]:
		b.on("rope").tube(
			PackedVector3Array(
				[Vector3(sx * r * 0.55, r * 0.78, 0.0), Vector3(sx * r * 0.62, r * 1.5, 0.0)]
			),
			0.024,
			6
		)
	b.move(Transform3D.IDENTITY)


# ------------------------------------------------------------ the likeness ---
static func _coal(b: Bundle, at: Vector3, r: float) -> void:
	b.on("cinder", COAL, 0.2).rock(at, r, b.rng, 10)


## Where on the front of a ball of radius `r` something at (x, y) sits.
static func _on_ball(r: float, x: float, y: float, sunk: float = 0.0) -> Vector3:
	return Vector3(x, y, sqrt(maxf(0.01, r * r - x * x - y * y)) - sunk)


## It is mostly stomach.
static func _belly(b: Bundle, r: float) -> void:
	_lump(b, Vector3.ZERO, Vector3.ONE * r, 2.0, r * 0.035, 16)
	# A belt that gave up, and its buckle: somebody's oven door.
	for k: int in 22:
		var a: float = lerpf(-1.25, 1.25, k / 21.0)
		var y: float = r * (0.34 + 0.06 * cos(a * 2.0))
		var q: float = sqrt(r * r - y * y)
		b.on("leather", Color(0.55, 0.42, 0.34)).box(
			Vector3(sin(a) * q - 0.13, y - 0.13, cos(a) * q - 0.12),
			Vector3(sin(a) * q + 0.13, y + 0.13, cos(a) * q + 0.05),
			0.03,
			true
		)
	var at: Vector3 = _on_ball(r, 0.0, r * 0.4)
	b.on("iron").box(at + Vector3(-0.3, -0.24, -0.02), at + Vector3(0.3, 0.24, 0.1), 0.03, true)
	b.on("gold").box(at + Vector3(-0.2, -0.14, 0.08), at + Vector3(0.2, 0.14, 0.12), 0.02)
	for k: int in 3:
		var y: float = r * [0.05, -0.2, -0.43][k]
		_coal(b, _on_ball(r, 0.03 * (k - 1), y, 0.03), 0.13)


static func _chest(b: Bundle, r: float) -> void:
	_lump(b, Vector3.ZERO, Vector3.ONE * r, 2.0, r * 0.035, 14)
	# An ermine collar: sacking, with soot dabbed on it.
	for k: int in 17:
		var a: float = lerpf(-1.5, 1.5, k / 16.0)
		var y: float = r * (0.62 - 0.12 * cos(a))
		var q: float = sqrt(r * r - y * y)
		b.on("linen", Color(1.0, 0.97, 0.9), 0.08).lump(
			Vector3(sin(a) * q, y, cos(a) * q), Vector3(0.2, 0.21, 0.13), 8
		)
		if k % 2 == 1:
			b.on("cinder", COAL).lump(
				Vector3(sin(a) * q, y - 0.03, cos(a) * q + 0.11), Vector3(0.028, 0.07, 0.03), 6
			)
	# Arms: two dead birches, one of them pointing at us.
	for sx: float in [-1.0, 1.0]:
		var from := Vector3(sx * r * 0.86, r * 0.1, r * 0.3)
		var elbow: Vector3 = from + Vector3(sx * 0.75, -0.42 if sx > 0.0 else 0.35, 0.25)
		var hand: Vector3 = elbow + Vector3(sx * 0.5, -0.5 if sx > 0.0 else 0.55, 0.2)
		b.on("bark").tube(PackedVector3Array([from, elbow, hand]), 0.085, 7, 0.55)
		for k: int in 3:
			b.on("bark").tube(
				PackedVector3Array(
					[
						hand,
						(
							hand
							+ Vector3(
								sx * 0.2 * (k - 0.4), 0.26 * (1.0 if sx < 0.0 else -1.0), 0.06 * k
							)
						)
					]
				),
				0.032,
				5,
				0.4
			)
	for k: int in 2:
		_coal(b, _on_ball(r, 0.0, r * [0.1, -0.35][k], 0.03), 0.12)


## A good likeness. That is what he minds.
static func _head(b: Bundle, r: float) -> void:
	_lump(b, Vector3.ZERO, Vector3.ONE * r, 2.0, r * 0.035, 13)
	for sx: float in [-1.0, 1.0]:
		_coal(b, _on_ball(r, sx * r * 0.32, r * 0.22, 0.03), r * 0.1)
		# Brows of birch twig, permanently disappointed.
		var a: Vector3 = _on_ball(r, sx * r * 0.14, r * 0.37)
		var c: Vector3 = _on_ball(r, sx * r * 0.56, r * 0.5)
		b.on("bark").tube(
			PackedVector3Array([a + Vector3(0, 0, 0.05), (a + c) * 0.52, c]), r * 0.05, 6, 0.6
		)
		# Ears: two halves of a loaf.
		b.on("packed", SNOW).lump(
			Vector3(sx * r * 0.97, r * 0.05, 0.1), Vector3(0.12, 0.24, 0.16), 9
		)
	# The nose is a carrot of last year's.
	var nose: Vector3 = _on_ball(r, 0.0, r * 0.05, 0.05)
	b.on("bone", Color(1.25, 0.55, 0.2)).tube(
		PackedVector3Array(
			[nose, nose + Vector3(0.05, 0.02, 0.35), nose + Vector3(0.12, -0.05, 0.66)]
		),
		r * 0.13,
		9,
		0.25
	)
	# A mouth that turns down, and a beard that has grown since.
	for k: int in 7:
		var x: float = lerpf(-0.36, 0.36, k / 6.0) * r
		var y: float = -r * (0.24 + 0.9 * pow(absf(k - 3) / 3.0, 2.0) * 0.14)
		_coal(b, _on_ball(r, x, y, 0.02), r * 0.055)
	for row: int in 3:
		var n: int = 11 - row
		for k: int in n:
			var x: float = lerpf(-0.62, 0.62, (k + 0.3 * b.rng.randf()) / (n - 1.0)) * r
			var y: float = -r * (0.34 + 0.12 * row) - 0.05 * absf(x)
			var at: Vector3 = _on_ball(r, x, y, 0.02)
			var h: float = (
				r * lerpf(0.75, 0.34, pow(absf(x) / r / 0.62, 1.5)) * b.rng.randf_range(0.8, 1.1)
			)
			b.on("ice", Color.WHITE, 0.12).lathe(
				PackedVector2Array(
					[
						Vector2(0.0, -h),
						Vector2(0.03, -h * 0.65),
						Vector2(0.055, -h * 0.25),
						Vector2(0.075, 0.03)
					]
				),
				at,
				7
			)


## Barrel staves, a pot of yellow paint, and one ear lower than the other.
static func _crown(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var tip := Transform3D(Basis(Vector3(0, 0, 1), -0.16), Vector3(0.05, -0.04, 0))
	var paint := Color(1.7, 1.18, 0.42)
	var n: int = 18
	for k: int in n:
		var a: float = TAU * k / n
		var tall: float = s.y * (1.0 if k % 3 == 0 else 0.62)
		var turn := tip * Transform3D(Basis(Vector3(0, 1, 0), a), Vector3(sin(a), 0, cos(a)) * r)
		b.place("wood", turn, paint * b.rng.randf_range(0.8, 1.1)).slab(
			PackedVector2Array(
				[
					Vector2(-0.135, -s.y * 0.5),
					Vector2(0.135, -s.y * 0.5),
					Vector2(0.135, -s.y * 0.5 + tall * 0.8),
					Vector2(0.0, -s.y * 0.5 + tall),
					Vector2(-0.135, -s.y * 0.5 + tall * 0.8)
				]
			),
			-0.04,
			0.03,
			0.01,
			true
		)
		if k % 3 == 0:
			b.place("bone", turn, Color(0.8, 0.16, 0.12)).lump(
				Vector3(0, -s.y * 0.5 + 0.26, 0.04), Vector3(0.06, 0.06, 0.035), 8
			)
	for y: float in [0.1, 0.42]:
		b.place("iron", tip).lathe(
			Props.ring(r + 0.03, -s.y * 0.5 + y * s.y, 0.07, 0.01), Vector3.ZERO, 24
		)
	b.move(Transform3D.IDENTITY)


static func _wedge(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for k: int in 3:
		b.on("rubble", Color.WHITE, 0.12).rock(
			Vector3(b.rng.randf_range(-0.06, 0.06), -hh * 0.1, lerpf(-0.75, 0.8, k / 2.0)),
			s.x * 0.58,
			b.rng
		)
	b.on("wood").slab(
		PackedVector2Array([Vector2(-hw, -hh), Vector2(hw, -hh), Vector2(-hw, hh)]), 0.86, 1.1, 0.02
	)


# ------------------------------------------------------- Grandmother's engine ---
## Two trestles, pegged and tarred. It has been looked after. (The arm that
## moves is ArmView's.)
static func _trestle(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for sz: float in [-0.95, 0.95]:
		b.on("oak").box(
			Vector3(-hw - 0.15, -hh, sz - 0.14),
			Vector3(hw + 0.15, -hh + 0.24, sz + 0.14),
			0.03,
			true
		)
		for sx: float in [-1.0, 1.0]:
			Works.bar(
				b,
				"wood",
				Vector2(sx * (hw - 0.05), -hh + 0.2),
				Vector2(sx * 0.14, hh),
				0.2 * -sx,
				sz - 0.1,
				sz + 0.1
			)
		b.on("oak").box(
			Vector3(-hw * 0.55, -0.1, sz - 0.07), Vector3(hw * 0.55, 0.08, sz + 0.07), 0.02, true
		)
		b.on("wood").box(Vector3(-0.12, -0.05, sz - 0.08), Vector3(0.12, hh, sz + 0.08), 0.02, true)
		b.on("iron").box(
			Vector3(-0.2, hh - 0.62, sz - 0.12), Vector3(0.2, hh - 0.2, sz + 0.12), 0.02, true
		)
	# The windlass.
	(
		b
		. place(
			"wood",
			Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(hw * 0.55, -hh + 0.62, 0))
		)
		. lathe(PackedVector2Array([Vector2(0.13, -1.0), Vector2(0.13, 1.0)]), Vector3.ZERO, 12)
	)
	b.move(Transform3D.IDENTITY)
	for k: int in 9:
		(
			b
			. place(
				"rope",
				Transform3D(
					Basis(Vector3(1, 0, 0), PI * 0.5),
					Vector3(hw * 0.55, -hh + 0.62, -0.25 + k * 0.05)
				)
			)
			. lathe(Props.ring(0.13, 0.0, 0.045, 0.02), Vector3.ZERO, 12)
		)
	b.move(Transform3D.IDENTITY)
	for k: int in 4:
		var a: float = PI * 0.25 * k + 0.3
		var d := Vector3(cos(a), sin(a), 0) * 0.5
		var hub := Vector3(hw * 0.55, -hh + 0.62, 1.08)
		b.on("oak").tube(PackedVector3Array([hub - d, hub + d]), 0.032, 6)
	# Her initials, and a row of snowballs made beforehand.
	for k: int in 5:
		_lump(
			b,
			Vector3(-hw + 0.35 + k * 0.42, -hh + 0.42, 0.3),
			Vector3.ONE * b.rng.randf_range(0.19, 0.23),
			2.0,
			0.03,
			5
		)


## The beam overhead, in the cosy she knitted for it.
static func _gantry(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for sz: float in [-0.7, 0.7]:
		b.on("oak", Color.WHITE, 0.1).box(
			Vector3(-hw, -hh, sz - 0.2), Vector3(hw, hh, sz + 0.2), 0.035, true
		)
	for k: int in 6:
		var x: float = lerpf(-hw + 0.2, hw - 0.2, k / 5.0)
		b.on("wood").box(Vector3(x - 0.09, -hh * 0.6, -0.6), Vector3(x + 0.09, hh * 0.6, 0.6), 0.02)
	var n: int = 26
	for k: int in n:
		var x: float = -hw + 0.5 + k * 0.085
		var stripe: Color = WOOL[(k / 3) % 3]
		b.on("linen", stripe * 1.5, 0.08).box(
			Vector3(x, -hh - 0.035, 0.46),
			Vector3(x + 0.082, hh + 0.035, 0.94 + 0.012 * (k % 2)),
			0.03,
			true
		)
	# The heads of two dragons, so that nobody has to ask which end is which.
	for sx: float in [-1.0, 1.0]:
		var at := Vector3(sx * hw, 0.05, 0.7)
		b.on("wood", Color(0.9, 0.75, 0.6)).slab(
			_ccw(
				PackedVector2Array(
					[
						Vector2(at.x, -hh),
						Vector2(at.x + sx * 0.4, -hh * 0.2),
						Vector2(at.x + sx * 0.72, hh * 0.9),
						Vector2(at.x + sx * 0.62, hh * 1.9),
						Vector2(at.x + sx * 0.3, hh * 1.7),
						Vector2(at.x, hh)
					]
				)
			),
			0.56,
			0.84,
			0.04,
			true
		)
		b.on("gold").lump(Vector3(at.x + sx * 0.46, hh * 1.25, 0.85), Vector3(0.05, 0.05, 0.02), 8)
		b.on("bone").tube(
			PackedVector3Array(
				[Vector3(at.x + sx * 0.32, hh * 1.6, 0.7), Vector3(at.x + sx * 0.12, hh * 2.7, 0.7)]
			),
			0.05,
			6,
			0.2
		)
