# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Fenwork
extends RefCounted
## What they build with in Mirefen: brick, tar, black crêpe, and in one case
## an animal (docs/DESIGN.md §2).

const KNOWN: Array[String] = [
	"brick",
	"raft",
	"barge",
	"ark",
	"anchor",
	"chimney",
	"footing",
	"easel",
	"lock_gate",
	"sill",
	"mill_cap",
	"lantern",
	"valve_weight",
	"tub",
	"barrel",
	"lectern",
	"step",
	"canopy",
	"canopy_step",
	"big_crown",
	"coffin",
	"urn",
	"candle",
	"funeral_cake",
	"rail",
	"shell",
	"decoy",
]
const BAND := Color(1.12, 1.08, 0.98)
const TAR := Color(0.24, 0.225, 0.215)
const CREPE := Color(0.075, 0.07, 0.085)
const ICING := Color(0.96, 0.93, 0.86)
## The colour of the King's boards: a green that was cheap that year.
const SHELL := Color(0.62, 0.66, 0.46)


static func knows(style: String) -> bool:
	return style in KNOWN


static func build(b: Bundle, spec: Dictionary, o: PackedVector2Array, z: Vector2) -> void:
	var s: Vector2 = spec["size"]
	match str(spec["style"]):
		"brick":
			brick(b, s, z)
		"chimney":
			_chimney(b, s)
		"raft":
			_raft(b, s)
		"barge":
			_barge(b, s)
		"ark":
			_ark(b, s)
		"anchor":
			_anchor(b, s)
		"footing":
			_footing(b, s)
		"easel":
			_easel(b, s)
		"lock_gate":
			_lock_gate(b, s)
		"sill":
			b.on("stone", BAND * 0.8, 0.05).box(
				Vector3(-s.x * 0.5, -s.y * 0.5, -1.9),
				Vector3(s.x * 0.5, s.y * 0.5, 1.7),
				0.05,
				true
			)
		"mill_cap":
			_mill_cap(b, o, s)
		"lantern":
			_lantern(b, s)
		"valve_weight":
			_valve_weight(b, s)
		"tub":
			_tub(b, s)
		"barrel":
			Props._cask(b, s, false)
		"lectern":
			_lectern(b, s)
		"step":
			_step(b, s)
		"canopy":
			_canopy(b, s, true)
		"canopy_step":
			_canopy(b, s, false)
		"big_crown":
			_big_crown(b, s)
		"coffin":
			_coffin(b, s)
		"urn":
			_urn(b, s)
		"candle":
			_candle(b, s)
		"funeral_cake":
			_funeral_cake(b, s)
		"rail":
			_rail(b, s)
		"shell":
			_shell(b, o, s)
		"decoy":
			Likeness.board(b, s, str(spec.get("of", "knight")))


static func _turned(b: Bundle, surface: String, turn: float, tint: Color = Color.WHITE) -> MeshKit:
	return b.place(surface, Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO), tint)


