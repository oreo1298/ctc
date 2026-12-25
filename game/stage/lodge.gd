# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Lodge
extends RefCounted
## What hangs on the walls in Frostfang. Wool, mostly: it is that or shiver.

const MADDER := Color(0.5, 0.1, 0.08)
const INK := Color(0.09, 0.13, 0.2)
const CREAM := Color(0.86, 0.8, 0.66)
const BONE := Color(0.95, 0.88, 0.72)
## Knitting charts, half of each; the other half is the mirror image.
const CHARTS: Array[Array] = [
	# A star, as on every mitten in the north.
	[
		"........#",
		".##....##",
		"..##..###",
		"...##.###",
		"#...##.##",
		"###..##.#",
		".####.###",
		"########.",
		".####.###",
		"###..##.#",
		"#...##.##",
		"...##.###",
		"..##..###",
		".##....##",
		"........#"
	],
	# A bear. It was going to be a goat, but someone looked out of the window.
	[
		".........",
		"....##...",
		"...#..#..",
		"...######",
		"...######",
		"...##.###",
		"...######",
		"....###..",
		"....####.",
		".....####",
		"..#######",
		".########",
		".##.#####",
		"....#####",
		"...####..",
		"..####..."
	],
	# A fir tree.
	[
		".........",
		"........#",
		".......##",
		"......###",
		"........#",
		".......##",
		"......###",
		".....####",
		".......##",
		"......###",
		".....####",
		"....#####",
		"........#",
		"........#",
		"...######"
	],
]


static func furnish(
	to: Backing, r: Dictionary, box: Rect2, look: String, holes: Array[Rect2], parts: Dictionary
) -> void:
	var foot: float = box.position.y + 0.1
	var top: float = box.end.y - 0.28
	var tall: float = box.size.y
	var turn: int = to.turn % 97
	match look:
		"ice":
			var spots: Array[float] = Decor._free(box, holes, 0.5, 0.55)
			if not spots.is_empty():
				_niche(to, Vector2(spots[turn % spots.size()], foot + 1.25), parts)
			if spots.size() > 2 and tall > 2.6:
				_fish(to, Vector2(spots[(turn + spots.size() / 2) % spots.size()], top), 3, parts)
		"cabin":
			var spots: Array[float] = Decor._free(box, holes, 1.0, 0.75)
			for i: int in spots.size():
				match (i + turn) % 4:
					0:
						_hanging(to, Vector2(spots[i], top - 0.05), minf(1.5, tall * 0.6), i, parts)
					1:
						_antlers(to, Vector2(spots[i], foot + tall * 0.55), parts)
					2:
						_fish(to, Vector2(spots[i], top), 5, parts)
					_:
						_snowshoes(to, Vector2(spots[i], foot + tall * 0.52), parts)
			for x: float in _lit(box):
				Decor._lantern(to, Vector2(x, top + 0.1), 0.35, parts)
		"gallery":
			var spots: Array[float] = Decor._free(box, holes, 0.95, 0.7)
			for i: int in spots.size():
				_picture(to, Vector2(spots[i], foot + tall * 0.45), i, parts)
			for x: float in _lit(box):
				Decor._lantern(to, Vector2(x, top + 0.1), 0.9, parts)
		"hall", "bedchamber", "study":
			var spots: Array[float] = Decor._free(box, holes, 1.0, 0.75)
			if r.has("door"):
				spots = spots.filter(
					func(x: float) -> bool: return absf(x - float(r["door"])) > 1.0
				)
			if not spots.is_empty():
				var at: float = spots[turn % spots.size()]
				if look == "hall" and tall > 2.6:
					_antlers(to, Vector2(at, foot + tall * 0.62), parts)
				else:
					_hanging(to, Vector2(at, top - 0.1), minf(1.5, tall * 0.6), turn, parts)
			if not r.has("torch") and not r.has("hearth") and not to.unlit:
				for x: float in _lit(box):
					Decor._lantern(to, Vector2(x, top + 0.1), 0.45, parts)
		"store":
			var spots: Array[float] = Decor._free(box, holes, 0.8, 0.6)
			if not spots.is_empty() and box.size.x > 1.9:
				_snowshoes(to, Vector2(spots[0], foot + tall * 0.6), parts)
		"stand":
			_bunting(to, box, parts)


## Where the lamps hang: enough of them to see who is at home.
static func _lit(box: Rect2) -> Array[float]:
	var out: Array[float] = []
	var n: int = maxi(1, roundi(box.size.x / 4.5))
	for k: int in n:
		out.append(box.position.x + box.size.x * (k + 0.5) / n + 0.35)
	return out


