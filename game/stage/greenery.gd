# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Greenery
extends RefCounted
## Grass, flowers and trees as real geometry: no cut-out cards, so nothing
## shimmers and everything takes light like felt and wool.

static var _cache: Dictionary = {}


static func _material(two_tone: Color, base: Color, sway: float, fuzz: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/leaf.gdshader")
	m.set_shader_parameter("shade", two_tone)
	m.set_shader_parameter("lit", base)
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("backlit", fuzz)
	return m


static func tuft(look: Dictionary) -> Mesh:
	var key: String = "tuft" + str(look["grass"])
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i: int in 9:
		var a: float = rng.randf() * TAU
		var root := Vector3(cos(a), 0.0, sin(a)) * rng.randf() * 0.09
		var lean := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.04, 0.17)
		var h: float = rng.randf_range(0.16, 0.36)
		var side := Vector3(-sin(a), 0.0, cos(a)).rotated(Vector3.UP, rng.randf() * 1.5) * 0.013
		var n := Vector3(lean.x * 1.5, 1.0, lean.z * 1.5).normalized()
		var mid: Vector3 = root + lean * 0.4 + Vector3(0, h * 0.55, 0)
		var tip: Vector3 = root + lean + Vector3(0, h, 0)
		for tri: Array in [
			[root - side, root + side, mid + side * 0.8],
			[root - side, mid + side * 0.8, mid - side * 0.8],
			[mid - side * 0.8, mid + side * 0.8, tip]
		]:
			for v: Vector3 in tri:
				st.set_normal(n)
				st.set_uv(Vector2(0.0, v.y / 0.36))
				st.set_color(Color(1, 1, 1, v.y / 0.36))
				st.add_vertex(v)
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(
		0, _material(Units.color(look["grass_dark"]), Units.color(look["grass_light"]), 0.05, 0.45)
	)
	_cache[key] = mesh
	return mesh


static func flower(look: Dictionary, petal: Color) -> Mesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h: float = 0.3
	for v: Vector3 in [Vector3(-0.008, 0, 0), Vector3(0.008, 0, 0), Vector3(0.0, h, 0.0)]:
		st.set_normal(Vector3(0, 0.6, 0.8))
		st.set_uv(Vector2(0, 0.3))
		st.set_color(Color(1, 1, 1, v.y / h * 0.6))
		st.add_vertex(v)
	for i: int in 6:
		var a: float = TAU * i / 6.0
		var dir := Vector3(cos(a), 0.35, sin(a))
		var s := Vector3(-sin(a), 0.0, cos(a)) * 0.024
		var c := Vector3(0, h, 0)
		for v: Vector3 in [
			c, c + dir * 0.05 - s, c + dir * 0.075, c, c + dir * 0.075, c + dir * 0.05 + s
		]:
			st.set_normal(Vector3(dir.x * 0.4, 1.0, dir.z * 0.4 + 0.3).normalized())
			st.set_uv(Vector2(1.0, 1.0))
			st.set_color(Color(1, 1, 1, 0.65))
			st.add_vertex(v)
	var mesh: ArrayMesh = st.commit()
	var m: ShaderMaterial = _material(
		Units.color(look["grass_dark"]), Units.color(look["grass_light"]), 0.05, 0.4
	)
	m.set_shader_parameter("petal", petal)
	mesh.surface_set_material(0, m)
	return mesh


