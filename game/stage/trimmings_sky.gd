# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TrimmingsSky
extends RefCounted
## What was left of his own side of the family (docs/DESIGN.md §5.2). Most of
## it was the King's to begin with. `Trimmings` asks here last of all.

const PAPER := Color(1.1, 1.06, 0.97)
const INK := Color(0.09, 0.08, 0.1)
const RED := Color(0.62, 0.1, 0.09)
const BRASS := Color(1.0, 0.86, 0.56)
const UP := Vector3(0, 1, 0)
const OUT := Vector3(0, 0, 1)


# ------------------------------------------------------------------ on top ---
static func top(id: String) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 131
	match id:
		"lightning-rod":
			_lightning_rod(b)
		"the-egg":
			return _the_egg(b)
		"night-light":
			return _night_light(b)
		_:
			return null
	return b.instance()


## It has been hit eleven times and has never once complained.
static func _lightning_rod(b: Bundle) -> void:
	b.on("oak").box(Vector3(-0.26, 0.0, -0.26), Vector3(0.26, 0.07, 0.26), 0.02, true)
	b.on("iron").lathe(Props.ring(0.15, 0.07, 0.05), Vector3.ZERO, 14)
	b.on("glaze", Color(0.9, 0.95, 0.92)).lathe(
		PackedVector2Array(
			[
				Vector2(0.12, 0.09),
				Vector2(0.15, 0.13),
				Vector2(0.08, 0.17),
				Vector2(0.13, 0.21),
				Vector2(0.07, 0.25),
				Vector2(0.1, 0.29),
				Vector2(0.03, 0.33)
			]
		),
		Vector3.ZERO,
		18
	)
	# It used to be straight.
	var bent := PackedVector3Array(
		[
			Vector3(0, 0.3, 0),
			Vector3(0, 0.75, 0),
			Vector3(0.05, 1.02, 0),
			Vector3(-0.03, 1.22, 0),
			Vector3(0.09, 1.42, 0),
			Vector3(0.06, 1.62, 0)
		]
	)
	b.on("iron", Color.WHITE * 1.15).tube(bent, 0.034, 9, 0.6)
	b.on("cinder").tube(PackedVector3Array([bent[4], bent[5]]), 0.03, 8, 0.7)
	var tip := Transform3D(Basis(OUT, 0.16), Vector3(0.06, 1.6, 0))
	b.place("gold", tip, Color(0.72, 0.62, 0.5)).lathe(
		PackedVector2Array(
			[Vector2(0.02, 0.0), Vector2(0.06, 0.05), Vector2(0.03, 0.12), Vector2(0.0, 0.3)]
		),
		Vector3.ZERO,
		10
	)
	b.move(Transform3D.IDENTITY)
	for a: float in [0.0, PI * 0.5, PI, PI * 1.5]:
		var out := Vector3(cos(a), 0.0, sin(a) * 0.8)
		b.on("iron").tube(
			PackedVector3Array([Vector3(0, 0.62, 0), Vector3(0, 0.62, 0) + out * 0.34]), 0.012, 6
		)
		b.on("gold").lump(Vector3(0, 0.62, 0) + out * 0.37, Vector3.ONE * 0.04, 8)
	# The chain goes down the post. The crew stand on the other side.
	for k: int in 7:
		var link := Transform3D(Basis(UP, PI * 0.5 * (k % 2)), Vector3(0.24, 0.3 - 0.085 * k, 0.24))
		var loop := PackedVector3Array()
		for i: int in 11:
			var a: float = TAU * i / 10.0
			loop.append(Vector3(sin(a) * 0.026, cos(a) * 0.055, 0))
		b.place("iron", link).tube(loop, 0.01, 5)
	b.move(Transform3D.IDENTITY)
	b.on("iron").tube(
		PackedVector3Array(
			[Vector3(0.0, 0.36, 0), Vector3(0.16, 0.38, 0.14), Vector3(0.24, 0.32, 0.24)]
		),
		0.014,
		6
	)