# ----------------------------------------------------------------- brick ---
## A block of wall: brick, with a course of pale stone on top, which is the
## one luxury a brick house is allowed.
static func brick(b: Bundle, s: Vector2, z: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var band: float = 0.1 if s.y > 0.55 else 0.0
	b.on("brick", Color.WHITE, 0.07).box(
		Vector3(-w, -h, z.x), Vector3(w, h - band, z.y), 0.015, true
	)
	# A few that were laid on a Monday.
	for i: int in roundi(s.x * s.y * 9.0):
		var x: float = b.rng.randf_range(-w + 0.02, w - 0.25)
		var y: float = -h + 0.02 + 0.075 * floorf(b.rng.randf() * (s.y - band - 0.1) / 0.075)
		b.on("brick", Color(1.05, 1.0, 0.96), 0.28).box(
			Vector3(x, y, z.y - 0.05),
			Vector3(x + 0.21, y + 0.058, z.y + b.rng.randf_range(0.008, 0.024)),
			0.006
		)
	if band <= 0.0:
		return
	var n: int = maxi(1, roundi(s.x / 0.55))
	for k: int in n:
		var x0: float = lerpf(-w, w, k / float(n)) - (0.015 if k == 0 else -0.004)
		var x1: float = lerpf(-w, w, (k + 1) / float(n)) + (0.015 if k == n - 1 else -0.004)
		b.on("stone", BAND, 0.08).box(
			Vector3(x0, h - band, z.x - 0.02), Vector3(x1, h, z.y + 0.03), 0.014, true
		)


static func _chimney(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var d: float = minf(0.75, w * 1.15)
	b.on("brick", Color(0.94, 0.9, 0.88), 0.05).box(
		Vector3(-w * 0.86, -h, -d * 0.9), Vector3(w * 0.86, h - 0.2, d * 0.9), 0.015, true
	)
	for k: int in 2:
		var out: float = 0.93 + 0.07 * k
		var y: float = h - 0.2 + 0.075 * k
		b.on("brick", Color(1.05, 1.0, 0.96), 0.1).box(
			Vector3(-w * out, y, -d * out), Vector3(w * out, y + 0.072, d * out), 0.01, true
		)
	b.on("stone", BAND, 0.05).box(Vector3(-w, -h, -d), Vector3(w, -h + 0.1, d), 0.015, true)
	b.on("cinder").box(
		Vector3(-w * 0.8, h - 0.05, -d * 0.8), Vector3(w * 0.8, h - 0.045, d * 0.8), 0.0
	)
	var pots: int = 2 if s.x > 1.2 else 1
	for k: int in pots:
		var x: float = (k - (pots - 1) * 0.5) * s.x * 0.42
		b.on("tile", Color(1.1, 0.8, 0.66), 0.12).lathe(
			PackedVector2Array(
				[
					Vector2(0.17, 0.0),
					Vector2(0.125, 0.12),
					Vector2(0.115, 0.36),
					Vector2(0.15, 0.4),
					Vector2(0.15, 0.45),
					Vector2(0.1, 0.45),
					Vector2(0.09, 0.2)
				]
			),
			Vector3(x, h - 0.05, 0),
			12
		)


# ------------------------------------------------------------- what floats ---
## Whole trunks across, planks along, and tar over anything that looked at
## anybody the wrong way.
static func _raft(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = roundi(s.x / 0.56)
	for k: int in n:
		var x: float = lerpf(-w + 0.28, w - 0.28, k / float(n - 1))
		var r: float = b.rng.randf_range(0.25, 0.29)
		var y: float = -h + 0.3
		var log: MeshKit = b.on("bark", Color(0.62, 0.58, 0.54), 0.12)
		log.turn_uv = true
		log.tube(PackedVector3Array([Vector3(x, y, -1.8), Vector3(x, y, 1.62)]), r, 10)
		(
			b
			. place(
				"wood",
				Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(x, y, 1.6)),
				Color(0.8, 0.74, 0.66)
			)
			. lathe(
				PackedVector2Array([Vector2(r, 0.0), Vector2(r * 0.92, 0.05), Vector2(0.0, 0.055)]),
				Vector3.ZERO,
				12
			)
		)
		b.move(Transform3D.IDENTITY)
	# Two long timbers that hold the others to their promises.
	for z: float in [1.2, -1.45]:
		b.on("oak", Color(0.8, 0.78, 0.74), 0.05).box(
			Vector3(-w + 0.05, h - 0.4, z - 0.12),
			Vector3(w - 0.05, h - 0.14, z + 0.14),
			0.025,
			true
		)
	var x: float = -w
	while x < w - 0.05:
		var wide: float = minf(b.rng.randf_range(0.24, 0.34), w - x)
		var board: MeshKit = b.on("oak", Color(0.98, 0.94, 0.88), 0.16)
		board.turn_uv = true
		board.box(
			Vector3(x + 0.006, h - 0.14, -1.7),
			Vector3(x + wide - 0.006, h, 1.5 + b.rng.randf_range(-0.05, 0.06)),
			0.012,
			true
		)
		x += wide
	for k: int in roundi(s.x / 3.4):
		var at: float = -w + 1.2 + k * 3.4 + b.rng.randf_range(-0.4, 0.4)
		_lashing(b, Vector3(at, h - 0.27, 1.36))
		if k % 2 == 1:
			_fender(b, Vector3(at + 1.5, h - 0.1, 1.72))


static func _lashing(b: Bundle, at: Vector3) -> void:
	for i: int in 4:
		var x: float = (i - 1.5) * 0.045
		b.on("rope", Color(0.8, 0.74, 0.64), 0.1).tube(
			PackedVector3Array(
				[
					at + Vector3(x - 0.03, 0.17, -0.1),
					at + Vector3(x, 0.15, 0.03),
					at + Vector3(x + 0.02, -0.16, 0.05),
					at + Vector3(x + 0.03, -0.32, -0.08)
				]
			),
			0.021,
			6
		)


## Old rope that has been given a second chance.
static func _fender(b: Bundle, at: Vector3) -> void:
	b.on("rope").tube(PackedVector3Array([at + Vector3(0, 0.12, -0.2), at]), 0.014, 5)
	for i: int in 7:
		var y: float = -0.08 - i * 0.075
		var r: float = 0.13 * sin(PI * (i + 1.0) / 8.0) + 0.03
		b.on("rope", Color(0.62, 0.56, 0.48), 0.1).lathe(
			Props.ring(r, y - 0.036, 0.072, 0.014), at, 9
		)


## A hull as long as `half`, from keel to gunwale, bows at both ends: rows of
## points along it for a strake each. `t` 0 bottom, 1 top.
static func _hull(
	half: float, low: float, high: float, beam: float, t: float
) -> PackedVector3Array:
	var out := PackedVector3Array()
	const N: int = 18
	var full: float = pow(t, 0.55)
	for i: int in N + 1:
		var u: float = i / float(N) * 2.0 - 1.0
		var end: float = pow(absf(u), 5.0)
		var x: float = u * half * lerpf(0.84, 1.0, t)
		var sheer: float = end * 0.26 * t
		out.append(
			Vector3(
				x,
				lerpf(low, high, t) + sheer,
				beam * full * sqrt(maxf(0.0, 1.0 - pow(absf(u), 3.2)))
			)
		)
	return out


static func _planked(
	b: Bundle,
	half: float,
	low: float,
	high: float,
	beam: float,
	tint: Color,
	rows: int,
	gone: float
) -> void:
	for r: int in rows:
		if r > 1 and b.rng.randf() < gone:
			continue
		var from: float = r / float(rows)
		var to: float = (r + 1.05) / float(rows)
		for side: float in [1.0, -1.0]:
			var a: PackedVector3Array = _hull(half, low, high, beam + 0.02 * r, from)
			var c: PackedVector3Array = _hull(half, low, high, beam + 0.02 * r, minf(to, 1.0))
			for i: int in a.size():
				a[i].z *= side
				c[i].z *= side
			if side > 0.0:
				b.on("oak", tint, 0.09).skin([a, c], false)
			else:
				b.on("oak", tint, 0.09).skin([c, a], false)


## The King's own funeral barges: hired, and black twice over.
static func _barge(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	_planked(b, w + 0.55, -h, h - 0.04, 1.45, TAR, 6, 0.0)
	b.on("oak", Color(0.52, 0.49, 0.46), 0.05).box(
		Vector3(-w, h - 0.12, -1.2), Vector3(w, h, 1.2), 0.02, true
	)
	var top: PackedVector3Array = _hull(w + 0.55, -h, h - 0.04, 1.54, 1.0)
	b.on("oak", TAR * 1.5, 0.0).tube(top, 0.055, 6)
	# Crape in swags, and a rosette wherever two of them meet.
	var n: int = maxi(3, roundi(s.x / 1.15))
	for k: int in n:
		var x0: float = lerpf(-w + 0.25, w - 0.25, k / float(n))
		var x1: float = lerpf(-w + 0.25, w - 0.25, (k + 1) / float(n))
		_swag(b, Vector3(x0, h - 0.06, 1.5), Vector3(x1, h - 0.06, 1.5), 0.3, CREPE)
		b.on("linen", Color(0.3, 0.29, 0.33), 0.05).lump(
			Vector3(x1, h - 0.07, 1.56), Vector3(0.075, 0.075, 0.05), 9
		)
	# A lamp at either end, where the ferryman can blame it.
	for sx: float in [-1.0, 1.0]:
		var foot := Vector3(sx * (w + 0.33), h + 0.12, 0.35)
		b.on("iron").tube(
			PackedVector3Array(
				[foot, foot + Vector3(sx * 0.02, 0.75, 0), foot + Vector3(-sx * 0.14, 0.86, 0)]
			),
			0.022,
			6
		)
		Fenland.lamp(b, Transform3D(Basis.IDENTITY, foot + Vector3(-sx * 0.14, 0.87, 0)), 0.9)
	b.move(Transform3D.IDENTITY)


## Cloth hung between two nails.
static func _swag(b: Bundle, a: Vector3, c: Vector3, drop: float, tint: Color) -> void:
	var upper := PackedVector3Array()
	var lower := PackedVector3Array()
	const N: int = 8
	for i: int in N + 1:
		var t: float = i / float(N)
		var p: Vector3 = a.lerp(c, t)
		var sag: float = 4.0 * t * (1.0 - t)
		upper.append(p + Vector3(0, -sag * drop * 0.35, 0.03 + sag * 0.02))
		lower.append(p + Vector3(0, -sag * drop - 0.03, 0.05 + sag * 0.07))
	b.on("linen", tint, 0.0).skin([lower, upper], false)


## Uncle Joost's boat. It has been nearly ready since the last flood.
static func _ark(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	_planked(b, w + 0.12, -h + 0.06, h, 1.3, Color(1.25, 1.12, 0.92), 6, 0.22)
	# Ribs, where the planks have not got to yet.
	for k: int in 9:
		var u: float = lerpf(-0.86, 0.86, k / 8.0)
		var beam: float = 1.24 * sqrt(maxf(0.0, 1.0 - pow(absf(u), 3.2)))
		var rib := PackedVector3Array()
		for i: int in 7:
			var t: float = i / 6.0
			rib.append(
				Vector3(u * w, lerpf(-h + 0.05, h + 0.22, t), beam * pow(maxf(t, 0.02), 0.55))
			)
		b.on("wood", Color(1.05, 0.96, 0.82), 0.1).tube(rib, 0.05, 6)
	b.on("wood", Color(1.1, 1.0, 0.85), 0.05).box(
		Vector3(-w, h - 0.12, -1.1), Vector3(w, h, 1.05), 0.02, true
	)
	b.on("oak").box(Vector3(-w - 0.2, -h - 0.04, -0.1), Vector3(w + 0.2, -h + 0.1, 0.1), 0.02, true)
	# Two of everything. So far, two hammers.
	for x: float in [-0.5, 0.1]:
		b.on("wood").tube(
			PackedVector3Array([Vector3(x, h + 0.03, 0.8), Vector3(x + 0.34, h + 0.03, 0.9)]),
			0.018,
			6
		)
		b.on("iron").box(
			Vector3(x + 0.3, h + 0.0, 0.82), Vector3(x + 0.38, h + 0.07, 0.99), 0.01, true
		)


static func _anchor(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5
	var k: MeshKit = b.on("iron", Color(1.4, 1.2, 1.05), 0.0)
	k.box(Vector3(-0.075, -h + 0.1, -0.075), Vector3(0.075, h - 0.18, 0.075), 0.02, true)
	b.place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, h - 0.1, 0))).lathe(
		Props.ring(0.1, -0.025, 0.05, 0.02), Vector3.ZERO, 14
	)
	b.move(Transform3D.IDENTITY)
	var arms := PackedVector3Array()
	for i: int in 11:
		var a: float = lerpf(-1.25, 1.25, i / 10.0)
		arms.append(Vector3(sin(a) * w * 0.92, -h + 0.52 - cos(a) * 0.48, 0))
	b.on("iron", Color(1.4, 1.2, 1.05), 0.0).tube(arms, 0.075, 8)
	for sx: float in [-1.0, 1.0]:
		var tip := Vector2(sx * w * 0.88, -h + 0.38)
		var fluke := PackedVector2Array(
			[
				tip + Vector2(sx * 0.1, 0.24),
				tip + Vector2(-sx * 0.17, 0.02),
				tip + Vector2(sx * 0.03, -0.1)
			]
		)
		if MeshKit.area(fluke) < 0.0:
			fluke.reverse()
		b.on("iron", Color(1.4, 1.2, 1.05), 0.0).slab(fluke, -0.13, 0.13, 0.02, true)
	b.on("oak", Color(0.8, 0.76, 0.72), 0.0).tube(
		PackedVector3Array([Vector3(0, h - 0.27, -0.6), Vector3(0, h - 0.27, 0.6)]), 0.07, 8
	)
	# Weed, and a boot.
	for i: int in 6:
		var x: float = b.rng.randf_range(-w * 0.8, w * 0.8)
		b.on("thatch", Color(0.22, 0.3, 0.16), 0.2).tube(
			PackedVector3Array(
				[
					Vector3(x, -h + 0.2, 0.08),
					Vector3(x + 0.04, -h, 0.12),
					Vector3(x - 0.02, -h - 0.22, 0.1)
				]
			),
			0.022,
			5,
			0.3
		)


# ------------------------------------------------------------ what doesn't ---
## The bottom of the house, last seen by Uncle Huib's grandfather.
static func _footing(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = roundi(s.x / 0.8)
	for k: int in n:
		var x: float = lerpf(-w + 0.25, w - 0.25, k / float(n - 1))
		var pile: MeshKit = b.on("bark", Color(0.42, 0.4, 0.37), 0.1)
		pile.turn_uv = true
		pile.tube(
			PackedVector3Array([Vector3(x, h - 0.3, 1.0), Vector3(x, -h - 0.4, 1.02)]), 0.15, 8, 0.8
		)
	b.on("oak", Color(0.5, 0.47, 0.43), 0.05).box(
		Vector3(-w, h - 0.62, -1.3), Vector3(w, h - 0.3, 1.24), 0.03, true
	)
	b.on("brick", Color(0.72, 0.7, 0.66), 0.05).box(
		Vector3(-w + 0.06, h - 0.3, -1.25), Vector3(w - 0.06, h, 1.2), 0.02, true
	)


## A lock gate seen from its edge: balk on balk, iron on both.
static func _lock_gate(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var n: int = maxi(2, roundi(s.y / 0.36))
	for k: int in n:
		var y0: float = lerpf(-h, h, k / float(n))
		var y1: float = lerpf(-h, h, (k + 1) / float(n))
		b.on("oak", Color(0.62, 0.62, 0.56), 0.16).box(
			Vector3(-w * 0.9, y0 + 0.006, -1.72), Vector3(w * 0.9, y1 - 0.006, 1.66), 0.03, true
		)
	for z: float in [1.45, 0.2, -1.2]:
		b.on("iron", Color(1.5, 1.2, 1.0), 0.05).box(
			Vector3(-w, -h + 0.03, z - 0.07), Vector3(w, h - 0.03, z + 0.07), 0.015, true
		)
	for y: float in [-h * 0.55, h * 0.55]:
		b.on("iron", Color(1.5, 1.2, 1.0), 0.05).box(
			Vector3(-w, y - 0.06, 1.6), Vector3(w, y + 0.06, 1.72), 0.015
		)
		for x: float in [-w * 0.6, w * 0.6]:
			b.on("iron").lump(Vector3(x, y, 1.73), Vector3(0.035, 0.035, 0.02), 7)


static func _mill_cap(b: Bundle, o: PackedVector2Array, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	Works.boards(b, "oak", MeshKit.inset(o, 0.05), -1.3, 1.2, 0.3, true)
	for k: int in 2:
		var sx: float = -1.0 if k == 0 else 1.0
		var lo := Vector2(sx * (w + 0.12), -h - 0.05)
		var hi := Vector2(0, h + 0.04)
		var d: Vector2 = (hi - lo).normalized()
		var n := Vector2(-d.y, d.x) * (0.26 if k == 1 else -0.26)
		var poly := PackedVector2Array([lo, hi, hi + n, lo + n])
		if MeshKit.area(poly) < 0.0:
			poly.reverse()
		b.on("thatch", Color(0.94, 0.9, 0.82), 0.04).slab(poly, -1.5, 1.42, 0.13, true)
	b.on("wood").box(Vector3(-w * 0.95, -h, 1.1), Vector3(w * 0.95, -h + 0.2, 1.34), 0.03, true)
	# The sails were taken in for the mourning. The shaft was not.
	b.place("wood", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, -0.1, 0))).lathe(
		PackedVector2Array([Vector2(0.2, 1.1), Vector2(0.18, 1.75), Vector2(0.0, 1.76)]),
		Vector3.ZERO,
		12
	)
	for turn: float in [0.32, 0.32 + PI * 0.5]:
		var k: MeshKit = b.place(
			"oak", Transform3D(Basis(Vector3(0, 0, 1), turn), Vector3(0, -0.1, 1.55))
		)
		k.box(Vector3(-2.5, -0.07, -0.05), Vector3(2.5, 0.07, 0.06), 0.02, true)
		for side: float in [-1.0, 1.0]:
			for i: int in 7:
				var x: float = side * (0.7 + i * 0.28)
				k.box(
					Vector3(x - 0.02, -0.02, -0.02), Vector3(x + 0.02, 0.52 * side, 0.02), 0.0, true
				)
				k.box(
					Vector3(x - 0.02, 0.52 * side, -0.02), Vector3(x + 0.02, -0.02, 0.02), 0.0, true
				)
	b.move(Transform3D.IDENTITY)


## It hangs a good way from the house. There is a reason.
static func _lantern(b: Bundle, s: Vector2) -> void:
	var h: float = s.y
	var at := Transform3D(Basis.IDENTITY, Vector3(0, h * 0.5 + 0.02, 0))
	var size: float = h / 0.46
	Fenland.lamp(b, at, size)
	b.move(Transform3D.IDENTITY)
	for y: float in [-0.11, 0.08]:
		b.on("iron").lathe(Props.ring(0.108 * size, y, 0.018), Vector3.ZERO, 14)
	Props.flame(b, Vector3(0, -0.12, 0.0), 1.8)


## Cast by somebody who had sold weights before: it says ten. It is seven.
static func _valve_weight(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var r: float = s.x * 0.5
	b.on("iron", Color(1.15, 1.08, 1.0), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -h),
				Vector2(r * 0.94, -h),
				Vector2(r, -h + 0.05),
				Vector2(r, h - 0.4),
				Vector2(r * 0.9, h - 0.34),
				Vector2(r * 0.42, h - 0.26),
				Vector2(r * 0.34, h - 0.2),
				Vector2(0.0, h - 0.18)
			]
		),
		Vector3.ZERO,
		20
	)
	b.place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, h - 0.11, 0))).lathe(
		Props.ring(0.1, -0.03, 0.06, 0.02), Vector3.ZERO, 14
	)
	b.move(Transform3D.IDENTITY)
	b.on("bronze", Color(1.3, 1.2, 1.0), 0.0).lathe(
		Props.ring(r + 0.002, -h + 0.1, 0.04), Vector3.ZERO, 22
	)
	b.on("bronze", Color(1.3, 1.2, 1.0), 0.0).lathe(
		Props.ring(r + 0.002, h - 0.5, 0.04), Vector3.ZERO, 22
	)
	var ink: Color = Color(1.6, 1.4, 1.05)
	b.on("bronze", ink, 0.0).box(
		Vector3(-0.13, -0.17, r * 0.94), Vector3(-0.075, 0.06, r + 0.016), 0.006
	)
	(
		b
		. place(
			"bronze", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0.05, -0.055, r)), ink
		)
		. lathe(Props.ring(0.075, -0.012, 0.024, 0.02), Vector3.ZERO, 16)
	)
	b.move(Transform3D.IDENTITY)


