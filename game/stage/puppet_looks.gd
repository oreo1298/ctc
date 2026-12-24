# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name PuppetLooks
extends RefCounted
## Who looks like what. Everyone is turned, carved and painted by the same
## hand: big nose, round joints, one strong silhouette each.

const PINK := Color(0.95, 0.66, 0.52)
const RUDDY := Color(0.93, 0.56, 0.42)
const PALE := Color(0.97, 0.76, 0.62)
const PLUM := Color(0.37, 0.15, 0.36)
const ERMINE := Color(1.0, 0.97, 0.9)
const CRIMSON := Color(0.66, 0.09, 0.12)
const CREAM := Color(0.98, 0.92, 0.78)
const STEEL := Color(1.0, 1.0, 1.0)


static func build(p: Puppet, look: String) -> void:
	match look:
		"grumbold":
			_grumbold(p)
		"wendel":
			_wendel(p)
		"hortensia":
			_hortensia(p)
		"pumble":
			_pumble(p)
		"squire":
			_squire(p)
		_:
			_knight(p)


# ------------------------------------------------------------ common parts ---
static func _limbs(
	p: Puppet,
	sleeve: Color,
	cuff: Color,
	skin: Color,
	hose: Color,
	boot: Color,
	thick: float,
	sleeve_surface: String = "linen"
) -> void:
	for s: float in [-1.0, 1.0]:
		var e: String = ".l" if s > 0.0 else ".r"
		var ua := Bundle.new()
		var lay := Basis(Vector3(0, 0, 1), -s * PI * 0.5)
		ua.place(sleeve_surface, Transform3D(lay, Vector3(s * 0.17, 1.107, 0)), sleeve).lathe(
			(
				PackedVector2Array(
					[
						Vector2(0.0, -0.02),
						Vector2(0.1, 0.0),
						Vector2(0.125, 0.07),
						Vector2(0.105, 0.17),
						Vector2(0.08, 0.28),
						Vector2(0.0, 0.3)
					]
				)
				* Transform2D().scaled(Vector2(thick, 1.0))
			),
			Vector3.ZERO,
			11
		)
		p.piece("upperarm" + e, ua)
		var la := Bundle.new()
		la.place("wood", Transform3D(Basis.IDENTITY, Vector3(s * 0.455, 1.107, 0.0))).lump(
			Vector3.ZERO, Vector3.ONE * 0.062 * thick, 9
		)
		la.place(sleeve_surface, Transform3D(lay, Vector3(s * 0.45, 1.107, 0)), sleeve).lathe(
			(
				PackedVector2Array(
					[
						Vector2(0.0, 0.0),
						Vector2(0.07, 0.02),
						Vector2(0.075, 0.12),
						Vector2(0.095, 0.24),
						Vector2(0.0, 0.24)
					]
				)
				* Transform2D().scaled(Vector2(thick, 1.0))
			),
			Vector3.ZERO,
			11
		)
		la.place("linen", Transform3D(lay, Vector3(s * 0.45, 1.107, 0)), cuff).lathe(
			(
				PackedVector2Array(
					[
						Vector2(0.09, 0.2),
						Vector2(0.115, 0.21),
						Vector2(0.115, 0.265),
						Vector2(0.05, 0.27)
					]
				)
				* Transform2D().scaled(Vector2(thick, 1.0))
			),
			Vector3.ZERO,
			11
		)
		p.piece("lowerarm" + e, la)
		var h := Bundle.new()
		var c: float = s * 0.81
		h.on("skin", skin, 0.0).lump(Vector3(c, 1.107, 0.0), Vector3(0.085, 0.05, 0.08), 11)
		h.on("skin", skin, 0.0).lump(
			Vector3(c + s * 0.02, 1.107, 0.085), Vector3(0.045, 0.035, 0.035), 8
		)
		for k: int in 3:
			h.on("skin", skin, 0.0).lump(
				Vector3(c + s * 0.08, 1.1, -0.045 + k * 0.045), Vector3(0.05, 0.034, 0.024), 7
			)
		p.piece("hand" + e, h)
		var ul := Bundle.new()
		ul.on("linen", hose, 0.0).lathe(
			(
				PackedVector2Array(
					[
						Vector2(0.0, 0.27),
						Vector2(0.075, 0.28),
						Vector2(0.115, 0.44),
						Vector2(0.0, 0.56)
					]
				)
				* Transform2D().scaled(Vector2(thick, 1.0))
			),
			Vector3(s * 0.15, 0, 0),
			10
		)
		p.piece("upperleg" + e, ul)
		var ll := Bundle.new()
		ll.on("wood").lump(Vector3(s * 0.16, 0.285, 0.01), Vector3.ONE * 0.07 * thick, 9)
		ll.on("linen", hose, 0.0).lathe(
			(
				PackedVector2Array(
					[
						Vector2(0.0, 0.08),
						Vector2(0.06, 0.09),
						Vector2(0.075, 0.2),
						Vector2(0.0, 0.29)
					]
				)
				* Transform2D().scaled(Vector2(thick, 1.0))
			),
			Vector3(s * 0.165, 0, 0),
			10
		)
		ll.on("leather", boot).lathe(
			(
				PackedVector2Array(
					[
						Vector2(0.075, 0.06),
						Vector2(0.09, 0.15),
						Vector2(0.1, 0.17),
						Vector2(0.07, 0.175)
					]
				)
				* Transform2D().scaled(Vector2(thick, 1.0))
			),
			Vector3(s * 0.165, 0, 0),
			10
		)
		p.piece("lowerleg" + e, ll)
		var f := Bundle.new()
		f.on("leather", boot).lump(
			Vector3(s * 0.175, 0.055, 0.06), Vector3(0.095 * thick, 0.07, 0.17), 11, 0.8
		)
		f.on("oak").box(
			Vector3(s * 0.175 - 0.085, 0.0, -0.09),
			Vector3(s * 0.175 + 0.085, 0.022, 0.21),
			0.01,
			true
		)
		p.piece("foot" + e, f)


