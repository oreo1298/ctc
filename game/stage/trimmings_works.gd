# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TrimmingsWorks
extends RefCounted
## What the working side of the family had lying about (docs/DESIGN.md §5.2).
## All of it is on the bill. `Trimmings` asks here last of all.

const BRICK_RED := Color(1.15, 0.5, 0.4)
const CHALK := Color(1.1, 1.07, 1.0)
const SLATE := Color(0.22, 0.24, 0.25)
const BRASS := Color(1.25, 1.0, 0.7)
const FLAT := Vector3(1, 0, 0)


# ------------------------------------------------------------------ on top ---
static func top(id: String) -> Node3D:
	match id:
		"works-whistle":
			var b := Bundle.new()
			b.rng.seed = 111
			_works_whistle(b)
			return b.instance()
		"spare-head":
			return _spare_head()
	return null


## It goes at six. Everybody stops. It is the only thing that ever stopped
## Aunt Angharad.
static func _works_whistle(b: Bundle) -> void:
	b.on("oak").box(Vector3(-0.3, 0.0, -0.26), Vector3(0.3, 0.07, 0.26), 0.02, true)
	b.on("iron").lathe(Props.ring(0.17, 0.07, 0.04), Vector3.ZERO, 16)
	b.on("iron").tube(PackedVector3Array([Vector3(0, 0.07, 0), Vector3(0, 0.42, 0)]), 0.055, 10)
	for y: float in [0.16, 0.34]:
		b.on("iron").lathe(Props.ring(0.085, y, 0.04, 0.01), Vector3.ZERO, 8)
	# The lever, and the string that everybody has been told not to pull.
	b.on("bronze", BRASS).tube(
		PackedVector3Array([Vector3(-0.1, 0.4, 0), Vector3(0.34, 0.5, 0)]), 0.018, 6
	)
	b.on("rope").tube(
		PackedVector3Array(
			[Vector3(0.33, 0.5, 0), Vector3(0.35, 0.2, 0.04), Vector3(0.33, 0.1, 0)]
		),
		0.011,
		5
	)
	b.on("wood", Color(1.0, 0.6, 0.5)).lump(Vector3(0.33, 0.09, 0), Vector3(0.03, 0.045, 0.03), 8)
	# Three pipes on one cup: a chord, or so Uncle Emrys was told.
	b.on("bronze", BRASS).lathe(
		PackedVector2Array(
			[
				Vector2(0.05, 0.42),
				Vector2(0.17, 0.5),
				Vector2(0.18, 0.6),
				Vector2(0.15, 0.62),
				Vector2(0.0, 0.6)
			]
		),
		Vector3.ZERO,
		18
	)
	for k: int in 3:
		var a: float = TAU * k / 3.0 + 0.3
		var at := Vector3(sin(a), 0, cos(a)) * 0.085
		var tall: float = [0.56, 0.42, 0.68][k]
		b.on("bronze", BRASS * [1.0, 0.9, 0.95][k]).lathe(
			PackedVector2Array(
				[
					Vector2(0.066, 0.68),
					Vector2(0.074, 0.7),
					Vector2(0.074, 0.68 + tall),
					Vector2(0.05, 0.72 + tall),
					Vector2(0.018, 0.735 + tall),
					Vector2(0.014, 0.79 + tall),
					Vector2(0.0, 0.8 + tall)
				]
			),
			at,
			14
		)
		b.on("cinder").lathe(Props.ring(0.062, 0.61, 0.08), at, 10)
		b.on("bronze", BRASS).tube(
			PackedVector3Array([at + Vector3(0, 0.6, 0), at + Vector3(0, 0.72, 0)]), 0.03, 6
		)