static func _tub(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y
	const N: int = 22
	for k: int in N:
		var a0: float = TAU * (k + 0.03) / N
		var a1: float = TAU * (k + 0.97) / N
		var stave: MeshKit = b.on("wood", Color(0.95, 0.88, 0.78), 0.12)
		stave.turn_uv = true
		var rings: Array[PackedVector3Array] = []
		for t: float in [0.0, 0.5, 1.0]:
			var r: float = lerpf(0.88, 1.0, t)
			var y: float = -h * 0.5 + h * t
			rings.append(
				PackedVector3Array(
					[
						Vector3(sin(a0) * w * r, y, cos(a0) * 0.74 * r),
						Vector3(sin(a1) * w * r, y, cos(a1) * 0.74 * r)
					]
				)
			)
		stave.skin(rings, false)
		rings.reverse()
		for ring: PackedVector3Array in rings:
			for i: int in 2:
				ring[i] *= Vector3(0.93, 1.0, 0.93)
		stave.skin(rings, false)
	for y: float in [-0.3, 0.12]:
		var r: float = lerpf(0.88, 1.0, y + 0.5) + 0.006
		b.on("bronze").lathe(Props.ring(w * r, y * h, 0.05), Vector3.ZERO, 30, 0.74 / w)
	# Hot, green and full of minerals, one of which is sulphur.
	b.on("glaze", Color(0.34, 0.5, 0.42), 0.0).lathe(
		PackedVector2Array([Vector2(w * 0.92, h * 0.33), Vector2(0.0, h * 0.335)]),
		Vector3.ZERO,
		22,
		0.74 / w
	)
	for i: int in 26:
		var a: float = b.rng.randf() * TAU
		var d: float = sqrt(b.rng.randf()) * 0.84
		b.on("foam").lump(
			Vector3(sin(a) * w * d, h * 0.34, cos(a) * 0.7 * d),
			Vector3.ONE * b.rng.randf_range(0.03, 0.08),
			7
		)
	b.on("linen", Color(0.95, 0.93, 0.88), 0.0).tube(
		PackedVector3Array(
			[
				Vector3(w * 0.62, h * 0.52, 0.48),
				Vector3(w * 0.7, h * 0.56, 0.56),
				Vector3(w * 0.66, h * 0.1, 0.66)
			]
		),
		0.075,
		7,
		0.8
	)


# --------------------------------------------------------------- mourning ---
static func _lectern(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5
	b.on("oak", TAR * 2.4).box(
		Vector3(-w * 0.8, -h, -0.32), Vector3(w * 0.8, -h + 0.12, 0.32), 0.02, true
	)
	b.on("oak", TAR * 2.4).lathe(
		PackedVector2Array(
			[
				Vector2(0.1, -h + 0.12),
				Vector2(0.06, -h + 0.3),
				Vector2(0.08, -0.05),
				Vector2(0.05, h - 0.3),
				Vector2(0.12, h - 0.22)
			]
		),
		Vector3.ZERO,
		12
	)
	(
		b
		. place(
			"oak", Transform3D(Basis(Vector3(0, 0, 1), 0.36), Vector3(0, h - 0.17, 0)), TAR * 2.4
		)
		. box(Vector3(-w, -0.04, -0.36), Vector3(w, 0.02, 0.36), 0.015, true)
	)
	b.move(Transform3D(Basis(Vector3(0, 0, 1), 0.36), Vector3(0, h - 0.13, 0)))
	Furniture.book(b, Vector3(0, 0.02, 0), Vector3(0.5, 0.08, 0.4), Color(0.12, 0.1, 0.12))
	b.move(Transform3D.IDENTITY)
	_swag(b, Vector3(-w, h - 0.3, 0.38), Vector3(w, h - 0.06, 0.38), 0.26, CREPE)


## Marble for the rest of him, by the yard.
static func _step(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	for k: int in 2:
		var y: float = -h + s.y * 0.5 * k
		var in_by: float = 0.16 * k
		b.on("stone", Color(0.86, 0.86, 0.9), 0.03).box(
			Vector3(-w + in_by, y, -1.35),
			Vector3(w - in_by, y + s.y * 0.5 - 0.005, 1.35 - in_by),
			0.03,
			true
		)
	# The carpet goes up the front of it. It was red. It has been dyed.
	b.on("linen", Color(0.13, 0.1, 0.13), 0.0).box(
		Vector3(-0.85, -h, 1.2), Vector3(0.85, h + 0.012, 1.37), 0.02
	)


static func _canopy(b: Bundle, s: Vector2, fringe: bool) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	b.on("oak", TAR * 1.7).box(Vector3(-w, -h, -1.3), Vector3(w, h - 0.09, 1.3), 0.03, true)
	b.on("oak", TAR * 2.4).box(
		Vector3(-w - 0.05, h - 0.1, -1.36), Vector3(w + 0.05, h, 1.37), 0.03, true
	)
	b.on("gold", Color(0.75, 0.7, 0.62), 0.0).box(
		Vector3(-w - 0.01, h - 0.15, 1.3), Vector3(w + 0.01, h - 0.105, 1.345), 0.012
	)
	var n: int = maxi(3, roundi(s.x / 0.95))
	for k: int in n:
		var x0: float = lerpf(-w, w, k / float(n))
		var x1: float = lerpf(-w, w, (k + 1) / float(n))
		var y: float = -h + 0.06 if fringe else h - 0.18
		_swag(b, Vector3(x0, y, 1.3), Vector3(x1, y, 1.3), 0.52 if fringe else 0.3, CREPE)
		var p := Vector3(x1, y - 0.02, 1.37)
		if k < n - 1:
			b.on("gold", Color(0.8, 0.74, 0.64), 0.0).lump(p, Vector3(0.05, 0.05, 0.03), 8)
			for i: int in 5:
				b.on("linen", Color(0.55, 0.48, 0.3), 0.15).tube(
					PackedVector3Array(
						[
							p + Vector3((i - 2) * 0.012, -0.03, 0),
							p + Vector3((i - 2) * 0.022, -0.22, 0)
						]
					),
					0.009,
					4
				)
	if fringe:
		# Curtains, tied back, so that the public gets its money's worth.
		for sx: float in [-1.0, 1.0]:
			for i: int in 5:
				var x: float = sx * (w - 0.34 - i * 0.14)
				b.on("linen", CREPE * 1.4, 0.2).tube(
					PackedVector3Array(
						[
							Vector3(x, -h, 1.12),
							Vector3(sx * (w - 0.42) - sx * i * 0.05, -h - 1.35, 1.12),
							Vector3(sx * (w - 0.32), -h - 1.75, 1.14),
							Vector3(sx * (w - 0.3) - sx * i * 0.05, -h - 2.4, 1.12)
						]
					),
					0.085,
					7,
					0.9
				)


## Gilded lime wood, and it was measured on somebody else.
static func _big_crown(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var r: float = s.x * 0.5 - 0.06
	b.on("gold", Color(0.95, 0.88, 0.74), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.95, -h),
				Vector2(r, -h + 0.05),
				Vector2(r * 0.98, -h + 0.34),
				Vector2(r, -h + 0.4),
				Vector2(r * 0.94, -h + 0.4),
				Vector2(r * 0.92, -h + 0.05)
			]
		),
		Vector3.ZERO,
		28
	)
	b.on("linen", Color(0.3, 0.08, 0.14), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.93, -h + 0.2),
				Vector2(r * 0.98, h - 0.72),
				Vector2(r * 0.55, h - 0.42),
				Vector2(0.0, h - 0.34)
			]
		),
		Vector3.ZERO,
		24
	)
	for k: int in 8:
		var a: float = TAU * k / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		b.on("gem", [Color(0.7, 0.08, 0.1), Color(0.08, 0.2, 0.6)][k % 2], 0.0).lump(
			out * r + Vector3(0, -h + 0.2, 0), Vector3.ONE * 0.075, 8
		)
		if k % 2 == 1:
			b.on("gold").lump(
				out * r * 0.98 + Vector3(0, -h + 0.5, 0), Vector3(0.09, 0.14, 0.06), 9
			)
			continue
		var arch := PackedVector3Array()
		for i: int in 9:
			var t: float = i / 8.0
			arch.append(
				(
					out * r * (1.0 + 0.1 * sin(PI * t) - pow(t, 2.4))
					+ Vector3(0, lerpf(-h + 0.38, h - 0.26, sin(t * PI * 0.5)), 0)
				)
			)
		b.on("gold", Color(0.95, 0.88, 0.74), 0.0).tube(arch, 0.06, 7, 0.8)
	b.on("gold").lump(Vector3(0, h - 0.17, 0), Vector3.ONE * 0.14, 12)
	b.on("gold").box(Vector3(-0.03, h - 0.07, -0.03), Vector3(0.03, h + 0.16, 0.03), 0.01, true)
	b.on("gold").box(Vector3(-0.1, h + 0.02, -0.03), Vector3(0.1, h + 0.08, 0.03), 0.01, true)


