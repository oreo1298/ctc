# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SupperHall
extends Node3D
## What is left of the King's own hall, with a table laid in it
## (docs/DESIGN.md §5.3). The roof is elsewhere. Metres, floor at y = 0,
## everybody along the far side of the table and facing the audience.

const TOP: float = 0.86
const HALF: float = 4.75
## Where the seat of the bench is, and how far back people sit.
const SEAT: float = -0.98
const BENCH := Vector3(6.75, 0.0, -0.35)
const SOUP := Color(0.95, 0.5, 0.2)
const CLOTH := Color(0.94, 0.92, 0.88)

var _flames: Array[OmniLight3D] = []
var _glow: Array[float] = []
var _burn: Array[float] = []
var _drops: Array[MeshInstance3D] = []
var _due: Array[float] = []
var _t: float = 0.0
var _rng := RandomNumberGenerator.new()


## `places` is where along the table somebody sits.
func setup(places: PackedFloat32Array) -> void:
	_rng.seed = 48
	_walls()
	add_child(_litter().instance())
	add_child(_table().instance())
	add_child(_laid(places).instance())
	add_child(_seats(places).instance())
	add_child(_bench().instance())
	_rings(places)
	_lantern(BENCH + Vector3(0.95, 0.0, 0.62))
	for at: Vector3 in [Vector3(-3.4, 2.5, -3.1), Vector3(3.9, 2.35, -3.1)]:
		_torch(at)


# ------------------------------------------------------------------ walls ---
## One piece of castle, made exactly as the real ones are.
func _piece(material_id: String, spec: Dictionary, at: Vector3, turn: float = 0.0) -> void:
	var mi := MeshInstance3D.new()
	var n: int = _rng.randi() % 100000
	mi.mesh = Forge.part_mesh(spec, material_id, Transform2D(0.0, Vector2(at.x, at.y)), n)
	mi.position = at
	mi.rotation.z = turn
	add_child(mi)


func _block(size: Vector2, style: String, deep: float) -> Dictionary:
	return {"shape": "rect", "size": size, "style": style, "material": "stone", "depth": deep}


## The back wall, course by course, down to where a stone went through it.
func _walls() -> void:
	const TALL: Array[int] = [1, 2, 4, 5, 5, 4, 3, 2, 2, 3, 5, 6, 5, 3, 2, 1, 1]
	const WINDOWS: Array[int] = [3, 11]
	for i: int in TALL.size():
		var x: float = (i - (TALL.size() - 1) * 0.5) * 1.02
		for c: int in TALL[i]:
			if i in WINDOWS and c in [1, 2]:
				continue
			var top: bool = c == TALL[i] - 1
			var at := Vector3(x, 0.48 + 0.97 * c, -4.0)
			var turn: float = 0.0
			if top and c > 0:
				at.x += _rng.randf_range(-0.12, 0.12)
				turn = _rng.randf_range(-0.09, 0.09)
			var wide: float = 1.0 if not top else _rng.randf_range(0.72, 0.98)
			_piece("stone", _block(Vector2(wide, 0.96), "ashlar", 1.0), at, turn)
			# The dark between two stones.
			var core := Vector3(x, 0.48 + 0.97 * c, -4.28)
			_piece("stone", _block(Vector2(1.06, 1.0), "rubble", 0.7), core)
	# Nobody has told the doorway that there is no upstairs.
	for x: float in [-6.6, 7.5]:
		var tall: float = 3.6 if x < 0.0 else 1.5
		_piece("stone", _block(Vector2(0.62, tall), "pillar", 0.6), Vector3(x, tall * 0.5, -2.0))
	_piece("stone", _block(Vector2(0.62, 1.9), "pillar", 0.6), Vector3(9.3, 0.3, -1.6), 1.5)
	var beam := {"shape": "rect", "size": Vector2(4.6, 0.34), "style": "beam", "material": "wood"}
	_piece("wood", beam, Vector3(-7.6, 1.35, -2.9), 0.66)
	_piece("wood", beam, Vector3(5.9, 1.9, -3.2), -0.83)
	var roof := {"shape": "tri", "size": Vector2(5.2, 3.9), "style": "spire", "material": "slate"}
	_piece("slate", roof, Vector3(-11.4, 1.1, -5.4), 1.95)
	var chair := {"shape": "rect", "size": Vector2(0.8, 1.5), "style": "wardrobe"}
	_piece("wood", chair, Vector3(-9.2, 0.42, -1.7), -1.42)


