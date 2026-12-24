# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Fenland
extends RefCounted
## The country round Mirefen: as much water as land, willows that have been
## cut back every winter since anybody can remember, and lanterns out on the
## pools for people who are expected (docs/DESIGN.md §2.2).

## Height of the water that stands about behind everything, metres.
const POOLS: float = -0.34
const LAMP := Color(1.0, 0.62, 0.28)
const REED := Color(0.62, 0.53, 0.36)

static var _cache: Dictionary = {}


static func raise(land: Diorama) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(land.castle.id + "fen")
	_pools(land)
	_reeds(land, r)
	var b := Bundle.new()
	b.rng.seed = r.seed + 1
	_far_off(land, b, r)
	_lanterns(land, b, r)
	land.add_child(b.instance())
	_mist(land, r)
	_wisps(land, r)


## Flat, and then flatter: how the land lies out there.
static func lie(land: Diorama, x: float, z: float) -> float:
	var far: float = smoothstep(3.6, 12.0, -z)
	var y: float = (land.rough(x * 1.6, z * 2.4) - 0.02) * 1.7 * far
	y += land.fine(x * 0.8, z * 0.8) * 0.3 * far
	# The dyke that keeps the sea off, when it is in the mood.
	y += smoothstep(92.0, 104.0, -z) * (3.0 + 1.6 * land.rough(x * 0.3, 7.0))
	return y


static func _pools(land: Diorama) -> void:
	var kit := MeshKit.new()
	kit.quad(
		Vector3(-190, POOLS, -4.2),
		Vector3(240, POOLS, -4.2),
		Vector3(240, POOLS, -104),
		Vector3(-190, POOLS, -104)
	)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit(land.water_material())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(mi)


# --------------------------------------------------------------- growing ---
## A stand of reeds with last year's bulrushes in it.
static func reeds(look: Dictionary, kind: int) -> Mesh:
	var key: String = "reeds%d" % kind
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 + kind
	for i: int in 15:
		var a: float = rng.randf() * TAU
		var root := Vector3(cos(a), 0.0, sin(a)) * sqrt(rng.randf()) * 0.4
		var tall: float = rng.randf_range(1.1, 1.9)
		var lean := Vector3(rng.randfn() * 0.1 + 0.05, 0.0, rng.randfn() * 0.1)
		var side := Vector3(cos(a * 3.0), 0.0, sin(a * 3.0)) * 0.014
		_stem(st, root, lean, tall, side)
		if kind == 0 and i % 4 == 0:
			_bulrush(st, root + lean * 0.9 + Vector3(0, tall * 0.86, 0))
		elif kind > 0 or i % 4 == 1:
			_plume(st, rng, root + lean + Vector3(0, tall, 0), lean)
		# Leaves, folded over by the wind.
		for l: int in 2:
			var up: float = rng.randf_range(0.3, 0.75)
			var at: Vector3 = root + lean * up * up + Vector3(0, tall * up, 0)
			var out := Vector3(cos(a + l * 2.6), 0.0, sin(a + l * 2.6)) * rng.randf_range(0.2, 0.42)
			var wide := Vector3(-out.z, 0.0, out.x).normalized() * 0.016
			var bend: Vector3 = at + out * 0.6 + Vector3(0, 0.17, 0)
			var tip: Vector3 = at + out + Vector3(0, -0.04, 0)
			for tri: Array in [
				[at - wide, at + wide, bend + wide],
				[at - wide, bend + wide, bend - wide],
				[bend - wide, bend + wide, tip]
			]:
				_leaf(st, tri, 0.62, up)
	var mesh: ArrayMesh = st.commit()
	var m: ShaderMaterial = Greenery.material(
		Units.color(look["grass_dark"]) * 0.9, REED, 0.12, 0.3
	)
	m.set_shader_parameter("petal", Color(0.2, 0.11, 0.06))
	mesh.surface_set_material(0, m)
	_cache[key] = mesh
	return mesh


