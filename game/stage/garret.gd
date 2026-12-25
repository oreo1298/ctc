# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Garret
extends RefCounted
## What hangs on the walls in Skyreach: wet coats, washing that has been
## drying since the spring, and the door post on which the family is measured.

const CREAM := Color(1.0, 0.94, 0.82)
const INK := Color(0.06, 0.055, 0.06)
const DYES: Array[Color] = [
	Color(0.5, 0.12, 0.09), Color(0.16, 0.24, 0.36), Color(0.6, 0.42, 0.14), Color(0.22, 0.32, 0.2)
]
## What goes with which room.
const WALLS: Dictionary[String, Array] = {
	"hall": ["quilt", "shades", "jamb"],
	"study": ["glass", "shades", "jamb"],
	"bedroom": ["quilt", "shades", "pan"],
	"store": ["coats", "jugs"],
	"cellar": ["jugs", "coats"],
	"stable": ["tack"],
	"cabin": ["glass", "shades", "coats"],
	"clockwork": ["wheels"],
}


static func furnish(
	to: Backing, r: Dictionary, box: Rect2, look: String, holes: Array[Rect2], parts: Dictionary
) -> void:
	var foot: float = box.position.y + 0.1
	var top: float = box.end.y - 0.28
	var turn: int = to.turn % 89
	var things: Array = WALLS.get(look, ["shades"])
	var where: String = to.castle_id()
	if where == "post-house" and look in ["study", "store", "bedroom"]:
		things = ["holes", "holes", "glass"]
	elif where == "cuckoo-clock" and look == "study":
		things = ["clocks", "clocks", "shades"]
	var spots: Array[float] = Decor._free(box, holes, 0.86, 0.55)
	for i: int in mini(spots.size(), 3):
		_hang(
			to,
			str(things[(i + turn) % things.size()]),
			Vector2(spots[i], foot),
			top,
			turn + i,
			parts
		)
	if box.size.x > 2.2 and look in ["bedroom", "store", "hall"] and box.size.y > 2.3:
		_washing(to, box, turn, parts)
	if not r.has("torch") and not r.has("hearth") and not to.unlit:
		for x: float in Lodge._lit(box):
			_lamp(to, Vector2(x, top + 0.12), 0.45 if box.size.y > 2.2 else 0.24, parts)


static func _hang(
	to: Backing, what: String, at: Vector2, top: float, n: int, parts: Dictionary
) -> void:
	match what:
		"quilt":
			_quilt(to, Vector2(at.x, minf(at.y + 2.15, top)), n, parts)
		"shades":
			_shades(to, Vector2(at.x, at.y + 1.6), n, parts)
		"jamb":
			_jamb(to, at, parts)
		"glass":
			_barometer(to, Vector2(at.x, at.y + 1.55), parts)
		"pan":
			_warming_pan(to, Vector2(at.x, at.y + 1.3), parts)
		"coats":
			_coats(to, Vector2(at.x, at.y + 1.75), n, parts)
		"jugs":
			_jugs(to, Vector2(at.x, at.y + 1.45), n, parts)
		"tack":
			_tack(to, Vector2(at.x, at.y + 1.6), parts)
		"holes":
			_pigeonholes(to, Vector2(at.x, at.y + 1.45), n, parts)
		"clocks":
			_clocks(to, Vector2(at.x, at.y + 1.55), n, parts)
		"wheels":
			_wheels(to, Vector2(at.x, at.y + 1.35), n, parts)


## The rooms are the only warm thing for miles.
static func _lamp(to: Backing, top: Vector2, drop: float, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = hash(str(top))
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), 0.009, 5)
	Fenland.lamp(b, Transform3D(Basis.IDENTITY, Vector3(0, -drop, 0)), 0.85)
	b.move(Transform3D.IDENTITY)
	var p: Backing.Patch = to._patch(b, Vector3(top.x, top.y, Backing.Z + 0.55), parts)
	var l := OmniLight3D.new()
	l.position = Vector3(0, -drop - 0.3, 0.5)
	l.light_color = Color(1.0, 0.74, 0.48)
	l.light_energy = 0.75 * float(Data.look.get("lamps", 1.0))
	l.omni_range = 4.4
	l.omni_attenuation = 1.0
	p.node.add_child(l)