## Skull, ears, neck and a proud nose.
static func _skull(
	skin: Color, size: Vector3, nose: Vector3, nose_at: Vector3, tip: Color
) -> Bundle:
	var b := Bundle.new()
	var y: float = Puppet.NECK + size.y * 0.92
	b.on("skin", skin, 0.0).lathe(
		PackedVector2Array([Vector2(0.1, 1.14), Vector2(0.095, 1.34)]), Vector3.ZERO, 10
	)
	b.on("skin", skin, 0.0).lump(Vector3(0, y, 0), size, 20, 0.92)
	b.on("skin", skin, 0.0).lump(
		Vector3(0, y - size.y * 0.35, size.z * 0.1),
		Vector3(size.x * 0.96, size.y * 0.55, size.z * 0.92),
		16
	)
	for s: float in [-1.0, 1.0]:
		b.on("skin", skin * 0.96, 0.0).lump(
			Vector3(s * size.x * 0.99, y - 0.03, -0.01), Vector3(0.05, 0.085, 0.06), 9
		)
		b.on("skin", tip, 0.0).lump(
			Vector3(s * size.x * 0.55, y - size.y * 0.32, size.z * 0.78),
			Vector3(0.075, 0.06, 0.03),
			9
		)
	b.on("skin", skin.lerp(tip, 0.45), 0.0).lump(Vector3(0, y, size.z) + nose_at, nose, 12)
	b.on("skin", tip, 0.0).lump(
		Vector3(0, y - nose.y * 0.25, size.z + nose.z * 0.55) + nose_at, nose * 0.72, 12
	)
	return b


static func crown(b: Bundle, at: Vector3, r: float, h: float, gems: bool = true) -> void:
	b.on("gold", Color.WHITE, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(r - 0.02, 0.0),
				Vector2(r, 0.0),
				Vector2(r + 0.012, h * 0.1),
				Vector2(r, h * 0.42),
				Vector2(r - 0.02, h * 0.42),
				Vector2(r - 0.02, 0.0)
			]
		),
		at,
		20
	)
	b.on("gold").lathe(Props.ring(r + 0.004, 0.005, h * 0.12, 0.016), at, 20)
	for k: int in 6:
		var a: float = TAU * k / 6.0
		var d := Vector3(sin(a), 0, cos(a))
		var s := Vector3(cos(a), 0, -sin(a)) * r * 0.42
		var c: Vector3 = at + d * (r - 0.006)
		var g: MeshKit = b.on("gold")
		var up := Vector3(0, h, 0) + d * 0.03
		g.quad(
			c - s + Vector3(0, h * 0.36, 0),
			c + s + Vector3(0, h * 0.36, 0),
			c + up,
			c + up - s * 0.02,
			0.6,
			1.0
		)
		g.quad(
			c + s + Vector3(0, h * 0.36, 0),
			c - s + Vector3(0, h * 0.36, 0),
			c + up,
			c + up,
			0.6,
			1.0
		)
		b.on("gold").lump(c + up, Vector3.ONE * r * 0.13, 8)
		if gems:
			b.on("gem", [Color(0.9, 0.08, 0.12), Color(0.1, 0.45, 0.85)][k % 2], 0.0).lump(
				c + d * 0.02 + Vector3(0, h * 0.25, 0), Vector3.ONE * r * 0.12, 8
			)


