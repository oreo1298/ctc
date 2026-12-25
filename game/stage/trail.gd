# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Trail
extends MeshInstance3D
## What a shot drags through the air: a torn wisp behind a stone, flame that
## turns to smoke behind a firepot. Enough to follow it by, and no more.

const WAKE: Shader = preload("res://stage/shaders/wake.gdshader")
## Colour and amount. Anything that is not here stirs up only air.
const AIR: Dictionary[String, Color] = {
	"boulder": Color(0.8, 0.77, 0.7, 0.3),
	"scatter": Color(0.8, 0.77, 0.7, 0.3),
	"frost": Color(0.78, 0.92, 1.0, 0.62),
	"void": Color(0.34, 0.2, 0.5, 0.6),
}
const ONLY_AIR := Color(0.8, 0.8, 0.8, 0.2)

## Seconds until the air has forgotten it.
var _keep: float = 0.4
var _burns: bool = false
var _pts: PackedVector3Array = PackedVector3Array()
var _when: PackedFloat32Array = PackedFloat32Array()
var _t: float = 0.0
var _r: float = 0.4
var _lost: float = 0.0
var _im := ImmediateMesh.new()


func setup(radius: float, ammo: String) -> void:
	_r = radius
	_burns = ammo == "firepot"
	_keep = 0.8 if _burns else 0.62 if ammo in ["frost", "void"] else 0.4
	mesh = _im
	var m := ShaderMaterial.new()
	m.shader = WAKE
	m.set_shader_parameter("air", AIR.get(ammo, ONLY_AIR))
	m.set_shader_parameter("burning", 1.0 if _burns else 0.0)
	material_override = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-100, -50, -5), Vector3(300, 200, 10))


## False once there is nothing left to draw.
func follow(n: Node3D, dt: float) -> bool:
	_t += dt
	if n != null:
		if _pts.is_empty() or _pts[-1].distance_to(n.position) > 0.08:
			_pts.append(n.position)
			_when.append(_t)
	else:
		_lost += dt
	while not _when.is_empty() and _t - _when[0] > _keep:
		_when.remove_at(0)
		_pts.remove_at(0)
	_im.clear_surfaces()
	if _pts.size() >= 3:
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var c: int = _pts.size()
		for i: int in c:
			var d: Vector3 = (_pts[mini(i + 1, c - 1)] - _pts[maxi(i - 1, 0)]).normalized()
			var side := Vector3(-d.y, d.x, 0.0)
			var age: float = clampf((_t - _when[i]) / _keep, 0.0, 1.0)
			var wide: float = _r * (1.25 + 0.9 * age if _burns else 0.95 - 0.35 * age)
			# Smoke goes up.
			var at: Vector3 = _pts[i] + Vector3(0.0, 0.9 * age * age if _burns else 0.0, 0.0)
			for k: float in [1.0, -1.0]:
				var p: Vector3 = at + side * wide * k
				_im.surface_set_uv(Vector2(age, 0.5 + 0.5 * k))
				_im.surface_set_uv2(Vector2(p.x, p.y))
				_im.surface_add_vertex(p)
		_im.surface_end()
	return n != null or _lost < _keep