## For the King, by eye. The lid does not quite close on the subject.
static func _coffin(b: Bundle, s: Vector2) -> void:
	var w: float = s.x * 0.5
	var h: float = s.y * 0.5
	var plan: Array[Vector2] = [Vector2(-w, 0.24), Vector2(-w * 0.42, 0.42), Vector2(w, 0.27)]
	for layer: Array in [
		[-h + 0.12, h - 0.16, 1.0, Color(0.42, 0.34, 0.3)],
		[h - 0.16, h - 0.1, 1.05, Color(0.55, 0.45, 0.38)],
		[h - 0.1, h, 0.93, Color(0.42, 0.34, 0.3)]
	]:
		var ring_lo := PackedVector3Array()
		var ring_hi := PackedVector3Array()
		for k: int in 6:
			var p: Vector2 = plan[k] if k < 3 else plan[5 - k] * Vector2(1, -1)
			p *= float(layer[2])
			ring_lo.append(Vector3(p.x, layer[0], p.y))
			ring_hi.append(Vector3(p.x, layer[1], p.y))
		b.on("wood", layer[3], 0.0).skin([ring_lo, ring_hi], true, true)
		var top := PackedVector3Array()
		for p: Vector3 in ring_hi:
			top.append(Vector3(p.x * 0.05, p.y, p.z * 0.05))
		b.on("wood", layer[3], 0.0).skin([ring_hi, top])
	for x: float in [-w * 0.55, w * 0.1, w * 0.68]:
		var z: float = 0.39 if x < 0.0 else 0.35 - x * 0.05
		b.on("gold", Color(0.8, 0.75, 0.66), 0.0).tube(
			PackedVector3Array(
				[
					Vector3(x - 0.09, 0.04, z),
					Vector3(x - 0.07, -0.06, z + 0.05),
					Vector3(x + 0.07, -0.06, z + 0.05),
					Vector3(x + 0.09, 0.04, z)
				]
			),
			0.016,
			6
		)
	for x: float in [-w * 0.8, w * 0.8]:
		b.on("oak", TAR * 2.0).box(
			Vector3(x - 0.07, -h, -0.4), Vector3(x + 0.07, -h + 0.13, 0.4), 0.02, true
		)
	# Lilies, from the family. They sent the bill as well.
	for i: int in 9:
		var at := Vector3(lerpf(-0.36, 0.42, i / 8.0), h + 0.03, b.rng.randf_range(-0.1, 0.2))
		b.on("linen", Color(0.98, 0.96, 0.9), 0.04).lathe(
			PackedVector2Array([Vector2(0.01, 0.0), Vector2(0.03, 0.06), Vector2(0.085, 0.12)]),
			at,
			7
		)
		b.on("thatch", Color(0.2, 0.34, 0.14), 0.15).tube(
			PackedVector3Array([at, at + Vector3(0.16, -0.01, 0.05)]), 0.012, 4
		)