## Great-Aunt Bronwen always makes two, in case one is hit by a relative.
static func _spare_head() -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 112
	Tinwork.build(b, {"style": "dragon_head", "size": Vector2(2.3, 1.3)}, PackedVector2Array())
	var head: MeshInstance3D = b.instance()
	head.transform = Transform3D(
		Basis(Vector3(0, 1, 0), PI).scaled(Vector3.ONE * 0.42), Vector3(0.06, 0.62, 0)
	)
	b = Bundle.new()
	b.on("oak").box(Vector3(-0.3, 0.0, -0.24), Vector3(0.3, 0.07, 0.24), 0.02, true)
	b.on("oak").tube(PackedVector3Array([Vector3(0, 0.05, 0), Vector3(-0.1, 0.5, 0)]), 0.05, 8)
	b.on("rope").lathe(Props.ring(0.075, 0.36, 0.08, 0.02), Vector3(-0.08, 0, 0), 12)
	var n := Node3D.new()
	n.add_child(b.instance())
	n.add_child(head)
	return n


# --------------------------------------------------------------- in front ----
static func banner(id: String, b: Bundle, h: float) -> bool:
	match id:
		"fire-buckets":
			_fire_buckets(b, h)
		"days-since":
			_days_since(b, h)
		_:
			return false
	return true


## Two of sand. The third is where Uncle Gethin keeps his sandwiches.
static func _fire_buckets(b: Bundle, h: float) -> void:
	var top_y: float = h * 0.4
	for x: float in [-0.5, 0.5]:
		b.on("rope").tube(
			PackedVector3Array([Vector3(x, h * 0.46, 1.06), Vector3(x, top_y - 0.03, 1.07)]),
			0.018,
			6
		)
	for k: int in 2:
		b.on("wood", BRICK_RED, 0.08).box(
			Vector3(-0.72, top_y - 0.2 * (k + 1), 1.03),
			Vector3(0.72, top_y - 0.2 * k - 0.01, 1.08),
			0.012,
			true
		)
	for k: int in 3:
		var at := Vector3(-0.46 + 0.46 * k, top_y - 0.78, 1.22)
		var tilt: float = [0.0, -0.05, 0.08][k]
		var turn := Transform3D(Basis(Vector3(0, 0, 1), tilt), at)
		b.on("iron").tube(
			PackedVector3Array(
				[
					Vector3(at.x, top_y - 0.16, 1.08),
					Vector3(at.x, top_y - 0.17, 1.2),
					Vector3(at.x, top_y - 0.11, 1.23)
				]
			),
			0.018,
			6
		)
		b.place("wood", turn, BRICK_RED * 0.9).lathe(
			PackedVector2Array(
				[
					Vector2(0.0, -0.17),
					Vector2(0.125, -0.17),
					Vector2(0.175, 0.17),
					Vector2(0.16, 0.18),
					Vector2(0.15, 0.1),
					Vector2(0.0, 0.1)
				]
			),
			Vector3.ZERO,
			16
		)
		for y: float in [-0.13, 0.13]:
			b.place("iron", turn).lathe(
				Props.ring(0.135 + (0.045 if y > 0.0 else 0.0), y, 0.025, 0.008), Vector3.ZERO, 16
			)
		var bail := PackedVector3Array()
		for i: int in 9:
			var a: float = PI * i / 8.0
			bail.append(Vector3(cos(a) * 0.17, 0.15 + sin(a) * 0.42, 0))
		b.place("iron", turn).tube(bail, 0.01, 5)
		b.move(Transform3D.IDENTITY)
		if k < 2:
			b.on("sand").lump(at + Vector3(0, 0.1, 0), Vector3(0.145, 0.06, 0.145), 12)
		else:
			# Cheese.
			b.on("linen", CHALK).lump(at + Vector3(0, 0.12, 0), Vector3(0.14, 0.05, 0.13), 10)
			for j: int in 2:
				var slice := Transform3D(
					Basis(Vector3(0, 0, 1), 0.5 - 0.7 * j),
					at + Vector3(-0.05 + 0.1 * j, 0.19, 0.03 * j)
				)
				b.place("dough", slice, Color(1.0, 0.85, 0.62)).box(
					Vector3(-0.07, -0.05, -0.02), Vector3(0.07, 0.05, 0.02), 0.012
				)
				b.place("linen", slice, Color(1.3, 0.95, 0.3)).box(
					Vector3(-0.075, -0.045, -0.006), Vector3(0.075, 0.055, 0.006), 0.002
				)
			b.move(Transform3D.IDENTITY)