## kind 0-2: round trees; 3: a poplar.
static func tree(look: Dictionary, kind: int) -> Mesh:
	var key: String = "tree%d%s" % [kind, look["leaf"]]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + kind
	var trunk := MeshKit.new()
	var tall: float = [2.0, 1.5, 2.6, 0.9][kind]
	var rings := PackedVector2Array(
		[
			Vector2(0.34, 0.0),
			Vector2(0.2, 0.3),
			Vector2(0.15, tall * 0.7),
			Vector2(0.09, tall + 1.1)
		]
	)
	trunk.lathe(rings, Vector3.ZERO, 8)
	for i: int in 3 if kind < 3 else 0:
		var a: float = TAU * i / 3.0 + rng.randf()
		trunk.xf = Transform3D(
			Basis(Vector3.UP, a) * Basis(Vector3(0, 0, 1), 0.75), Vector3(0, tall * 0.75, 0)
		)
		trunk.lathe(PackedVector2Array([Vector2(0.09, 0.0), Vector2(0.05, 1.3)]), Vector3.ZERO, 6)
	trunk.xf = Transform3D.IDENTITY
	var mesh: ArrayMesh = trunk.commit(Forge.material("bark"))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blobs: Array[Vector4] = []
	if kind == 3:
		for i: int in 6:
			var t: float = i / 5.0
			blobs.append(
				Vector4(0.0, 1.2 + t * 4.6, 0.0, 0.92 * sin(PI * lerpf(0.28, 0.93, t)) + 0.12)
			)
	else:
		blobs.append(Vector4(0.0, tall + 1.2, 0.0, 1.35))
		for i: int in 7:
			var a: float = TAU * i / 7.0 + rng.randf() * 0.5
			var up: float = rng.randf_range(-0.35, 0.95)
			blobs.append(
				Vector4(cos(a) * 1.15, tall + 1.1 + up, sin(a) * 1.15, rng.randf_range(0.65, 1.0))
			)
	var center := Vector3(0, tall + 1.0, 0)
	for b: Vector4 in blobs:
		var c := Vector3(b.x, b.y, b.z)
		_ball(st, c, b.w * 0.86)
		var leaves: int = int(150.0 * b.w * b.w) + 30
		for i: int in leaves:
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var p: Vector3 = c + d * b.w * rng.randf_range(0.86, 1.08)
			var inside: bool = false
			for o: Vector4 in blobs:
				if o != b and p.distance_to(Vector3(o.x, o.y, o.z)) < o.w * 0.8:
					inside = true
			if inside:
				continue
			var n: Vector3 = (d + (p - center).normalized() * 0.6).normalized()
			var t: Vector3 = d.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
			t = (t + d * rng.randf_range(-0.2, 0.7) + Vector3(0, -0.25, 0)).normalized()
			var s: Vector3 = d.cross(t).normalized() * rng.randf_range(0.06, 0.1)
			var l: float = rng.randf_range(0.18, 0.3)
			var shade: float = clampf(
				(p.y - b.y) / b.w * 0.35 + 0.6 + rng.randf_range(-0.16, 0.16), 0.0, 1.0
			)
			for v: Vector3 in [
				p - t * l * 0.5, p + s, p + t * l * 0.5, p - t * l * 0.5, p + t * l * 0.5, p - s
			]:
				st.set_normal(n)
				st.set_uv(Vector2(0.0, shade))
				st.set_color(Color(1, 1, 1, clampf(p.y * 0.12, 0.0, 1.0)))
				st.add_vertex(v)
	st.commit(mesh)
	mesh.surface_set_material(
		1, _material(Units.color(look["leaf_dark"]), Units.color(look["leaf"]), 0.035, 0.35)
	)
	_cache[key] = mesh
	return mesh


## A dead tree: crooked limbs that fork until they are twigs.
static func bare_tree(kind: int) -> Mesh:
	var key: String = "bare%d%s" % [kind, Data.look_id]
	if _cache.has(key):
		return _cache[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + kind * 7
	var kit := MeshKit.new()
	kit.turn_uv = true
	var girth: float = [0.27, 0.21, 0.33, 0.16][kind]
	_limb(
		kit, rng, Vector3(0, -0.2, 0), Vector3(0.05, 1.0, 0.0), girth, [2.3, 1.7, 2.6, 2.0][kind], 0
	)
	var mesh: ArrayMesh = kit.commit(Forge.material("bark"))
	_cache[key] = mesh
	return mesh


static func _limb(
	kit: MeshKit,
	rng: RandomNumberGenerator,
	from: Vector3,
	dir: Vector3,
	girth: float,
	length: float,
	depth: int
) -> void:
	var path := PackedVector3Array([from])
	var d: Vector3 = dir.normalized()
	var at: Vector3 = from
	var bends: int = 3 if depth < 2 else 2
	for i: int in bends:
		d = (
			(
				d
				+ (
					Vector3(rng.randfn(), rng.randfn() * 0.4 + 0.12, rng.randfn())
					* (0.13 + 0.05 * depth)
				)
			)
			. normalized()
		)
		at += d * length / bends
		path.append(at)
	kit.rnd = rng.randf()
	kit.tube(path, girth, maxi(3, 7 - depth), 0.62)
	if depth >= 5:
		return
	var forks: int = 3 if depth in [0, 2] else 2
	for i: int in forks:
		var side: Vector3 = d.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
		var out: Vector3 = (d + side * rng.randf_range(0.5, 1.05)).normalized()
		var on: Vector3 = at if i < 2 else path[path.size() - 2]
		_limb(kit, rng, on, out, girth * 0.6, length * rng.randf_range(0.62, 0.82), depth + 1)


## The dark inside of a canopy.
static func _ball(st: SurfaceTool, c: Vector3, r: float) -> void:
	var rows: int = 5
	var cols: int = 9
	for i: int in rows:
		for j: int in cols:
			var q: Array[Vector3] = []
			for o: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a: float = PI * (i + o.x) / rows
				var b: float = TAU * (j + o.y) / cols
				q.append(Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)))
			for v: Vector3 in [q[0], q[1], q[2], q[0], q[2], q[3]]:
				st.set_normal(v)
				st.set_uv(Vector2(0.0, 0.12 + 0.25 * maxf(0.0, v.y)))
				st.set_color(Color(1, 1, 1, clampf(c.y * 0.12, 0.0, 1.0)))
				st.add_vertex(c + v * r)
