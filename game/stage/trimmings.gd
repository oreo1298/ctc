# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Trimmings
extends RefCounted
## What the trebuchet wears (docs/DESIGN.md §5.2): trophies from the relatives
## and things bought in the yard. Nothing here changes how it throws.

const PURPLE := Color(0.36, 0.16, 0.36)
const FLAT := Vector3(1, 0, 0)


## Hangs from the front of the frame, below the brace at 0.45 `h`.
static func banner(id: String, h: float) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 21
	match id:
		"toll-board":
			_toll_board(b, h)
		"portrait":
			return _portrait(b, h)
		"painted-aunt":
			return TrimmingsFen.painted_aunt(h)
		_:
			if not (
				TrimmingsSaffron.banner(id, b, h)
				or TrimmingsFrost.banner(id, b, h)
				or TrimmingsFen.banner(id, b, h)
				or TrimmingsWorks.banner(id, b, h)
				or TrimmingsSky.banner(id, b, h)
			):
				_colours(b, h)
	return b.instance()


static func _colours(b: Bundle, h: float) -> void:
	b.on("linen", PURPLE).slab(
		PackedVector2Array(
			[
				Vector2(-0.52, h * 0.43),
				Vector2(-0.4, 0.55),
				Vector2(0.0, 0.34),
				Vector2(0.4, 0.55),
				Vector2(0.52, h * 0.43)
			]
		),
		1.05,
		1.075,
		0.01
	)
	b.on("gold").slab(_crown(0.72, 0.6), 1.075, 1.1, 0.012)