static func _leaf(
	st: SurfaceTool, tri: Array, shade: float, swing: float, petal: float = 0.0
) -> void:
	for v: Vector3 in tri:
		st.set_normal(Vector3(0.0, 0.8, 0.6))
		st.set_uv(Vector2(petal, shade))
		st.set_color(Color(1, 1, 1, swing))
		st.add_vertex(v)


static func _stem(
	st: SurfaceTool, root: Vector3, lean: Vector3, tall: float, side: Vector3
) -> void:
	var steps: int = 3
	for k: int in steps:
		var a: float = k / float(steps)
		var c: float = (k + 1) / float(steps)
		var p: Vector3 = root + lean * a * a + Vector3(0, tall * a, 0)
		var q: Vector3 = root + lean * c * c + Vector3(0, tall * c, 0)
		_leaf(st, [p - side, p + side, q + side * 0.8], 0.25 + 0.5 * a, a)
		_leaf(st, [p - side, q + side * 0.8, q - side * 0.8], 0.25 + 0.5 * a, a)


static func _bulrush(st: SurfaceTool, at: Vector3) -> void:
	for k: int in 6:
		var a: float = TAU * k / 6.0
		var c: float = TAU * (k + 1) / 6.0
		var p := Vector3(cos(a), 0.0, sin(a)) * 0.032
		var q := Vector3(cos(c), 0.0, sin(c)) * 0.032
		var up := Vector3(0, 0.2, 0)
		_leaf(st, [at + p, at + q, at + q + up], 0.4, 0.9, 1.0)
		_leaf(st, [at + p, at + q + up, at + p + up], 0.4, 0.9, 1.0)
		_leaf(st, [at + p + up, at + q + up, at + up * 1.12], 0.4, 0.9, 1.0)


static func _plume(st: SurfaceTool, rng: RandomNumberGenerator, at: Vector3, lean: Vector3) -> void:
	for k: int in 7:
		var up: float = k * 0.035
		var out: Vector3 = lean * 0.6 + Vector3(rng.randfn(), 0.4, rng.randfn()) * 0.05
		var p: Vector3 = at + Vector3(0, up - 0.12, 0)
		var w := Vector3(0.018, 0, 0.01)
		_leaf(st, [p - w, p + w, p + out + Vector3(0, 0.09, 0)], 1.0, 1.0)


static func _reeds(land: Diorama, r: RandomNumberGenerator) -> void:
	var share: float = [0.4, 0.7, 1.0][land.tier]
	var b: Rect2 = land.castle.bounds
	for kind: int in 2:
		var xf: Array[Transform3D] = []
		var tints := PackedColorArray()
		for i: int in int(5200 * share):
			var z: float = -lerpf(3.2, 74.0, pow(r.randf(), 1.7))
			var spread: float = 34.0 - z * 0.7
			var x: float = 24.0 + r.randf_range(-spread, spread)
			var y: float = land.height(x, z)
			# They like to have their feet wet, and only just.
			if absf(y - POOLS - 0.02) > 0.16 or land.rough(x * 4.0, z * 4.0) < -0.12:
				continue
			if z > -7.0 and x > b.position.x - 2.0 and x < b.end.x + 2.0:
				continue
			_stand(xf, tints, r, Vector3(x, y - 0.05, z), 1.0)
		for w: Dictionary in land.castle.water:
			# Both banks, and out of the way of the shot.
			for side: float in [-1.0, 1.0]:
				var edge: float = w["x0"] if side < 0.0 else w["x1"]
				for i: int in int(26 * share):
					var x: float = edge + side * r.randf_range(-0.7, 1.1)
					var z: float = r.randf_range(-3.4, Diorama.FACE - 0.2)
					var y: float = land.castle.ground_y(x)
					if y > float(w["y"]) + 0.5 or y < float(w["y"]) - 0.75:
						continue
					_stand(xf, tints, r, Vector3(x, y - 0.05, z), 0.72)
		land.scatter(reeds(Data.stage["land"], kind), xf, tints)