## Everything smaller than that.
func _litter() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 49
	for k: int in 90:
		var x: float = b.rng.randf_range(-11.0, 11.0)
		var near: bool = absf(x) > 5.6 and x < 5.0
		var z: float = b.rng.randf_range(-3.3, 0.9 if near else -2.5)
		var r: float = 0.05 + 0.2 * pow(b.rng.randf(), 2.0)
		b.on("stone", Color(0.86, 0.86, 0.9), 0.14).rock(Vector3(x, r * 0.5, z), r, b.rng, 10)
	# His standard is still up. It has been hung back the other way round once.
	var hung := Transform3D(Basis(Vector3(0, 0, 1), 0.09), Vector3(-0.35, 2.15, -3.42))
	b.place("linen", hung, Color(0.42, 0.18, 0.44)).slab(
		PackedVector2Array(
			[
				Vector2(-0.75, 1.15),
				Vector2(-0.75, -0.55),
				Vector2(-0.35, -0.95),
				Vector2(-0.05, -0.62),
				Vector2(0.3, -1.05),
				Vector2(0.75, -0.5),
				Vector2(0.75, 1.15)
			]
		),
		0.0,
		0.025,
		0.01
	)
	b.place("gold", hung).slab(Trimmings._crown(-0.1, 0.72), 0.025, 0.045, 0.008)
	b.place("gold", hung).slab(MeshKit.rect(-0.3, -0.24, 0.3, -0.13), 0.025, 0.045, 0.008)
	b.place("oak", hung).tube(
		PackedVector3Array([Vector3(-0.95, 1.17, 0.02), Vector3(0.95, 1.17, 0.02)]), 0.035, 8
	)
	b.move(Transform3D.IDENTITY)
	return b


func _torch(at: Vector3) -> void:
	var b := Bundle.new()
	b.on("iron").tube(
		PackedVector3Array([Vector3(0, -0.32, -0.38), Vector3(0, -0.24, -0.06), Vector3.ZERO]),
		0.03,
		7
	)
	b.on("oak").tube(PackedVector3Array([Vector3(0, -0.4, 0), Vector3(0, 0.12, 0)]), 0.04, 8, 1.3)
	b.on("iron").lathe(Props.ring(0.075, -0.02, 0.09, 0.012), Vector3.ZERO, 10)
	Props.flame(b, Vector3(0, 0.12, 0), 2.6)
	var n := b.instance()
	n.position = at
	add_child(n)
	_light(at + Vector3(0, 0.32, 0.45), 3.4, 8.5, true)


## Pip's. He needed both hands for the soup.
func _lantern(at: Vector3) -> void:
	var b := Bundle.new()
	for y: float in [0.0, 0.27]:
		b.on("iron").lathe(
			PackedVector2Array(
				[Vector2(0.09, y), Vector2(0.095, y + 0.02), Vector2(0.0, y + 0.03)]
			),
			Vector3.ZERO,
			12
		)
	for k: int in 6:
		var a: float = TAU * k / 6.0
		var p := Vector3(cos(a), 0.0, sin(a)) * 0.08
		b.on("iron").tube(PackedVector3Array([p, p + Vector3(0, 0.28, 0)]), 0.006, 5)
	var bail := PackedVector3Array()
	for i: int in 11:
		var a: float = PI * i / 10.0
		bail.append(Vector3(cos(a) * 0.08, 0.29 + sin(a) * 0.12, 0.0))
	b.on("iron").tube(bail, 0.005, 5)
	Props.flame(b, Vector3(0, 0.05, 0), 1.3)
	var n: MeshInstance3D = b.instance()
	n.position = at
	add_child(n)
	_light(at + Vector3(-0.1, 1.05, 0.6), 2.2, 4.6, false)


func _light(at: Vector3, energy: float, reach: float, shadow: bool) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(1.0, 0.64, 0.32)
	l.omni_range = reach
	l.omni_attenuation = 1.25
	l.shadow_enabled = shadow
	l.shadow_bias = 0.03
	l.shadow_normal_bias = 0.8
	l.light_energy = energy
	add_child(l)
	_flames.append(l)
	_glow.append(energy)
	_burn.append(_rng.randf() * 10.0)


## Rain, arriving in the soup.
func _rings(places: PackedFloat32Array) -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.86, 0.66, 0.5)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.92
	ring.outer_radius = 1.0
	ring.rings = 26
	ring.ring_segments = 4
	ring.material = m
	for x: float in places:
		for k: int in 3:
			var mi := MeshInstance3D.new()
			mi.mesh = ring
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta(&"bowl", Vector3(x, TOP + 0.056, -0.2))
			mi.scale = Vector3.ONE * 0.001
			add_child(mi)
			_drops.append(mi)
			_due.append(_rng.randf() * 1.4)