## Straight tufts of hair along an arc.
static func _strands(
	b: Bundle, c: Color, root: Vector3, spread: Vector3, down: Vector3, n: int, r: float, from: int
) -> void:
	b.rng.seed = from
	for k: int in n:
		var t: float = (k + 0.5) / n * 2.0 - 1.0
		var wob := (
			Vector3(b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1), b.rng.randf_range(-1, 1))
			* r
			* 0.6
		)
		var p0: Vector3 = root + spread * t - Vector3(0, 0, absf(t) * absf(spread.x) * 0.55)
		var tip: Vector3 = p0 + down * (1.0 - 0.35 * t * t) + spread * t * 0.25 + wob * 2.0
		var mid: Vector3 = p0.lerp(tip, 0.5) + Vector3(0, 0, r * 1.2) + wob
		b.on("hair", c, 0.13).tube(
			PackedVector3Array(
				[p0, p0.lerp(mid, 0.6) + Vector3(0, 0, r), mid, mid.lerp(tip, 0.6), tip]
			),
			r * b.rng.randf_range(0.8, 1.15),
			7,
			0.12
		)


# ---------------------------------------------------------------- the King ---
static func _grumbold(p: Puppet) -> void:
	var fire := Color(0.92, 0.4, 0.1)
	_limbs(p, PLUM, ERMINE, RUDDY, Color(0.5, 0.36, 0.2), Color(0.8, 0.7, 0.6), 1.3)
	var t := Bundle.new()
	t.on("linen", PLUM, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.5),
				Vector2(0.4, 0.52),
				Vector2(0.43, 0.68),
				Vector2(0.4, 0.88),
				Vector2(0.29, 1.08),
				Vector2(0.16, 1.2),
				Vector2(0.0, 1.22)
			]
		),
		Vector3(0, 0, 0.02),
		20,
		0.86
	)
	t.on("leather").lathe(Props.ring(0.432, 0.6, 0.085, 0.02), Vector3(0, 0, 0.02), 20, 0.86)
	t.on("gold").box(Vector3(-0.085, 0.585, 0.38), Vector3(0.085, 0.7, 0.42), 0.02, true)
	t.on("linen", ERMINE, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.12, 1.24),
				Vector2(0.26, 1.2),
				Vector2(0.36, 1.08),
				Vector2(0.385, 0.97),
				Vector2(0.34, 0.95)
			]
		),
		Vector3(0, 0, 0.0),
		20,
		0.88
	)
	for k: int in 13:
		var a: float = TAU * k / 13.0
		var y: float = 1.02 + 0.1 * (k % 2)
		var r: float = 0.372 if k % 2 == 0 else 0.315
		t.on("hair", Color(0.08, 0.06, 0.07), 0.0).lump(
			Vector3(sin(a) * r, y, cos(a) * r * 0.88), Vector3(0.017, 0.035, 0.017), 6
		)
	p.piece("chest", t)
	var k := Bundle.new()
	k.on("linen", PLUM, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.42, 0.16),
				Vector2(0.44, 0.2),
				Vector2(0.4, 0.42),
				Vector2(0.4, 0.62),
				Vector2(0.0, 0.64)
			]
		),
		Vector3.ZERO,
		20,
		0.9
	)
	k.on("linen", ERMINE, 0.0).lathe(Props.ring(0.42, 0.14, 0.09, 0.035), Vector3.ZERO, 20, 0.9)
	p.piece("hips", k)
	var size := Vector3(0.33, 0.35, 0.31)
	var h: Bundle = _skull(
		RUDDY, size, Vector3(0.115, 0.1, 0.13), Vector3(0, -0.03, 0.03), Color(0.93, 0.34, 0.28)
	)
	var y: float = Puppet.NECK + size.y * 0.92
	# A beard to be reckoned with.
	h.on("hair", fire, 0.0).lump(Vector3(0, y - 0.24, 0.17), Vector3(0.3, 0.2, 0.2), 14)
	_strands(
		h,
		fire,
		Vector3(0, y - 0.2, 0.31),
		Vector3(0.27, 0, 0),
		Vector3(0, -0.42, 0.06),
		11,
		0.062,
		4
	)
	_strands(
		h,
		fire * 1.08,
		Vector3(0, y - 0.24, 0.35),
		Vector3(0.18, 0, 0),
		Vector3(0, -0.34, 0.07),
		7,
		0.058,
		5
	)
	for s: float in [-1.0, 1.0]:
		h.on("hair", fire * 1.12, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(s * 0.02, y - 0.13, 0.4),
					Vector3(s * 0.13, y - 0.15, 0.4),
					Vector3(s * 0.24, y - 0.13, 0.33),
					Vector3(s * 0.33, y - 0.03, 0.27)
				]
			),
			0.055,
			8,
			0.2
		)
		_strands(
			h,
			fire * 0.95,
			Vector3(s * 0.31, y + 0.04, 0.02),
			Vector3(0.02, 0, 0.16),
			Vector3(s * 0.05, -0.22, 0),
			4,
			0.05,
			6
		)
	h.move(Transform3D.IDENTITY)
	p.piece("head", h)
	var pot := Bundle.new()
	_saucepan(pot, y)
	p.piece("head", pot).name = "Hat"
	p.face(Vector3(0, y + 0.075, size.z * 0.9), 0.115, 0.092, fire * 0.85, 0.36, RUDDY)
	p.mouth(Vector3(0, y - 0.215, 0.395), 0.08)
	_cape(p, PLUM * 0.8, ERMINE, 1.0)
	# He points at things with it.
	var sc := Bundle.new()
	sc.on("oak").tube(
		PackedVector3Array([Vector3(0.84, 1.1, -0.25), Vector3(0.84, 1.1, 0.42)]), 0.026, 8
	)
	sc.on("gold").lump(Vector3(0.84, 1.1, 0.5), Vector3(0.075, 0.075, 0.085), 11)
	sc.on("gold").lump(Vector3(0.84, 1.1, 0.4), Vector3(0.05, 0.05, 0.02), 9)
	sc.on("gem", Color(0.5, 0.1, 0.6), 0.0).lump(Vector3(0.84, 1.1, 0.585), Vector3.ONE * 0.035, 8)
	p.piece("hand.l", sc)