## Days since the last one. It has only ever needed the one number.
static func _days_since(b: Bundle, h: float) -> void:
	var top_y: float = h * 0.4
	for x: float in [-0.4, 0.4]:
		b.on("iron").tube(
			PackedVector3Array([Vector3(x, h * 0.46, 1.06), Vector3(x, top_y, 1.06)]), 0.014, 5
		)
	b.on("wood", SLATE, 0.0).box(
		Vector3(-0.56, top_y - 1.0, 1.03), Vector3(0.56, top_y, 1.07), 0.01, true
	)
	for e: Array in [
		[-0.62, 0.62, top_y - 0.03, top_y + 0.05],
		[-0.62, 0.62, top_y - 1.06, top_y - 0.98],
		[-0.62, -0.54, top_y - 1.04, top_y + 0.04],
		[0.54, 0.62, top_y - 1.04, top_y + 0.04]
	]:
		b.on("oak").box(Vector3(e[0], e[2], 1.02), Vector3(e[1], e[3], 1.1), 0.014, true)
	# A bang, for those who cannot read, which is most of the night shift.
	var at := Vector3(-0.02, top_y - 0.24, 1.075)
	var star := PackedVector2Array()
	for k: int in 18:
		var a: float = TAU * k / 18.0
		var r: float = 0.17 if k % 2 == 0 else 0.085
		star.append(Vector2(at.x, at.y) + Vector2(cos(a) * 1.5, sin(a)) * r)
	b.on("linen", Color(1.3, 0.5, 0.18), 0.0).slab(star, 1.07, 1.078, 0.001)
	# The number is on two nails, so that it can be changed.
	var plate := Transform3D(Basis(Vector3(0, 0, 1), 0.07), Vector3(0.0, top_y - 0.7, 1.08))
	b.place("wood", plate, CHALK).box(Vector3(-0.21, -0.25, 0.0), Vector3(0.21, 0.25, 0.025), 0.008)
	var o := PackedVector3Array()
	for k: int in 25:
		var a: float = TAU * k / 24.0
		o.append(Vector3(cos(a) * 0.1, sin(a) * 0.16, 0.026))
	b.place("cinder", plate).tube(o, 0.026, 6)
	for x: float in [-0.15, 0.15]:
		b.place("iron", plate).lump(Vector3(x, 0.2, 0.028), Vector3(0.016, 0.016, 0.012), 6)
	b.move(Transform3D.IDENTITY)
	# Other numbers have been tried. One can see where.
	for k: int in 2:
		var x: float = [-0.4, 0.4][k]
		b.on("iron").lump(Vector3(x, top_y - 0.52, 1.08), Vector3(0.014, 0.014, 0.014), 6)
	for k: int in 7:
		var a: float = b.rng.randf_range(0.0, TAU)
		var r: float = b.rng.randf_range(0.3, 0.5)
		b.on("cinder").lump(
			Vector3(cos(a) * r, top_y - 0.5 + sin(a) * r * 0.9, 1.07),
			Vector3(0.05, 0.035, 0.004) * b.rng.randf_range(0.5, 1.4),
			7
		)


# ----------------------------------------------------------------- the arm ---
static func arm(id: String, _m: TrebuchetModel) -> Array[Node3D]:
	match id:
		"bakers-dozen":
			return _bakers_dozen()
		"flat-bell":
			return [_flat_bell()]
	return []


## There are twelve. It is a long way home from a bakery.
static func _bakers_dozen() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k: int in 4:
		var b := Bundle.new()
		b.rng.seed = 113 + k
		b.on("rope").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -1.0, 0)]), 0.012, 5)
		for j: int in 3:
			var y: float = -0.34 - 0.27 * j
			if j == 2 and k == 2:
				# Somebody has had a bite of this one. The engineer has crumbs.
				Cinderwork.loaf(b, Vector3(0.02, y, 0), 0.1, j + k)
			else:
				Cinderwork.loaf(
					b, Vector3(b.rng.randf_range(-0.03, 0.03), y, 0), 0.15 - 0.01 * j, j + k
				)
		b.on("rope").lump(Vector3(0, -1.0, 0), Vector3(0.026, 0.03, 0.026), 6)
		out.append(Trimmings._hang(b, 0.9 + 0.62 * k, 0.24 if k % 2 == 0 else -0.24, 1.15))
	return out


