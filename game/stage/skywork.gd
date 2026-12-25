# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Skywork
extends RefCounted
## What they build with in Skyreach: cards, balloons, wicker, brass pipes, a
## clock, a tree and somebody's nest (docs/DESIGN.md §2).

const KNOWN: Array[String] = [
	"rod",
	"card",
	"pack",
	"deck",
	"wicker",
	"balloon",
	"mooring",
	"drum",
	"pipe",
	"funnel",
	"nest",
	"nest_rim",
	"clutch",
	"clock_door",
	"lintel",
	"tray",
	"clockwork",
	"pendulum",
	"trunk",
	"limb",
	"stool",
]
const RED := Color(0.62, 0.075, 0.07)
const INK := Color(0.045, 0.045, 0.055)
const PAPER := Color(1.0, 0.95, 0.84)
const CANE := Color(1.0, 0.82, 0.58)
const VERDIGRIS := Color(0.55, 0.86, 0.76)
## Pairs of silk, as Cousin Balduin had them in the shop.
const SILKS: Array = [
	[Color(0.62, 0.1, 0.07), Color(1.0, 0.86, 0.6)],
	[Color(0.78, 0.42, 0.08), Color(0.96, 0.9, 0.76)],
	[Color(0.1, 0.24, 0.34), Color(0.95, 0.74, 0.34)],
]


static func knows(style: String) -> bool:
	return style in KNOWN


static func build(b: Bundle, spec: Dictionary, o: PackedVector2Array, z: Vector2) -> void:
	var s: Vector2 = spec["size"]
	match str(spec["style"]):
		"rod":
			_rod(b, s)
		"card":
			_card(b, s, str(spec.get("of", "s1")))
		"pack":
			_pack(b, s)
		"deck":
			_deck(b, s)
		"wicker":
			_wicker(b, s)
		"balloon":
			_balloon(b, s.x * 0.5, float(spec.get("tone", 1.0)))
		"mooring":
			_mooring(b, s)
		"drum":
			_drum(b, s.x * 0.5, z)
		"pipe":
			_pipe(b, s, float(spec.get("z", 1.0)))
		"funnel":
			_funnel(b, s, float(spec.get("z", 1.0)))
		"nest":
			_nest(b, s)
		"nest_rim":
			_sticks(b, Vector3(s.x * 0.62, s.y * 0.6, 0.75), 46, 0.5)
		"clutch":
			_clutch(b, s.x * 0.5)
		"clock_door":
			_clock_door(b, s)
		"lintel":
			_lintel(b, s)
		"tray":
			_tray(b, s)
		"clockwork":
			_clockwork(b, s)
		"pendulum":
			_pendulum(b, s.x * 0.5)
		"trunk":
			_trunk(b, o)
		"limb":
			_limb(b, spec, o)
		"stool":
			_stool(b, s)


# --------------------------------------------------------- against lightning ---
## Wrought by hand, gilded at the tip, and a good deal higher than anybody
## else's.
static func _rod(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	b.on("iron", Color.WHITE * 1.2).lathe(
		PackedVector2Array(
			[
				Vector2(0.24, -h),
				Vector2(0.24, -h + 0.06),
				Vector2(0.11, -h + 0.16),
				Vector2(0.07, -h + 0.5),
				Vector2(0.05, h * 0.5),
				Vector2(0.028, h - 0.34)
			]
		),
		Vector3.ZERO,
		12
	)
	for y: float in [-h * 0.62, -h * 0.1, h * 0.52]:
		b.on("bronze", VERDIGRIS).lump(Vector3(0, y, 0), Vector3(0.11, 0.1, 0.11), 12)
	b.on("gold").lathe(
		PackedVector2Array(
			[
				Vector2(0.03, h - 0.4),
				Vector2(0.075, h - 0.34),
				Vector2(0.045, h - 0.27),
				Vector2(0.022, h - 0.2),
				Vector2(0.0, h + 0.16)
			]
		),
		Vector3.ZERO,
		10
	)
	# North, south, and two more.
	var at: float = h * 0.2
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var out := Vector3(cos(a), 0.0, sin(a) * 0.7)
		b.on("iron").tube(
			PackedVector3Array([Vector3(0, at, 0), Vector3(0, at, 0) + out * 0.42]), 0.014, 6
		)
		b.on("gold").lump(Vector3(0, at, 0) + out * 0.45, Vector3.ONE * 0.05, 8)
	var curl := PackedVector3Array()
	for i: int in 15:
		var t: float = i / 14.0
		curl.append(
			Vector3(cos(t * 5.0) * (0.3 - 0.2 * t), -h * 0.36 + t * 0.5, sin(t * 5.0) * 0.2)
		)
	b.on("iron").tube(curl, 0.012, 5)


# ----------------------------------------------------------------- cards ---
## Seen from the end, a card is a white line. So the number is on the end too.
static func _card(b: Bundle, s: Vector2, of: String) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var suit: String = of.left(1)
	var n: int = int(of.substr(1))
	var ink: Color = RED if suit in ["h", "d"] else INK
	b.on("glaze", PAPER, 0.03).box(Vector3(-w, -h, -1.12), Vector3(w, h, 1.12), 0.035, true)
	# The back of it, for whoever looks up.
	b.on("linen", RED * 1.1, 0.04).box(
		Vector3(-w + 0.12, -h - 0.004, -1.0), Vector3(w - 0.12, -h + 0.01, 1.0), 0.0, true
	)
	var k: MeshKit = b.on("linen", PAPER, 0.0)
	var step: float = 0.3
	var x: float = -w + 0.3
	while x < w - 0.28:
		for z: float in [-0.75, -0.25, 0.25, 0.75]:
			k.xf = Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(x, -h - 0.006, z))
			k.box(Vector3(-0.07, 0, -0.07), Vector3(0.07, 0.008, 0.07), 0.0, true)
		x += step
	k.xf = Transform3D.IDENTITY
	# And the face.
	var pips: int = mini(n, 10)
	var cols: int = 1 if pips < 4 else 2
	var rows: int = ceili(pips / float(cols))
	for i: int in pips:
		var col: float = 0.0 if cols == 1 else (i % 2) - 0.5
		var row: float = 0.0 if rows == 1 else (i / cols) / float(rows - 1) - 0.5
		var at := Vector3(row * (s.x - 0.9), h, col * 1.0)
		_pip(b, Transform3D(Basis(Vector3(0, 0, 1), 0.0), at), suit, 0.24, ink)
	for side: float in [-1.0, 1.0]:
		var end := Transform3D(
			Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(side * (w - 0.42), 0.0, 1.12)
		)
		_pip(b, end, suit, h * 0.78, ink)
		_number(b, Vector3(side * (w - 0.18), 0.0, 1.122), n, h * 1.35, ink)


