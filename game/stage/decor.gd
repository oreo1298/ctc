# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Decor
extends RefCounted
## What hangs on the walls in Saffron Reach. Every piece leans on the castle
## through Backing and comes down with it.

const ROOMS: Array[String] = [
	"bazaar", "tiled", "workshop", "study", "cistern", "tomb", "powder_works", "throne"
]
const TILE: float = 0.2


static func furnish(
	to: Backing, r: Dictionary, box: Rect2, look: String, holes: Array[Rect2], parts: Dictionary
) -> void:
	var mid: float = box.get_center().x
	var foot: float = box.position.y + 0.1
	match look:
		"bazaar":
			for x: float in _free(box, holes, 1.15, 0.85):
				_rug(to, Vector2(x, box.end.y - 0.42), Vector2(0.94, 1.5), parts)
			_lantern(to, Vector2(mid, box.end.y - 0.2), 0.5, parts)
		"tiled":
			_dado(to, box, holes, 1.0, parts)
			_lantern(to, Vector2(mid - 0.3, box.end.y - 0.2), 0.42, parts)
		"throne":
			_dado(to, box, holes, 1.4, parts)
			for x: float in [box.position.x + 1.15, box.end.x - 0.95]:
				_rug(to, Vector2(x, box.end.y - 0.45), Vector2(0.9, 1.9), parts)
			if r.has("seat"):
				var b := Bundle.new()
				b.kits.clear()
				Bazaar.throne(b, Vector2(1.15, 1.7))
				to._patch(b, Vector3(float(r["seat"]), foot + 0.75, Backing.Z + 0.72), parts)
		"study":
			for x: float in _free(box, holes, 1.0, 0.7):
				_scrolls(to, Vector2(x, foot + 1.72), parts)
				break
		"workshop":
			_tools(to, Vector2(box.position.x + 1.3, foot + 2.1), parts)
			_drawing(to, Vector2(mid + 0.2, foot + 2.0), parts)
		"tomb":
			_frieze(to, box, parts)
		"powder_works":
			_fuses(to, Vector2(box.position.x + 0.75, foot + 2.05), parts)
			_notice(to, Vector2(box.end.x - 0.95, foot + 1.9), parts)
		"cistern":
			_rope_pot(to, Vector2(mid, box.end.y - 0.2), parts)


## Places along a wall for something `wide`, clear of doors and windows.
static func _free(box: Rect2, holes: Array[Rect2], wide: float, margin: float) -> Array[float]:
	var out: Array[float] = []
	var x: float = box.position.x + margin
	while x <= box.end.x - margin + 0.01:
		var ok: bool = true
		for h: Rect2 in holes:
			ok = ok and absf(h.get_center().x - x) > h.size.x * 0.5 + wide * 0.5 + 0.12
		if ok:
			out.append(x)
			x += wide + 0.35
		else:
			x += 0.1
	return out