static func _saucepan(h: Bundle, y: float) -> void:
	# His crown is on someone else's head. This is a saucepan.
	var pan := Transform3D(
		Basis(Vector3(0, 0, 1), -0.13) * Basis(Vector3(1, 0, 0), -0.06),
		Vector3(0.0, y + 0.22, -0.01)
	)
	h.place("iron", pan, Color(1.25, 1.2, 1.15)).lathe(
		PackedVector2Array(
			[
				Vector2(0.275, 0.0),
				Vector2(0.295, 0.0),
				Vector2(0.3, 0.03),
				Vector2(0.27, 0.05),
				Vector2(0.26, 0.2),
				Vector2(0.235, 0.235),
				Vector2(0.0, 0.25)
			]
		),
		Vector3.ZERO,
		20
	)
	h.place("iron", pan).tube(
		PackedVector3Array(
			[Vector3(-0.25, 0.1, 0.05), Vector3(-0.42, 0.13, 0.08), Vector3(-0.62, 0.16, 0.1)]
		),
		0.026,
		7
	)
	h.place("iron", pan).lump(Vector3(0.1, 0.17, 0.2), Vector3(0.06, 0.05, 0.03), 8)
	h.move(Transform3D.IDENTITY)


## Swap the saucepan for the real thing.
static func crown_king(p: Puppet) -> void:
	for n: Node in p.find_children("Hat", "MeshInstance3D", true, false):
		n.name = "OldHat"
		n.queue_free()
	if p.has_meta(&"crowned"):
		return
	p.set_meta(&"crowned", true)
	var b := Bundle.new()
	crown(b, Vector3(0.0, Puppet.NECK + 0.35 * 0.92 + 0.19, -0.01), 0.3, 0.32)
	p.piece("head", b)


static func _cape(p: Puppet, c: Color, trim: Color, wide: float) -> void:
	var b := Bundle.new()
	var rings: Array[PackedVector3Array] = []
	for q: Vector3 in [
		Vector3(0.24, 1.17, 0.13),
		Vector3(0.36, 0.9, 0.2),
		Vector3(0.42, 0.55, 0.3),
		Vector3(0.46, 0.16, 0.4)
	]:
		var ring := PackedVector3Array()
		for k: int in 13:
			var a: float = lerpf(PI * 0.42, PI * 1.58, k / 12.0)
			var fold: float = 1.0 + 0.05 * (1.2 - q.y) * (1.0 if k % 2 == 0 else -1.0)
			ring.append(Vector3(sin(a) * q.x * wide * fold, q.y, cos(a) * q.z * 1.15 * fold - 0.05))
		rings.append(ring)
	var up: Array[PackedVector3Array] = rings.duplicate()
	up.reverse()
	b.on("linen", c, 0.0).skin(up, false)
	for r: PackedVector3Array in rings:
		r.reverse()
	b.on("linen", c * 0.7, 0.0).skin(up, false)
	b.on("linen", trim, 0.0).tube(rings[3], 0.045, 7)
	p.piece("spine", b)


