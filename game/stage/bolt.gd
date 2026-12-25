# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Bolt
extends MeshInstance3D
## One stroke of lightning along a path, with what forks off it. It comes at
## once and goes slowly: nothing in this game flickers.

const LASTS: float = 0.75

var _left: float = LASTS
var _strong: float = 1.0
var _mat: ShaderMaterial


static func along(
	path: PackedVector3Array, wide: float, strong: float, seed_value: int, forks: int = 0
) -> Bolt:
	var b := Bolt.new()
	b._strong = strong
	var r := RandomNumberGenerator.new()
	r.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in path.size() - 1:
		var arm: PackedVector3Array = b._jag(path[i], path[i + 1], r)
		b._ribbon(st, arm, wide, 1.0, 1.0)
		for k: int in forks if i == 0 else 0:
			var j: int = r.randi_range(2, arm.size() - 3)
			var way: Vector3 = arm[j + 1] - arm[j - 1]
			way = way.normalized().rotated(Vector3(0, 0, 1), r.randf_range(-0.9, 0.9))
			var long: float = r.randf_range(2.0, 7.5)
			b._ribbon(st, b._jag(arm[j], arm[j] + way * long, r), wide * 0.5, 0.6, 0.0)
	b.mesh = st.commit()
	b._mat = ShaderMaterial.new()
	b._mat.shader = preload("res://stage/shaders/bolt.gdshader")
	b._mat.set_shader_parameter("power", strong)
	b._mat.render_priority = 6
	b.material_override = b._mat
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return b


## Halve it and push the middle aside, and again.
func _jag(a: Vector3, c: Vector3, r: RandomNumberGenerator) -> PackedVector3Array:
	var pts := PackedVector3Array([a, c])
	var push: float = minf(a.distance_to(c) * 0.09, 1.7)
	while a.distance_to(c) / (pts.size() - 1) > 0.42 and pts.size() < 200:
		var more := PackedVector3Array()
		for i: int in pts.size() - 1:
			var way: Vector3 = (pts[i + 1] - pts[i]).normalized()
			var side := Vector3(-way.y, way.x, 0.0)
			more.append(pts[i])
			more.append((pts[i] + pts[i + 1]) * 0.5 + side * r.randf_range(-push, push))
		more.append(c)
		pts = more
		push *= 0.52
	return pts


func _ribbon(st: SurfaceTool, pts: PackedVector3Array, wide: float, from: float, to: float) -> void:
	for i: int in pts.size() - 1:
		var way: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var side: Vector3 = Vector3(-way.y, way.x, 0.0) * wide * 0.5
		var t0: float = lerpf(from, to, i / float(pts.size() - 1))
		var t1: float = lerpf(from, to, (i + 1) / float(pts.size() - 1))
		# A little over each end, so that the corners close.
		var a: Vector3 = pts[i] - way * wide * 0.06
		var c: Vector3 = pts[i + 1] + way * wide * 0.06
		for q: Array in [
			[a - side, 0.0, t0],
			[c - side, 0.0, t1],
			[c + side, 1.0, t1],
			[a - side, 0.0, t0],
			[c + side, 1.0, t1],
			[a + side, 1.0, t0]
		]:
			st.set_color(Color(1, 1, 1, q[2]))
			st.set_uv(Vector2(q[1], 0.0))
			st.add_vertex(q[0])


## False once there is nothing left to see.
func fade(dt: float) -> bool:
	_left -= dt
	var k: float = clampf(_left / LASTS, 0.0, 1.0)
	_mat.set_shader_parameter("power", _strong * k * k)
	return _left > 0.0
