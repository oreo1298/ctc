# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name TrimmingsSaffron
extends RefCounted
## What the King's father's side had to part with (docs/DESIGN.md §5.2).
## `Trimmings` asks here for anything it does not know itself.

const RED := Color(1.5, 0.42, 0.3)
const CREAM := Color(1.1, 1.0, 0.82)


# ------------------------------------------------------------------ on top ---
static func top(id: String) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 41
	match id:
		"windsock":
			return _windsock(b)
		"telescope":
			_telescope(b)
		"parasol":
			_parasol(b)
		_:
			return null
	return b.instance()


## A carp of painted silk on a pole, with its mouth open.
static func _windsock(b: Bundle) -> Node3D:
	b.on("oak").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 1.75, 0)]), 0.035, 8, 0.8)
	b.on("gold").lump(Vector3(0, 1.79, 0), Vector3.ONE * 0.06, 10)
	var pole := Node3D.new()
	pole.add_child(b.instance())
	var f := Bundle.new()
	f.rng.seed = 42
	var ribs: int = 8
	for band: int in 7:
		var rings: Array[PackedVector3Array] = []
		for i: int in 3:
			var u: float = (band + i * 0.5) / 7.0
			var r: float = 0.17 * (1.0 + 0.5 * sin(u * 2.4)) * lerpf(1.0, 0.34, u * u)
			var at := Vector3(0.12 + u * 1.75, -0.16 * u * u + 0.03 * sin(u * 9.0), 0)
			var ring := PackedVector3Array()
			for k: int in ribs * 2 + 1:
				var a: float = TAU * k / (ribs * 2.0)
				ring.append(at + Vector3(0, cos(a) * r, sin(a) * r * 0.8))
			rings.append(ring)
		f.on("linen", RED if band % 2 == 0 else CREAM, 0.04).skin(rings, false)
	f.on("iron").lathe(Props.ring(0.17, -0.01, 0.02), Vector3.ZERO, 16)
	for sz: float in [-1.0, 1.0]:
		var eye := Vector3(0.33, 0.07, sz * 0.165)
		f.on("bone").lump(eye, Vector3(0.05, 0.05, 0.02), 10)
		f.on("cinder").lump(eye + Vector3(0, 0, sz * 0.014), Vector3(0.025, 0.025, 0.012), 8)
		f.on("rope").tube(
			PackedVector3Array([Vector3(0, 0, 0), Vector3(0.12, 0.0, sz * 0.13)]), 0.007, 4
		)
	for sy: float in [-1.0, 1.0]:
		f.on("linen", RED * 0.8, 0.04).slab(
			_wound([Vector2(1.8, -0.15), Vector2(2.25, -0.17 + sy * 0.24), Vector2(1.98, -0.16)]),
			-0.006,
			0.006,
			0.003,
			true
		)
	var fish: MeshInstance3D = f.instance()
	fish.name = "Blown"
	fish.position.y = 1.6
	pole.add_child(fish)
	return pole


static func _wound(points: Array) -> PackedVector2Array:
	var p := PackedVector2Array(points)
	if MeshKit.area(p) < 0.0:
		p.reverse()
	return p


## Three legs, three draws, and a view of somebody's washing.
static func _telescope(b: Bundle) -> void:
	for k: int in 3:
		var a: float = TAU * k / 3.0 + 0.5
		b.on("oak").tube(
			PackedVector3Array([Vector3(cos(a) * 0.26, 0, sin(a) * 0.26), Vector3(0, 0.62, 0)]),
			0.022,
			7
		)
	b.on("bronze").lump(Vector3(0, 0.63, 0), Vector3(0.05, 0.05, 0.05), 10)
	var tilt := Transform3D(Basis(Vector3(0, 0, 1), -PI * 0.5 + 0.5), Vector3(-0.5, 0.42, 0))
	var y: float = 0.0
	for d: Array in [[0.042, 0.38, "bronze"], [0.058, 0.4, "leather"], [0.076, 0.42, "bronze"]]:
		var r: float = d[0]
		b.place(str(d[2]), tilt).lathe(
			PackedVector2Array(
				[Vector2(0, y), Vector2(r, y), Vector2(r, y + d[1]), Vector2(0, y + d[1])]
			),
			Vector3.ZERO,
			18
		)
		for at: float in [y + 0.02, y + float(d[1]) - 0.03]:
			b.place("gold", tilt).lathe(Props.ring(r + 0.008, at, 0.03), Vector3.ZERO, 18)
		y += d[1]
	b.place("glass", tilt).lump(Vector3(0, y, 0), Vector3(0.066, 0.014, 0.066), 14)
	b.move(Transform3D.IDENTITY)