static func _stand(
	xf: Array[Transform3D], tints: PackedColorArray, r: RandomNumberGenerator, at: Vector3, s: float
) -> void:
	var size: float = s * r.randf_range(0.7, 1.25)
	var turned := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * size)
	xf.append(Transform3D(turned, at))
	var v: float = r.randf_range(0.62, 1.1)
	tints.append(Color(v, v * 0.96, v * 0.88, r.randf()))


## A willow that is cut back to a fist every few winters, and takes it out on
## the sky.
static func pollard(kind: int) -> Mesh:
	var key: String = "pollard%d%s" % [kind, Data.look_id]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + kind * 17
	var kit := MeshKit.new()
	kit.turn_uv = true
	var tall: float = [2.7, 2.1, 3.2, 2.5][kind]
	var girth: float = [0.42, 0.5, 0.38, 0.46][kind]
	var lean: float = [0.25, -0.45, 0.1, 0.7][kind]
	kit.tube(
		PackedVector3Array(
			[
				Vector3(-lean * 0.1, -0.4, 0),
				Vector3(0, tall * 0.35, 0.05),
				Vector3(lean * 0.5, tall * 0.75, -0.04),
				Vector3(lean, tall, 0)
			]
		),
		girth,
		9,
		0.86
	)
	var top := Vector3(lean, tall + 0.05, 0)
	for k: int in 7:
		var a: float = k * 2.4
		kit.rnd = rng.randf()
		kit.lump(
			(
				top
				+ Vector3(cos(a) * girth * 0.75, rng.randf_range(-0.2, 0.25), sin(a) * girth * 0.75)
			),
			Vector3.ONE * girth * rng.randf_range(0.45, 0.8),
			8
		)
	kit.lump(top, Vector3(girth * 1.25, girth * 0.9, girth * 1.2), 10)
	var rods: int = 34
	for i: int in rods:
		var a: float = i * 2.399 + rng.randf() * 0.5
		var out: float = sqrt((i + 0.5) / rods)
		var dir := Vector3(cos(a) * out * 0.85, 1.15 - out * 0.55, sin(a) * out * 0.85).normalized()
		var from: Vector3 = top + dir * girth * 0.8
		var l: float = rng.randf_range(1.2, 2.3) * (1.1 - out * 0.3)
		kit.rnd = rng.randf()
		kit.tube(
			PackedVector3Array(
				[
					from,
					from + dir * l * 0.5 + Vector3(rng.randfn(), 0.0, rng.randfn()) * 0.05,
					from + dir * l + Vector3(rng.randfn(), 0.6, rng.randfn()) * 0.12
				]
			),
			rng.randf_range(0.018, 0.034),
			4,
			0.35
		)
	var mesh: ArrayMesh = kit.commit(Forge.material("bark"))
	_cache[key] = mesh
	return mesh


# -------------------------------------------------------------- far away ---
static func _far_off(land: Diorama, b: Bundle, r: RandomNumberGenerator) -> void:
	var mid: float = land.castle.bounds.get_center().x
	var side: float = 1.0 if r.randf() < 0.5 else -1.0
	_mill(b, _on(land, mid + side * r.randf_range(24.0, 30.0), -46.0), r.randf() * 0.7, 1.0)
	_mill(b, _on(land, mid - side * r.randf_range(52.0, 60.0), -78.0), r.randf() * 0.7, 1.15)
	_steeple(b, _on(land, mid - side * r.randf_range(26.0, 33.0), -58.0) + Vector3(0, -2.6, 0))
	for i: int in 5:
		var x: float = r.randf_range(-12.0, 62.0)
		var z: float = r.randf_range(-24.0, -10.0)
		if land.height(x, z) < POOLS - 0.12:
			_punt(b, Vector3(x, POOLS, z), r.randf_range(-0.6, 0.6))
	# A fence that somebody put up in a dry year.
	var x0: float = r.randf_range(-9.0, -4.0)
	for i: int in 13:
		var at := Vector3(x0 + i * 1.9, 0.0, -13.0 - i * 0.55)
		at.y = land.height(at.x, at.z) - 0.3
		var up := Vector3(r.randfn() * 0.13, 1.0, r.randfn() * 0.1).normalized()
		var k: MeshKit = b.on("oak", Color(0.62, 0.6, 0.58), 0.12)
		k.turn_uv = true
		k.tube(PackedVector3Array([at, at + up * r.randf_range(0.9, 1.5)]), 0.07, 6, 0.85)