func _plip(dt: float) -> void:
	for i: int in _drops.size():
		_due[i] += dt * 1.5
		if _due[i] > 1.4:
			_due[i] = _rng.randf_range(-0.7, 0.0)
			var off := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf() * 0.06
			_drops[i].position = _drops[i].get_meta(&"bowl") + Vector3(off.x, 0.0, off.y)
		var k: float = clampf(_due[i], 0.0, 1.0)
		_drops[i].visible = k > 0.0 and k < 1.0
		_drops[i].scale = Vector3(1.0, 0.12, 1.0) * maxf(0.001, 0.055 * sqrt(k))
		_drops[i].transparency = k


# -------------------------------------------------------------- the table ---
func _table() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 50
	# Two doors and a drawbridge, on trestles.
	for x: float in [-3.7, -1.25, 1.25, 3.7]:
		for z: float in [-0.36, 0.36]:
			b.on("oak").tube(
				PackedVector3Array([Vector3(x - 0.3, 0, z), Vector3(x, TOP - 0.06, z * 0.8)]),
				0.04,
				7
			)
			b.on("oak").tube(
				PackedVector3Array([Vector3(x + 0.3, 0, z), Vector3(x, TOP - 0.06, z * 0.8)]),
				0.04,
				7
			)
	b.on("oak").box(Vector3(-HALF, TOP - 0.08, -0.5), Vector3(HALF, TOP - 0.012, 0.5), 0.014, true)
	b.on("linen", CLOTH, 0.0).box(
		Vector3(-HALF - 0.02, TOP - 0.012, -0.53), Vector3(HALF + 0.02, TOP, 0.55), 0.005, true
	)
	# The best cloth, hanging down in front. It is wet through.
	var rows: Array[PackedVector3Array] = []
	for r: int in 7:
		var v: float = r / 6.0
		var row := PackedVector3Array()
		for i: int in 241:
			var u: float = i / 240.0
			var x: float = lerpf(-HALF - 0.02, HALF + 0.02, u)
			var fold: float = sin(x * 5.1 + 1.7 * sin(x * 1.3)) + 0.4 * sin(x * 11.0)
			var hem: float = 0.5 + 0.035 * sin(x * 1.9) + 0.02 * sin(x * 7.0)
			row.append(Vector3(x, TOP - 0.003 - v * hem, 0.555 + 0.035 * fold * v))
		rows.push_front(row)
	b.on("linen", CLOTH, 0.0).skin(rows, false)
	return b


## Soup, once round. There was bread.
func _laid(places: PackedFloat32Array) -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 51
	for i: int in places.size():
		var at := Vector3(places[i] + b.rng.randf_range(-0.04, 0.04), TOP, -0.2)
		_bowl(b, at, 0.135, i)
		if i % 2 == 0:
			Props.goblet(b, at + Vector3(0.27, 0.0, 0.14))
		else:
			_mug(b, at + Vector3(0.26, 0.0, 0.1))
	# Beside her, not in front of her: she has the last word.
	_tureen(b, Vector3(places[places.size() / 2] + 0.52, TOP, 0.16))
	for x: float in [-3.25, -1.35, 0.95, 2.72, 4.4]:
		var tall: float = b.rng.randf_range(0.14, 0.3)
		Furniture.candle(b, Vector3(x, TOP, 0.24), tall)
	for x: float in [-2.3, 1.85]:
		_light(Vector3(x, TOP + 0.5, 0.5), 1.5, 4.2, false)
	# What is left of the loaf, on a board much too large for it.
	b.on("oak", Color(1.2, 1.05, 0.9)).box(
		Vector3(-2.35, TOP, 0.05), Vector3(-1.72, TOP + 0.025, 0.36), 0.01, true
	)
	b.on("crust").lump(Vector3(-1.86, TOP + 0.05, 0.2), Vector3(0.055, 0.04, 0.05), 10, 0.8)
	for k: int in 14:
		b.on("crust").lump(
			Vector3(b.rng.randf_range(-2.3, -1.75), TOP + 0.028, b.rng.randf_range(0.09, 0.33)),
			Vector3.ONE * b.rng.randf_range(0.004, 0.011),
			5
		)
	b.on("steel").slab(
		PackedVector2Array(
			[Vector2(-2.28, 0.0), Vector2(-2.02, 0.0), Vector2(-2.0, 0.012), Vector2(-2.28, 0.03)]
		),
		0.0,
		0.004,
		0.001
	)
	return b