static func _urn(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var r: float = s.x * 0.5
	b.on("stone", Color(0.8, 0.8, 0.84), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.8, -h),
				Vector2(r * 0.8, -h + 0.08),
				Vector2(r * 0.35, -h + 0.16),
				Vector2(r * 0.4, -h + 0.24),
				Vector2(r, -0.02),
				Vector2(r * 0.98, 0.12),
				Vector2(r * 0.55, 0.24),
				Vector2(r * 0.6, 0.29),
				Vector2(r * 0.78, 0.31),
				Vector2(r * 0.4, 0.42),
				Vector2(r * 0.14, 0.46),
				Vector2(0.0, h)
			]
		),
		Vector3.ZERO,
		18
	)
	b.on("linen", CREPE, 0.0).tube(
		PackedVector3Array(
			[
				Vector3(-r * 0.75, 0.3, 0.06),
				Vector3(0.0, 0.22, r * 0.86),
				Vector3(r * 0.9, 0.05, r * 0.4),
				Vector3(r * 1.0, -0.3, 0.05)
			]
		),
		0.055,
		7,
		0.7
	)


static func _candle(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	b.on("bronze", Color(1.2, 1.1, 0.95), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(s.x * 0.5, -h),
				Vector2(s.x * 0.48, -h + 0.05),
				Vector2(0.05, -h + 0.12),
				Vector2(0.035, -h + 0.4),
				Vector2(0.06, -h + 0.45),
				Vector2(0.03, -h + 0.5),
				Vector2(0.03, -0.02),
				Vector2(0.13, 0.03),
				Vector2(0.13, 0.05),
				Vector2(0.0, 0.05)
			]
		),
		Vector3.ZERO,
		14
	)
	Furniture.candle(b, Vector3(0, 0.05, 0), h - 0.18)