## A candle in a hole in the ice, and the whole wall takes an interest.
static func _niche(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 7.0)
	for k: int in 7:
		var a0: float = PI * k / 7.0
		var a1: float = PI * (k + 1) / 7.0
		b.on("glacier", Color(1.1, 1.1, 1.1), 0.06).slab(
			PackedVector2Array(
				[
					Vector2(cos(a0), sin(a0)) * 0.19,
					Vector2(cos(a0), sin(a0)) * 0.3,
					Vector2(cos(a1), sin(a1)) * 0.3,
					Vector2(cos(a1), sin(a1)) * 0.19
				]
			),
			0.0,
			0.16,
			0.02
		)
	b.on("glacier").box(Vector3(-0.32, -0.12, 0.0), Vector3(0.32, 0.0, 0.26), 0.03)
	b.on("cinder").slab(
		PackedVector2Array(
			[
				Vector2(-0.2, 0.0),
				Vector2(0.2, 0.0),
				Vector2(0.18, 0.1),
				Vector2(0.0, 0.2),
				Vector2(-0.18, 0.1)
			]
		),
		0.0,
		0.02,
		0.0
	)
	b.on("linen", CREAM * 1.1, 0.0).lathe(
		PackedVector2Array(
			[Vector2(0.05, 0.0), Vector2(0.04, 0.02), Vector2(0.032, 0.11), Vector2(0.0, 0.115)]
		),
		Vector3(0, 0, 0.14),
		9
	)
	Props.flame(b, Vector3(0, 0.12, 0.14), 2.4)
	var p: Backing.Patch = to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)
	to._glow(p.node, Vector3(0, 0.2, 0.55), 0.3, 2.2, false)