## It was to have been an A.
static func _flat_bell() -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 117
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.3, 0)]), 0.024, 6)
	b.on("oak").box(Vector3(-0.3, -0.42, -0.07), Vector3(0.3, -0.29, 0.07), 0.02, true)
	for x: float in [-0.2, 0.2]:
		b.on("iron").box(Vector3(x - 0.025, -0.46, -0.08), Vector3(x + 0.025, -0.27, 0.08), 0.006)
	# Leaning, because the mould did, and with a run down one side.
	var turn := Transform3D(Basis(Vector3(0, 0, 1), 0.06), Vector3(0, -1.12, 0))
	b.place("bronze", turn, BRASS * 0.9).lathe(
		PackedVector2Array(
			[
				Vector2(0.36, 0.02),
				Vector2(0.4, 0.0),
				Vector2(0.405, 0.05),
				Vector2(0.33, 0.15),
				Vector2(0.27, 0.32),
				Vector2(0.24, 0.5),
				Vector2(0.18, 0.61),
				Vector2(0.06, 0.66),
				Vector2(0.0, 0.67)
			]
		),
		Vector3.ZERO,
		28
	)
	for y: float in [0.13, 0.46, 0.5]:
		b.place("bronze", turn, BRASS * 1.1).lathe(
			Props.ring(0.35 if y < 0.2 else 0.255, y, 0.022, 0.01), Vector3.ZERO, 26
		)
	b.place("bronze", turn, BRASS).lathe(Props.ring(0.07, 0.64, 0.1, 0.03), Vector3.ZERO, 12)
	b.place("iron", turn).lump(Vector3(0.03, -0.03, 0), Vector3(0.075, 0.085, 0.075), 10)
	b.place("bronze", turn, BRASS * 0.8).tube(
		PackedVector3Array(
			[
				Vector3(0.14, 0.6, 0.16),
				Vector3(0.18, 0.4, 0.19),
				Vector3(0.24, 0.18, 0.23),
				Vector3(0.27, 0.05, 0.27)
			]
		),
		0.03,
		7,
		1.3
	)
	b.move(Transform3D.IDENTITY)
	return Trimmings._hang(b, 1.7, 0.0, 0.8)


# ------------------------------------------------------- the counterweight ---
static func holds(id: String) -> bool:
	return id in ["first-stone", "bit-of-lodestone"]


static func weight(id: String, b: Bundle, low: float, rim: float) -> void:
	if id == "first-stone":
		_first_stone(b, low, rim)
	else:
		_bit_of_lodestone(b, low, rim)


## He had it in a case, with a card. He was waiting for the right person.
static func _first_stone(b: Bundle, low: float, rim: float) -> void:
	b.on("oak").box(Vector3(-0.8, low, -0.5), Vector3(0.8, low + 0.16, 0.5), 0.03, true)
	b.on("cloth", Color(0.9, 0.6, 0.6)).lump(
		Vector3(0, low + 0.2, 0), Vector3(0.62, 0.14, 0.42), 16
	)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.on("gold").lump(
				Vector3(sx * 0.56, low + 0.19, sz * 0.36), Vector3(0.05, 0.07, 0.05), 8
			)
	var r: float = minf(0.42, (rim - low - 0.12) * 0.5)
	b.on("stone", Color(0.85, 0.83, 0.8)).rock(
		Vector3(0.02, low + 0.24 + r, 0.0), r * 1.05, b.rng, 18
	)
	# The case, less one side.
	var g: float = 0.02
	for sx: float in [-0.74, 0.74]:
		for sz: float in [-0.44, 0.44]:
			b.on("bronze", BRASS).box(
				Vector3(sx - g, low + 0.14, sz - g), Vector3(sx + g, rim + 0.02, sz + g), 0.006
			)
	for sz: float in [-0.44, 0.44]:
		b.on("bronze", BRASS).box(
			Vector3(-0.76, rim, sz - g), Vector3(0.76, rim + 0.04, sz + g), 0.006
		)
	for sx: float in [-0.74, 0.74]:
		b.on("bronze", BRASS).box(
			Vector3(sx - g, rim, -0.44), Vector3(sx + g, rim + 0.04, 0.44), 0.006
		)
	b.on("pane", Color(0.7, 0.95, 0.85), 0.05).box(
		Vector3(-0.72, low + 0.16, -0.445), Vector3(0.72, rim, -0.435), 0.002
	)
	# What is left of the front.
	for poly: Array in [
		[Vector2(-0.72, 0.16), Vector2(-0.34, 0.16), Vector2(-0.6, 0.42), Vector2(-0.72, 0.62)],
		[Vector2(0.72, 0.16), Vector2(0.72, 0.4), Vector2(0.52, 0.3), Vector2(0.4, 0.16)]
	]:
		var p := PackedVector2Array()
		for q: Vector2 in poly:
			p.append(q + Vector2(0, low))
		if MeshKit.area(p) < 0.0:
			p.reverse()
		b.on("pane", Color(0.7, 0.95, 0.85), 0.05).slab(p, 0.435, 0.445, 0.001, true)
	b.on("bronze", BRASS).box(
		Vector3(-0.2, low + 0.03, 0.5), Vector3(0.2, low + 0.13, 0.515), 0.004
	)