## Three tiers, black icing, and a very small sugar king lying down on top.
static func _funeral_cake(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var r: float = s.x * 0.5
	var small: bool = s.x < 1.0
	b.on("linen", Color(0.16, 0.13, 0.15), 0.04).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.97, -h),
				Vector2(r * 0.99, h - 0.06),
				Vector2(r * 0.94, h),
				Vector2(0.0, h)
			]
		),
		Vector3.ZERO,
		24
	)
	var n: int = roundi(r * 22.0)
	for k: int in n:
		var a: float = TAU * k / n
		b.on("wax", ICING, 0.03).lump(
			Vector3(sin(a) * r * 0.98, -h + 0.03, cos(a) * r * 0.98), Vector3.ONE * 0.04, 6
		)
		b.on("wax", ICING, 0.03).lump(
			Vector3(sin(a) * r * 0.93, h - 0.005, cos(a) * r * 0.93), Vector3.ONE * 0.034, 6
		)
	if not small:
		return
	b.on("wax", ICING, 0.0).box(Vector3(-0.2, h, -0.08), Vector3(0.2, h + 0.03, 0.08), 0.01, true)
	b.on("wax", Color(0.9, 0.72, 0.62), 0.0).lump(
		Vector3(-0.15, h + 0.06, 0), Vector3.ONE * 0.04, 8
	)
	b.on("wax", Color(0.5, 0.18, 0.28), 0.0).lump(
		Vector3(0.0, h + 0.06, 0), Vector3(0.12, 0.05, 0.05), 9
	)
	b.on("gold").lathe(Props.ring(0.035, 0.0, 0.03), Vector3(-0.17, h + 0.085, 0), 8)