## One suit lying flat on `at`, its top towards -z.
static func _pip(b: Bundle, at: Transform3D, suit: String, r: float, ink: Color) -> void:
	var shape := PackedVector2Array()
	match suit:
		"d":
			shape = PackedVector2Array(
				[Vector2(0, -1), Vector2(0.7, 0), Vector2(0, 1), Vector2(-0.7, 0)]
			)
		"h", "s":
			for i: int in 18:
				var a: float = TAU * i / 18.0
				var p := Vector2(
					pow(sin(a), 3.0),
					(
						0.8125 * cos(a)
						- 0.3125 * cos(2.0 * a)
						- 0.125 * cos(3.0 * a)
						- 0.0625 * cos(4.0 * a)
					)
				)
				shape.append(p * (Vector2(1, 1) if suit == "h" else Vector2(1, -1)))
		_:
			for i: int in 24:
				var a: float = TAU * i / 24.0 + PI * 0.5
				var q: float = 0.62 + 0.34 * absf(cos(a * 1.5 - PI * 0.75))
				shape.append(Vector2(cos(a), sin(a)) * q)
	if MeshKit.area(shape) < 0.0:
		shape.reverse()
	for i: int in shape.size():
		shape[i] *= r
	var lying := at * Transform3D(Basis(Vector3(1, 0, 0), -PI * 0.5), Vector3.ZERO)
	var k: MeshKit = b.place("glaze", lying, ink)
	k.slab(shape, -0.004, 0.006, 0.0, false)
	if suit in ["s", "c"]:
		k.slab(
			PackedVector2Array(
				[
					Vector2(-0.3, -1.1) * r,
					Vector2(0.3, -1.1) * r,
					Vector2(0.06, 0.0) * r,
					Vector2(-0.06, 0.0) * r
				]
			),
			-0.004,
			0.006,
			0.0,
			false
		)
	b.move(Transform3D.IDENTITY)


## In strokes, as on a calendar.
static func _number(b: Bundle, at: Vector3, n: int, tall: float, ink: Color) -> void:
	const SEGMENTS: Array = [
		[1, 2, 4, 5, 6, 7],
		[3, 6],
		[1, 3, 4, 5, 7],
		[1, 3, 4, 6, 7],
		[2, 3, 4, 6],
		[1, 2, 4, 6, 7],
		[1, 2, 4, 5, 6, 7],
		[1, 3, 6],
		[1, 2, 3, 4, 5, 6, 7],
		[1, 2, 3, 4, 6, 7]
	]
	var h: float = tall * 0.5
	var w: float = tall * 0.24
	var t: float = tall * 0.075
	var k: MeshKit = b.on("glaze", ink, 0.0)
	for g: int in SEGMENTS[n % 10]:
		var a: Vector2 = [
			Vector2(-w, h),
			Vector2(-w, 0),
			Vector2(w, 0),
			Vector2(-w, 0),
			Vector2(-w, -h),
			Vector2(w, -h),
			Vector2(-w, -h)
		][g - 1]
		var c: Vector2 = [
			Vector2(w, h),
			Vector2(-w, h),
			Vector2(w, h),
			Vector2(w, 0),
			Vector2(-w, 0),
			Vector2(w, 0),
			Vector2(w, -h)
		][g - 1]
		k.box(
			at + Vector3(minf(a.x, c.x) - t, minf(a.y, c.y) - t, -0.004),
			at + Vector3(maxf(a.x, c.x) + t, maxf(a.y, c.y) + t, 0.004),
			0.0,
			false
		)


## The rest of them, squared off by somebody with a ruler.
static func _pack(b: Bundle, s: Vector2) -> void:
	var n: int = 5
	for i: int in n:
		var y: float = lerpf(-s.y * 0.5, s.y * 0.5, i / float(n))
		var turn := Basis(Vector3.UP, b.rng.randf_range(-0.06, 0.06))
		b.place("glaze", Transform3D(turn, Vector3(0, y, 0)), PAPER).box(
			Vector3(-s.x * 0.5, 0.002, -0.85), Vector3(s.x * 0.5, s.y / n - 0.004, 0.85), 0.01, true
		)
	b.place("linen", Transform3D(Basis.IDENTITY, Vector3(0, s.y * 0.5, 0)), RED * 1.1).box(
		Vector3(-s.x * 0.44, 0.0, -0.78), Vector3(s.x * 0.44, 0.006, 0.78), 0.0, true
	)
	b.move(Transform3D.IDENTITY)