static func _crown(y: float, wide: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Vector2 in [
		Vector2(-0.4, 0.0),
		Vector2(0.4, 0.0),
		Vector2(0.5, 0.6),
		Vector2(0.217, 0.333),
		Vector2(0.0, 0.7),
		Vector2(-0.217, 0.333),
		Vector2(-0.5, 0.6)
	]:
		out.append(p * wide + Vector2(0.0, y))
	return out


## Whitewashed boards, a red edge, two pennies, and small print.
static func _toll_board(b: Bundle, h: float) -> void:
	var top: float = h * 0.4
	for x: float in [-0.42, 0.42]:
		b.on("rope").tube(
			PackedVector3Array([Vector3(x, h * 0.46, 1.07), Vector3(x, top - 0.05, 1.07)]), 0.02, 6
		)
	for k: int in 4:
		var y: float = top - 0.27 * (k + 1)
		b.on("plaster", Color(0.95, 0.9, 0.78), 0.1).box(
			Vector3(-0.66, y, 1.03), Vector3(0.66, y + 0.255, 1.09), 0.012, true
		)
	for e: Array in [
		[-0.7, 0.7, top - 0.04, top + 0.03],
		[-0.7, 0.7, top - 1.12, top - 1.05],
		[-0.7, -0.62, top - 1.1, top],
		[0.62, 0.7, top - 1.1, top]
	]:
		b.on("cloth", Color(1.1, 0.9, 0.85)).box(
			Vector3(e[0], e[2], 1.04), Vector3(e[1], e[3], 1.115), 0.012, true
		)
	for y: float in [0.33, 0.75]:
		b.place("bronze", Transform3D(Basis(FLAT, PI * 0.5), Vector3(-0.36, top - y, 1.09))).lathe(
			PackedVector2Array(
				[Vector2(0.19, 0.0), Vector2(0.19, 0.03), Vector2(0.15, 0.022), Vector2(0.0, 0.022)]
			),
			Vector3.ZERO,
			18
		)
	b.move(Transform3D.IDENTITY)
	for k: int in 6:
		var w: float = [0.4, 0.52, 0.31, 0.5, 0.44, 0.22][k]
		var y: float = top - 0.24 - k * 0.1 - (0.12 if k > 2 else 0.0)
		b.on("cinder").box(Vector3(-0.02, y, 1.09), Vector3(-0.02 + w, y + 0.035, 1.097), 0.0)


static func _portrait(b: Bundle, h: float) -> Node3D:
	var top: float = h * 0.41
	var w: float = 0.56
	b.on("cloth", Color(0.7, 0.7, 0.7)).box(
		Vector3(-w, top - 1.24, 1.02), Vector3(w, top, 1.06), 0.01, true
	)
	for e: Array in [
		[-w - 0.1, w + 0.1, top - 0.02, top + 0.1],
		[-w - 0.1, w + 0.1, top - 1.34, top - 1.22],
		[-w - 0.1, -w + 0.02, top - 1.3, top + 0.06],
		[w - 0.02, w + 0.1, top - 1.3, top + 0.06]
	]:
		b.on("gold").box(Vector3(e[0], e[2], 1.0), Vector3(e[1], e[3], 1.13), 0.035, true)
	for x: float in [-w - 0.04, w + 0.04]:
		for y: float in [top + 0.04, top - 1.28]:
			b.on("gold").lump(Vector3(x, y, 1.1), Vector3(0.11, 0.11, 0.06), 10)
	b.on("rope").tube(
		PackedVector3Array(
			[Vector3(-0.4, top, 1.05), Vector3(0, h * 0.47, 1.06), Vector3(0.4, top, 1.05)]
		),
		0.018,
		6
	)
	var mi: MeshInstance3D = b.instance()
	var face := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(w * 2.0, w * 2.0)
	face.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = Paper.icon("king_smug")
	m.albedo_color = Color(0.72, 0.66, 0.58)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.45
	face.material_override = m
	face.position = Vector3(0.0, top - 0.66, 1.066)
	mi.add_child(face)
	return mi


# ------------------------------------------------------------------ on top ---
## Stands on the near post. Null for nothing.
static func top(id: String) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 22
	match id:
		"weathercock":
			_weathercock(b)
		"big-crown":
			_big_crown(b)
		"golden-goat":
			return _golden_goat(b)
		_:
			var far: Node3D = TrimmingsSaffron.top(id)
			if far == null:
				far = TrimmingsFrost.top(id)
			if far == null:
				far = TrimmingsFen.top(id)
			if far == null:
				far = TrimmingsWorks.top(id)
			return far if far != null else TrimmingsSky.top(id)
	return b.instance()


static func _weathercock(b: Bundle) -> void:
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 1.0, 0)]), 0.03, 8, 0.7)
	b.on("iron").tube(
		PackedVector3Array([Vector3(-0.42, 0.62, 0), Vector3(0.46, 0.62, 0)]), 0.018, 6
	)
	b.on("bronze").slab(
		PackedVector2Array([Vector2(0.44, 0.52), Vector2(0.64, 0.62), Vector2(0.44, 0.72)]),
		-0.012,
		0.012,
		0.006,
		true
	)
	b.on("bronze").slab(
		PackedVector2Array(
			[Vector2(-0.6, 0.5), Vector2(-0.4, 0.58), Vector2(-0.4, 0.66), Vector2(-0.6, 0.74)]
		),
		-0.012,
		0.012,
		0.006,
		true
	)
	# Tail, back, comb, beak, breast: in convex pieces, bent where he landed.
	for poly: Array in [
		[
			Vector2(-0.1, 1.02),
			Vector2(0.16, 1.0),
			Vector2(0.22, 1.22),
			Vector2(0.0, 1.26),
			Vector2(-0.16, 1.2)
		],
		[Vector2(0.1, 1.14), Vector2(0.22, 1.16), Vector2(0.26, 1.42), Vector2(0.14, 1.46)],
		[Vector2(0.24, 1.32), Vector2(0.37, 1.34), Vector2(0.24, 1.4)],
		[
			Vector2(0.12, 1.45),
			Vector2(0.24, 1.43),
			Vector2(0.23, 1.55),
			Vector2(0.17, 1.5),
			Vector2(0.12, 1.56)
		],
		[Vector2(-0.14, 1.16), Vector2(-0.06, 1.24), Vector2(-0.3, 1.52), Vector2(-0.4, 1.42)],
		[Vector2(-0.16, 1.12), Vector2(-0.1, 1.2), Vector2(-0.46, 1.38), Vector2(-0.5, 1.26)],
		[Vector2(-0.02, 0.96), Vector2(0.05, 0.96), Vector2(0.08, 1.06), Vector2(-0.04, 1.06)]
	]:
		var p := PackedVector2Array(poly)
		if MeshKit.area(p) < 0.0:
			p.reverse()
		b.on("bronze").slab(p, -0.02, 0.02, 0.008, true)