static func _parasol(b: Bundle) -> void:
	b.on("oak").tube(PackedVector3Array([Vector3.ZERO, Vector3(0.1, 1.5, 0)]), 0.03, 8, 0.8)
	b.on("gold").lump(Vector3(0.104, 1.6, 0), Vector3(0.04, 0.08, 0.04), 10)
	var tilt := Transform3D(Basis(Vector3(0, 0, 1), -0.1), Vector3(0.1, 1.5, 0))
	var gores: int = 12
	for g: int in gores:
		var rows: Array[PackedVector3Array] = []
		for i: int in 6:
			var u: float = i / 5.0
			var row := PackedVector3Array()
			for j: int in 5:
				var v: float = j / 4.0
				var a: float = TAU * (g + v) / gores
				# Tight along the ribs, slack between them.
				var sag: float = 0.05 * sin(v * PI) * u
				var r: float = 0.86 * sin(u * 1.25) / sin(1.25) * (1.0 - sag * 0.5)
				row.append(Vector3(sin(a) * r, 0.07 - 0.36 * u * u - sag, cos(a) * r))
			rows.append(row)
		var dye: Color = RED if g % 2 == 0 else CREAM
		b.place("linen", tilt, dye).skin(rows, false)
		var at: float = TAU * g / gores
		b.place("oak", tilt).tube(
			PackedVector3Array(
				[Vector3(0, -0.28, 0), Vector3(sin(at) * 0.52, -0.075, cos(at) * 0.52)]
			),
			0.009,
			4
		)
		b.place("gold", tilt).lump(
			Vector3(sin(at) * 0.86, -0.33, cos(at) * 0.86), Vector3(0.018, 0.04, 0.018), 6
		)
	b.move(Transform3D.IDENTITY)


# ------------------------------------------------------------- the colours ---
## True if it knew what that was.
static func banner(id: String, b: Bundle, h: float) -> bool:
	match id:
		"market-awning":
			_market_awning(b, h)
		"sun-disc":
			_sun_disc(b, h)
		_:
			return false
	return true


## Slung across the front of the frame, stripes, scallops, price tag and all.
static func _market_awning(b: Bundle, h: float) -> void:
	var high: float = h * 0.52
	var low: float = h * 0.34
	var stripes: int = 9
	var wide: float = 1.16
	for k: int in stripes:
		var x0: float = lerpf(-wide, wide, k / float(stripes))
		var x1: float = lerpf(-wide, wide, (k + 1) / float(stripes))
		var dye: Color = RED if k % 2 == 0 else CREAM
		var rows: Array[PackedVector3Array] = []
		for i: int in 7:
			var u: float = i / 6.0
			var row := PackedVector3Array()
			for j: int in 3:
				var x: float = lerpf(x1, x0, j / 2.0)
				var sag: float = 0.09 * sin(u * PI) * (1.0 - 0.35 * absf(x) / wide)
				row.append(Vector3(x, lerpf(high, low, u) - sag, lerpf(1.12, 1.86, u)))
			rows.append(row)
		b.on("linen", dye, 0.05).skin(rows, false)
		var hem := PackedVector2Array()
		hem.append(Vector2(x1, low + 0.01))
		hem.append(Vector2(x0, low + 0.01))
		for j: int in 7:
			var a: float = PI + PI * j / 6.0
			hem.append(
				Vector2((x0 + x1) * 0.5 + cos(a) * (x1 - x0) * 0.5, low - 0.13 + sin(a) * 0.1)
			)
		b.on("linen", dye * 0.92, 0.05).slab(_wound(Array(hem)), 1.85, 1.865, 0.004)
	for sx: float in [-1.0, 1.0]:
		b.on("wood").tube(
			PackedVector3Array(
				[Vector3(sx * wide, low, 1.86), Vector3(sx * wide * 0.92, h * 0.12, 1.1)]
			),
			0.028,
			7
		)
	b.on("wood").tube(
		PackedVector3Array([Vector3(-wide, low + 0.01, 1.85), Vector3(wide, low + 0.01, 1.85)]),
		0.026,
		7
	)
	b.on("wood").tube(
		PackedVector3Array([Vector3(-wide, high, 1.12), Vector3(wide, high, 1.12)]), 0.03, 7
	)
	# What is on offer: two melons in a net.
	for k: int in 2:
		var x: float = -0.62 + 0.27 * k
		var y: float = low - 0.42 - 0.1 * k
		b.on("rope").tube(
			PackedVector3Array([Vector3(x, low, 1.84), Vector3(x, y + 0.12, 1.84)]), 0.009, 4
		)
		b.on("linen", Color(0.42, 0.62, 0.22), 0.1).lump(
			Vector3(x, y, 1.84), Vector3(0.12, 0.135, 0.12), 14
		)