# ------------------------------------------------------------------- aloft ---
static func _deck(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = maxi(3, roundi(s.x / 0.26))
	for k: int in n:
		var x0: float = lerpf(-w, w, k / float(n)) + 0.005
		var x1: float = lerpf(-w, w, (k + 1) / float(n)) - 0.005
		b.on("wood", Color.WHITE, 0.14).box(
			Vector3(x0, h * 0.35, -1.3),
			Vector3(x1, h, 1.3 + b.rng.randf_range(-0.03, 0.03)),
			0.012,
			true
		)
	# Two keels under it, cambered, with the grain running along.
	for z: float in [-0.95, 1.12]:
		b.on("oak", Color.WHITE, 0.05).slab(
			PackedVector2Array(
				[
					Vector2(-w, h * 0.35),
					Vector2(-w * 0.86, -h),
					Vector2(w * 0.86, -h),
					Vector2(w, h * 0.35)
				]
			),
			z - 0.09,
			z + 0.09,
			0.02,
			true
		)
	# And what it hangs by goes round the whole of it.
	var turns: int = maxi(2, roundi(s.x / 2.4))
	for i: int in turns:
		var x: float = lerpf(-w * 0.8, w * 0.8, i / float(turns - 1))
		for d: float in [-0.035, 0.035]:
			b.on("rope").tube(
				PackedVector3Array(
					[
						Vector3(x + d, h + 0.03, -1.32),
						Vector3(x + d, h + 0.03, 1.33),
						Vector3(x + d, -h - 0.03, 1.25),
						Vector3(x + d, -h - 0.03, -1.1)
					]
				),
				0.03,
				6
			)


## Withies round canes: it weighs nothing and creaks all night.
static func _wicker(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5 - 0.02
	var deep: float = 1.02
	var canes: Array[Vector2] = []
	for z: float in [-deep, -deep / 3.0, deep / 3.0, deep]:
		canes.append(Vector2(-w, z))
	for z: float in [deep, deep / 3.0, -deep / 3.0, -deep]:
		canes.append(Vector2(w, z))
	for c: Vector2 in canes:
		b.on("wood", CANE * 0.8, 0.08).tube(
			PackedVector3Array([Vector3(c.x, -h, c.y), Vector3(c.x, h, c.y)]), 0.026, 6
		)
	var rows: int = maxi(5, roundi(s.y / 0.095))
	for r: int in rows:
		var y: float = lerpf(-h + 0.04, h - 0.04, r / float(rows - 1))
		var path := PackedVector3Array()
		for i: int in canes.size() + 1:
			var c: Vector2 = canes[i % canes.size()]
			var out: float = 0.036 if (i + r) % 2 == 0 else -0.026
			path.append(
				Vector3(
					c.x + signf(c.x) * out, y, c.y + (signf(c.y) * out if absf(c.y) > 0.9 else 0.0)
				)
			)
		b.on("wood", CANE * lerpf(0.72, 1.05, b.rng.randf()), 0.12).tube(path, s.y / rows * 0.42, 5)
	# A rolled rim, top and bottom.
	for y: float in [-h + 0.02, h - 0.02]:
		var rim := PackedVector3Array()
		for i: int in canes.size() + 1:
			var c: Vector2 = canes[i % canes.size()]
			rim.append(Vector3(c.x * 1.04, y, c.y * 1.03))
		b.on("wood", CANE * 0.9, 0.05).tube(rim, 0.045, 7)


## Silk in twelve gores, in a net, with a lamp under it that he says is safe.
static func _balloon(b: Bundle, r: float, tone: float) -> void:
	const GORES: int = 12
	const ACROSS: int = 5
	const DOWN: int = 20
	var pair: Array = SILKS[int(round((tone - 0.8) * 10.0)) % SILKS.size()]
	for g: int in GORES:
		var k: MeshKit = b.on("silk", pair[g % 2], 0.04)
		var rows: Array[PackedVector3Array] = []
		for j: int in DOWN + 1:
			var t: float = j / float(DOWN)
			var a: float = lerpf(0.0, PI * 0.93, t)
			var out: float = sin(a) * r
			var y: float = cos(a) * r
			if t > 0.62:
				# Drawn in to a neck.
				var n: float = (t - 0.62) / 0.38
				out = lerpf(out, 0.2 + 0.25 * (1.0 - n), n * n)
				y -= n * n * 0.42
			var ring := PackedVector3Array()
			for i: int in ACROSS + 1:
				var u: float = i / float(ACROSS)
				var th: float = TAU * (g + u) / GORES
				var full: float = 1.0 + 0.055 * sin(u * PI) - 0.018
				ring.append(Vector3(sin(th) * out * full, y, cos(th) * out * full * 0.97))
			rows.append(ring)
		_sheet(k, rows)
	# The net.
	for g: int in GORES:
		var seam := PackedVector3Array()
		for j: int in 11:
			var a: float = lerpf(0.05, PI * 0.62, j / 10.0)
			var th: float = TAU * g / GORES
			seam.append(Vector3(sin(th) * sin(a), cos(a), cos(th) * sin(a) * 0.97) * (r + 0.012))
		seam.append(Vector3(sin(TAU * g / GORES) * 0.3, -r - 0.42, cos(TAU * g / GORES) * 0.3))
		b.on("rope", Color(0.8, 0.72, 0.6), 0.05).tube(seam, 0.016, 4)
	for a: float in [0.62, 1.12, 1.57]:
		var hoop := PackedVector3Array()
		for i: int in 33:
			var th: float = TAU * i / 32.0
			hoop.append(Vector3(sin(th) * sin(a), cos(a), cos(th) * sin(a) * 0.97) * (r * 1.045))
		b.on("rope", Color(0.8, 0.72, 0.6), 0.05).tube(hoop, 0.015 if a < 1.5 else 0.03, 4)
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.3, 0.0), Vector2(0.33, 0.04), Vector2(0.3, 0.08)]),
		Vector3(0, -r - 0.45, 0),
		18
	)
	b.on("bronze").lathe(
		PackedVector2Array(
			[
				Vector2(0.24, r - 0.02),
				Vector2(0.2, r + 0.05),
				Vector2(0.05, r + 0.09),
				Vector2(0, r + 0.2)
			]
		),
		Vector3.ZERO,
		14
	)