# ------------------------------------------------------------------ carpets ---
## Woven knot by knot, or near enough: a border, a field and three medallions.
static func _rug(to: Backing, top: Vector2, s: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = hash(str(top))
	var ground: Color = [Bazaar.MADDER, Bazaar.INDIGO, Bazaar.MADDER * 0.8][b.rng.randi() % 3]
	var other: Color = Bazaar.INDIGO if ground.r > ground.b else Bazaar.MADDER
	var knot: float = 0.047
	var nx: int = roundi(s.x / knot) | 1
	var ny: int = roundi(s.y / knot) | 1
	for j: int in ny:
		var run: int = 0
		var was: Color = Color.BLACK
		for i: int in nx + 1:
			var c: Color = Color.TRANSPARENT if i == nx else _weave(i, j, nx, ny, ground, other)
			if i > 0 and c != was:
				var x0: float = (run / float(nx) - 0.5) * s.x
				var x1: float = (i / float(nx) - 0.5) * s.x
				var y: float = -s.y * j / ny
				var hang: float = 0.05 + 0.014 * sin((x0 + x1) * 6.0 + top.x)
				b.on("linen", was, 0.05).box(
					Vector3(x0, y - s.y / ny, 0.0), Vector3(x1, y, hang), 0.0
				)
				run = i
			was = c
	for i: int in 24:
		var x: float = lerpf(-s.x * 0.49, s.x * 0.49, i / 23.0)
		b.on("linen", Bazaar.CREAM * 0.8, 0.1).box(
			Vector3(x - 0.007, -s.y - 0.09, 0.02), Vector3(x + 0.007, -s.y, 0.035), 0.0
		)
	b.on("oak").tube(
		PackedVector3Array(
			[Vector3(-s.x * 0.5 - 0.08, 0.02, 0.05), Vector3(s.x * 0.5 + 0.08, 0.02, 0.05)]
		),
		0.026,
		7
	)
	to._patch(b, Vector3(top.x, top.y, Backing.Z), parts)


static func _weave(i: int, j: int, nx: int, ny: int, ground: Color, other: Color) -> Color:
	var edge: int = mini(mini(i, nx - 1 - i), mini(j, ny - 1 - j))
	if edge == 0:
		return other * 0.7
	if edge == 1:
		return Bazaar.CREAM * 0.8
	if edge < 4:
		return other if (i + j) % 4 < 2 else Bazaar.OCHRE
	if edge == 4:
		return Bazaar.CREAM * 0.8
	var c: float = (nx - 1) * 0.5
	var step: float = (ny - 1) / 3.0
	var k: int = clampi(int(j / step), 0, 2)
	var far: float = absf(i - c) + absf(j - (k + 0.5) * step) * 0.8
	var big: float = c - 4.5
	if far < big * 0.24:
		return Bazaar.CREAM * 0.8
	if far < big * 0.5:
		return Bazaar.OCHRE
	if far < big * 0.78:
		return other
	if far < big:
		return Bazaar.CREAM * 0.8
	return ground


# -------------------------------------------------------------------- tiles ---
## Glazed tile up to the height of a hand, in stars.
static func _dado(
	to: Backing, box: Rect2, holes: Array[Rect2], tall: float, parts: Dictionary
) -> void:
	var cols: int = maxi(1, int(box.size.x / TILE))
	var rows: int = int(tall / TILE)
	var per: int = 4
	for block: int in range(0, cols, per):
		var b := Bundle.new()
		b.rng.seed = hash(str(box) + str(block))
		var at := Vector2(box.position.x + (block + per * 0.5) * TILE, box.position.y + 0.1)
		for i: int in range(block, mini(cols, block + per)):
			for j: int in rows:
				var p := Vector2((i + 0.5) * TILE + box.position.x, at.y + (j + 0.5) * TILE)
				var clear: bool = b.rng.randf() > 0.03
				for h: Rect2 in holes:
					clear = clear and not h.grow(0.2).has_point(p)
				if clear:
					_tile(b, p - at, (i + j) % 2 == 0, j == rows - 1)
		if not b.kits.is_empty():
			to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _tile(b: Bundle, p: Vector2, even: bool, last: bool) -> void:
	var h: float = TILE * 0.5 - 0.005
	if last:
		b.on("glaze", Bazaar.COBALT, 0.12).box(
			Vector3(p.x - h, p.y - h, 0.0), Vector3(p.x + h, p.y - h * 0.1, 0.07), 0.012
		)
		return
	b.on("glaze", Bazaar.TURQUOISE if even else Bazaar.CREAM * 0.9, 0.14).box(
		Vector3(p.x - h, p.y - h, 0.0), Vector3(p.x + h, p.y + h, 0.052), 0.008
	)
	var star: Color = Bazaar.CREAM * 0.9 if even else Bazaar.COBALT
	for turn: float in [0.0, PI * 0.25]:
		(
			b
			. place(
				"glaze", Transform3D(Basis(Vector3(0, 0, 1), turn), Vector3(p.x, p.y, 0.0)), star
			)
			. box(Vector3(-h * 0.5, -h * 0.5, 0.05), Vector3(h * 0.5, h * 0.5, 0.057), 0.0)
		)
	b.move(Transform3D.IDENTITY)
	b.on("glaze", Bazaar.OCHRE, 0.1).lump(Vector3(p.x, p.y, 0.057), Vector3(0.022, 0.022, 0.006), 7)


static func _lantern(to: Backing, top: Vector2, drop: float, parts: Dictionary) -> void:
	if to.unlit:
		return
	var b := Bundle.new()
	b.rng.seed = hash(str(top))
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), 0.01, 5)
	Bazaar.lamp(b, Vector3(0, -drop - 0.2, 0), Vector2(0.34, 0.34))
	var p: Backing.Patch = to._patch(b, Vector3(top.x, top.y, Backing.Z + 0.42), parts)
	var l := OmniLight3D.new()
	l.position = Vector3(0, -drop - 0.2, 0.25)
	l.light_color = Color(1.0, 0.8, 0.56) if Data.look_id == "frost" else Color(1.0, 0.7, 0.38)
	l.light_energy = 0.45 * float(Data.look.get("lamps", 1.0))
	l.omni_range = 2.6
	l.omni_attenuation = 1.3
	p.node.add_child(l)


