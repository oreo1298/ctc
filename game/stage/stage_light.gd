# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name StageLight
extends Node3D
## Sun, sky, air and lens for one castle (docs/DESIGN.md §2). The weather is
## data (data/looks); the quality tier decides what is affordable.

enum Tier { LOW, MEDIUM, HIGH }

var sun: DirectionalLight3D
var rim: DirectionalLight3D
var world: WorldEnvironment
var env: Environment
var attributes: CameraAttributesPractical


func setup(tier: Tier) -> void:
	var m: Dictionary = Data.stage["light"]
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-float(m["sun_height"]), float(m["sun_side"]), 0.0)
	sun.light_color = Units.color(m["sun"])
	sun.light_energy = float(m["sun_energy"])
	sun.light_angular_distance = 0.4 if tier == Tier.HIGH else 0.0
	sun.shadow_enabled = true
	sun.shadow_blur = 1.3
	sun.shadow_bias = 0.1
	sun.shadow_normal_bias = 2.4
	sun.directional_shadow_mode = (
		DirectionalLight3D.SHADOW_ORTHOGONAL
		if tier == Tier.LOW
		else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	)
	sun.directional_shadow_max_distance = 125.0
	sun.directional_shadow_split_1 = 0.42
	sun.directional_shadow_split_2 = 0.58
	sun.directional_shadow_split_3 = 0.76
	sun.directional_shadow_blend_splits = tier == Tier.HIGH
	sun.light_volumetric_fog_energy = float(m.get("shafts", 1.4))
	add_child(sun)
	rim = DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-24.0, float(m["sun_side"]) + 168.0, 0.0)
	rim.light_color = Units.color(m["rim"])
	rim.light_energy = float(m["rim_energy"])
	rim.light_specular = 0.4
	rim.light_volumetric_fog_energy = 0.0
	rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(rim)
	if m.has("limelight"):
		_limelight(m)
	world = WorldEnvironment.new()
	env = Environment.new()
	world.environment = env
	attributes = CameraAttributesPractical.new()
	add_child(world)
	_sky(m)
	_air(m, tier)
	_lens(m, tier)


## Where the sun is behind everything, the people would be holes in the picture.
## This falls on nobody else, from over the audience's left shoulder.
func _limelight(m: Dictionary) -> void:
	var lamp := DirectionalLight3D.new()
	lamp.rotation_degrees = Vector3(-28.0, -34.0, 0.0)
	lamp.light_color = Units.color(m["limelight"])
	lamp.light_energy = float(m.get("limelight_energy", 0.8))
	lamp.light_specular = 0.25
	lamp.light_cull_mask = Person.LIMELIT
	lamp.light_volumetric_fog_energy = 0.0
	lamp.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(lamp)


func _sky(m: Dictionary) -> void:
	var sky := Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://stage/shaders/sky.gdshader")
	mat.set_shader_parameter("plate", load("res://art/scans/sky_%s.webp" % m["plate"]))
	mat.set_shader_parameter("tint", Units.color(m["sky_tint"]))
	mat.set_shader_parameter("horizon", Units.color(m["horizon"]))
	mat.set_shader_parameter("sun_glow", Units.color(m["sun"]))
	if m.has("disc"):
		var d: Array = m["disc"]
		mat.set_shader_parameter("disc", Vector4(d[0], d[1], d[2], d[3]))
		mat.set_shader_parameter("marks", float(m.get("marks", 0.0)))
	sky.sky_material = mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.background_energy_multiplier = float(m.get("sky_energy", 1.3))
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Units.color(m["ambient"])
	env.ambient_light_energy = float(m["ambient_energy"])
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


func set_cloud_seed(s: float) -> void:
	(env.sky.sky_material as ShaderMaterial).set_shader_parameter("seed", s)


func _air(m: Dictionary, tier: Tier) -> void:
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Units.color(m["haze"])
	env.fog_light_energy = float(m.get("haze_energy", 1.0))
	env.fog_sun_scatter = 0.12
	env.fog_density = float(m.get("haze_density", 0.75))
	env.fog_depth_begin = float(m.get("haze_begin", 75.0))
	env.fog_depth_end = float(m.get("haze_end", 330.0))
	env.fog_height = float(m.get("mist_height", 0.0))
	env.fog_height_density = float(m.get("mist", 0.0))
	env.fog_depth_curve = 0.85
	env.fog_sky_affect = 0.0
	if tier == Tier.HIGH:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = float(m.get("dust_density", 0.0035))
		env.volumetric_fog_albedo = Units.color(m["haze"])
		env.volumetric_fog_anisotropy = 0.55
		env.volumetric_fog_length = 120.0
		env.volumetric_fog_detail_spread = 1.4
		env.volumetric_fog_ambient_inject = 0.15


func _lens(m: Dictionary, tier: Tier) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = float(m.get("exposure", 1.0))
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = float(m.get("contrast", 1.08))
	env.adjustment_saturation = float(m.get("saturation", 1.18))
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.55
	env.glow_strength = 1.0
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(0, 0.0)
	env.set_glow_level(1, 0.4)
	env.set_glow_level(2, 1.0)
	env.set_glow_level(4, 0.8)
	if tier >= Tier.MEDIUM:
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 2.6
		env.ssao_power = 1.5
		env.ssao_light_affect = 0.12
	if tier == Tier.HIGH:
		env.ssil_enabled = true
		env.ssil_radius = 4.0
		env.ssil_intensity = 0.9