static func _big_crown(b: Bundle) -> void:
	b.on("oak").box(Vector3(-0.24, 0.0, -0.24), Vector3(0.24, 0.07, 0.24), 0.015, true)
	b.on("cloth", Color(1.2, 0.9, 0.9)).lump(Vector3(0, 0.34, 0), Vector3(0.33, 0.3, 0.33), 14)
	b.on("gold").lathe(Props.ring(0.37, 0.08, 0.12, 0.03), Vector3.ZERO, 22)
	b.on("gold").lathe(Props.ring(0.36, 0.3, 0.05, 0.015), Vector3.ZERO, 22)
	for k: int in 8:
		var a: float = TAU * k / 8.0
		var out := Vector3(sin(a), 0, cos(a))
		b.on("gold").tube(
			PackedVector3Array(
				[out * 0.37 + Vector3(0, 0.12, 0), out * 0.42 + Vector3(0, 0.62, 0)]
			),
			0.04,
			6,
			0.5
		)
		b.on("gold").lump(out * 0.425 + Vector3(0, 0.66, 0), Vector3.ONE * 0.05, 9)
		b.on("gem", [Color(0.6, 0.02, 0.03), Color(0.03, 0.12, 0.5)][k % 2], 0.0).lump(
			out * 0.395 + Vector3(0, 0.15, 0), Vector3(0.04, 0.045, 0.04), 8
		)


static func _golden_goat(b: Bundle) -> Node3D:
	b.on("oak").box(Vector3(-0.46, 0.0, -0.22), Vector3(0.46, 0.09, 0.22), 0.02, true)
	b.on("gold").box(Vector3(-0.2, 0.02, 0.215), Vector3(0.2, 0.07, 0.235), 0.006)
	var n := Node3D.new()
	n.add_child(b.instance())
	var goat: Node3D = (load(GoatView.MODEL) as PackedScene).instantiate()
	for mi: MeshInstance3D in goat.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = Forge.material("gold")
	goat.scale = Vector3.ONE * 0.95
	goat.position.y = 0.09
	n.add_child(goat)
	return n


# ----------------------------------------------------------------- the arm ---
## Everything here is in the arm's own frame: x runs towards the sling. Things
## that dangle carry "hangs", how much the swing moves them.
static func arm(id: String, m: TrebuchetModel) -> Array[Node3D]:
	match id:
		"mill-canvas":
			return [_mill_canvas(m)]
		"brass-pans":
			return [_brass_pans()]
		"tin-pots":
			return _tin_pots()
	var far: Array[Node3D] = TrimmingsSaffron.arm(id, m)
	if far.is_empty():
		far = TrimmingsFrost.arm(id, m)
	if far.is_empty():
		far = TrimmingsFen.arm(id, m)
	if far.is_empty():
		far = TrimmingsWorks.arm(id, m)
	return far if not far.is_empty() else TrimmingsSky.arm(id, m)


static func _hang(b: Bundle, x: float, z: float, loose: float) -> Node3D:
	var mi: MeshInstance3D = b.instance()
	mi.position = Vector3(x, -0.1, z)
	mi.set_meta(&"hangs", loose)
	return mi


## One arm of the mill, lashed to ours.
static func _mill_canvas(m: TrebuchetModel) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 23
	var x0: float = 0.95
	var x1: float = m.arm_long - 1.05
	var half: float = 0.44
	for y: float in [-half, half]:
		b.on("oak").box(Vector3(x0, y - 0.025, 0.13), Vector3(x1, y + 0.025, 0.18), 0.008, true)
	for k: int in 9:
		var x: float = lerpf(x0 + 0.02, x1 - 0.02, k / 8.0)
		b.on("oak").box(
			Vector3(x - 0.022, -half - 0.05, 0.14),
			Vector3(x + 0.022, half + 0.05, 0.19),
			0.008,
			true
		)
	var rows: Array[PackedVector3Array] = []
	for i: int in 12:
		var t: float = i / 11.0
		var x: float = lerpf(x0 + 0.05, x1 - 0.75, t)
		var row := PackedVector3Array()
		for j: int in 6:
			var u: float = j / 5.0
			var tear: float = 0.12 * b.rng.randf() if i == 11 else 0.0
			row.append(
				Vector3(
					x + tear,
					lerpf(half - 0.03, -half + 0.03, u),
					0.2 + (0.05 + 0.03 * sin(i * 1.9)) * sin(PI * u)
				)
			)
		rows.append(row)
	b.on("linen", Color(1.05, 0.92, 0.72)).skin(rows, false)
	for x: float in [x0 + 0.15, 1.9, x1 - 0.2]:
		b.on("rope").box(Vector3(x - 0.05, -0.2, -0.17), Vector3(x + 0.05, 0.2, 0.21), 0.03, true)
	return b.instance()