# -------------------------------------------------------------------- trades ---
static func _scrolls(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = hash(str(at))
	b.on("oak", Color(0.8, 0.7, 0.6)).box(Vector3(-0.5, -0.42, 0.0), Vector3(0.5, 0.42, 0.05), 0.01)
	for i: int in 6:
		var x: float = -0.5 + i * 0.2
		b.on("oak", Color(0.8, 0.7, 0.6)).box(
			Vector3(x - 0.012, -0.42, 0.0), Vector3(x + 0.012, 0.42, 0.3), 0.005
		)
	for j: int in 5:
		var y: float = -0.42 + j * 0.21
		b.on("oak", Color(0.8, 0.7, 0.6)).box(
			Vector3(-0.51, y - 0.012, 0.0), Vector3(0.51, y + 0.012, 0.3), 0.005
		)
	for i: int in 5:
		for j: int in 4:
			for k: int in b.rng.randi() % 4:
				var o := Vector3(
					-0.4 + i * 0.2 + [-0.045, 0.045, 0.0][k],
					-0.365 + j * 0.21 + (0.07 if k == 2 else 0.0),
					0.06
				)
				b.on("linen", Color(0.95, 0.84, 0.62), 0.12).tube(
					PackedVector3Array([o, o + Vector3(0, 0, b.rng.randf_range(0.22, 0.32))]),
					0.036,
					8
				)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _tools(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 12
	b.on("oak").box(Vector3(-0.72, -0.05, 0.0), Vector3(0.72, 0.05, 0.05), 0.01)
	for i: int in 7:
		var x: float = -0.6 + i * 0.2
		b.on("oak").tube(
			PackedVector3Array([Vector3(x, 0, 0.04), Vector3(x, 0.02, 0.13)]), 0.014, 5
		)
		if i % 3 == 1:
			b.on("wood").tube(
				PackedVector3Array([Vector3(x, 0.05, 0.1), Vector3(x, -0.4, 0.1)]), 0.02, 6
			)
			b.on("oak", Color(0.8, 0.7, 0.6)).lathe(
				PackedVector2Array(
					[
						Vector2(0.05, 0.02),
						Vector2(0.075, 0.05),
						Vector2(0.07, 0.2),
						Vector2(0.0, 0.22)
					]
				),
				Vector3(x, 0.0, 0.11),
				10
			)
		else:
			var long: float = b.rng.randf_range(0.26, 0.46)
			b.on("steel").box(
				Vector3(x - 0.018, -long, 0.09), Vector3(x + 0.018, -0.02, 0.11), 0.006, true
			)
			b.on("wood").tube(
				PackedVector3Array([Vector3(x, -0.02, 0.1), Vector3(x, 0.12, 0.1)]), 0.024, 7
			)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## The client as he would like to be, with measurements.
static func _drawing(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("linen", Color(0.92, 0.82, 0.62)).box(
		Vector3(-0.42, -0.6, 0.0), Vector3(0.42, 0.6, 0.012), 0.004
	)
	var ink := func(path: Array) -> void:
		var p := PackedVector3Array()
		for q: Vector2 in path:
			p.append(Vector3(q.x, q.y, 0.014))
		b.on("cinder").tube(p, 0.007, 4)
	ink.call(
		[Vector2(-0.12, -0.45), Vector2(-0.1, 0.0), Vector2(-0.18, 0.18), Vector2(-0.05, 0.24)]
	)
	ink.call([Vector2(0.12, -0.45), Vector2(0.1, 0.0), Vector2(0.18, 0.18), Vector2(0.05, 0.24)])
	ink.call([Vector2(-0.2, -0.45), Vector2(0.2, -0.45)])
	var head: Array = []
	for i: int in 13:
		head.append(Vector2(cos(TAU * i / 12.0) * 0.07, 0.32 + sin(TAU * i / 12.0) * 0.085))
	ink.call(head)
	ink.call(
		[
			Vector2(-0.08, 0.4),
			Vector2(-0.09, 0.5),
			Vector2(-0.03, 0.44),
			Vector2(0.0, 0.52),
			Vector2(0.03, 0.44),
			Vector2(0.09, 0.5),
			Vector2(0.08, 0.4)
		]
	)
	for y: float in [-0.45, 0.4]:
		ink.call([Vector2(0.24, y), Vector2(0.36, y)])
	ink.call([Vector2(0.3, -0.45), Vector2(0.3, 0.4)])
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Two rows of relatives on a painted wall, all walking towards somebody who
## is much bigger than they are. Above them, the sky, which he also owns.
static func _frieze(to: Backing, box: Rect2, parts: Dictionary) -> void:
	var step: float = 0.44
	var n: int = int((box.size.x - 0.3) / step)
	var skins: Array[Color] = [Color(0.62, 0.36, 0.2), Color(0.5, 0.28, 0.16)]
	for k: int in range(0, n, 2):
		var b := Bundle.new()
		b.rng.seed = k * 3 + 1
		var at := Vector2(box.position.x + 0.35 + (k + 0.5) * step, box.position.y + 1.15)
		b.on("plaster", Color(0.92, 0.82, 0.62), 0.03).box(
			Vector3(-step, -0.12, -0.02), Vector3(step, box.end.y - at.y - 0.25, 0.045), 0.0
		)
		for q: int in 2:
			var x: float = (q - 0.5) * step
			var last: bool = k + q >= n - 2
			if last:
				continue
			var robe: Color = [Bazaar.CREAM, Bazaar.TURQUOISE, Bazaar.MADDER, Bazaar.OCHRE][
				(k + q) % 4
			]
			_walker(b, Vector3(x, 0.0, 0.046), 0.62, robe, skins[(k + q) % 2])
			_walker(b, Vector3(x + 0.1, 0.86, 0.046), 0.56, skins[q] * 0.9, skins[1 - q])
		for y: float in [-0.06, 0.76]:
			b.on("glaze", Bazaar.COBALT, 0.08).box(
				Vector3(-step, y, 0.045), Vector3(step, y + 0.045, 0.056), 0.0
			)
		for i: int in 5:
			b.on("gold").lump(
				Vector3(b.rng.randf_range(-step, step), 1.62 + b.rng.randf() * 0.3, 0.05),
				Vector3(0.022, 0.022, 0.008),
				5
			)
		to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)
	var h := Bundle.new()
	h.rng.seed = 9
	_walker(h, Vector3(0, 0, 0.05), 1.42, Bazaar.CREAM, skins[0], -1.0)
	h.on("gold").box(Vector3(-0.17, 1.44, 0.05), Vector3(0.17, 1.5, 0.07), 0.004)
	for i: int in 3:
		h.on("gold").slab(
			PackedVector2Array(
				[
					Vector2(-0.16 + i * 0.11, 1.5),
					Vector2(-0.06 + i * 0.11, 1.5),
					Vector2(-0.11 + i * 0.11, 1.62)
				]
			),
			0.05,
			0.07,
			0.004
		)
	var x1: float = box.position.x + 0.35 + (n - 1) * step
	to._patch(h, Vector3(x1, box.position.y + 1.13, Backing.Z), parts)


## Somebody in profile, one foot in front of the other, carrying a jar.
static func _walker(
	b: Bundle, at: Vector3, h: float, robe: Color, flesh: Color, way: float = 1.0
) -> void:
	var flat := func(tint: Color, pts: Array, surface: String = "glaze") -> void:
		var poly := PackedVector2Array()
		for p: Vector2 in pts:
			poly.append(Vector2(at.x + p.x * h * way, at.y + p.y * h))
		if MeshKit.area(poly) < 0.0:
			poly.reverse()
		b.on(surface, tint, 0.04).slab(poly, at.z, at.z + 0.01, 0.002)
	flat.call(
		flesh, [Vector2(-0.12, 0), Vector2(0.0, 0), Vector2(-0.02, 0.34), Vector2(-0.08, 0.34)]
	)
	flat.call(flesh, [Vector2(0.06, 0), Vector2(0.19, 0), Vector2(0.07, 0.34), Vector2(0.01, 0.34)])
	flat.call(
		robe, [Vector2(-0.13, 0.2), Vector2(0.13, 0.2), Vector2(0.06, 0.55), Vector2(-0.06, 0.55)]
	)
	flat.call(
		robe * 0.85,
		[Vector2(-0.06, 0.53), Vector2(0.06, 0.53), Vector2(0.12, 0.79), Vector2(-0.12, 0.79)]
	)
	flat.call(
		flesh, [Vector2(0.08, 0.76), Vector2(0.11, 0.7), Vector2(0.28, 0.6), Vector2(0.3, 0.65)]
	)
	flat.call(
		flesh,
		[
			Vector2(-0.05, 0.8),
			Vector2(0.03, 0.8),
			Vector2(0.06, 0.86),
			Vector2(0.1, 0.9),
			Vector2(0.05, 0.97),
			Vector2(-0.05, 0.98)
		]
	)
	flat.call(
		Color(0.09, 0.07, 0.07),
		[
			Vector2(-0.1, 0.8),
			Vector2(-0.03, 0.8),
			Vector2(0.0, 0.99),
			Vector2(-0.07, 1.01),
			Vector2(-0.12, 0.93)
		]
	)
	if h < 1.0:
		flat.call(
			Bazaar.OCHRE,
			[
				Vector2(0.27, 0.64),
				Vector2(0.37, 0.64),
				Vector2(0.4, 0.75),
				Vector2(0.34, 0.83),
				Vector2(0.29, 0.83),
				Vector2(0.24, 0.75)
			]
		)
	else:
		flat.call(
			Color(1, 1, 1),
			[Vector2(0.27, 0.1), Vector2(0.3, 0.1), Vector2(0.3, 1.0), Vector2(0.27, 1.0)],
			"gold"
		)


static func _fuses(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("oak").box(Vector3(-0.6, -0.04, 0.0), Vector3(0.6, 0.04, 0.05), 0.01)
	for i: int in 3:
		var x: float = -0.4 + i * 0.4
		b.on("oak").tube(
			PackedVector3Array([Vector3(x, 0, 0.04), Vector3(x, 0.03, 0.18)]), 0.018, 6
		)
		for k: int in 4:
			var loop := PackedVector3Array()
			var r: float = 0.13 + 0.02 * k
			for q: int in 17:
				var a: float = TAU * q / 16.0
				loop.append(Vector3(x + sin(a) * r * 0.8, -r - 0.02 + cos(a) * r, 0.07 + k * 0.02))
			b.on("rope", [Bazaar.MADDER * 1.6, Color.WHITE, Bazaar.OCHRE * 1.4][i]).tube(
				loop, 0.012, 5
			)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## A flame, crossed out. Then a spark, crossed out. Then, in another hand, a
## thumbs-up.
static func _notice(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("wood", Color(1.1, 1.0, 0.86)).box(
		Vector3(-0.34, -0.28, 0.0), Vector3(0.34, 0.28, 0.04), 0.012
	)
	b.on("linen", Color(0.8, 0.3, 0.06)).slab(
		PackedVector2Array(
			[
				Vector2(-0.07, -0.17),
				Vector2(0.07, -0.17),
				Vector2(0.11, -0.06),
				Vector2(0.05, 0.05),
				Vector2(0.0, 0.19),
				Vector2(-0.06, 0.05),
				Vector2(-0.11, -0.06)
			]
		),
		0.04,
		0.048,
		0.003
	)
	for way: float in [-1.0, 1.0]:
		b.on("cinder").tube(
			PackedVector3Array(
				[Vector3(-0.22 * way, -0.2, 0.052), Vector3(0.22 * way, 0.2, 0.052)]
			),
			0.018,
			5
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _rope_pot(to: Backing, top: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("rope").tube(PackedVector3Array([Vector3.ZERO, Vector3(0.01, -1.5, 0)]), 0.018, 6)
	Bazaar.jar_at(b, Vector3(0.0, -1.78, 0), 0.17, 0.44, Color(0.95, 0.82, 0.7), Bazaar.TURQUOISE)
	to._patch(b, Vector3(top.x, top.y, Backing.Z + 0.5), parts)