## It has picked up two spoons and a hat since Tuesday.
static func _bit_of_lodestone(b: Bundle, low: float, rim: float) -> void:
	b.on("oak").box(Vector3(-0.8, low, -0.5), Vector3(0.8, low + 0.1, 0.5), 0.03, true)
	var r: float = (rim - low) * 0.5
	var mid := Vector3(0, low + 0.06 + r, 0)
	b.on("cinder", Color(3.0, 3.1, 3.6), 0.0).blob(
		mid, Vector3(0.68, r * 1.02, 0.46), 3.2, 0.14, 26, 18
	)
	# Horseshoes, a ladle, spoons, nails, and a hat with somebody's name in it.
	for k: int in 3:
		var a: float = [2.5, 0.5, 4.4][k]
		var at: Vector3 = mid + Vector3(cos(a) * 0.4, sin(a) * r * 0.55, 0.45)
		var shoe := PackedVector3Array()
		for i: int in 11:
			var u: float = lerpf(-2.3, 2.3, i / 10.0) + a
			shoe.append(Vector3(sin(u) * 0.1, cos(u) * 0.12, 0))
		b.place("iron", Transform3D(Basis(FLAT, -0.15), at)).tube(shoe, 0.02, 5)
	b.move(Transform3D.IDENTITY)
	for k: int in 2:
		var turn := Transform3D(
			Basis(Vector3(0, 0, 1), [0.7, -1.1][k]), mid + Vector3([-0.1, 0.24][k], -0.1, 0.5)
		)
		b.place("steel", turn).tube(
			PackedVector3Array([Vector3(0, -0.14, 0), Vector3(0, 0.1, 0)]), 0.012, 5
		)
		b.place("steel", turn).lump(Vector3(0, 0.14, 0), Vector3(0.04, 0.06, 0.014), 9)
	b.move(Transform3D.IDENTITY)
	for k: int in 26:
		var a: float = b.rng.randf_range(0.0, TAU)
		var out := Vector3(cos(a) * 0.6, sin(a) * r * 0.98, b.rng.randf_range(0.05, 0.36))
		b.on("steel").tube(
			PackedVector3Array([mid + out * 0.94, mid + out * 0.94 + out.normalized() * 0.11]),
			0.011,
			4,
			0.3
		)
	var hat := Transform3D(Basis(Vector3(0, 0, 1), -0.55), mid + Vector3(0.36, r * 0.9, 0.06))
	b.place("steel", hat, Color(1.0, 0.98, 0.95)).lathe(
		PackedVector2Array(
			[
				Vector2(0.27, -0.01),
				Vector2(0.27, 0.01),
				Vector2(0.17, 0.05),
				Vector2(0.15, 0.13),
				Vector2(0.08, 0.2),
				Vector2(0.0, 0.215)
			]
		),
		Vector3.ZERO,
		18
	)
	b.move(Transform3D.IDENTITY)