## Knitted by relatives, for relatives. Nobody asked.
static func _hanging(to: Backing, top: Vector2, tall: float, which: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(top.x * 10.0)
	var chart: Array = CHARTS[which % CHARTS.size()]
	var knot: float = 0.046
	var half: int = 9
	var ny: int = roundi(tall / knot)
	var ground: Color = [MADDER, INK][which % 2]
	for j: int in ny:
		var run: int = -half - 1
		var was: Color = Color.BLACK
		for i: int in range(-half - 1, half + 3):
			var c: Color = Color.TRANSPARENT
			if i <= half + 1:
				c = _stitch(chart, absi(i), j, ny, ground)
			if i > -half - 1 and c != was:
				var hang: float = 0.045 + 0.016 * sin(i * 0.9 + top.x)
				b.on("linen", was, 0.06).box(
					Vector3((run - 0.5) * knot, -(j + 1) * knot, 0.0),
					Vector3((i - 0.5) * knot, -j * knot, hang),
					0.0
				)
				run = i
			was = c
	var wide: float = (half + 1.5) * knot
	for i: int in 20:
		var x: float = lerpf(-wide, wide, i / 19.0)
		var long: float = b.rng.randf_range(0.07, 0.12)
		b.on("linen", CREAM * 0.9, 0.12).box(
			Vector3(x - 0.008, -ny * knot - long, 0.015), Vector3(x + 0.008, -ny * knot, 0.035), 0.0
		)
	b.on("bark").tube(
		PackedVector3Array(
			[
				Vector3(-wide - 0.1, 0.015, 0.05),
				Vector3(0, 0.03, 0.055),
				Vector3(wide + 0.1, 0.02, 0.05)
			]
		),
		0.028,
		7
	)
	to._patch(b, Vector3(top.x, top.y, Backing.Z), parts)


static func _stitch(chart: Array, x: int, j: int, ny: int, ground: Color) -> Color:
	if x == 10 or j == 0 or j == ny - 1:
		return CREAM
	var other: Color = CREAM
	if j in [2, 3, ny - 4, ny - 3]:
		return other if (x + j) % 2 == 0 else ground
	var rows: int = chart.size()
	var from: int = (ny - rows) / 2
	if j >= from and j < from + rows:
		# The chart is written from the edge to the middle.
		return other if x < 9 and str(chart[j - from])[8 - x] == "#" else ground
	return other if (x * 3 + j * 5) % 11 == 0 else ground


## Something large used to live around here.
static func _antlers(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	var shield := PackedVector2Array()
	for q: Vector2 in [
		Vector2(0.0, -0.3),
		Vector2(0.17, -0.12),
		Vector2(0.2, 0.14),
		Vector2(0.0, 0.22),
		Vector2(-0.2, 0.14),
		Vector2(-0.17, -0.12)
	]:
		shield.append(q)
	b.on("oak", Color(1.15, 1.0, 0.9)).slab(shield, 0.0, 0.05, 0.02)
	b.on("linen", BONE * 0.8, 0.0).lump(Vector3(0, 0.02, 0.08), Vector3(0.09, 0.1, 0.07), 10)
	for sx: float in [-1.0, 1.0]:
		var beam := PackedVector3Array()
		for k: int in 9:
			var t: float = k / 8.0
			beam.append(
				Vector3(
					sx * (0.05 + 0.58 * sin(t * 1.9)),
					0.07 + 0.72 * t * t + 0.1 * t,
					0.1 + 0.16 * sin(t * PI)
				)
			)
		b.on("linen", BONE * 0.62, 0.0).tube(beam, 0.026, 7, 0.35)
		for k: int in [2, 4, 5, 7]:
			var p: Vector3 = beam[k]
			var out := Vector3(sx * 0.05, 0.24 - 0.02 * k, 0.1)
			b.on("linen", BONE * 0.68, 0.05).tube(
				PackedVector3Array([p, p + out * 0.6, p + out + Vector3(-sx * 0.03, 0.05, 0.0)]),
				0.018,
				6,
				0.2
			)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Supper, for some value of supper.
static func _fish(to: Backing, top: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(top.x * 10.0)
	var wide: float = n * 0.1
	b.on("bark").tube(
		PackedVector3Array(
			[Vector3(-wide, 0, 0.17), Vector3(0, -0.015, 0.17), Vector3(wide, 0, 0.17)]
		),
		0.022,
		7
	)
	for k: int in n:
		var x: float = (k - (n - 1) * 0.5) * 0.18
		var s: float = b.rng.randf_range(0.85, 1.2)
		var drop: float = b.rng.randf_range(0.06, 0.12)
		b.on("rope").tube(
			PackedVector3Array([Vector3(x, 0.02, 0.17), Vector3(x, -drop, 0.17)]), 0.006, 4
		)
		var at := Vector3(x, -drop - 0.3 * s, 0.17)
		var skin: Color = Color(0.62, 0.56, 0.44).lerp(Color(0.42, 0.4, 0.38), b.rng.randf())
		# Split, dried, and hung by the tail, mouth open: they saw it coming.
		b.on("leather", skin * 1.5, 0.06).lump(at, Vector3(0.05 * s, 0.24 * s, 0.022), 10)
		b.on("leather", skin * 1.3, 0.06).slab(
			PackedVector2Array(
				[
					Vector2(x - 0.012, -drop - 0.09 * s),
					Vector2(x - 0.055 * s, -drop),
					Vector2(x + 0.055 * s, -drop),
					Vector2(x + 0.012, -drop - 0.09 * s)
				]
			),
			0.164,
			0.176,
			0.003,
			true
		)
		b.on("cinder").lump(at + Vector3(0.022, -0.19 * s, 0.02), Vector3.ONE * 0.007, 5)
	to._patch(b, Vector3(top.x, top.y, Backing.Z), parts)


static func _snowshoes(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3(0, 0, 1), side * 0.32)
		var rim := PackedVector3Array()
		for k: int in 21:
			var a: float = TAU * k / 20.0
			var w: float = 0.135 * (1.0 if sin(a) > 0.0 else 1.0 + 0.55 * sin(a))
			rim.append(turn * Vector3(cos(a) * w, sin(a) * 0.4, 0.05 + 0.03 * (side + 1.0)))
		b.on("oak", Color(1.2, 1.0, 0.8)).tube(rim, 0.014, 6)
		for k: int in range(-5, 6):
			var y: float = k * 0.065
			var w: float = (
				0.13
				* sqrt(maxf(0.0, 1.0 - pow(y / 0.4, 2.0)))
				* (1.0 if y > 0.0 else 1.0 + 0.7 * y)
			)
			for way: float in [-1.0, 1.0]:
				b.on("rope").tube(
					PackedVector3Array(
						[
							turn * Vector3(-w, y - 0.03 * way, 0.05 + 0.03 * (side + 1.0)),
							turn * Vector3(w, y + 0.03 * way, 0.05 + 0.03 * (side + 1.0))
						]
					),
					0.0045,
					4
				)
	b.on("iron").lump(Vector3(0, 0.1, 0.13), Vector3.ONE * 0.022, 7)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## The head of the family, whoever's house it is. Returns the wall she takes up.
static func sitter(to: Backing, who: Dictionary, box: Rect2, parts: Dictionary) -> Rect2:
	var tall: float = float(who.get("tall", 1.05))
	var s := Vector2(tall * 0.8, tall)
	var at := Vector2(float(who["x"]), box.position.y + minf(box.size.y * 0.56, 1.35 + tall * 0.5))
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var t: float = 0.05 + tall * 0.045
	b.on("gold")
	for k: int in 4:
		# Mitred, moulded, gilded, and dusted on Tuesdays.
		var flat: bool = k % 2 == 0
		var reach: float = (w if flat else h) + t * 0.5
		var turn := Basis(Vector3.BACK, k * PI * 0.5)
		b.move(Transform3D(turn, turn * Vector3(0.0, (h if flat else w) + t * 0.5, 0.0)))
		b.on("gold", Color(0.8, 0.72, 0.6)).box(
			Vector3(-reach - t * 0.5, -t * 0.5, 0.0), Vector3(reach + t * 0.5, t * 0.5, 0.05), 0.012
		)
		b.on("gold", Color(0.95, 0.88, 0.74)).box(
			Vector3(-reach, -t * 0.32, 0.04), Vector3(reach, t * 0.05, 0.085), 0.012
		)
	b.move(Transform3D.IDENTITY)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.on("gold").lump(
			Vector3(q.x * (w + t * 0.5), q.y * (h + t * 0.5), 0.06), Vector3(t, t, 0.05) * 0.8, 11
		)
	var p: Backing.Patch = to._patch(b, Vector3(at.x, at.y, Backing.Z + 0.09), parts)
	var canvas := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = s
	canvas.mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://stage/shaders/portrait.gdshader")
	paint.set_shader_parameter("sitter", load("res://art/icons/%s.webp" % who["of"]))
	canvas.material_override = paint
	canvas.position.z = 0.03
	p.node.add_child(canvas)
	return Rect2(at.x - w - 0.1, at.y - h, s.x + 0.2, s.y)


## Portraits of icicles. The curator can tell them apart.
static func _picture(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	var w: float = 0.33
	var h: float = 0.5 if n % 2 == 0 else 0.42
	b.on("linen", Color(0.2, 0.24, 0.27), 0.0).box(Vector3(-w, -h, 0.0), Vector3(w, h, 0.02), 0.0)
	for q: Array in [
		[Vector2(-w - 0.08, -h - 0.08), Vector2(w + 0.08, -h)],
		[Vector2(-w - 0.08, h), Vector2(w + 0.08, h + 0.08)],
		[Vector2(-w - 0.08, -h), Vector2(-w, h)],
		[Vector2(w, -h), Vector2(w + 0.08, h)]
	]:
		b.on("gold", Color(0.8, 0.75, 0.7)).box(
			Vector3(q[0].x, q[0].y, 0.0), Vector3(q[1].x, q[1].y, 0.07), 0.02
		)
	# One long, one bent, one in two parts, and a family group.
	var sitters: Array = [
		[Vector3(0.0, 0.8, 0.075)],
		[Vector3(-0.05, 0.62, 0.06)],
		[Vector3(-0.13, 0.34, 0.05), Vector3(0.1, 0.6, 0.06)],
		[
			Vector3(-0.2, 0.5, 0.045),
			Vector3(-0.05, 0.7, 0.055),
			Vector3(0.1, 0.38, 0.04),
			Vector3(0.21, 0.2, 0.03)
		]
	][n % 4]
	for s: Vector3 in sitters:
		var y0: float = h - 0.02
		var bend: float = 0.1 if n % 4 == 1 else 0.0
		b.on("linen", Color(0.78, 0.86, 0.9), 0.04).slab(
			PackedVector2Array(
				[
					Vector2(s.x + s.z, y0),
					Vector2(s.x - s.z, y0),
					Vector2(s.x - s.z * 0.5 + bend * 0.4, y0 - s.y * 0.6),
					Vector2(s.x + bend, y0 - s.y),
					Vector2(s.x + s.z * 0.6 + bend * 0.4, y0 - s.y * 0.55)
				]
			),
			0.02,
			0.028,
			0.0
		)
	b.on("gold").box(Vector3(-0.13, -h - 0.2, 0.0), Vector3(0.13, -h - 0.13, 0.015), 0.004)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Somebody was told to make it festive.
static func _bunting(to: Backing, box: Rect2, parts: Dictionary) -> void:
	var n: int = maxi(2, roundi(box.size.x / 1.3))
	for k: int in n:
		var b := Bundle.new()
		b.rng.seed = k
		var w: float = box.size.x / n
		var line := PackedVector3Array()
		for i: int in 9:
			var t: float = i / 8.0
			line.append(Vector3((t - 0.5) * w, -0.24 * sin(t * PI), 0.0))
		b.on("rope").tube(line, 0.01, 5)
		for i: int in 5:
			var t: float = (i + 0.5) / 5.0
			var x: float = (t - 0.5) * w
			var y: float = -0.24 * sin(t * PI)
			b.on("linen", [MADDER * 1.4, CREAM, INK * 1.6][(i + k) % 3], 0.08).slab(
				PackedVector2Array(
					[Vector2(x - 0.09, y), Vector2(x, y - 0.24), Vector2(x + 0.09, y)]
				),
				-0.006,
				0.006,
				0.001,
				true
			)
		to._patch(
			b, Vector3(box.position.x + w * (k + 0.5), box.end.y - 0.32, Backing.Z + 0.9), parts
		)