## Nobody has told her. It has begun to tap.
static func _the_egg(b: Bundle) -> Node3D:
	Skywork._sticks(b, Vector3(0.42, 0.14, 0.42), 90, 0.5)
	b.on("bark", Color(0.42, 0.36, 0.3)).lump(Vector3(0, 0.02, 0), Vector3(0.4, 0.12, 0.4), 14)
	b.on("thatch", Color(0.95, 0.9, 0.8)).lump(Vector3(0, 0.12, 0), Vector3(0.26, 0.07, 0.26), 12)
	b.on("glaze", Color(1.08, 1.04, 0.95), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, 0.1),
				Vector2(0.15, 0.13),
				Vector2(0.235, 0.24),
				Vector2(0.25, 0.36),
				Vector2(0.22, 0.5),
				Vector2(0.15, 0.62),
				Vector2(0.07, 0.68),
				Vector2(0.0, 0.695)
			]
		),
		Vector3.ZERO,
		26
	)
	var crack := PackedVector3Array()
	for k: int in 9:
		var a: float = -0.75 + 0.19 * k
		var y: float = 0.44 + (0.05 if k % 2 == 0 else -0.02) * b.rng.randf_range(0.2, 1.2)
		crack.append(Vector3(sin(a) * 0.238, y, cos(a) * 0.238))
	b.on("cinder").tube(crack, 0.006, 4)
	b.on("cinder").tube(
		PackedVector3Array([crack[4], crack[4] + Vector3(0.01, -0.07, 0.008)]), 0.005, 4
	)
	for k: int in 5:
		var a: float = TAU * k / 5.0 + 0.4
		b.on("linen", PAPER, 0.1).tube(
			PackedVector3Array(
				[
					Vector3(cos(a) * 0.3, 0.12, sin(a) * 0.3),
					Vector3(cos(a) * 0.42, 0.24, sin(a) * 0.42)
				]
			),
			0.012,
			4,
			0.2
		)
	var n := Node3D.new()
	var egg: MeshInstance3D = b.instance()
	egg.position.y = 0.14
	n.add_child(egg)
	return n


## For the King. The engine is not afraid of the dark.
static func _night_light(b: Bundle) -> Node3D:
	b.on("oak").box(Vector3(-0.28, 0.0, -0.28), Vector3(0.28, 0.07, 0.28), 0.02, true)
	b.on("brass").lathe(
		PackedVector2Array(
			[Vector2(0.24, 0.07), Vector2(0.25, 0.12), Vector2(0.2, 0.16), Vector2(0.0, 0.16)]
		),
		Vector3.ZERO,
		18
	)
	for k: int in 6:
		var a: float = TAU * k / 6.0
		var out := Vector3(sin(a), 0, cos(a)) * 0.2
		b.on("brass").tube(PackedVector3Array([out + UP * 0.15, out * 1.04 + UP * 0.66]), 0.014, 6)
	b.on("flame").lump(Vector3(0, 0.36, 0), Vector3(0.05, 0.11, 0.05), 10)
	b.on("linen", PAPER).lathe(
		PackedVector2Array([Vector2(0.055, 0.16), Vector2(0.055, 0.28), Vector2(0.0, 0.28)]),
		Vector3.ZERO,
		10
	)
	b.on("pane", Color(1.0, 0.86, 0.6), 0.0).lathe(
		PackedVector2Array([Vector2(0.18, 0.16), Vector2(0.185, 0.64)]), Vector3.ZERO, 18
	)
	b.on("brass").lathe(
		PackedVector2Array(
			[
				Vector2(0.26, 0.65),
				Vector2(0.25, 0.69),
				Vector2(0.12, 0.84),
				Vector2(0.07, 0.86),
				Vector2(0.09, 0.92),
				Vector2(0.0, 0.95)
			]
		),
		Vector3.ZERO,
		18
	)
	# Stars and a moon are cut in the shade, at the doctor's suggestion.
	var bail := PackedVector3Array()
	for i: int in 13:
		var a: float = PI * i / 12.0
		bail.append(Vector3(cos(a) * 0.2, 0.86 + sin(a) * 0.24, 0))
	b.on("iron").tube(bail, 0.012, 6)
	var n := Node3D.new()
	n.add_child(b.instance())
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.4)
	l.light_energy = 1.6
	l.omni_range = 5.0
	l.position = Vector3(0, 0.45, 0)
	n.add_child(l)
	return n