static func _on(land: Diorama, x: float, z: float) -> Vector3:
	return Vector3(x, maxf(land.height(x, z), POOLS), z)


static func _mill(b: Bundle, at: Vector3, turn: float, size: float) -> void:
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), at)
	var body: MeshKit = b.on("bark", Color(0.5, 0.48, 0.46), 0.0)
	body.xf = xf
	body.lathe(
		PackedVector2Array(
			[Vector2(2.7, -1.0), Vector2(2.5, 1.2), Vector2(1.65, 8.0), Vector2(1.9, 8.1)]
		),
		Vector3.ZERO,
		8
	)
	var cap: MeshKit = b.on("thatch", Color(0.42, 0.4, 0.36), 0.0)
	cap.xf = xf
	cap.lathe(
		PackedVector2Array(
			[Vector2(1.95, 8.0), Vector2(1.8, 8.9), Vector2(1.0, 9.8), Vector2(0.0, 10.1)]
		),
		Vector3.ZERO,
		10
	)
	var oak: MeshKit = b.on("oak", Color(0.5, 0.48, 0.46), 0.0)
	oak.xf = xf
	for k: int in 4:
		var a: float = turn + k * PI * 0.5
		var d := Vector3(cos(a), sin(a), 0.0)
		var n := Vector3(-d.y, d.x, 0.0)
		var hub := Vector3(0.0, 8.7, 2.3)
		oak.tube(PackedVector3Array([hub, hub + d * 6.4]), 0.09, 5, 0.6)
		for i: int in 9:
			var p: Vector3 = hub + d * (1.3 + i * 0.62)
			oak.tube(PackedVector3Array([p, p + n * 1.15]), 0.03, 4)
		oak.tube(PackedVector3Array([hub + d * 1.3 + n * 1.15, hub + d * 6.3 + n * 1.15]), 0.035, 4)
	b.move(Transform3D.IDENTITY)


## The church went down in the time of somebody's great-aunt. They still ring
## it. Nobody has asked who.
static func _steeple(b: Bundle, at: Vector3) -> void:
	var xf := Transform3D(Basis(Vector3(0, 0, 1), 0.13), at)
	var k: MeshKit = b.on("brick", Color(0.62, 0.6, 0.58), 0.0)
	k.xf = xf
	k.box(Vector3(-2.0, -1.0, -2.0), Vector3(2.0, 6.4, 2.0), 0.08)
	k = b.on("stone", Color(0.6, 0.6, 0.6), 0.05)
	k.xf = xf
	k.box(Vector3(-2.2, 6.4, -2.2), Vector3(2.2, 6.8, 2.2), 0.08)
	k = b.on("cinder", Color.WHITE, 0.0)
	k.xf = xf
	for x: float in [-0.8, 0.8]:
		k.box(Vector3(x - 0.42, 3.6, 1.96), Vector3(x + 0.42, 5.7, 2.03), 0.02)
	k = b.on("slate", Color(0.55, 0.55, 0.58), 0.0)
	k.xf = xf
	k.lathe(
		PackedVector2Array([Vector2(2.5, 6.8), Vector2(0.9, 9.2), Vector2(0.0, 14.5)]),
		Vector3.ZERO,
		8
	)
	k = b.on("gold", Color(0.5, 0.5, 0.5), 0.0)
	k.xf = xf
	k.box(Vector3(-0.04, 14.3, -0.04), Vector3(0.04, 15.6, 0.04), 0.0)
	k.box(Vector3(-0.45, 15.0, -0.04), Vector3(0.45, 15.1, 0.04), 0.0)
	b.move(Transform3D.IDENTITY)


