# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name BeamView
extends Node3D
## The light a mirror throws, and the spot where it lands.

## Where our engine stands, in case it ends up standing in the light.
var engine_x: float = 0.0
var _shaft: MeshInstance3D
var _mat: ShaderMaterial
var _spot: OmniLight3D
var _from: Vector2
var _to: Vector2
var _want_from: Vector2
var _want_to: Vector2
var _on: float = 0.0
var _goal: float = 0.0
var _heat: float = 0.0
var _camp: bool = false


func _init() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://stage/shaders/beam.gdshader")
	_shaft = MeshInstance3D.new()
	_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shaft.material_override = _mat
	add_child(_shaft)
	_spot = OmniLight3D.new()
	_spot.light_color = Color(1.0, 0.82, 0.5)
	_spot.omni_range = 5.0
	_spot.omni_attenuation = 1.4
	add_child(_spot)


func on_event(e: Dictionary) -> void:
	_goal = 1.0 if bool(e["on"]) else 0.0
	if _goal == 0.0:
		return
	_want_from = e["p"]
	_camp = bool(e.get("camp", false))
	var to: Vector2 = e["q"]
	if to.distance_to(_want_to) > 2.5:
		_heat = 0.0
	_want_to = to
	if _on <= 0.0:
		_from = _want_from
		_to = _want_to


## Whether it is out, so that it can be heard.
func shining() -> bool:
	return _goal > 0.0


## Returns where it scorches something, or INF.
func show_frame(dt: float) -> Vector3:
	_on = move_toward(_on, _goal, dt * 2.5)
	visible = _on > 0.0
	if not visible:
		return Vector3.INF
	var k: float = 1.0 - exp(-dt * 16.0)
	_from = _from.lerp(_want_from, k)
	_to = _to.lerp(_want_to, k)
	_heat += dt
	var d: Vector2 = _to - _from
	var long: float = maxf(0.1, d.length())
	var n: Vector2 = d.orthogonal().normalized()
	# Gathered at the far end: it is a burning glass.
	var a: Vector2 = n * 1.25
	var b: Vector2 = n * lerpf(1.1, 0.34, clampf(long / 30.0, 0.0, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 12
	for i: int in cols + 1:
		var t: float = i / float(cols)
		var c: Vector2 = _from.lerp(_to, t)
		var w: Vector2 = a.lerp(b, t)
		st.set_uv(Vector2(t, 0.0))
		st.add_vertex(Vector3(c.x + w.x, c.y + w.y, 0.9))
		st.set_uv(Vector2(t, 1.0))
		st.add_vertex(Vector3(c.x - w.x, c.y - w.y, 0.9))
	for i: int in cols:
		for j: int in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + j)
	_shaft.mesh = st.commit()
	_mat.set_shader_parameter("metres", long)
	_mat.set_shader_parameter("strength", _on * (0.8 + 0.1 * sin(_heat * 3.1)))
	var lands: bool = long < 85.0
	_spot.visible = lands or _camp
	_spot.position = Vector3(_to.x, _to.y, 1.3)
	_spot.light_energy = _on * (2.4 + 0.5 * sin(_heat * 17.0))
	_spot.omni_range = 5.0
	if _camp:
		# It goes on past the engine, but the engine is what it is for.
		var t: float = clampf(inverse_lerp(_from.x, _to.x, engine_x), 0.0, 1.0)
		_spot.position = Vector3(engine_x + 1.5, maxf(1.5, lerpf(_from.y, _to.y, t)), 3.0)
		_spot.light_energy = _on * (7.0 + 1.6 * sin(_heat * 5.3) + 0.8 * sin(_heat * 13.0))
		_spot.omni_range = 14.0
		return Vector3.INF
	return Vector3(_to.x, _to.y, 0.6) if lands else Vector3.INF