# ----------------------------------------------------------- the relatives ---
static func _wendel(p: Puppet) -> void:
	var teal := Color(0.16, 0.42, 0.44)
	_limbs(p, teal, CREAM, PALE, Color(0.95, 0.9, 0.82), Color(0.7, 0.5, 0.42), 0.82)
	var t := Bundle.new()
	t.on("linen", teal, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.58),
				Vector2(0.2, 0.6),
				Vector2(0.18, 0.72),
				Vector2(0.23, 0.95),
				Vector2(0.2, 1.1),
				Vector2(0.1, 1.2),
				Vector2(0.0, 1.2)
			]
		),
		Vector3.ZERO,
		18,
		0.78
	)
	for k: int in 5:
		t.on("gold").lump(
			Vector3(0, 0.68 + k * 0.095, 0.165 + 0.012 * sin(k * 0.8)), Vector3.ONE * 0.022, 7
		)
	# The ruff.
	for k: int in 18:
		var a: float = TAU * k / 18.0
		t.on("linen", ERMINE, 0.0).lump(
			Vector3(sin(a) * 0.19, 1.2 + 0.018 * (k % 2), cos(a) * 0.17),
			Vector3(0.05, 0.034, 0.05),
			7
		)
	p.piece("chest", t)
	var k := Bundle.new()
	k.on("linen", teal * 1.25, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.36),
				Vector2(0.21, 0.37),
				Vector2(0.27, 0.47),
				Vector2(0.2, 0.6),
				Vector2(0.0, 0.62)
			]
		),
		Vector3.ZERO,
		18,
		0.85
	)
	k.on("leather").lathe(Props.ring(0.2, 0.585, 0.045, 0.012), Vector3.ZERO, 18, 0.82)
	p.piece("hips", k)
	var size := Vector3(0.225, 0.36, 0.24)
	var h: Bundle = _skull(
		PALE, size, Vector3(0.05, 0.07, 0.19), Vector3(0, -0.02, 0.07), Color(0.98, 0.62, 0.54)
	)
	var y: float = Puppet.NECK + size.y * 0.92
	var hair := Color(0.32, 0.2, 0.12)
	h.on("hair", hair, 0.0).lump(Vector3(0, y + 0.14, -0.06), Vector3(0.235, 0.24, 0.215), 14)
	for s: float in [-1.0, 1.0]:
		_strands(
			h,
			hair,
			Vector3(s * 0.21, y + 0.08, -0.06),
			Vector3(0.02, 0, 0.12),
			Vector3(s * 0.05, -0.36, 0.0),
			5,
			0.045,
			11
		)
		h.on("hair", hair * 0.8, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(s * 0.012, y - 0.13, 0.255),
					Vector3(s * 0.08, y - 0.145, 0.25),
					Vector3(s * 0.15, y - 0.11, 0.21),
					Vector3(s * 0.17, y - 0.06, 0.2)
				]
			),
			0.013,
			6,
			0.4
		)
	h.on("hair", hair * 0.8, 0.0).lump(Vector3(0, y - 0.33, 0.21), Vector3(0.025, 0.06, 0.022), 7)
	p.piece("head", h)
	p.face(Vector3(0, y + 0.055, size.z * 0.86), 0.082, 0.07, hair, 0.22, PALE)
	p.mouth(Vector3(0, y - 0.2, 0.23), 0.055)
	# Someone else's crown, two sizes too big and over one ear.
	var c := Bundle.new()
	c.place(
		"gold",
		Transform3D(
			Basis(Vector3(0, 0, 1), 0.17) * Basis(Vector3(1, 0, 0), 0.05),
			Vector3(0.02, y + 0.17, -0.01)
		)
	)
	c.place(
		"gem",
		Transform3D(
			Basis(Vector3(0, 0, 1), 0.17) * Basis(Vector3(1, 0, 0), 0.05),
			Vector3(0.02, y + 0.17, -0.01)
		)
	)
	crown(c, Vector3.ZERO, 0.305, 0.3)
	var node: MeshInstance3D = p.piece("head", c)
	node.name = "Crown"