static func _brass_pans() -> Node3D:
	var b := Bundle.new()
	b.rng.seed = 24
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.42, 0)]), 0.022, 6)
	# Not level. They never were.
	var l := Vector3(-0.62, -0.32, 0)
	var r := Vector3(0.62, -0.54, 0)
	b.on("bronze").tube(PackedVector3Array([l, Vector3(0, -0.4, 0), r]), 0.035, 8)
	b.on("bronze").lump(Vector3(0, -0.4, 0), Vector3(0.07, 0.09, 0.07), 10)
	for e: Vector3 in [l, r]:
		var pan: Vector3 = e + Vector3(0, -0.62, 0)
		for k: int in 3:
			var a: float = TAU * k / 3.0 + 0.4
			b.on("iron").tube(
				PackedVector3Array([e, pan + Vector3(cos(a) * 0.3, 0.03, sin(a) * 0.3)]), 0.008, 5
			)
		b.on("bronze").lathe(
			PackedVector2Array(
				[
					Vector2(0.0, -0.09),
					Vector2(0.18, -0.07),
					Vector2(0.31, 0.02),
					Vector2(0.32, 0.045),
					Vector2(0.29, 0.03),
					Vector2(0.0, -0.05)
				]
			),
			pan,
			18
		)
	for k: int in 3:
		b.on("gold").lathe(
			PackedVector2Array([Vector2(0.07, 0.0), Vector2(0.07, 0.022), Vector2(0.0, 0.022)]),
			r + Vector3(0.05 * k - 0.04, -0.66 + 0.022 * k, 0.03 * k),
			12
		)
	return _hang(b, 1.35, 0.32, 0.8)


## Six pots, no two alike, all of them loud.
static func _tin_pots() -> Array[Node3D]:
	var out: Array[Node3D] = []
	for k: int in 6:
		var b := Bundle.new()
		b.rng.seed = 30 + k
		var long: float = [0.55, 0.85, 0.42, 0.7, 0.95, 0.5][k]
		var r: float = [0.13, 0.16, 0.11, 0.14, 0.12, 0.17][k]
		b.on("rope").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -long, 0)]), 0.012, 5)
		b.on(["steel", "bronze", "iron"][k % 3], Color.WHITE, 0.15).lathe(
			PackedVector2Array(
				[
					Vector2(0.0, 0.0),
					Vector2(r * 0.7, 0.0),
					Vector2(r, -0.06),
					Vector2(r * 1.05, -0.24 - 0.02 * k),
					Vector2(r * 0.96, -0.23 - 0.02 * k),
					Vector2(0.0, -0.05)
				]
			),
			Vector3(0, -long, 0),
			12
		)
		b.on("linen", PURPLE * 1.6).lump(Vector3(0, -0.06, 0.02), Vector3(0.12, 0.05, 0.05), 8)
		out.append(_hang(b, 0.55 + 0.5 * k, 0.24 if k % 2 == 0 else -0.24, 1.0 + 0.25 * (k % 3)))
	return out


# ------------------------------------------------------- the counterweight ---
## Where stone `k` lies: the special weights are lower, with the stones on top.
static func stone_at(id: String, k: int) -> Vector3:
	var at: Vector3 = [
		Vector3(-0.3, -0.66, 0.2),
		Vector3(0.28, -0.68, -0.15),
		Vector3(0.0, -0.36, 0.12),
		Vector3(-0.32, -0.24, -0.16),
		Vector3(0.3, -0.18, 0.2)
	][k]
	if id == "":
		return at
	return Vector3(at.x * 1.15, at.y + 0.1, at.z * 1.3 + 0.08)


