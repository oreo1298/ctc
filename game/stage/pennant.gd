# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Pennant
extends RefCounted
## Flags that fly in the castle's wind.


static func make(at: Vector3, size: Vector2, color: Color, forked: bool) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 14
	var ny: int = 6
	for i: int in nx + 1:
		var u: float = i / float(nx)
		for j: int in ny + 1:
			var v: float = j / float(ny)
			var half: float = lerpf(1.0, 0.55, u)
			var reach: float = u
			if forked:
				half = lerpf(1.0, 0.72, u)
				reach = u * (1.0 - 0.3 * smoothstep(0.35, 1.0, u) * (1.0 - absf(v * 2.0 - 1.0)))
			st.set_uv(Vector2(u, v))
			st.set_normal(Vector3(0, 0, 1))
			st.add_vertex(Vector3(reach * size.x, (0.5 - v) * size.y * half - size.y * 0.5, 0.0))
	for i: int in nx:
		for j: int in ny:
			var a: int = i * (ny + 1) + j
			for k: int in [a, a + ny + 1, a + 1, a + 1, a + ny + 1, a + ny + 2]:
				st.add_index(k)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/flag.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("weave", load("res://art/surfaces/cloth.webp"))
	mi.material_override = m
	mi.position = at
	mi.custom_aabb = AABB(
		Vector3(-size.x, -size.y * 1.5, -size.x), Vector3(size.x * 2.0, size.y * 2.5, size.x * 2.0)
	)
	return mi