static func _rail(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	for z: float in [-0.95, 0.0, 0.95]:
		b.on("oak", TAR * 1.8).lathe(
			PackedVector2Array(
				[
					Vector2(0.08, -h),
					Vector2(0.05, -h + 0.2),
					Vector2(0.075, 0.0),
					Vector2(0.045, h - 0.15),
					Vector2(0.075, h - 0.1)
				]
			),
			Vector3(0, 0, z),
			10
		)
	b.on("oak", TAR * 2.4).box(
		Vector3(-s.x * 0.5, h - 0.1, -1.1), Vector3(s.x * 0.5, h, 1.1), 0.025, true
	)


# ------------------------------------------------------------- the easel ---
static func _easel(b: Bundle, s: Vector2) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5
	for leg: Array in [
		[Vector3(-w * 0.8, -h, 0.22), Vector3(-0.06, h, 0.0)],
		[Vector3(w * 0.8, -h, 0.22), Vector3(0.06, h, 0.0)],
		[Vector3(0, -h, -0.42), Vector3(0, h, 0.0)]
	]:
		b.on("wood", Color(0.9, 0.84, 0.74), 0.08).tube(PackedVector3Array(leg), 0.028, 6)
	b.on("wood").box(Vector3(-w * 0.75, -0.24, 0.1), Vector3(w * 0.75, -0.18, 0.24), 0.01, true)
	var lean := Transform3D(Basis(Vector3(1, 0, 0), -0.16), Vector3(0, 0.12, 0.15))
	b.place("wood", lean, Color(0.8, 0.74, 0.62)).box(
		Vector3(-0.32, -0.3, -0.03), Vector3(0.32, 0.4, 0.0), 0.005, true
	)
	b.place("linen", lean, Color(0.86, 0.8, 0.68)).box(
		Vector3(-0.31, -0.29, 0.0), Vector3(0.31, 0.39, 0.014), 0.004
	)
	b.move(Transform3D.IDENTITY)
	# Self-portrait, waving. He has only got as far as the wave.
	for q: Array in [
		[Vector3(0.0, 0.16, 0), Vector3(0.085, 0.1, 0.01), Color(0.72, 0.5, 0.4)],
		[Vector3(0.0, -0.08, 0), Vector3(0.15, 0.16, 0.01), Color(0.24, 0.26, 0.36)],
		[Vector3(-0.02, 0.27, 0), Vector3(0.12, 0.04, 0.01), Color(0.12, 0.1, 0.14)],
		[Vector3(0.2, 0.2, 0), Vector3(0.045, 0.06, 0.01), Color(0.72, 0.5, 0.4)]
	]:
		b.on("wax", q[2], 0.0).lump(lean * (q[0] + Vector3(0, 0, 0.016)), q[1], 9)


# ------------------------------------------------------------ the island ---
## Lady Wilhelmina's island, from above the waterline.
static func _shell(b: Bundle, o: PackedVector2Array, s: Vector2) -> void:
	var h: float = s.y * 0.5
	const DEEP: float = 2.7
	# Heights along the middle; it falls away towards us and away from us.
	var top := func(x: float) -> float:
		var y: float = -h
		for i: int in o.size():
			var p: Vector2 = o[i]
			var q: Vector2 = o[(i + 1) % o.size()]
			var lo: float = minf(p.x, q.x)
			var hi: float = maxf(p.x, q.x)
			if hi - lo > 0.01 and x >= lo - 0.001 and x <= hi + 0.001:
				y = maxf(y, lerpf(p.y, q.y, (x - p.x) / (q.x - p.x)))
		return y
	var at := func(u: float, v: float) -> Vector3:
		var x: float = clampf(u, -1.0, 1.0) * s.x * 0.5
		var y: float = top.call(x)
		var fall: float = pow(clampf((absf(v) - 0.46) / 0.54, 0.0, 1.0), 1.8)
		return Vector3(x, lerpf(y, -h - 0.25, fall), v * DEEP)
	# The skin under the plates.
	var rings: Array[PackedVector3Array] = []
	for j: int in 13:
		var row := PackedVector3Array()
		for i: int in 41:
			row.append(at.call(i / 20.0 - 1.0, 1.0 - j / 6.0) - Vector3(0, 0.05, 0))
		rings.append(row)
	b.on("bark", Color(0.4, 0.42, 0.32), 0.0).skin(rings, false)
	# Plates: two rows we can see, one behind the house, and a rim.
	for row: Array in [[0.24, 0.76, 9, 0.0], [-0.26, 0.24, 10, 0.5], [-0.76, -0.26, 9, 0.0]]:
		var n: int = row[2]
		for k: int in n:
			var u0: float = lerpf(-0.95, 0.95, (k + float(row[3]) * 0.0) / n)
			var u1: float = lerpf(-0.95, 0.95, (k + 1.0) / n)
			_plate(b, at, Vector2(u0, u1), Vector2(row[0], row[1]))
	for k: int in 19:
		var u0: float = lerpf(-1.0, 1.0, k / 19.0)
		var u1: float = lerpf(-1.0, 1.0, (k + 1) / 19.0)
		_plate(b, at, Vector2(u0, u1), Vector2(0.77, 1.0))
	# Eleven years of moss, and what has come up in it.
	for i: int in 26:
		var p: Vector3 = at.call(b.rng.randf_range(-0.97, 0.97), b.rng.randf_range(0.5, 0.95))
		for k: int in 9:
			var lean := Vector3(b.rng.randfn() * 0.14, 1.0, b.rng.randfn() * 0.14)
			b.on("thatch", Color(0.6, 0.62, 0.4), 0.2).tube(
				PackedVector3Array([p, p + lean * b.rng.randf_range(0.2, 0.55)]), 0.012, 4, 0.2
			)


static func _plate(b: Bundle, at: Callable, u: Vector2, v: Vector2) -> void:
	const N: int = 8
	var gap: float = 0.006
	var mid: Vector3 = at.call((u.x + u.y) * 0.5, (v.x + v.y) * 0.5)
	var rings: Array[PackedVector3Array] = []
	for ring: Array in [
		[1.0, -0.02],
		[0.97, 0.055],
		[0.8, 0.09],
		[0.76, 0.075],
		[0.58, 0.1],
		[0.54, 0.088],
		[0.36, 0.112],
		[0.18, 0.12],
		[0.02, 0.122]
	]:
		var pts := PackedVector3Array()
		for side: int in 4:
			for i: int in N:
				var t: float = i / float(N) * 2.0 - 1.0
				var q: Vector2 = [
					Vector2(t, 1.0), Vector2(1.0, -t), Vector2(-t, -1.0), Vector2(-1.0, t)
				][side]
				# Corners knocked off.
				q *= 1.0 - 0.07 * smoothstep(0.7, 1.0, absf(t)) * 1.4
				# Square at the rim, and rounder with every year further in.
				var years: float = 1.0 - float(ring[0])
				q = q.lerp(q.normalized() * 0.92, smoothstep(0.05, 0.55, years))
				q *= float(ring[0])
				var p: Vector3 = at.call(
					lerpf(u.x + gap, u.y - gap, q.x * 0.5 + 0.5),
					lerpf(v.x + gap, v.y - gap, q.y * 0.5 + 0.5)
				)
				var out: Vector3 = (
					Vector3(0, 1.0, maxf(0.0, absf(mid.z) - 1.2) * signf(mid.z)).normalized()
				)
				pts.append(p + out * float(ring[1]))
		rings.append(pts)
	var horn: MeshKit = b.on("stone", SHELL * b.rng.randf_range(0.85, 1.1), 0.0)
	horn.moss = b.rng.randf_range(0.35, 1.0)
	horn.skin(rings, true, true)