static func _sheet(k: MeshKit, rows: Array[PackedVector3Array]) -> void:
	for j: int in rows.size() - 1:
		for i: int in rows[j].size() - 1:
			k.quad(rows[j + 1][i], rows[j + 1][i + 1], rows[j][i + 1], rows[j][i])


static func _mooring(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	b.on("stone").lathe(
		PackedVector2Array([Vector2(s.x * 0.62, -h), Vector2(s.x * 0.56, 0.0), Vector2(0, 0.02)]),
		Vector3.ZERO,
		9
	)
	var ring := PackedVector3Array()
	for i: int in 17:
		var a: float = TAU * i / 16.0
		ring.append(Vector3(cos(a) * 0.2, h * 0.65 + sin(a) * 0.2, 0.05))
	b.on("iron", Color.WHITE * 1.3).tube(ring, 0.04, 8)
	b.on("iron").lathe(
		PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.06, 0.1), Vector2(0.0, 0.12)]),
		Vector3.ZERO,
		8
	)
	for k: int in 3:
		var a: float = k * 2.1
		b.on("rope").tube(
			PackedVector3Array(
				[
					Vector3(cos(a) * 0.3, 0.05 + k * 0.05, sin(a) * 0.3),
					Vector3(cos(a + 1.5) * 0.32, 0.06 + k * 0.05, sin(a + 1.5) * 0.32),
					Vector3(cos(a + 3.0) * 0.3, 0.06 + k * 0.05, sin(a + 3.0) * 0.3),
					Vector3(cos(a + 4.6) * 0.31, 0.07 + k * 0.05, sin(a + 4.6) * 0.31)
				]
			),
			0.032,
			6
		)


# ---------------------------------------------------------------- the post ---
static func _bolts(b: Bundle, at: Transform3D, r: float, n: int, size: float) -> void:
	var k: MeshKit = b.place("brass", at, Color.WHITE * 0.8)
	for i: int in n:
		var a: float = TAU * i / n
		k.lump(Vector3(cos(a) * r, 0.0, sin(a) * r), Vector3.ONE * size, 6)
	b.move(Transform3D.IDENTITY)


## Turns by one hole after every delivery. She winds it on Sundays.
static func _drum(b: Bundle, r: float, z: Vector2) -> void:
	var z1: float = z.y + 0.25
	var up := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, z.x))
	var deep: float = z1 - z.x
	b.place("brass", up).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(r, 0.0),
				Vector2(r, 0.1),
				Vector2(r * 0.95, 0.12),
				Vector2(r * 0.95, deep - 0.16),
				Vector2(r, deep - 0.14),
				Vector2(r, deep - 0.02),
				Vector2(r * 0.9, deep),
				Vector2(r * 0.84, deep - 0.05),
				Vector2(0.0, deep - 0.05)
			]
		),
		Vector3.ZERO,
		36
	)
	_bolts(b, Transform3D(up.basis, Vector3(0, 0, z1)), r * 0.92, 24, 0.035)


## Four holes and the hand that says whose turn it is; SkyView turns it.
static func drum_face(r: float, z1: float) -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 4
	var up := Basis(Vector3(1, 0, 0), PI * 0.5)
	for k: int in 4:
		var a: float = PI * 0.25 + k * PI * 0.5
		var at := Vector3(cos(a) * r * 0.52, sin(a) * r * 0.52, z1 - 0.06)
		var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), at)
		b.place("cinder", face).lathe(
			PackedVector2Array([Vector2(r * 0.24, 0.0), Vector2(r * 0.24, 0.02), Vector2(0, 0.02)]),
			Vector3.ZERO,
			20
		)
		b.place("gold", face).lathe(Props.ring(r * 0.25, 0.02, 0.05, 0.03), Vector3.ZERO, 20)
	b.place("gold", Transform3D(up, Vector3(0, 0, z1 - 0.06))).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.2, 0.0),
				Vector2(r * 0.17, 0.08),
				Vector2(r * 0.07, 0.14),
				Vector2(0.0, 0.15)
			]
		),
		Vector3.ZERO,
		18
	)
	b.move(Transform3D.IDENTITY)
	# The hand that says whose turn it is.
	b.on("glaze", RED).slab(
		PackedVector2Array(
			[
				Vector2(-0.05, 0.0),
				Vector2(0.05, 0.0),
				Vector2(0.03, r * 0.82),
				Vector2(0, r * 0.93),
				Vector2(-0.03, r * 0.82)
			]
		),
		z1 + 0.05,
		z1 + 0.09,
		0.01
	)
	return b


static func _pipe(b: Bundle, s: Vector2, z: float) -> void:
	var w: float = s.x * 0.5
	var r: float = s.y * 0.43
	var along := Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5), Vector3(0, 0, z))
	b.place("brass", along, Color(1.0, 0.94, 0.84)).lathe(
		PackedVector2Array([Vector2(r, -w), Vector2(r, w)]), Vector3.ZERO, 22
	)
	# Made in lengths, and joined by somebody who was paid by the rivet.
	var n: int = maxi(1, roundi(s.x / 1.5))
	for k: int in n + 1:
		var y: float = lerpf(-w + 0.06, w - 0.06, k / float(n))
		b.place("brass", along, Color.WHITE * 0.8).lathe(
			PackedVector2Array(
				[
					Vector2(r, y - 0.07),
					Vector2(r + 0.055, y - 0.06),
					Vector2(r + 0.055, y + 0.06),
					Vector2(r, y + 0.07)
				]
			),
			Vector3.ZERO,
			22
		)
		_bolts(b, along * Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), r + 0.06, 12, 0.022)
	b.place("brass", along, VERDIGRIS * 0.9).lathe(
		PackedVector2Array([Vector2(r + 0.004, -w + 0.2), Vector2(r + 0.004, -w + 0.32)]),
		Vector3.ZERO,
		22
	)
	b.move(Transform3D.IDENTITY)