## Flat-bottomed, like everybody's hopes.
static func _punt(b: Bundle, at: Vector3, turn: float) -> void:
	var k: MeshKit = b.on("oak", Color(0.5, 0.47, 0.44), 0.08)
	k.xf = Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3(1, 0, 0), 0.03), at)
	var side := PackedVector2Array(
		[
			Vector2(-1.9, 0.3),
			Vector2(-1.35, -0.12),
			Vector2(1.35, -0.12),
			Vector2(1.9, 0.3),
			Vector2(1.8, 0.34),
			Vector2(-1.8, 0.34)
		]
	)
	k.slab(side, 0.42, 0.48, 0.01, true)
	k.slab(side, -0.48, -0.42, 0.01, true)
	k.box(Vector3(-1.4, -0.12, -0.45), Vector3(1.4, -0.06, 0.45), 0.0)
	for x: float in [-0.7, 0.8]:
		k.box(Vector3(x - 0.12, 0.2, -0.45), Vector3(x + 0.12, 0.24, 0.45), 0.01)
	b.move(Transform3D.IDENTITY)


# --------------------------------------------------------------- lanterns ---
static func _lanterns(land: Diorama, b: Bundle, r: RandomNumberGenerator) -> void:
	var glints: Array[Vector3] = []
	var lit: int = 0
	var want: int = [4, 7, 10][land.tier]
	for i: int in 220:
		if glints.size() >= want:
			break
		var z: float = -lerpf(5.5, 42.0, pow(r.randf(), 1.4))
		var x: float = 22.0 + r.randf_range(-30.0 + z * 0.3, 32.0 - z * 0.3)
		var y: float = land.height(x, z)
		if y > POOLS + 0.02 or y < POOLS - 1.6:
			continue
		var near: bool = false
		for g: Vector3 in glints:
			near = near or Vector2(g.x - x, (g.z - z) * 1.4).length() < 6.5
		if near:
			continue
		var tall: float = r.randf_range(1.5, 2.3)
		lantern_post(b, Vector3(x, y - 0.3, z), tall + POOLS - y + 0.3, r.randf_range(-0.09, 0.09))
		glints.append(Vector3(x, POOLS + 0.015, z))
		if lit < [0, 3, 6][land.tier]:
			lit += 1
			var l := OmniLight3D.new()
			l.position = Vector3(x + 0.35, POOLS + tall - 0.1, z + 0.4)
			l.light_color = LAMP
			l.light_energy = 0.9
			l.omni_range = 6.5
			l.omni_attenuation = 1.5
			land.add_child(l)
	for g: Vector3 in glints:
		_glint(land, g, 1.0)


## A post in the water with a light on its one arm.
static func lantern_post(b: Bundle, foot: Vector3, tall: float, lean: float) -> void:
	var xf := Transform3D(Basis(Vector3(0, 0, 1), lean), foot)
	var k: MeshKit = b.place("oak", xf, Color(0.55, 0.52, 0.5))
	k.turn_uv = true
	k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, tall + 0.25, 0)]), 0.075, 7, 0.8)
	k.tube(PackedVector3Array([Vector3(0, tall, 0), Vector3(0.42, tall + 0.08, 0)]), 0.035, 6)
	k.tube(
		PackedVector3Array([Vector3(0, tall - 0.34, 0), Vector3(0.26, tall + 0.03, 0)]), 0.025, 5
	)
	lamp(b, xf * Transform3D(Basis.IDENTITY, Vector3(0.37, tall + 0.04, 0)), 1.0)
	b.move(Transform3D.IDENTITY)