static func _hortensia(p: Puppet) -> void:
	var towel := Color(0.98, 0.9, 0.86)
	_limbs(p, PINK, PINK, PINK, PINK, PINK, 1.15, "skin")
	var t := Bundle.new()
	t.on("skin", PINK, 0.0).lathe(
		PackedVector2Array(
			[Vector2(0.3, 0.92), Vector2(0.27, 1.05), Vector2(0.14, 1.2), Vector2(0.0, 1.21)]
		),
		Vector3.ZERO,
		18,
		0.85
	)
	t.on("linen", towel, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.5),
				Vector2(0.33, 0.52),
				Vector2(0.36, 0.7),
				Vector2(0.335, 0.97),
				Vector2(0.29, 0.99)
			]
		),
		Vector3.ZERO,
		18,
		0.88
	)
	t.on("linen", Color(0.75, 0.3, 0.36), 0.0).lathe(
		Props.ring(0.35, 0.86, 0.05, 0.004), Vector3.ZERO, 18, 0.88
	)
	for k: int in 9:
		var a: float = lerpf(-1.2, 1.2, k / 8.0)
		t.on("foam", Color.WHITE, 0.0).lump(
			Vector3(sin(a) * 0.235, 1.08 - 0.03 * cos(a), cos(a) * 0.21), Vector3.ONE * 0.034, 8
		)
	p.piece("chest", t)
	var size := Vector3(0.29, 0.33, 0.28)
	var h: Bundle = _skull(
		PINK, size, Vector3(0.08, 0.085, 0.12), Vector3(0, -0.03, 0.03), Color(0.95, 0.45, 0.45)
	)
	var y: float = Puppet.NECK + size.y * 0.92
	h.on("skin", PINK, 0.0).lump(Vector3(0, y - 0.24, 0.1), Vector3(0.24, 0.12, 0.2), 13)
	# A tower of white hair in curlers under a frilled cap.
	var white := Color(0.97, 0.95, 0.97)
	h.on("hair", white, 0.0).lump(Vector3(0, y + 0.3, -0.05), Vector3(0.3, 0.27, 0.27), 15)
	for i: int in 3:
		for k: int in 7:
			var a: float = lerpf(-1.75, 1.75, k / 6.0) + 0.2 * (i % 2)
			var r: float = [0.29, 0.27, 0.18][i]
			var at := Vector3(sin(a) * r, y + 0.2 + i * 0.14, cos(a) * r * 0.92 - 0.04)
			(
				h
				. place(
					"hair",
					Transform3D(Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), PI * 0.5), at),
					white * 0.93
				)
				. lathe(
					PackedVector2Array(
						[
							Vector2(0.0, -0.08),
							Vector2(0.055, -0.075),
							Vector2(0.06, 0.0),
							Vector2(0.055, 0.075),
							Vector2(0.0, 0.08)
						]
					),
					Vector3.ZERO,
					9
				)
			)
			(
				h
				. place(
					"linen",
					Transform3D(Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), PI * 0.5), at),
					Color(0.85, 0.42, 0.5)
				)
				. lathe(
					PackedVector2Array(
						[Vector2(0.03, -0.1), Vector2(0.03, 0.1), Vector2(0.0, 0.1)]
					),
					Vector3.ZERO,
					7
				)
			)
	h.move(Transform3D.IDENTITY)
	Bundle.new()
	crown(h, Vector3(0.05, y + 0.55, -0.05), 0.1, 0.13)
	p.piece("head", h)
	p.face(
		Vector3(0, y + 0.06, size.z * 0.88),
		0.1,
		0.078,
		Color(0.72, 0.68, 0.7),
		0.2,
		Color(0.55, 0.62, 0.8)
	)
	p.mouth(Vector3(0, y - 0.19, 0.275), 0.06)
	var brush := Bundle.new()
	brush.on("wood").tube(
		PackedVector3Array([Vector3(-0.83, 1.1, -0.2), Vector3(-0.83, 1.12, 0.4)]), 0.022, 7
	)
	brush.on("wood").lump(Vector3(-0.83, 1.13, 0.5), Vector3(0.07, 0.035, 0.13), 10)
	brush.on("hair", CREAM, 0.0).lump(Vector3(-0.83, 1.07, 0.5), Vector3(0.06, 0.05, 0.11), 10)
	p.piece("hand.r", brush)