# --------------------------------------------------------------- in front ----
static func banner(id: String, b: Bundle, h: float) -> bool:
	match id:
		"pigeonholes":
			_pigeonholes(b, h)
		"family-sampler":
			_family_sampler(b, h)
		_:
			return false
	return true


## Everything that has come for him since he moved out.
static func _pigeonholes(b: Bundle, h: float) -> void:
	var top_y: float = h * 0.43
	var size := Vector2(0.62, 1.02)
	b.on("oak").box(
		Vector3(-size.x, top_y - size.y, 1.03), Vector3(size.x, top_y, 1.07), 0.01, true
	)
	for e: Array in [
		[-size.x, size.x, top_y - 0.05, top_y + 0.02],
		[-size.x, size.x, top_y - size.y - 0.02, top_y - size.y + 0.04],
		[-size.x - 0.03, -size.x + 0.03, top_y - size.y, top_y],
		[size.x - 0.03, size.x + 0.03, top_y - size.y, top_y]
	]:
		b.on("oak").box(Vector3(e[0], e[2], 1.04), Vector3(e[1], e[3], 1.27), 0.012, true)
	const COLS: int = 4
	const ROWS: int = 4
	var cell := Vector2(size.x * 2.0 / COLS, (size.y - 0.08) / ROWS)
	for c: int in range(1, COLS):
		var x: float = -size.x + cell.x * c
		b.on("wood").box(
			Vector3(x - 0.012, top_y - size.y + 0.03, 1.05),
			Vector3(x + 0.012, top_y - 0.04, 1.26),
			0.004
		)
	for r: int in range(1, ROWS):
		var y: float = top_y - 0.05 - cell.y * r
		b.on("wood").box(
			Vector3(-size.x + 0.02, y - 0.012, 1.05), Vector3(size.x - 0.02, y + 0.012, 1.26), 0.004
		)
	for c: int in COLS:
		for r: int in ROWS:
			var at := Vector3(
				-size.x + cell.x * (c + 0.5), top_y - 0.05 - cell.y * (r + 1) + 0.014, 0
			)
			b.on("brass", BRASS).box(
				Vector3(at.x - 0.05, at.y - 0.025, 1.262), Vector3(at.x + 0.05, at.y, 1.27), 0.002
			)
			# His own is the one that nothing more will go into.
			var his: bool = c == 1 and r == 1
			var n: int = 9 if his else b.rng.randi_range(0, 3)
			for i: int in n:
				var lean: float = b.rng.randf_range(-0.16, 0.16)
				var tall: float = b.rng.randf_range(0.12, 0.19)
				var x: float = at.x + (i - (n - 1) * 0.5) * (0.026 if his else 0.034)
				var out: float = b.rng.randf_range(0.0, 0.05) + (0.07 if his else 0.0)
				(
					b
					. place(
						"linen", Transform3D(Basis(OUT, lean), Vector3(x, at.y, 0)), PAPER * 0.92
					)
					. box(Vector3(-0.007, 0.0, 1.08), Vector3(0.007, tall, 1.24 + out), 0.001)
				)
			b.move(Transform3D.IDENTITY)
	# And one on a nail outside, marked for his personal attention.
	var red := Transform3D(Basis(OUT, -0.2), Vector3(0.3, top_y - size.y - 0.16, 1.1))
	b.place("linen", red, Color(1.0, 0.34, 0.3)).box(
		Vector3(-0.15, -0.1, 0.0), Vector3(0.15, 0.1, 0.01), 0.002
	)
	b.place("cloth", red).lump(Vector3(0, -0.01, 0.012), Vector3(0.035, 0.035, 0.01), 10)
	b.place("rope", red).tube(
		PackedVector3Array([Vector3(0, 0.09, 0.005), Vector3(-0.03, 0.2, 0.0)]), 0.007, 4
	)
	b.move(Transform3D.IDENTITY)