## Rays, a rim, and a face you would rather not see before breakfast: yours.
static func _sun_disc(b: Bundle, h: float) -> void:
	var at := Vector3(0.0, h * 0.27, 1.1)
	var lie := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at)
	for k: int in 24:
		var a: float = TAU * k / 24.0
		var far: float = 0.82 if k % 2 == 0 else 0.68
		var ray := Transform3D(Basis(Vector3(0, 0, 1), a), at)
		b.place("gold", ray).slab(
			PackedVector2Array(
				[
					Vector2(0.5, -0.05),
					Vector2(far * 0.8, -0.03 if k % 2 == 0 else -0.045),
					Vector2(far, 0.0),
					Vector2(far * 0.8, 0.03 if k % 2 == 0 else 0.045),
					Vector2(0.5, 0.05)
				]
			),
			-0.012,
			0.012,
			0.008,
			true
		)
	b.place("gold", lie).lathe(
		PackedVector2Array(
			[
				Vector2(0.42, 0.02),
				Vector2(0.45, 0.06),
				Vector2(0.52, 0.055),
				Vector2(0.55, 0.0),
				Vector2(0.52, -0.03),
				Vector2(0.0, -0.03)
			]
		),
		Vector3.ZERO,
		36
	)
	# Polished in rings, a little hollow, and never quite clean.
	var bowl := PackedVector2Array()
	for k: int in 15:
		var r: float = lerpf(0.43, 0.0, k / 14.0)
		bowl.append(Vector2(r, 0.004 + r * r * 0.12 + 0.0035 * (k % 2)))
	b.place("steel", lie, Color(1.7, 1.5, 1.15)).lathe(bowl, Vector3.ZERO, 40)
	for k: int in 12:
		var a: float = TAU * (k + 0.5) / 12.0
		b.move(Transform3D.IDENTITY)
		b.on("gem", [Color(0.02, 0.3, 0.34), Color(0.5, 0.04, 0.03)][k % 2], 0.0).lump(
			at + Vector3(cos(a) * 0.485, sin(a) * 0.485, 0.055), Vector3(0.026, 0.026, 0.016), 8
		)
	b.move(Transform3D.IDENTITY)
	b.on("rope").tube(
		PackedVector3Array([Vector3(0, at.y + 0.5, 1.06), Vector3(0, h * 0.47, 1.05)]), 0.025, 6
	)


# ----------------------------------------------------------------- the arm ---
static func arm(id: String, m: TrebuchetModel) -> Array[Node3D]:
	match id:
		"chandelier":
			return _chandelier()
		"duds":
			return _duds(m)
	return []


static func _chandelier() -> Array[Node3D]:
	var b := Bundle.new()
	b.rng.seed = 43
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.5, 0)]), 0.014, 6)
	b.on("bronze").lump(Vector3(0, -0.5, 0), Vector3(0.05, 0.08, 0.05), 10)
	for tier: int in 2:
		var r: float = [0.44, 0.26][tier]
		var y: float = [-0.95, -0.72][tier]
		b.on("bronze").lathe(Props.ring(r, y, 0.05), Vector3.ZERO, 26)
		for k: int in [8, 5][tier]:
			var a: float = TAU * k / [8.0, 5.0][tier] + tier * 0.4
			var out := Vector3(sin(a) * r, y, cos(a) * r)
			if k % 2 == 0:
				b.on("iron").tube(PackedVector3Array([Vector3(0, -0.5, 0), out]), 0.006, 4)
			# One of the little lamps is still alight. Nobody is going up there.
			b.on("glass", Color(0.5, 0.9, 0.95) if k % 2 == 0 else Color(1.2, 0.7, 0.35)).lump(
				out + Vector3(0, 0.09, 0), Vector3(0.042, 0.06, 0.042), 9
			)
			b.on("gem", [Color(0.03, 0.3, 0.4), Color(0.6, 0.25, 0.02)][k % 2], 0.0).lump(
				out + Vector3(0, -0.09, 0), Vector3(0.018, 0.045, 0.018), 7
			)
	Props.flame(b, Vector3(sin(0.0) * 0.44, -0.8, 0.44), 0.5)
	var mi: MeshInstance3D = b.instance()
	mi.position = Vector3(1.55, -0.12, 0.3)
	mi.set_meta(&"hangs", 1.0)
	return [mi]