# ----------------------------------------------------------------- walls ---
## Everybody who has married in has had to sew one square, and it shows.
static func _quilt(to: Backing, top: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(top.x * 10.0) + n
	const Q: float = 0.17
	for i: int in 7:
		for j: int in 8:
			var a: Color = DYES[(i + j * 2 + n) % 4]
			var c: Color = CREAM if (i + j) % 2 == 0 else DYES[(i * 3 + j) % 4] * 1.5
			var x: float = (i - 3.5) * Q
			var y: float = -(j + 1) * Q
			var sag: float = 0.05 + 0.018 * sin(i * 1.4 + n)
			b.on("linen", c, 0.1).box(Vector3(x, y, 0.0), Vector3(x + Q, y + Q, sag), 0.008)
			var m := Vector2(x + Q * 0.5, y + Q * 0.5)
			b.on("linen", a, 0.1).slab(
				PackedVector2Array(
					[
						m + Vector2(-Q * 0.38, 0),
						m + Vector2(0, -Q * 0.38),
						m + Vector2(Q * 0.38, 0),
						m + Vector2(0, Q * 0.38)
					]
				),
				sag - 0.01,
				sag + 0.006,
				0.0
			)
	b.on("oak").tube(
		PackedVector3Array([Vector3(-0.72, 0.02, 0.06), Vector3(0.72, 0.02, 0.06)]), 0.03, 7
	)
	to._patch(b, Vector3(top.x, top.y, Backing.Z), parts)


## Relatives, in black, from the side. The nose runs in the family.
static func _shades(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0) + n
	for k: int in 3:
		var p := Vector2((k - 1) * 0.4, 0.12 * (k % 2) * (1.0 if n % 2 == 0 else -1.0))
		var h: float = 0.26
		var w: float = 0.18
		b.on("oak", Color(0.5, 0.4, 0.34)).box(
			Vector3(p.x - w, p.y - h, 0.0), Vector3(p.x + w, p.y + h, 0.05), 0.02
		)
		b.on("linen", CREAM, 0.02).box(
			Vector3(p.x - w + 0.03, p.y - h + 0.03, 0.045),
			Vector3(p.x + w - 0.03, p.y + h - 0.03, 0.054),
			0.0
		)
		var way: float = 1.0 if (k + n) % 2 == 0 else -1.0
		var nose: float = b.rng.randf_range(0.04, 0.085)
		var head := PackedVector2Array(
			[
				Vector2(-0.1, -0.2),
				Vector2(0.09, -0.2),
				Vector2(0.03, -0.09),
				Vector2(0.075, -0.07),
				Vector2(0.06, -0.025),
				Vector2(0.06 + nose, -0.012),
				Vector2(0.066, 0.045),
				Vector2(0.06, 0.1),
				Vector2(0.0, 0.14),
				Vector2(-0.07, 0.11),
				Vector2(-0.09, 0.03),
				Vector2(-0.05, -0.07)
			]
		)
		for i: int in head.size():
			head[i] = p + Vector2(head[i].x * way, head[i].y)
		if way < 0.0:
			head.reverse()
		b.on("linen", INK, 0.0).slab(head, 0.054, 0.058, 0.0)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## The door post on which the family is measured, once a year, in pencil.
## Uncle Ruprecht has his own, on a separate post, notarised.
static func _jamb(to: Backing, foot: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(foot.x * 10.0)
	b.on("oak", Color(1.1, 0.95, 0.78)).box(
		Vector3(-0.11, 0.0, 0.0), Vector3(0.11, 2.05, 0.07), 0.02
	)
	var y: float = 0.7
	while y < 1.95:
		var long: float = b.rng.randf_range(0.07, 0.2)
		b.on("cinder").box(Vector3(-0.1, y, 0.068), Vector3(-0.1 + long, y + 0.012, 0.074), 0.0)
		if b.rng.randf() < 0.45:
			var side: float = 1.0 if b.rng.randf() < 0.5 else -1.0
			b.on("linen", CREAM, 0.08).box(
				Vector3(side * 0.12 + (0.0 if side > 0.0 else -0.17), y - 0.04, 0.03),
				Vector3(side * 0.12 + (0.17 if side > 0.0 else 0.0), y + 0.05, 0.04),
				0.0
			)
		y += b.rng.randf_range(0.05, 0.14)
	b.on("cloth").box(Vector3(-0.17, 1.985, 0.066), Vector3(0.17, 2.02, 0.09), 0.0)
	to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)


## It says STORMY. It was made that way, to save time.
static func _barometer(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	b.on("oak", Color(0.8, 0.52, 0.38)).slab(
		PackedVector2Array(
			[
				Vector2(-0.08, -0.62),
				Vector2(0.08, -0.62),
				Vector2(0.2, -0.36),
				Vector2(0.1, 0.0),
				Vector2(0.1, 0.42),
				Vector2(0.16, 0.5),
				Vector2(0.0, 0.62),
				Vector2(-0.16, 0.5),
				Vector2(-0.1, 0.42),
				Vector2(-0.1, 0.0),
				Vector2(-0.2, -0.36)
			]
		),
		0.0,
		0.06,
		0.015
	)
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, -0.33, 0.06))
	b.place("gold", face).lathe(Props.ring(0.18, 0.0, 0.03, 0.012), Vector3.ZERO, 22)
	b.place("glaze", face, CREAM).lathe(
		PackedVector2Array([Vector2(0.18, 0.0), Vector2(0.17, 0.012), Vector2(0.0, 0.012)]),
		Vector3.ZERO,
		22
	)
	b.move(Transform3D(Basis(Vector3(0, 0, 1), 2.1), Vector3(0, -0.33, 0)))
	b.on("cinder").box(Vector3(-0.008, -0.03, 0.074), Vector3(0.008, 0.145, 0.082), 0.0)
	b.move(Transform3D.IDENTITY)
	b.on("glaze", CREAM).box(Vector3(-0.045, -0.02, 0.058), Vector3(0.045, 0.4, 0.066), 0.0)
	b.on("cloth").box(Vector3(-0.01, 0.0, 0.066), Vector3(0.01, 0.09, 0.076), 0.0)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _warming_pan(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	b.on("oak").tube(PackedVector3Array([Vector3(0, 0.0, 0.07), Vector3(0, 0.95, 0.05)]), 0.024, 7)
	b.place("bronze", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, -0.2, 0.01))).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.0),
				Vector2(0.2, 0.0),
				Vector2(0.23, 0.05),
				Vector2(0.22, 0.09),
				Vector2(0.12, 0.13),
				Vector2(0.0, 0.14)
			]
		),
		Vector3.ZERO,
		22
	)
	b.move(Transform3D.IDENTITY)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Oilskins, on pegs, making a puddle.