## Great-Aunt Leberecht's sampler: six names have been unpicked. His is in pencil.
static func _family_sampler(b: Bundle, h: float) -> void:
	var top_y: float = h * 0.44
	b.on("oak").tube(
		PackedVector3Array([Vector3(-0.68, top_y, 1.08), Vector3(0.68, top_y, 1.08)]), 0.028, 8
	)
	for x: float in [-0.7, 0.7]:
		b.on("gold").lump(Vector3(x, top_y, 1.08), Vector3(0.045, 0.045, 0.045), 10)
	b.on("linen", Color(0.98, 0.9, 0.74)).slab(
		PackedVector2Array(
			[
				Vector2(-0.6, top_y - 0.01),
				Vector2(-0.6, top_y - 1.12),
				Vector2(0.6, top_y - 1.12),
				Vector2(0.6, top_y - 0.01)
			]
		),
		1.06,
		1.075,
		0.006
	)
	var green := Color(0.3, 0.42, 0.24)
	var brown := Color(0.42, 0.28, 0.2)
	var foot := Vector3(0, top_y - 1.0, 1.08)
	b.on("rope", brown).tube(
		PackedVector3Array([foot, foot + Vector3(0.015, 0.3, 0), foot + Vector3(-0.01, 0.72, 0)]),
		0.026,
		6,
		0.55
	)
	# Everybody on a branch of his own. A cross-stitch each.
	for k: int in 10:
		var side: float = -1.0 if k % 2 == 0 else 1.0
		var y: float = 0.24 + 0.055 * k
		var far: float = 0.42 - 0.03 * k
		var tip: Vector3 = foot + Vector3(side * far, y + 0.12, 0)
		b.on("rope", brown).tube(
			PackedVector3Array(
				[foot + Vector3(0, y, 0), foot + Vector3(side * far * 0.6, y + 0.03, 0), tip]
			),
			0.011,
			5,
			0.6
		)
		for i: int in 5:
			b.on("linen", green * 1.5, 0.2).lump(
				tip + Vector3(b.rng.randf_range(-0.07, 0.07), b.rng.randf_range(-0.03, 0.06), 0),
				Vector3(0.034, 0.024, 0.006),
				6
			)
		var out: bool = k in [0, 3, 4, 7, 8, 9]
		var oval := Vector3(tip.x, tip.y - 0.075, 1.082)
		b.on("linen", Color(1.05, 1.0, 0.9)).lump(oval, Vector3(0.082, 0.055, 0.006), 12)
		for d: float in [-1.0, 1.0]:
			if out:
				b.on("cloth", Color(1.2, 0.5, 0.45)).tube(
					PackedVector3Array(
						[
							oval + Vector3(-0.07 * d, -0.045, 0.01),
							oval + Vector3(0.07 * d, 0.045, 0.01)
						]
					),
					0.006,
					4
				)
	var crown := PackedVector2Array()
	for p: Vector2 in Trimmings._crown(0.0, 0.3):
		crown.append(p + Vector2(0.0, top_y - 0.2))
	b.on("gold").slab(crown, 1.076, 1.09, 0.004)
	for x: float in [-0.6, 0.6]:
		b.on("cloth").box(
			Vector3(x - 0.02, top_y - 1.13, 1.074), Vector3(x + 0.02, top_y - 0.02, 1.08), 0.002
		)
	for k: int in 13:
		var x: float = -0.6 + 0.1 * k
		b.on("cloth").tube(
			PackedVector3Array([Vector3(x, top_y - 1.11, 1.068), Vector3(x, top_y - 1.22, 1.07)]),
			0.013,
			5,
			1.6
		)