static func _pumble(p: Puppet) -> void:
	var gown := Color(0.72, 0.8, 0.92)
	_limbs(p, gown, CREAM, PINK, PINK, Color(0.95, 0.75, 0.55), 1.35)
	var t := Bundle.new()
	t.on("linen", gown, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.44),
				Vector2(0.42, 0.46),
				Vector2(0.5, 0.66),
				Vector2(0.45, 0.9),
				Vector2(0.28, 1.1),
				Vector2(0.12, 1.22),
				Vector2(0.0, 1.22)
			]
		),
		Vector3(0, 0, 0.05),
		20,
		0.95
	)
	for k: int in 3:
		t.on("wood").lump(Vector3(0, 0.78 + k * 0.12, 0.47 - k * 0.075), Vector3.ONE * 0.026, 7)
	p.piece("chest", t)
	var k := Bundle.new()
	k.on("linen", gown, 0.0).lathe(
		PackedVector2Array(
			[Vector2(0.38, 0.2), Vector2(0.4, 0.22), Vector2(0.43, 0.5), Vector2(0.0, 0.56)]
		),
		Vector3(0, 0, 0.02),
		18,
		0.95
	)
	p.piece("hips", k)
	var size := Vector3(0.33, 0.31, 0.3)
	var h: Bundle = _skull(
		PINK, size, Vector3(0.12, 0.11, 0.12), Vector3(0, -0.03, 0.03), Color(0.96, 0.42, 0.4)
	)
	var y: float = Puppet.NECK + size.y * 0.92
	var grey := Color(0.72, 0.68, 0.64)
	for s: float in [-1.0, 1.0]:
		h.on("hair", grey, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(s * 0.01, y - 0.13, 0.37),
					Vector3(s * 0.12, y - 0.17, 0.36),
					Vector3(s * 0.22, y - 0.21, 0.3),
					Vector3(s * 0.27, y - 0.3, 0.27)
				]
			),
			0.055,
			8,
			0.25
		)
	# Nightcap.
	h.on("linen", CRIMSON, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.32, 0.0),
				Vector2(0.3, 0.1),
				Vector2(0.22, 0.24),
				Vector2(0.12, 0.34),
				Vector2(0.0, 0.36)
			]
		),
		Vector3(0, y + 0.1, -0.02),
		16
	)
	h.on("linen", CREAM, 0.0).lathe(
		Props.ring(0.31, y + 0.07, 0.08, 0.03), Vector3(0, 0, -0.02), 16
	)
	h.on("linen", CRIMSON, 0.0).tube(
		PackedVector3Array(
			[
				Vector3(0, y + 0.42, -0.04),
				Vector3(0.14, y + 0.5, -0.06),
				Vector3(0.32, y + 0.44, -0.04),
				Vector3(0.42, y + 0.26, 0.0)
			]
		),
		0.1,
		9,
		0.3
	)
	h.on("linen", CREAM, 0.0).lump(Vector3(0.43, y + 0.2, 0.0), Vector3.ONE * 0.075, 9)
	p.piece("head", h)
	p.face(Vector3(0, y + 0.04, size.z * 0.9), 0.115, 0.08, grey, 0.3, PINK * 0.95)
	p.mouth(Vector3(0, y - 0.25, 0.29), 0.055)