static func _funnel(b: Bundle, s: Vector2, z: float) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5
	b.place("brass", Transform3D(Basis.IDENTITY, Vector3(0, 0, z)), Color(1.0, 0.94, 0.84)).lathe(
		PackedVector2Array(
			[
				Vector2(0.36, -h - 0.12),
				Vector2(0.38, -h),
				Vector2(0.5, -h + 0.14),
				Vector2(w * 0.78, h * 0.5),
				Vector2(w, h),
				Vector2(w + 0.05, h + 0.03),
				Vector2(w, h + 0.07),
				Vector2(w * 0.94, h + 0.02),
				Vector2(w * 0.7, h * 0.4),
				Vector2(0.36, -h + 0.1)
			]
		),
		Vector3.ZERO,
		32
	)
	_bolts(b, Transform3D(Basis.IDENTITY, Vector3(0, h - 0.06, z)), w + 0.0, 18, 0.026)
	# A plate on the front, on which it says PARCELS, small.
	b.on("glaze", PAPER).box(Vector3(-0.3, -0.12, z + 0.76), Vector3(0.3, 0.12, z + 0.82), 0.02)
	for k: int in 2:
		b.on("glaze", INK, 0.0).box(
			Vector3(-0.22 + k * 0.06, 0.03 - k * 0.09, z + 0.815),
			Vector3(0.22 - k * 0.06, 0.055 - k * 0.09, z + 0.825),
			0.0
		)


# ---------------------------------------------------------------- the nest ---
## Sticks, laid by something that had seen it done.
static func _sticks(b: Bundle, half: Vector3, n: int, long: float) -> void:
	for i: int in n:
		var a: float = b.rng.randf() * TAU
		var out: float = sqrt(b.rng.randf_range(0.2, 1.0))
		var at := Vector3(
			cos(a) * half.x * out, b.rng.randf_range(-0.9, 0.9) * half.y, sin(a) * half.z * out
		)
		var way := Vector3(
			-sin(a) * half.x, b.rng.randf_range(-0.35, 0.35) * half.y, cos(a) * half.z
		)
		way = way.normalized().rotated(Vector3.UP, b.rng.randf_range(-0.6, 0.6))
		var l: float = long * b.rng.randf_range(0.5, 1.2)
		var bend: Vector3 = Vector3(cos(a), b.rng.randf_range(-0.2, 0.5), sin(a)) * l * 0.12
		var tone: Color = Color(0.86, 0.78, 0.7) * b.rng.randf_range(0.5, 1.1)
		b.on("bark" if i % 3 != 0 else "wood", tone, 0.1).tube(
			PackedVector3Array([at - way * l * 0.5, at + bend, at + way * l * 0.5]),
			b.rng.randf_range(0.022, 0.06),
			5,
			0.7
		)


static func _nest(b: Bundle, s: Vector2) -> void:
	var half := Vector3(s.x * 0.52, s.y * 0.5, 1.25)
	b.on("bark", Color(0.42, 0.36, 0.3)).lump(
		Vector3(0, -s.y * 0.12, 0), Vector3(half.x * 0.9, s.y * 0.42, half.z * 0.86), 16
	)
	_sticks(b, half, 190, 1.5)
	# Down, and a good red blanket off somebody's line.
	b.on("thatch", Color(0.95, 0.9, 0.8)).lump(
		Vector3(0, s.y * 0.3, 0), Vector3(half.x * 0.6, s.y * 0.16, half.z * 0.5), 14
	)
	b.on("cloth").slab(
		PackedVector2Array(
			[
				Vector2(0.55, s.y * 0.42),
				Vector2(0.5, -s.y * 0.3),
				Vector2(0.72, -s.y * 0.75),
				Vector2(1.02, -s.y * 0.55),
				Vector2(1.18, -s.y * 0.68),
				Vector2(1.15, s.y * 0.38)
			]
		),
		half.z * 0.93,
		half.z * 0.97,
		0.01,
		true
	)
	# What else she has liked the look of: a cartwheel, a ladder, a ladle.
	var wheel := Transform3D(
		Basis(Vector3(0, 0, 1), 0.3) * Basis(Vector3(1, 0, 0), 1.35),
		Vector3(-1.05, 0.05, half.z * 0.94)
	)
	var k: MeshKit = b.place("oak", wheel, Color(0.9, 0.85, 0.8))
	k.lathe(Props.ring(0.44, 0.0, 0.08, 0.04), Vector3.ZERO, 22)
	for i: int in 8:
		var a: float = TAU * i / 8.0
		k.tube(PackedVector3Array([Vector3.ZERO, Vector3(cos(a), 0, sin(a)) * 0.43]), 0.022, 5)
	k.lump(Vector3.ZERO, Vector3(0.09, 0.08, 0.09), 9)
	var rungs := Transform3D(Basis(Vector3(0, 0, 1), -1.15), Vector3(0.2, -0.05, half.z))
	k = b.place("wood", rungs, Color.WHITE)
	for x: float in [-0.13, 0.13]:
		k.tube(PackedVector3Array([Vector3(x, -0.95, 0), Vector3(x, 0.95, 0)]), 0.025, 6)
	for i: int in 7:
		var y: float = -0.8 + i * 0.27
		k.tube(PackedVector3Array([Vector3(-0.13, y, 0), Vector3(0.13, y, 0)]), 0.018, 5)
	k = b.place(
		"tin", Transform3D(Basis(Vector3(0, 0, 1), 0.7), Vector3(-0.35, 0.18, half.z * 0.98))
	)
	k.tube(PackedVector3Array([Vector3(0, -0.3, 0), Vector3(0, 0.3, 0)]), 0.016, 6)
	k.lump(Vector3(0, 0.36, 0.02), Vector3(0.09, 0.1, 0.05), 10)
	b.move(Transform3D.IDENTITY)


