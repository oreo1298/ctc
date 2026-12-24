# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Trail
extends MeshInstance3D
## A painted speed line behind a shot.

const KEEP: float = 0.34

var _pts: PackedVector3Array = PackedVector3Array()
var _when: PackedFloat32Array = PackedFloat32Array()
var _t: float = 0.0
var _r: float = 0.4
var _lost: float = 0.0
var _im := ImmediateMesh.new()


func setup(radius: float, ammo: String) -> void:
	_r = radius
	mesh = _im
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.62, 0.25) if ammo == "firepot" else Color(1.0, 0.97, 0.88)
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
	while not _when.is_empty() and _t - _when[0] > KEEP:
		_when.remove_at(0)
		_pts.remove_at(0)
	_im.clear_surfaces()
	if _pts.size() >= 3:
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var c: int = _pts.size()
		for i: int in c:
			var d: Vector3 = (_pts[mini(i + 1, c - 1)] - _pts[maxi(i - 1, 0)]).normalized()
			var side := Vector3(-d.y, d.x, 0.0)
			var k: float = 1.0 - (_t - _when[i]) / KEEP
			_im.surface_set_color(Color(1, 1, 1, 0.42 * k * k))
			_im.surface_add_vertex(_pts[i] + side * _r * 0.82 * k)
			_im.surface_set_color(Color(1, 1, 1, 0.42 * k * k))
			_im.surface_add_vertex(_pts[i] - side * _r * 0.82 * k)
		_im.surface_end()
	return n != null or _lost < KEEP