## Lashed on in threes, pointing the way they would have gone.
static func _duds(m: TrebuchetModel) -> Array[Node3D]:
	var b := Bundle.new()
	b.rng.seed = 44
	for k: int in 3:
		var x: float = lerpf(1.2, m.arm_long - 1.2, k / 2.0)
		for j: int in 3:
			var z: float = [0.2, 0.3, 0.2][j]
			var y: float = [-0.12, 0.0, 0.12][j]
			var bent: float = b.rng.randf_range(-0.09, 0.09)
			b.move(Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 + bent), Vector3(x, y, z)))
			Bazaar.rocket(b, Vector2(0.17, 0.62), false)
	b.move(Transform3D.IDENTITY)
	for k: int in 3:
		var x: float = lerpf(1.2, m.arm_long - 1.2, k / 2.0)
		b.on("rope").box(Vector3(x - 0.03, -0.22, -0.16), Vector3(x + 0.03, 0.22, 0.39), 0.05, true)
	return [b.instance()]


# ------------------------------------------------------- the counterweight ---
static func holds(id: String) -> bool:
	return id in ["great-uncle", "hourglass"]


static func weight(id: String, b: Bundle, low: float, rim: float) -> void:
	if id == "hourglass":
		_hourglass(b, low, rim)
	else:
		_great_uncle(b, low, rim)


## From the chest up. The rest of him is still in the avenue.
static func _great_uncle(b: Bundle, low: float, rim: float) -> void:
	var tall: float = rim - low
	var stone := Color(1.0, 0.86, 0.66)
	b.on("stone", stone * 0.95).box(
		Vector3(-0.8, low, -0.5), Vector3(0.8, low + tall * 0.26, 0.5), 0.04, true
	)
	b.on("stone", stone).box(
		Vector3(-0.68, low + tall * 0.26, -0.36), Vector3(0.68, low + tall * 0.46, 0.36), 0.12, true
	)
	Palace.head(b, Vector3(0.0, low + tall * 0.72, 0.06), tall * 0.34, 1)
	b.move(Transform3D.IDENTITY)
	for sx: float in [-1.0, 1.0]:
		b.on("iron").box(
			Vector3(sx * 0.72 - 0.04, low - 0.03, -0.54),
			Vector3(sx * 0.72 + 0.04, rim + 0.02, 0.54),
			0.012,
			true
		)
	b.on("rope").box(
		Vector3(-0.8, low + tall * 0.34, -0.42), Vector3(0.8, low + tall * 0.4, 0.42), 0.03, true
	)


## Two bulbs in a bronze frame. It has been turned over once too often.
static func _hourglass(b: Bundle, low: float, rim: float) -> void:
	var mid: float = (low + rim) * 0.5
	var half: float = (rim - low) * 0.5
	for y: float in [low, rim - 0.08]:
		b.on("oak").box(Vector3(-0.78, y, -0.5), Vector3(0.78, y + 0.08, 0.5), 0.02, true)
		b.on("bronze").lathe(Props.ring(0.5, y + 0.02, 0.06), Vector3.ZERO, 26)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var post := PackedVector3Array()
			for i: int in 9:
				var u: float = i / 8.0
				post.append(
					Vector3(sx * (0.66 - 0.06 * sin(u * PI)), lerpf(low, rim, u), sz * 0.42)
				)
			b.on("bronze").tube(post, 0.04, 8)
	var bulb := func(y: float) -> float:
		var u: float = clampf(absf(y - mid) / (half - 0.08), 0.0, 1.0)
		return 0.05 + 0.4 * pow(sin(minf(u * 1.9, PI * 0.5 + 0.35)), 1.3)
	# Mostly down already, with a little still to come.
	for part: Array in [[low + 0.08, mid - half * 0.32], [mid + 0.03, mid + half * 0.3]]:
		var fill := PackedVector2Array([Vector2(0.0, part[0])])
		for i: int in 9:
			var y: float = lerpf(part[0], part[1], i / 8.0)
			fill.append(Vector2(maxf(0.02, bulb.call(y) - 0.025), y))
		fill.append(Vector2(0.0, float(part[1]) + (0.1 if part[1] < mid else -0.07)))
		b.on("sand").lathe(fill, Vector3.ZERO, 22)
	b.on("sand").tube(
		PackedVector3Array([Vector3(0, mid + 0.04, 0), Vector3(0, low + 0.5, 0)]), 0.012, 5
	)
	b.on("bronze").lathe(Props.ring(0.075, mid - 0.03, 0.06), Vector3.ZERO, 16)
	# The glass is only where the light catches it.
	for a: float in [0.35, 0.75, -0.95]:
		var gleam := PackedVector3Array()
		for i: int in 17:
			var y: float = lerpf(low + 0.14, rim - 0.14, i / 16.0)
			gleam.append(Vector3(sin(a) * bulb.call(y), y, cos(a) * bulb.call(y)))
		b.on("glass", Color(0.75, 0.9, 0.85)).tube(gleam, 0.007, 4)