## She has no idea. She turns them twice a day.
static func _clutch(b: Bundle, r: float) -> void:
	b.on("stone", Color(1.02, 0.98, 0.9)).rock(Vector3.ZERO, r, b.rng, 14)
	for i: int in 3:
		var a: float = i * 2.2
		b.on("linen", PAPER, 0.1).tube(
			PackedVector3Array(
				[
					Vector3(cos(a) * r, 0.0, sin(a) * r) * 0.95,
					Vector3(cos(a) * r, r * 0.6, sin(a) * r) * 1.05
				]
			),
			0.02,
			4,
			0.2
		)


# --------------------------------------------------------------- the clock ---
## Looked at from the side it is a plank, and from inside it is a door with a
## heart in it.
static func _clock_door(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", Color(0.9, 0.62, 0.46), 0.05).box(
		Vector3(-w * 0.7, -h, -1.05), Vector3(w * 0.7, h, 1.05), 0.03, true
	)
	for side: float in [-1.0, 1.0]:
		for y: float in [-h * 0.45, h * 0.45]:
			b.on("wood", Color(1.05, 0.92, 0.72), 0.04).box(
				Vector3(side * w * 0.72 - 0.02, y - h * 0.38, -0.85),
				Vector3(side * w * 0.72 + 0.02, y + h * 0.38, 0.85),
				0.02,
				true
			)
		var turn := Transform3D(
			Basis(Vector3(1, 0, 0), PI * 0.5) * Basis(Vector3(0, 0, 1), -side * PI * 0.5),
			Vector3(side * (w * 0.72 + 0.022), h * 0.42, 0.0)
		)
		_pip(b, turn, "h", 0.3, RED * 1.3)
	for y: float in [-h * 0.7, h * 0.7]:
		b.on("iron").box(
			Vector3(-w * 0.75, y - 0.05, 1.03), Vector3(w * 0.75, y + 0.05, 1.08), 0.015
		)


## The carved end of it, with an acorn hanging down.
static func _lintel(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", Color(0.95, 0.74, 0.56)).box(
		Vector3(-w, -h, -1.15), Vector3(w, h, 1.15), 0.05, true
	)
	b.on("gold", Color.WHITE * 0.8).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.09),
				Vector2(0.07, -0.05),
				Vector2(0.08, 0.02),
				Vector2(0.1, 0.03),
				Vector2(0.0, 0.08)
			]
		),
		Vector3(0, 0, 1.2),
		10
	)


## A tray on a tongue, for bringing a relative out into the weather.
static func _tray(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", Color(0.95, 0.7, 0.5)).lathe(
		PackedVector2Array(
			[
				Vector2(0, -h),
				Vector2(w * 0.9, -h),
				Vector2(w, -h * 0.4),
				Vector2(w, h * 0.7),
				Vector2(w * 0.95, h),
				Vector2(0, h)
			]
		),
		Vector3.ZERO,
		28,
		1.35
	)
	b.on("gold", Color.WHITE * 0.85).lathe(
		Props.ring(w * 0.99, -h * 0.2, 0.05, 0.02), Vector3.ZERO, 28, 1.35
	)


## The arm behind it, `long` metres back into the house.
static func tongue(long: float) -> Bundle:
	var b := Bundle.new()
	for z: float in [-0.34, 0.34]:
		b.on("oak", Color(0.8, 0.66, 0.52)).box(
			Vector3(minf(0.0, long), -0.2, z - 0.07),
			Vector3(maxf(0.0, long), -0.09, z + 0.07),
			0.02,
			true
		)
	var n: int = int(absf(long) / 0.16)
	for i: int in n:
		var x: float = long * (i + 0.5) / n
		b.on("bronze", Color.WHITE * 0.9).box(
			Vector3(x - 0.035, -0.29, 0.29), Vector3(x + 0.035, -0.2, 0.39), 0.01, true
		)
	return b


## The frame. What turns in it is SkyView's business.
static func _clockwork(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	for z: float in [-0.42, 0.42]:
		for x: float in [-w + 0.06, w - 0.06]:
			b.on("bronze", Color(1.0, 0.92, 0.8)).box(
				Vector3(x - 0.06, -h, z - 0.05), Vector3(x + 0.06, h, z + 0.05), 0.02, true
			)
		for y: float in [-h + 0.07, h - 0.07]:
			b.on("bronze", Color(1.0, 0.92, 0.8)).box(
				Vector3(-w, y - 0.06, z - 0.05), Vector3(w, y + 0.06, z + 0.05), 0.02, true
			)
	for x: float in [-w + 0.06, w - 0.06]:
		b.on("gold").lump(Vector3(x, h + 0.05, 0.42), Vector3.ONE * 0.08, 10)


## A toothed wheel lying in the plane of the picture.
static func gear(r: float, teeth: int, thick: float = 0.09) -> Bundle:
	var b := Bundle.new()
	b.rng.seed = teeth
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, -thick * 0.5))
	var k: MeshKit = b.place("bronze", face, Color(1.1, 0.96, 0.74))
	k.lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.8, 0),
				Vector2(r * 0.95, 0),
				Vector2(r * 0.95, thick),
				Vector2(r * 0.8, thick),
				Vector2(r * 0.8, 0)
			]
		),
		Vector3.ZERO,
		teeth * 2
	)
	k.lathe(
		PackedVector2Array(
			[Vector2(r * 0.16, -0.02), Vector2(r * 0.16, thick + 0.03), Vector2(0, thick + 0.03)]
		),
		Vector3.ZERO,
		12
	)
	b.move(Transform3D.IDENTITY)
	for i: int in teeth:
		var a: float = TAU * i / teeth
		(
			b
			. place(
				"bronze",
				Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO),
				Color(1.0, 0.88, 0.68)
			)
			. box(
				Vector3(r * 0.93, -PI * r / teeth * 0.5, -thick * 0.5),
				Vector3(r * 1.07, PI * r / teeth * 0.5, thick * 0.5),
				0.012,
				true
			)
		)
	for i: int in 5:
		var a: float = TAU * i / 5.0
		(
			b
			. place(
				"bronze",
				Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO),
				Color(1.0, 0.9, 0.7)
			)
			. box(
				Vector3(r * 0.12, -r * 0.055, -thick * 0.3),
				Vector3(r * 0.84, r * 0.055, thick * 0.3),
				0.01,
				true
			)
		)
	b.move(Transform3D.IDENTITY)
	return b


