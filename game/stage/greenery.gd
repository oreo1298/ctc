# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Greenery
extends RefCounted
## Grass and dead trees as real geometry: no cut-out cards, so nothing
## shimmers.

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