## A horn lantern hanging from `at`, about 40 cm of it.
static func lamp(b: Bundle, at: Transform3D, size: float) -> void:
	var xf: Transform3D = at * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3.ZERO)
	var k: MeshKit = b.place("iron", xf)
	k.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -0.1, 0)]), 0.012, 5)
	k.lathe(
		PackedVector2Array([Vector2(0.13, -0.17), Vector2(0.04, -0.09), Vector2(0.0, -0.08)]),
		Vector3.ZERO,
		8
	)
	k.lathe(
		PackedVector2Array([Vector2(0.0, -0.44), Vector2(0.11, -0.44), Vector2(0.115, -0.41)]),
		Vector3.ZERO,
		8
	)
	for i: int in 4:
		var a: float = PI * 0.25 + i * PI * 0.5
		var p := Vector3(cos(a) * 0.1, 0.0, sin(a) * 0.1)
		k.tube(PackedVector3Array([p + Vector3(0, -0.42, 0), p + Vector3(0, -0.16, 0)]), 0.009, 4)
	b.place("lamplight", xf).lathe(
		PackedVector2Array(
			[Vector2(0.0, -0.41), Vector2(0.075, -0.4), Vector2(0.075, -0.18), Vector2(0.0, -0.17)]
		),
		Vector3.ZERO,
		8
	)


## The light again, upside down and unable to keep still.
static func _glint(land: Diorama, at: Vector3, size: float) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.1, 7.5) * size
	quad.orientation = PlaneMesh.FACE_Y
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/glint.gdshader")
	m.set_shader_parameter("color", LAMP)
	quad.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position = at + Vector3(0.35, 0.0, 3.2 * size)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(mi)


# ------------------------------------------------------------------- air ---
static func _mist(land: Diorama, r: RandomNumberGenerator) -> void:
	var rows: Array[Vector3] = [
		# z, height of the bank, how thick
		Vector3(-5.2, 1.5, 0.2),
		Vector3(-9.0, 2.0, 0.3),
		Vector3(-15.0, 2.6, 0.36),
		Vector3(-23.0, 3.4, 0.4),
		Vector3(-34.0, 4.6, 0.46),
		Vector3(-50.0, 6.5, 0.5),
		Vector3(-70.0, 9.0, 0.55),
	]
	if land.tier == StageLight.Tier.LOW:
		rows = [rows[1], rows[3], rows[5]]
	for v: Vector3 in rows:
		_bank(land, Vector3(24.0, POOLS + v.y * 0.42, v.x), Vector2(210.0 - v.x * 3.0, v.y), v.z, r)
	# The field below the cut is full to the brim with it.
	for z: float in [4.0, 7.5, 12.0]:
		_bank(land, Vector3(24.0, land.meadow_y + 0.9, z), Vector2(190.0, 3.4), 0.42, r)


static func _bank(
	land: Diorama, at: Vector3, size: Vector2, thick: float, r: RandomNumberGenerator
) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/mist.gdshader")
	m.set_shader_parameter("color", Units.color(Data.stage["light"]["haze"]).lightened(0.16))
	m.set_shader_parameter("thick", thick)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("seed", r.randf() * 60.0)
	m.set_shader_parameter("drift", r.randf_range(0.12, 0.3))
	quad.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(mi)


## Will-o'-the-wisps. They are paid by the hour.
static func _wisps(land: Diorama, r: RandomNumberGenerator) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/wisp.gdshader")
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = [26, 60, 90][land.tier]
	for i: int in mm.instance_count:
		var z: float = -r.randf_range(4.5, 34.0) if i % 5 > 0 else r.randf_range(2.6, 9.0)
		var y: float = r.randf_range(0.1, 2.2) if z < 0.0 else r.randf_range(-4.0, -2.2)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-20, 74), y, z)))
		mm.set_instance_custom_data(
			i, Color(r.randf(), r.randf_range(0.5, 1.3), r.randf(), r.randf_range(0.6, 1.3))
		)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(180, 60, 100))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(mi)
