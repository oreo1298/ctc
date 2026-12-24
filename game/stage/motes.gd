# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Motes
extends MultiMeshInstance3D
## Thousands of short-lived bits (dust, sparks, chips, feathers) that cost
## nothing per frame. Each is written once, at birth; the shader works out
## where it is from the show's clock. So slow motion, replays and film strips
## all show exactly the same dust.

var clock: float = 0.0

var _next: int = 0
var _size: int = 0
var _material: ShaderMaterial


func setup(shape_mesh: Mesh, shader: Shader, count: int) -> void:
	_size = count
	_material = ShaderMaterial.new()
	_material.shader = shader
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = shape_mesh
	mm.instance_count = count
	multimesh = mm
	clear()
	material_override = _material
	custom_aabb = AABB(Vector3(-200, -60, -200), Vector3(500, 260, 400))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Sweep up.
func clear() -> void:
	for i: int in _size:
		multimesh.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -900, 0)))
		multimesh.set_instance_custom_data(i, Color(-100.0, 0.01, 0.0, 0.0))


func tick(now: float) -> void:
	clock = now
	_material.set_shader_parameter(&"now", now)


func set_param(what: StringName, value: Variant) -> void:
	_material.set_shader_parameter(what, value)


## `size` goes from x to y over the mote's life. `air` = (drag, fall m/s²,
## floor height), `turn` = (spin, random, stretch).
func add(
	at: Vector3,
	vel: Vector3,
	life: float,
	size: Vector2,
	color: Color,
	air: Vector3,
	turn: Vector3,
	delay: float = 0.0
) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis(vel, air, turn), at))
	multimesh.set_instance_custom_data(_next, Color(clock + delay, life, size.x, size.y))
	multimesh.set_instance_color(_next, color)
	_next = (_next + 1) % _size