static func _coats(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0) + n
	b.on("oak").box(Vector3(-0.62, 0.0, 0.0), Vector3(0.62, 0.1, 0.05), 0.015)
	for k: int in 3:
		var x: float = (k - 1) * 0.4
		b.on("iron").tube(
			PackedVector3Array(
				[Vector3(x, 0.05, 0.04), Vector3(x, 0.03, 0.12), Vector3(x, 0.08, 0.15)]
			),
			0.012,
			5
		)
		if (k + n) % 4 == 3:
			# A hat, then.
			b.on("leather", Color(0.4, 0.36, 0.34)).lathe(
				PackedVector2Array(
					[
						Vector2(0.21, -0.07),
						Vector2(0.11, -0.03),
						Vector2(0.1, 0.08),
						Vector2(0.0, 0.1)
					]
				),
				Vector3(x, 0.06, 0.13),
				14
			)
			continue
		var long: float = b.rng.randf_range(0.85, 1.15)
		var tone: Color = [Color(0.75, 0.55, 0.2), Color(0.3, 0.32, 0.28), Color(0.24, 0.2, 0.2)][
			(k + n) % 3
		]
		var rows: Array[PackedVector3Array] = []
		for j: int in 7:
			var t: float = j / 6.0
			var w: float = lerpf(0.05, 0.19, sqrt(t))
			var row := PackedVector3Array()
			for i: int in 12:
				var a: float = TAU * i / 12.0
				var fold: float = 1.0 + 0.16 * sin(a * 5.0 + k) * t
				row.append(
					Vector3(x + sin(a) * w * fold, 0.06 - long * t, 0.1 + cos(a) * w * 0.5 * fold)
				)
			rows.append(row)
		b.on("leather", tone, 0.05).skin(rows)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _jugs(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0) + n
	for s: int in 2:
		var y: float = -0.35 + s * 0.52
		b.on("oak").box(Vector3(-0.55, y - 0.04, 0.0), Vector3(0.55, y, 0.24), 0.01)
		var x: float = -0.45
		while x < 0.48:
			var r: float = b.rng.randf_range(0.055, 0.1)
			var h: float = b.rng.randf_range(0.14, 0.34)
			b.on("glaze", [CREAM, Color(0.62, 0.4, 0.24), Color(0.3, 0.4, 0.42)][n % 3], 0.2).lathe(
				PackedVector2Array(
					[
						Vector2(r * 0.7, 0),
						Vector2(r, h * 0.35),
						Vector2(r * 0.9, h * 0.62),
						Vector2(r * 0.42, h * 0.8),
						Vector2(r * 0.52, h),
						Vector2(0.0, h * 0.97)
					]
				),
				Vector3(x + r, y, 0.12),
				12
			)
			x += r * 2.0 + 0.03
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## The horse's, from when there was post to carry.
static func _tack(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	for k: int in 2:
		var loop := PackedVector3Array()
		for i: int in 17:
			var a: float = TAU * i / 16.0
			loop.append(
				Vector3(-0.3 + k * 0.42 + sin(a) * 0.17, -0.3 + cos(a) * (0.3 - k * 0.06), 0.08)
			)
		b.on("leather", Color(0.6, 0.4, 0.28)).tube(loop, 0.045 - k * 0.022, 7)
	for i: int in 5:
		b.on("bronze").lump(
			Vector3(0.12 + 0.02 * i, -0.02 - 0.07 * i, 0.12), Vector3.ONE * 0.025, 7
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Sorted by what they said about her.
static func _pigeonholes(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0) + n
	const NX: int = 5
	const NY: int = 5
	const Q := Vector2(0.24, 0.2)
	var w: float = NX * Q.x * 0.5
	var h: float = NY * Q.y * 0.5
	b.on("oak", Color(0.5, 0.42, 0.36)).box(Vector3(-w, -h, 0.0), Vector3(w, h, 0.02), 0.0)
	for i: int in NX + 1:
		var x: float = -w + i * Q.x
		b.on("wood").box(Vector3(x - 0.014, -h, 0.0), Vector3(x + 0.014, h, 0.22), 0.004)
	for j: int in NY + 1:
		var y: float = -h + j * Q.y
		b.on("wood").box(
			Vector3(-w - 0.02, y - 0.014, 0.0), Vector3(w + 0.02, y + 0.014, 0.225), 0.004
		)
	for i: int in NX:
		for j: int in NY:
			if b.rng.randf() < 0.22:
				continue
			for k: int in b.rng.randi_range(1, 4):
				var lean: float = b.rng.randf_range(-0.3, 0.3)
				var x: float = -w + (i + 0.25 + k * 0.17) * Q.x
				b.move(
					Transform3D(Basis(Vector3(0, 0, 1), lean), Vector3(x, -h + (j + 0.08) * Q.y, 0))
				)
				b.on("linen", CREAM * b.rng.randf_range(0.75, 1.05), 0.04).box(
					Vector3(-0.007, 0.0, 0.04),
					Vector3(0.007, Q.y * b.rng.randf_range(0.55, 0.8), 0.24),
					0.0
				)
				if b.rng.randf() < 0.3:
					b.on("wax").lump(Vector3(0, 0.05, 0.245), Vector3(0.016, 0.016, 0.006), 7)
	b.move(Transform3D.IDENTITY)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## No two agree. He goes by the average.
static func _clocks(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0) + n
	for q: Vector3 in [
		Vector3(-0.3, 0.32, 0.17),
		Vector3(0.22, 0.42, 0.13),
		Vector3(-0.05, -0.12, 0.2),
		Vector3(0.36, 0.0, 0.11),
		Vector3(-0.4, -0.22, 0.1)
	]:
		b.on("oak", Color(0.75, 0.5, 0.36), 0.15).box(
			Vector3(q.x - q.z * 1.15, q.y - q.z * 1.3, 0.0),
			Vector3(q.x + q.z * 1.15, q.y + q.z * 1.15, 0.08),
			0.02
		)
		b.on("oak", Color(0.6, 0.4, 0.3)).slab(
			PackedVector2Array(
				[
					Vector2(q.x - q.z * 1.4, q.y + q.z * 1.1),
					Vector2(q.x + q.z * 1.4, q.y + q.z * 1.1),
					Vector2(q.x, q.y + q.z * 2.0)
				]
			),
			0.0,
			0.1,
			0.012
		)
		var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(q.x, q.y, 0.08))
		b.place("glaze", face, CREAM).lathe(
			PackedVector2Array([Vector2(q.z, 0.0), Vector2(q.z, 0.012), Vector2(0.0, 0.012)]),
			Vector3.ZERO,
			18
		)
		b.move(Transform3D.IDENTITY)
		for k: int in 2:
			b.move(
				Transform3D(Basis(Vector3(0, 0, 1), b.rng.randf() * TAU), Vector3(q.x, q.y, 0.093))
			)
			b.on("cinder").box(
				Vector3(-0.007, 0.0, 0.0), Vector3(0.007, q.z * (0.85 - 0.3 * k), 0.005), 0.0
			)
		b.move(Transform3D.IDENTITY)
		(
			b
			. on("bronze")
			. tube(
				PackedVector3Array(
					[
						Vector3(q.x, q.y - q.z * 1.3, 0.05),
						Vector3(q.x + 0.02, q.y - q.z * 2.3, 0.05),
					]
				),
				0.006,
				4
			)
		)
		b.on("bronze").lump(
			Vector3(q.x + 0.02, q.y - q.z * 2.35, 0.05), Vector3(0.035, 0.035, 0.012), 9
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _wheels(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0) + n
	for k: int in 3:
		b.on("bark", Color(0.8, 0.7, 0.6)).tube(
			PackedVector3Array(
				[
					Vector3(-0.35 + 0.35 * k, 1.1, 0.12),
					Vector3(-0.35 + 0.35 * k, -0.2 - 0.2 * k, 0.12)
				]
			),
			0.014,
			5
		)
		b.on("bronze").lathe(
			PackedVector2Array(
				[Vector2(0.0, -0.2), Vector2(0.08, -0.18), Vector2(0.08, 0.16), Vector2(0.0, 0.2)]
			),
			Vector3(-0.35 + 0.35 * k, -0.4 - 0.2 * k, 0.12),
			14
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Hung out in the spring. It has been raining since.
static func _washing(to: Backing, box: Rect2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = n
	var half: float = minf(box.size.x * 0.5 - 0.15, 1.7)
	var line := PackedVector3Array()
	for i: int in 13:
		var t: float = i / 12.0
		line.append(Vector3(lerpf(-half, half, t), -0.5 * t * (1.0 - t), 0.0))
	b.on("rope").tube(line, 0.008, 4)
	var x: float = -half + 0.3
	while x < half - 0.25:
		var t: float = (x + half) / (half * 2.0)
		var y: float = -0.5 * t * (1.0 - t)
		var dye: Color = CREAM if b.rng.randf() < 0.6 else DYES[b.rng.randi() % 4]
		if b.rng.randf() < 0.6:
			# A stocking. There is never another one like it.
			b.on("linen", dye, 0.08).slab(
				PackedVector2Array(
					[
						Vector2(x - 0.045, y),
						Vector2(x - 0.04, y - 0.26),
						Vector2(x - 0.03, y - 0.36),
						Vector2(x + 0.12, y - 0.37),
						Vector2(x + 0.13, y - 0.3),
						Vector2(x + 0.045, y - 0.25),
						Vector2(x + 0.05, y)
					]
				),
				-0.012,
				0.012,
				0.008,
				true
			)
			x += 0.24
		else:
			b.on("linen", dye, 0.05).box(
				Vector3(x - 0.05, y - 0.42, -0.008), Vector3(x + 0.3, y, 0.008), 0.0, true
			)
			x += 0.46
	to._patch(b, Vector3(box.get_center().x, box.end.y - 0.32, Backing.Z + 0.62), parts)