# ----------------------------------------------------------- the garrison ---
static func _knight(p: Puppet) -> void:
	var mail := Color(0.62, 0.64, 0.7)
	_limbs(p, mail, STEEL * 0.9, Color(0.75, 0.55, 0.38), mail, Color(0.6, 0.6, 0.65), 1.0, "steel")
	var t := Bundle.new()
	t.on("steel", mail, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.56),
				Vector2(0.26, 0.58),
				Vector2(0.28, 0.85),
				Vector2(0.25, 1.06),
				Vector2(0.14, 1.2),
				Vector2(0.0, 1.2)
			]
		),
		Vector3.ZERO,
		18,
		0.82
	)
	# Tabard: cream and crimson, with the goose.
	for s: float in [-1.0, 1.0]:
		t.on("linen", CREAM if s < 0.0 else CRIMSON, 0.0).slab(
			PackedVector2Array(
				[
					Vector2(minf(0, s * 0.2), 0.56),
					Vector2(maxf(0, s * 0.2), 0.56),
					Vector2(maxf(0, s * 0.16), 1.13),
					Vector2(minf(0, s * 0.16), 1.13)
				]
			),
			0.18,
			0.245,
			0.03,
			true
		)
	t.on("gold", Color.WHITE, 0.0).lump(Vector3(0, 0.87, 0.25), Vector3(0.09, 0.055, 0.018), 10)
	t.on("gold", Color.WHITE, 0.0).tube(
		PackedVector3Array(
			[
				Vector3(0.06, 0.89, 0.25),
				Vector3(0.085, 0.98, 0.25),
				Vector3(0.07, 1.02, 0.25),
				Vector3(0.12, 1.02, 0.25)
			]
		),
		0.017,
		6
	)
	for s: float in [-1.0, 1.0]:
		t.on("steel", STEEL, 0.0).lump(Vector3(s * 0.25, 1.12, 0.0), Vector3(0.13, 0.09, 0.13), 11)
	p.piece("chest", t)
	var k := Bundle.new()
	k.on("linen", CRIMSON, 0.0).lathe(
		PackedVector2Array(
			[Vector2(0.27, 0.3), Vector2(0.28, 0.32), Vector2(0.25, 0.56), Vector2(0.0, 0.6)]
		),
		Vector3.ZERO,
		18,
		0.88
	)
	k.on("leather").lathe(Props.ring(0.26, 0.54, 0.06, 0.02), Vector3.ZERO, 18, 0.85)
	p.piece("hips", k)
	var size := Vector3(0.25, 0.3, 0.25)
	var h: Bundle = _skull(
		PINK, size, Vector3(0.085, 0.08, 0.14), Vector3(0, -0.04, 0.05), Color(0.95, 0.45, 0.38)
	)
	var y: float = Puppet.NECK + size.y * 0.92
	var straw := Color(0.72, 0.5, 0.22)
	for s: float in [-1.0, 1.0]:
		h.on("hair", straw, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(s * 0.01, y - 0.12, 0.31),
					Vector3(s * 0.1, y - 0.15, 0.3),
					Vector3(s * 0.19, y - 0.22, 0.24)
				]
			),
			0.045,
			8,
			0.3
		)
	# Kettle hat with a mail coif.
	h.on("steel", mail * 0.9, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.24, y - 0.44),
				Vector2(0.28, y - 0.38),
				Vector2(0.27, y - 0.1),
				Vector2(0.27, y + 0.12)
			]
		),
		Vector3(0, 0, -0.11),
		16
	)
	h.on("steel", STEEL, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.27, 0.0),
				Vector2(0.42, -0.045),
				Vector2(0.43, -0.03),
				Vector2(0.29, 0.03),
				Vector2(0.27, 0.14),
				Vector2(0.17, 0.25),
				Vector2(0.0, 0.29)
			]
		),
		Vector3(0, y + 0.15, -0.01),
		20
	)
	h.on("bronze").lathe(Props.ring(0.283, y + 0.185, 0.045, 0.012), Vector3(0, 0, -0.01), 20)
	p.piece("head", h)
	p.face(Vector3(0, y + 0.03, size.z * 0.88), 0.092, 0.072, straw * 0.8, 0.3, PINK)
	p.mouth(Vector3(0, y - 0.22, 0.24), 0.055)


static func _squire(p: Puppet) -> void:
	var green := Color(0.42, 0.5, 0.24)
	_limbs(p, green, CREAM, PALE, Color(0.55, 0.36, 0.22), Color(0.6, 0.45, 0.35), 0.85)
	var t := Bundle.new()
	t.on("linen", green, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.5),
				Vector2(0.24, 0.52),
				Vector2(0.23, 0.75),
				Vector2(0.21, 1.05),
				Vector2(0.1, 1.2),
				Vector2(0.0, 1.2)
			]
		),
		Vector3.ZERO,
		16,
		0.82
	)
	t.on("linen", PLUM, 0.0).lathe(
		PackedVector2Array(
			[Vector2(0.23, 1.02), Vector2(0.24, 1.08), Vector2(0.12, 1.24), Vector2(0.1, 1.22)]
		),
		Vector3.ZERO,
		16,
		0.9
	)
	p.piece("chest", t)
	var k := Bundle.new()
	k.on("linen", green * 0.9, 0.0).lathe(
		PackedVector2Array([Vector2(0.27, 0.33), Vector2(0.23, 0.56), Vector2(0.0, 0.58)]),
		Vector3.ZERO,
		16,
		0.88
	)
	k.on("leather").lathe(Props.ring(0.235, 0.52, 0.05, 0.015), Vector3.ZERO, 16, 0.85)
	p.piece("hips", k)
	var size := Vector3(0.26, 0.29, 0.25)
	var h: Bundle = _skull(
		PALE, size, Vector3(0.06, 0.055, 0.09), Vector3(0, -0.03, 0.02), Color(1.0, 0.55, 0.45)
	)
	var y: float = Puppet.NECK + size.y * 0.92
	var hair := Color(0.8, 0.55, 0.22)
	h.on("hair", hair, 0.0).lump(Vector3(0, y + 0.1, -0.03), Vector3(0.285, 0.24, 0.26), 14)
	for a: int in 9:
		var ang: float = lerpf(-1.5, 1.5, a / 8.0)
		h.on("hair", hair, 0.1).lump(
			Vector3(sin(ang) * 0.25, y + 0.12, cos(ang) * 0.225), Vector3(0.055, 0.1, 0.04), 8
		)
	p.piece("head", h)
	p.face(Vector3(0, y - 0.0, size.z * 0.9), 0.092, 0.075, hair * 0.7, 0.18, PALE)
	p.mouth(Vector3(0, y - 0.18, 0.245), 0.05)