static func _pendulum(b: Bundle, r: float) -> void:
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, 0.35))
	b.place("gold", face).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(r * 0.9, 0.05),
				Vector2(r, 0.12),
				Vector2(r * 0.9, 0.2),
				Vector2(r * 0.62, 0.24),
				Vector2(r * 0.58, 0.21),
				Vector2(0.0, 0.29)
			]
		),
		Vector3.ZERO,
		34
	)
	b.move(Transform3D.IDENTITY)


## What it hangs by, from `up` metres above.
static func pendulum_arm(up: float, r: float) -> Bundle:
	var b := Bundle.new()
	for x: float in [-0.12, 0.12]:
		b.on("bronze", Color(1.0, 0.9, 0.74)).tube(
			PackedVector3Array([Vector3(x, r * 0.9, 0.46), Vector3(x, up, 0.46)]), 0.028, 8
		)
	b.on("wood", Color(1.0, 0.8, 0.6)).box(
		Vector3(-0.05, r * 0.9, 0.42), Vector3(0.05, up, 0.5), 0.01, true
	)
	for y: float in [r + 0.2, up * 0.55, up - 0.25]:
		b.on("gold").box(Vector3(-0.2, y - 0.05, 0.41), Vector3(0.2, y + 0.05, 0.52), 0.015, true)
	return b


## The face of it, `r` across, for the gable.
static func dial(r: float) -> Bundle:
	var b := Bundle.new()
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	b.place("oak", face, Color(0.8, 0.55, 0.4)).lathe(
		PackedVector2Array(
			[
				Vector2(0, 0),
				Vector2(r * 1.16, 0),
				Vector2(r * 1.16, 0.1),
				Vector2(r, 0.16),
				Vector2(0, 0.16)
			]
		),
		Vector3.ZERO,
		40
	)
	b.place("glaze", face, PAPER).lathe(
		PackedVector2Array(
			[Vector2(r * 0.99, 0.15), Vector2(r * 0.97, 0.175), Vector2(0.0, 0.175)]
		),
		Vector3.ZERO,
		40
	)
	b.move(Transform3D.IDENTITY)
	for i: int in 12:
		var a: float = TAU * i / 12.0
		var big: bool = i % 3 == 0
		b.place("glaze", Transform3D(Basis(Vector3(0, 0, 1), a), Vector3.ZERO), INK).box(
			Vector3(-0.022 - (0.02 if big else 0.0), r * (0.68 if big else 0.78), 0.17),
			Vector3(0.022 + (0.02 if big else 0.0), r * 0.92, 0.185),
			0.0
		)
	b.move(Transform3D.IDENTITY)
	return b


static func hand(long: float, wide: float) -> Bundle:
	var b := Bundle.new()
	b.on("iron", Color(0.5, 0.5, 0.55)).slab(
		PackedVector2Array(
			[
				Vector2(-wide * 0.6, -long * 0.18),
				Vector2(wide * 0.6, -long * 0.18),
				Vector2(wide * 0.35, long * 0.62),
				Vector2(wide * 1.3, long * 0.72),
				Vector2(0.0, long),
				Vector2(-wide * 1.3, long * 0.72),
				Vector2(-wide * 0.35, long * 0.62)
			]
		),
		0.19,
		0.215,
		0.004
	)
	return b


# ---------------------------------------------------------------- the tree ---
## Four hundred years of it, by the marks on the kitchen door.
static func _trunk(b: Bundle, o: PackedVector2Array) -> void:
	var y0: float = INF
	var y1: float = -INF
	for p: Vector2 in o:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	var w0: float = 0.0
	var w1: float = 0.0
	for p: Vector2 in o:
		if p.y < (y0 + y1) * 0.5:
			w0 = maxf(w0, absf(p.x))
		else:
			w1 = maxf(w1, absf(p.x))
	var foot: bool = w0 > 1.6
	const SIDES: int = 40
	var n: int = 14
	var rings: Array[PackedVector3Array] = []
	for j: int in n + 1:
		var t: float = j / float(n)
		var r: float = lerpf(w0, w1, t)
		if foot:
			r += pow(1.0 - t, 5.0) * 0.55
		var ring := PackedVector3Array()
		for i: int in SIDES:
			var a: float = TAU * i / SIDES
			var rib: float = sin(a * 7.0 + t * 1.6) * 0.06 + sin(a * 3.0 - t * 2.2 + w0) * 0.07
			if foot:
				rib += maxf(sin(a * 5.0 + 0.4), 0.0) * 0.36 * pow(1.0 - t, 3.0)
			var out: float = r * (1.0 + rib)
			ring.append(Vector3(sin(a) * out, lerpf(y0, y1, t), cos(a) * out * 0.82))
		rings.append(ring)
	b.on("bark", Color(0.92, 0.88, 0.84)).skin(rings)
	# Where branches were, before somebody fell out with somebody.
	for i: int in 3:
		var y: float = lerpf(y0, y1, 0.25 + 0.27 * i)
		var x: float = (0.35 if i % 2 == 0 else -0.45) * w1
		var out: float = lerpf(w0, w1, 0.25 + 0.27 * i) * 0.79
		(
			b
			. place(
				"wood",
				Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5 - 0.2), Vector3(x, y, out)),
				Color(0.72, 0.62, 0.5)
			)
			. lathe(
				PackedVector2Array([Vector2(0.24, -0.1), Vector2(0.22, 0.09), Vector2(0.0, 0.07)]),
				Vector3.ZERO,
				14
			)
		)
	b.move(Transform3D.IDENTITY)


