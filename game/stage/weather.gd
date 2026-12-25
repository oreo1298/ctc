# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Weather
extends Node3D
## What falls out of the sky in the darker looks, and lightning
## (data/looks/*.json). For the eye only: the wind that bends a shot is the
## castle's, and sand only shows it.

const KINDS: Dictionary = {
	"drizzle":
	{"n": 1500, "color": Color(0.8, 0.86, 0.9, 0.12), "fall": -15.0, "size": Vector2(0.012, 0.42)},
	"rain":
	{"n": 5200, "color": Color(0.68, 0.79, 1.0, 0.2), "fall": -21.0, "size": Vector2(0.014, 0.75)},
	"snow":
	{"n": 3800, "color": Color(0.93, 0.96, 1.0, 0.8), "fall": -1.7, "size": Vector2(0.034, 0.034)},
	"embers":
	{"n": 420, "color": Color(1.0, 0.42, 0.1, 1.0), "fall": 1.5, "size": Vector2(0.024, 0.024)},
	"sand": {"n": 2600},
}
## Metres a second a grain travels in a calm, and on top of that in a gust.
const DRIFT: float = 5.0
const RUSH: float = 21.0

var _light: StageLight
var _bolt: float = 0.0
var _wait: float = 6.0
var _rng := RandomNumberGenerator.new()
var _sun: float = 0.0
var _strikes: bool = false
## Here the lightning means something, and only strikes when it does.
var _on_call: bool = false
var _roofs: Rect2 = Rect2()
var _sand: Array[ShaderMaterial] = []
var _carried: float = 0.0


## `roofs` is where the castle stands: nothing falls inside its rooms.
func setup(light: StageLight, tier: StageLight.Tier, roofs: Rect2) -> void:
	_roofs = roofs
	_light = light
	_sun = light.sun.light_energy
	_rng.seed = 8
	_strikes = float(Data.look.get("lightning", 0.0)) > 0.0
	var k: Dictionary = KINDS.get(str(Data.look.get("weather", "")), {})
	var share: float = [0.35, 0.7, 1.0][tier]
	if k.has("fall"):
		_fall(k, share)
	elif not k.is_empty():
		_blow(int(k["n"] * share), Color(0.93, 0.78, 0.55, 0.5), Vector2(0.17, 0.011), false)
		_blow(int(46 * share), Color(0.86, 0.69, 0.46, 0.3), Vector2(9.0, 0.75), true)


## More of it over one place, for a close look: `area` is x and z, `top` where
## it starts.
func shower(area: Rect2, n: int, top: float) -> void:
	var k: Dictionary = KINDS["rain"].duplicate()
	k["n"] = n
	k["size"] = Vector2(0.0055, 0.3)
	k["fall"] = -10.0
	var m: ShaderMaterial = _fall(k, 1.0, area, top)
	m.set_shader_parameter("clear", Vector2(1.2, 3.0))
	m.set_shader_parameter("tall", 11.0)


func _fall(
	k: Dictionary, share: float, area: Rect2 = Rect2(-24, -22, 98, 38), top: float = 28.0
) -> ShaderMaterial:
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
	var from: float = -6.0 if float(k["fall"]) > 0.0 else top
	for i: int in mm.instance_count:
		var at := Vector3(
			_rng.randf_range(area.position.x, area.end.x),
			from,
			_rng.randf_range(area.position.y, area.end.y)
		)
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
	return m


## Sand along the ground and grains in the air.
func _blow(n: int, color: Color, size: Vector2, veil: bool) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/sand.gdshader")
	m.set_shader_parameter("color", color)
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("veil", veil)
	_sand.append(m)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	quad.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = n
	for i: int in n:
		var z: float = _rng.randf_range(-24.0, 14.0)
		# The rooms stay clear.
		if absf(z) < 2.4:
			z += 4.8 * signf(z)
		var low: float = -4.2 if z > 2.0 else 0.0
		var y: float = low + (0.5 if veil else pow(_rng.randf(), 2.2) * 15.0)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(0.0, y, z)))
		var bob: float = 0.12 if veil else _rng.randf_range(0.1, 0.7)
		var pace: float = 0.62 if veil else _rng.randf_range(0.8, 1.25)
		mm.set_instance_custom_data(i, Color(_rng.randf(), pace, bob, _rng.randf_range(0.6, 1.5)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(180, 90, 100))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


## `wind` in m/s, `gust` how much of the worst of it there is now.
func blow(dt: float, wind: float, gust: float) -> void:
	_carried += dt * (DRIFT + RUSH * gust)
	for m: ShaderMaterial in _sand:
		m.set_shader_parameter("carried", _carried)
		m.set_shader_parameter("gust", gust)
		m.set_shader_parameter("heading", -1.0 if wind < 0.0 else 1.0)


func show_frame(dt: float, gentle: bool) -> void:
	if not _strikes or gentle:
		return
	if not _on_call:
		_wait -= dt
	if _wait <= 0.0:
		_wait = _rng.randf_range(9.0, 19.0)
		strike()
	if _bolt > 0.0:
		_bolt = maxf(0.0, _bolt - dt * 1.9)
		_glare(_bolt * _bolt)


func wait_for_it() -> void:
	_on_call = true


## One long, soft flash: never a flicker.
func strike() -> void:
	_bolt = 1.0
	_glare(1.0)


func _glare(k: float) -> void:
	_light.sun.light_energy = _sun * (1.0 + 2.6 * k)
	(_light.env.sky.sky_material as ShaderMaterial).set_shader_parameter("flash", k)
	RenderingServer.global_shader_parameter_set(&"flash", k)