## `b` already has the coat of paint. Null for the plain basket.
static func weight(id: String, b: Bundle, s: Vector2) -> Bundle:
	var saffron: bool = TrimmingsSaffron.holds(id)
	var frost: bool = TrimmingsFrost.holds(id)
	var fen: bool = TrimmingsFen.holds(id)
	var works: bool = TrimmingsWorks.holds(id)
	var sky: bool = TrimmingsSky.holds(id)
	if not id in ["beer-tub", "foundation-stone"] and not (saffron or frost or fen or works or sky):
		return null
	var low: float = -0.12 - s.y * 0.92
	var rim: float = -0.72
	for z: float in [-0.56, 0.56]:
		for x: float in [-0.68, 0.68]:
			var e := Vector2(x, rim)
			var k: MeshKit = b.place(
				"iron", Transform3D(Basis(Vector3(0, 0, 1), e.angle()), Vector3(0, 0, z))
			)
			k.box(Vector3(0, -0.03, -0.02), Vector3(e.length(), 0.03, 0.02), 0.01, true)
		b.move(Transform3D.IDENTITY)
	if id == "beer-tub":
		_tub(b, low, rim)
	elif saffron:
		TrimmingsSaffron.weight(id, b, low, rim)
	elif frost:
		TrimmingsFrost.weight(id, b, low, rim)
	elif fen:
		TrimmingsFen.weight(id, b, low, rim)
	elif works:
		TrimmingsWorks.weight(id, b, low, rim)
	elif sky:
		TrimmingsSky.weight(id, b, low, rim)
	else:
		_foundation(b, low, rim)
	return b


static func _tub(b: Bundle, low: float, rim: float) -> void:
	var staves: int = 20
	for k: int in staves:
		var a: float = TAU * k / staves
		var out := Vector2(sin(a), cos(a))
		var turn := Transform3D(Basis(Vector3.UP, a), Vector3(out.x * 0.78, 0, out.y * 0.62))
		b.place("cask", turn, Color(1, 1, 1) * b.rng.randf_range(0.85, 1.1)).box(
			Vector3(-0.115, low, -0.035), Vector3(0.115, rim + 0.05, 0.035), 0.015, true
		)
	b.move(Transform3D.IDENTITY)
	for y: float in [low + 0.12, rim - 0.12]:
		var hoop := PackedVector3Array()
		for k: int in 29:
			var a: float = TAU * k / 28.0
			hoop.append(Vector3(sin(a) * 0.83, y, cos(a) * 0.67))
		b.on("iron").tube(hoop, 0.035, 6)
	b.on("oak").box(Vector3(-0.6, low, -0.45), Vector3(0.6, low + 0.07, 0.45), 0.02, true)
	for k: int in 26:
		var a: float = b.rng.randf() * TAU
		var r: float = sqrt(b.rng.randf()) * 0.85
		b.on("foam", Color(1.0, 0.95, 0.84)).lump(
			Vector3(sin(a) * r * 0.74, rim + 0.01, cos(a) * r * 0.58),
			Vector3(0.17, 0.09, 0.16) * b.rng.randf_range(0.7, 1.3),
			8
		)


static func _foundation(b: Bundle, low: float, rim: float) -> void:
	b.on("stone", Color(1.05, 1.03, 0.98)).box(
		Vector3(-0.8, low, -0.5), Vector3(0.8, rim, 0.5), 0.05, true
	)
	for x: float in [-0.58, 0.58]:
		b.on("iron").box(
			Vector3(x - 0.05, low - 0.03, -0.54), Vector3(x + 0.05, rim + 0.03, 0.54), 0.012, true
		)
	# Eleven strokes: two bundles of five, and one that is still hopeful.
	var y0: float = low + 0.2
	for k: int in 9:
		var x: float = -0.4 + 0.085 * k + (0.08 if k >= 4 else 0.0) + (0.08 if k >= 8 else 0.0)
		b.on("cinder").box(
			Vector3(x, y0 + b.rng.randf() * 0.02, 0.49), Vector3(x + 0.022, y0 + 0.27, 0.508), 0.0
		)
	for x: float in [-0.44, -0.02]:
		var k: MeshKit = b.place(
			"cinder", Transform3D(Basis(Vector3(0, 0, 1), 0.55), Vector3(x, y0 + 0.02, 0.495))
		)
		k.box(Vector3(0, 0, 0), Vector3(0.42, 0.022, 0.014), 0.0)
	b.move(Transform3D.IDENTITY)