## A branch, with twigs that hold up nothing, a few leaves, and a plate saying
## whose it is.
static func _limb(b: Bundle, spec: Dictionary, o: PackedVector2Array) -> void:
	var pts: Array = spec["points"]
	var p: Array[Vector2] = []
	for q: Variant in pts:
		p.append(q if q is Vector2 else Units.vec2(q))
	var a: Vector2 = (p[0] + p[3]) * 0.5
	var c: Vector2 = (p[1] + p[2]) * 0.5
	var r0: float = p[0].distance_to(p[3]) * 0.5
	var r1: float = p[1].distance_to(p[2]) * 0.5
	var along: Vector2 = (c - a).normalized()
	var up := Vector2(-along.y, along.x)
	var path := PackedVector3Array()
	var n: int = 10
	for i: int in n + 1:
		var t: float = i / float(n)
		var sway: float = sin(t * PI * 2.0 + r0 * 9.0) * r0 * 0.22 * sin(t * PI)
		path.append(_v3(a.lerp(c, t) + up * sway, sin(t * 5.0 + r0 * 5.0) * 0.14 * sin(t * PI)))
	b.on("bark", Color(0.92, 0.88, 0.84), 0.06).tube(path, r0 * 1.02, 14, r1 / r0)
	var twigs: int = 5 if r0 > 0.5 else 8
	var long: float = a.distance_to(c)
	for i: int in twigs:
		var t: float = b.rng.randf_range(0.3, 1.0)
		var at: Vector3 = path[mini(int(t * n), n)]
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var way: Vector3 = _v3(
			along * b.rng.randf_range(0.5, 1.0) + up * b.rng.randf_range(0.3, 1.0), 0.0
		)
		way.z = side * b.rng.randf_range(0.7, 1.5)
		var l: float = b.rng.randf_range(0.3, 0.55) * minf(long, 3.2)
		var tip: Vector3 = at + way.normalized() * l
		var mid: Vector3 = at.lerp(tip, 0.5) + Vector3(0, l * 0.08, 0)
		b.on("bark", Color(0.8, 0.76, 0.72), 0.1).tube(
			PackedVector3Array([at, mid, tip]), lerpf(r0, r1, t) * 0.28, 6, 0.25
		)
		_leaves(b, tip, way.normalized(), l * 0.6)
	if r0 > 0.25:
		var at: Vector2 = a.lerp(c, 0.42)
		var here := Transform3D(
			Basis(Vector3(0, 0, 1), along.angle() if absf(along.x) > 0.4 else 0.0),
			_v3(at, lerpf(r0, r1, 0.42) + 0.1)
		)
		b.place("bronze", here).box(Vector3(-0.34, -0.12, -0.02), Vector3(0.34, 0.12, 0.02), 0.015)
		b.place("cinder", here).box(Vector3(-0.24, -0.02, 0.018), Vector3(0.24, 0.02, 0.026), 0.0)
		b.move(Transform3D.IDENTITY)
	if o.is_empty():
		push_error("a limb without a shape")


static func _v3(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


static func _leaves(b: Bundle, tip: Vector3, way: Vector3, l: float) -> void:
	for k: int in 4:
		var off := Vector3(
			b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1)
		)
		var end: Vector3 = tip + (way + off * 0.8).normalized() * l
		b.on("bark", Color(0.7, 0.64, 0.6), 0.1).tube(PackedVector3Array([tip, end]), 0.016, 4, 0.4)
		for j: int in 3:
			var at: Vector3 = tip.lerp(end, 0.35 + 0.3 * j)
			var turn := Basis(off.normalized(), b.rng.randf() * TAU)
			var leaf: Color = [
				Color(0.62, 0.3, 0.1), Color(0.5, 0.36, 0.12), Color(0.4, 0.16, 0.08)
			][j]
			b.place("linen", Transform3D(turn, at), leaf).slab(
				PackedVector2Array(
					[Vector2(0, 0), Vector2(0.06, 0.08), Vector2(0, 0.19), Vector2(-0.06, 0.08)]
				),
				-0.003,
				0.003,
				0.0,
				true
			)
	b.move(Transform3D.IDENTITY)


static func _stool(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	b.on("wood").lathe(
		PackedVector2Array(
			[
				Vector2(0, h - 0.07),
				Vector2(s.x * 0.46, h - 0.07),
				Vector2(s.x * 0.48, h),
				Vector2(0, h)
			]
		),
		Vector3.ZERO,
		14
	)
	for k: int in 3:
		var a: float = TAU * k / 3.0 + 0.5
		var out := Vector3(cos(a), 0, sin(a))
		b.on("oak").tube(
			PackedVector3Array(
				[out * s.x * 0.42 + Vector3(0, -h, 0), out * s.x * 0.24 + Vector3(0, h - 0.05, 0)]
			),
			0.035,
			7
		)
