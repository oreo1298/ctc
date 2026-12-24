# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Weather
extends Node3D
## What falls out of the sky in the darker looks, and lightning
## (data/looks/*.json). For the eye only: the wind that bends a shot is the
## castle's.

const KINDS: Dictionary = {
	"drizzle":
	{"n": 1500, "color": Color(0.8, 0.86, 0.9, 0.12), "fall": -15.0, "size": Vector2(0.012, 0.42)},
	"rain":
	{"n": 5200, "color": Color(0.68, 0.79, 1.0, 0.2), "fall": -21.0, "size": Vector2(0.014, 0.75)},
	"snow":
	{"n": 3800, "color": Color(0.93, 0.96, 1.0, 0.8), "fall": -1.7, "size": Vector2(0.034, 0.034)},
	"embers":
	{"n": 420, "color": Color(1.0, 0.42, 0.1, 1.0), "fall": 1.5, "size": Vector2(0.024, 0.024)},
}

var _light: StageLight
var _bolt: float = 0.0
var _wait: float = 6.0
var _rng := RandomNumberGenerator.new()
var _sun: float = 0.0
var _strikes: bool = false
var _roofs: Rect2 = Rect2()


## `roofs` is where the castle stands: nothing falls inside its rooms.
func setup(light: StageLight, tier: StageLight.Tier, roofs: Rect2) -> void:
	_roofs = roofs
	_light = light
	_sun = light.sun.light_energy
	_rng.seed = 8
	_strikes = float(Data.look.get("lightning", 0.0)) > 0.0
	var k: Dictionary = KINDS.get(str(Data.look.get("weather", "")), {})
	if not k.is_empty():
		_fall(k, [0.35, 0.7, 1.0][tier])


func _fall(k: Dictionary, share: float) -> void:
	var streak: bool = (k["size"] as Vector2).y > 0.1
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/fall.gdshader")
	m.set_shader_parameter("color", k["color"])
	m.set_shader_parameter("fall", Vector3(1.1 if streak else 0.35, k["fall"], 0.0))
	m.set_shader_parameter("size", k["size"])
	m.set_shader_parameter("streak", streak)
	m.set_shader_parameter("sway", 0.0 if streak else 0.7)
	m.set_shader_parameter("emit", 9.0 if float(k["fall"]) > 0.0 else 1.0)
	m.set_shader_parameter("tall", 34.0)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = int(k["n"] * share)
	var from: float = -6.0 if float(k["fall"]) > 0.0 else 28.0
	for i: int in mm.instance_count:
		var at := Vector3(_rng.randf_range(-24.0, 74.0), from, _rng.randf_range(-22.0, 16.0))
		if at.z > -2.4 and at.z < 2.4 and at.x > _roofs.position.x - 2.0 and at.x < _roofs.end.x:
			at.z += 5.0
		mm.set_instance_transform(i, Transform3D(Basis(), at))
		mm.set_instance_custom_data(
			i,
			Color(
				_rng.randf(), _rng.randf_range(0.8, 1.2), _rng.randf(), _rng.randf_range(0.6, 1.5)
			)
		)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(180, 90, 100))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func show_frame(dt: float, gentle: bool) -> void:
	if not _strikes or gentle:
		return
	_wait -= dt
	if _wait <= 0.0:
		_wait = _rng.randf_range(9.0, 19.0)
		strike()
	if _bolt > 0.0:
		_bolt = maxf(0.0, _bolt - dt * 1.9)
		_glare(_bolt * _bolt)


## One long, soft flash: never a flicker.
func strike() -> void:
	_bolt = 1.0
	_glare(1.0)


func _glare(k: float) -> void:
	_light.sun.light_energy = _sun * (1.0 + 2.6 * k)
	(_light.env.sky.sky_material as ShaderMaterial).set_shader_parameter("flash", k)