# ----------------------------------------------------------------- the arm ---
static func arm(id: String, _m: TrebuchetModel) -> Array[Node3D]:
	match id:
		"fifth-ace":
			return _fifth_ace()
		"the-pendulum":
			return [_the_pendulum()]
	return []


## It was up her sleeve, holding up the east wing.
static func _fifth_ace() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k: int in 5:
		var b := Bundle.new()
		b.rng.seed = 140 + k
		var suit: String = ["s", "h", "c", "d", "s"][k]
		var ink: Color = RED if suit in ["h", "d"] else INK
		b.on("rope").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.24, 0)]), 0.012, 5)
		b.on("oak").box(Vector3(-0.045, -0.31, -0.025), Vector3(0.045, -0.2, 0.025), 0.006)
		b.on("glaze", PAPER, 0.02).box(
			Vector3(-0.19, -0.84, -0.01), Vector3(0.19, -0.29, 0.01), 0.009, true
		)
		for side: float in [-1.0, 1.0]:
			# `_pip` lies flat, so the card is stood up under it.
			var stood := Basis(UP, 0.0 if side > 0.0 else PI) * Basis(Vector3(1, 0, 0), PI * 0.5)
			Skywork._pip(b, Transform3D(stood, Vector3(0, -0.565, 0.011 * side)), suit, 0.1, ink)
			for c: float in [-1.0, 1.0]:
				Skywork._pip(
					b,
					Transform3D(stood, Vector3(0.13 * c, -0.565 + 0.2 * c, 0.011 * side)),
					suit,
					0.032,
					ink
				)
		out.append(Trimmings._hang(b, 0.85 + 0.5 * k, 0.24 if k % 2 == 0 else -0.24, 1.25))
	return out


## The engine now lets go at a quarter past.
static func _the_pendulum() -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 146
	b.on("iron").lathe(Props.ring(0.05, -0.03, 0.06, 0.02), Vector3.ZERO, 12)
	for x: float in [-0.05, 0.05]:
		b.on("brass", BRASS).tube(
			PackedVector3Array([Vector3(x, -0.02, 0), Vector3(x, -0.98, 0)]), 0.013, 7
		)
	b.on("wood", Color(1.0, 0.8, 0.6)).box(
		Vector3(-0.022, -0.98, -0.02), Vector3(0.022, -0.02, 0.02), 0.005, true
	)
	for y: float in [-0.1, -0.5, -0.9]:
		b.on("gold").box(
			Vector3(-0.09, y - 0.025, -0.03), Vector3(0.09, y + 0.025, 0.03), 0.008, true
		)
	var r: float = 0.28
	for side: float in [-1.0, 1.0]:
		var face := Transform3D(
			Basis(Vector3(1, 0, 0), PI * 0.5 * side), Vector3(0, -0.98 - r * 0.8, 0.0)
		)
		b.place("gold", face).lathe(
			PackedVector2Array(
				[
					Vector2(r, 0.0),
					Vector2(r * 0.96, 0.05),
					Vector2(r * 0.7, 0.075),
					Vector2(r * 0.66, 0.06),
					Vector2(0.0, 0.1)
				]
			),
			Vector3.ZERO,
			30
		)
	b.move(Transform3D.IDENTITY)
	b.on("brass").lathe(
		PackedVector2Array([Vector2(0.03, -1.6), Vector2(0.045, -1.56), Vector2(0.03, -1.48)]),
		Vector3.ZERO,
		8
	)
	return Trimmings._hang(b, 1.7, 0.0, 0.7)


# ------------------------------------------------------- the counterweight ---
static func holds(id: String) -> bool:
	return id in ["last-balloon", "own-throne"]


static func weight(id: String, b: Bundle, low: float, rim: float) -> void:
	b.on("oak").box(Vector3(-0.8, low, -0.5), Vector3(0.8, low + 0.12, 0.5), 0.03, true)
	if id == "last-balloon":
		_last_balloon(b, low, rim)
	else:
		_own_throne(b, low, rim)


