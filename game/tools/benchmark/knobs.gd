# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name BenchmarkKnobs
extends RefCounted
## What does each ingredient of the picture cost? Changes one at a time on a
## picture that stands still, and puts it back (benchmark.gd --knobs).

const NAMES: PackedStringArray = [
	"3D at two thirds of the size",
	"edges smoothed 2× instead of 4×",
	"edges not smoothed",
	"sun shadows: same softness everywhere",
	"sun shadows: fewer samples",
	"sun shadows: no blending between distances",
	"no sun shadows",
	"no lamp shadows",
	"no lamps",
	"no second and third sun",
	"no contact shade (SSAO)",
	"no bounced light (SSIL)",
	"no light through skin",
	"no dusty air",
	"no glow",
	"no blur",
	"no dust, smoke and fire",
	"no people",
	"plain grey surfaces",
	"no light at all",
]

var stage: Stage
var view: Viewport
## Called to undo the change that is on.
var _undo: Array[Callable] = []


func _init(on: Stage, from: Viewport) -> void:
	stage = on
	view = from


func turn(what: String) -> void:
	var env: Environment = stage.light.env
	var sun: DirectionalLight3D = stage.light.sun
	match what:
		"3D at two thirds of the size":
			_put(view, &"scaling_3d_scale", view.scaling_3d_scale / 1.5)
		"edges smoothed 2× instead of 4×":
			_put(view, &"msaa_3d", Viewport.MSAA_2X)
		"edges not smoothed":
			_put(view, &"msaa_3d", Viewport.MSAA_DISABLED)
		"sun shadows: same softness everywhere":
			_put(sun, &"light_angular_distance", 0.0)
		"sun shadows: fewer samples":
			_soft(RenderingServer.SHADOW_QUALITY_SOFT_LOW)
		"sun shadows: no blending between distances":
			_put(sun, &"directional_shadow_blend_splits", false)
		"no sun shadows":
			_put(sun, &"shadow_enabled", false)
		"no lamp shadows":
			for l: Node in _all("OmniLight3D"):
				_put(l, &"shadow_enabled", false)
		"no lamps":
			for l: Node in _all("OmniLight3D"):
				_put(l, &"visible", false)
		"no second and third sun":
			for l: Node in _all("DirectionalLight3D"):
				if l != sun:
					_put(l, &"visible", false)
		"no contact shade (SSAO)":
			_put(env, &"ssao_enabled", false)
		"no bounced light (SSIL)":
			_put(env, &"ssil_enabled", false)
		"no light through skin":
			RenderingServer.sub_surface_scattering_set_quality(
				RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_DISABLED
			)
			_undo.append(
				func() -> void:
					RenderingServer.sub_surface_scattering_set_quality(
						RenderingServer.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM
					)
			)
		"no dusty air":
			_put(env, &"volumetric_fog_enabled", false)
		"no glow":
			_put(env, &"glow_enabled", false)
		"no blur":
			var a: CameraAttributes = view.get_camera_3d().attributes
			_put(a, &"dof_blur_far_enabled", false)
			_put(a, &"dof_blur_near_enabled", false)
		"no dust, smoke and fire":
			for m: Node in _all("MultiMeshInstance3D"):
				if m is Motes:
					_put(m, &"visible", false)
		"no people":
			for s: Node in _all("Skeleton3D"):
				_put(s, &"visible", false)
		"plain grey surfaces":
			var grey := StandardMaterial3D.new()
			for g: Node in _all("MeshInstance3D"):
				if (g as MeshInstance3D).material_override == null:
					_put(g, &"material_override", grey)
		"no light at all":
			_put(view, &"debug_draw", Viewport.DEBUG_DRAW_UNSHADED)


func turn_back() -> void:
	_undo.reverse()
	for f: Callable in _undo:
		f.call()
	_undo.clear()


func _put(on: Object, what: StringName, to: Variant) -> void:
	var was: Variant = on.get(what)
	on.set(what, to)
	_undo.append(func() -> void: on.set(what, was))


func _soft(q: RenderingServer.ShadowQuality) -> void:
	RenderingServer.directional_soft_shadow_filter_set_quality(q)
	_undo.append(
		func() -> void:
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_HIGH
			)
	)


func _all(kind: String) -> Array[Node]:
	return stage.find_children("*", kind, true, false)