func _bowl(b: Bundle, at: Vector3, r: float, n: int) -> void:
	var glaze: Color = [Color(0.62, 0.42, 0.28), Color(0.5, 0.56, 0.6), Color(0.72, 0.66, 0.52)][
		n % 3
	]
	b.on("glaze", glaze).lathe(
		PackedVector2Array(
			[
				Vector2(r * 0.45, 0.0),
				Vector2(r * 0.8, 0.02),
				Vector2(r, 0.07),
				Vector2(r * 0.95, 0.074),
				Vector2(r * 0.78, 0.035),
				Vector2(0.0, 0.03)
			]
		),
		at,
		22
	)
	b.on("glaze", SOUP).lathe(
		PackedVector2Array([Vector2(r * 0.9, 0.052), Vector2(0.0, 0.054)]), at, 22
	)


func _mug(b: Bundle, at: Vector3) -> void:
	b.on("tin").lathe(
		PackedVector2Array(
			[Vector2(0.05, 0.0), Vector2(0.052, 0.12), Vector2(0.045, 0.12), Vector2(0.0, 0.09)]
		),
		at,
		14
	)
	var ear := PackedVector3Array()
	for i: int in 9:
		var a: float = lerpf(-1.4, 1.4, i / 8.0)
		ear.append(at + Vector3(0.046 + cos(a) * 0.04, 0.062 + sin(a) * 0.036, 0.0))
	b.on("tin").tube(ear, 0.007, 6)


## The last thing in the house without a hole in it.
func _tureen(b: Bundle, at: Vector3) -> void:
	b.on("bronze").lathe(
		PackedVector2Array(
			[
				Vector2(0.1, 0.0),
				Vector2(0.2, 0.04),
				Vector2(0.25, 0.15),
				Vector2(0.22, 0.26),
				Vector2(0.245, 0.285),
				Vector2(0.225, 0.29),
				Vector2(0.2, 0.24),
				Vector2(0.0, 0.22)
			]
		),
		at,
		26
	)
	b.on("glaze", SOUP).lathe(
		PackedVector2Array([Vector2(0.21, 0.245), Vector2(0.0, 0.248)]), at, 26
	)
	for side: float in [-1.0, 1.0]:
		var ear := PackedVector3Array()
		for i: int in 9:
			var a: float = PI * i / 8.0
			ear.append(at + Vector3(side * (0.235 + sin(a) * 0.07), 0.2, cos(a) * 0.06))
		b.on("bronze").tube(ear, 0.013, 6)
	b.on("wood").tube(
		PackedVector3Array(
			[
				at + Vector3(0.05, 0.2, 0.0),
				at + Vector3(0.15, 0.32, 0.08),
				at + Vector3(0.24, 0.4, 0.15)
			]
		),
		0.012,
		7
	)


func _seats(places: PackedFloat32Array) -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 52
	for side: float in [-1.0, 1.0]:
		b.on("oak").box(
			Vector3(minf(side * 0.8, side * HALF), 0.4, SEAT - 0.24),
			Vector3(maxf(side * 0.8, side * HALF), 0.47, SEAT + 0.2),
			0.016,
			true
		)
		for x: float in [1.0, 2.8, 4.5]:
			b.on("oak").box(
				Vector3(side * x - 0.05, 0, SEAT - 0.2),
				Vector3(side * x + 0.05, 0.41, SEAT + 0.16),
				0.01
			)
	# In the middle, his throne. He is not on it.
	for s: String in ["wood", "linen", "gold"]:
		b.on(s)
	var mid: float = places[places.size() / 2]
	b.move(
		Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(mid, 0.98, SEAT - 0.12)).scaled_local(
			Vector3(1.0, 1.0, 1.35)
		)
	)
	Props._throne(b, Vector2(1.0, 1.96))
	b.move(Transform3D.IDENTITY)
	return b


## Where hats go.
func _bench() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 53
	b.on("oak", Color(1.1, 1.0, 0.9)).box(
		BENCH + Vector3(-1.4, 0.43, -0.2), BENCH + Vector3(1.4, 0.5, 0.2), 0.014, true
	)
	for x: float in [-1.15, 1.15]:
		b.on("oak").box(
			BENCH + Vector3(x - 0.05, 0.0, -0.17),
			BENCH + Vector3(x + 0.05, 0.44, 0.17),
			0.012,
			true
		)
	return b


## The `i`th place for a hat.
static func hat_place(i: int) -> Vector3:
	return BENCH + Vector3(-1.2 + 0.3 * i, 0.5, 0.0)


func show_frame(dt: float) -> void:
	_t += dt
	_plip(dt)
	for i: int in _flames.size():
		var f: float = _t * 7.0 + _burn[i]
		_flames[i].light_energy = (
			_glow[i] * (1.0 + 0.13 * sin(f) * sin(f * 0.37 + 1.0) + 0.07 * sin(f * 2.3))
		)