## It is on the counterweight. Nobody has thought this through.
static func _last_balloon(b: Bundle, low: float, rim: float) -> void:
	var r: float = (rim - low) * 0.52
	var mid := Vector3(0, low + 0.12 + r * 0.98, 0)
	var out := Vector3(0.72, r, 0.56)
	const GORES: int = 12
	for g: int in GORES:
		var silk: Color = Color(0.86, 0.24, 0.2) if g % 2 == 0 else Color(1.0, 0.92, 0.74)
		var k: MeshKit = b.on("silk", silk, 0.04)
		var rows: Array[PackedVector3Array] = []
		for j: int in 15:
			var a: float = PI * j / 14.0
			var ring := PackedVector3Array()
			for i: int in 5:
				var u: float = i / 4.0
				var th: float = TAU * (g + u) / GORES
				var full: float = 1.0 + 0.05 * sin(u * PI)
				# The straps go over here, and here.
				full *= 1.0 - 0.09 * exp(-pow((absf(sin(th) * sin(a)) - 0.45) / 0.09, 2.0))
				ring.append(mid + Vector3(sin(th) * sin(a), cos(a), cos(th) * sin(a)) * full * out)
			rows.append(ring)
		Skywork._sheet(k, rows)
	for x: float in [-0.45, 0.45]:
		var strap := PackedVector3Array()
		for i: int in 21:
			var a: float = lerpf(-2.5, 2.5, i / 20.0)
			var w: float = sqrt(1.0 - x * x) * 0.95
			strap.append(mid + Vector3(x * out.x, cos(a) * out.y * w, sin(a) * out.z * w))
		b.on("leather").tube(strap, 0.026, 6)
		b.on("brass").box(
			mid + Vector3(x * out.x - 0.05, -0.05, out.z * 0.86),
			mid + Vector3(x * out.x + 0.05, 0.05, out.z * 0.93),
			0.01
		)
	# Six bags of sand, to bring it to the weight of an ordinary nuisance.
	for k: int in 6:
		var x: float = -0.62 + 0.248 * k
		b.on("rope").tube(
			PackedVector3Array([Vector3(x, low + 0.1, 0.5), Vector3(x, low - 0.05, 0.54)]), 0.011, 5
		)
		b.on("linen", Color(0.72, 0.62, 0.48)).lump(
			Vector3(x, low - 0.13, 0.54), Vector3(0.085, 0.1, 0.075), 10, 0.7
		)


## He knocked it down himself. It never did fit.
static func _own_throne(b: Bundle, low: float, rim: float) -> void:
	for k: int in 11:
		var x: float = b.rng.randf_range(-0.66, 0.66)
		var z: float = b.rng.randf_range(-0.36, 0.36)
		b.on("stone", Color(0.8, 0.8, 0.84), 0.14).rock(
			Vector3(x, low + 0.2, z), b.rng.randf_range(0.13, 0.2), b.rng, 10
		)
	for s: String in ["wood", "linen", "gold"]:
		b.on(s)
	var tall: float = 1.32
	var fit: float = clampf((rim - low + 0.35) / tall, 0.6, 1.0)
	# Facing front, as he would wish, and leaning, which he would not.
	b.move(
		Transform3D(
			(Basis(OUT, -0.3) * Basis(UP, -PI * 0.42)).scaled(Vector3.ONE * fit),
			Vector3(0.02, low + 0.16 + tall * fit * 0.5, 0.02)
		)
	)
	Props._throne(b, Vector2(0.86, tall))
	b.move(Transform3D.IDENTITY)
	for s: String in ["cloth", "brass"]:
		b.on(s)
	# Mother has put something over it, to keep the dust off.
	b.on("linen", Color(0.92, 0.92, 0.95)).lump(
		Vector3(-0.3, low + 0.2, 0.42), Vector3(0.24, 0.06, 0.08), 12, 0.7
	)
