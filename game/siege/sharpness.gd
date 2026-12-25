# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Sharpness
extends Node
## Draws the 3D picture as large as the machine can afford, and the interface
## always at full size. "auto" follows the Governor; anything else in Settings
## is a fixed share of the resolution.

const FIXED: Dictionary = {"full": 1.0, "high": 0.8, "medium": 0.65, "low": 0.5}

var governor := Governor.new()
## No measuring: the benchmark decides for itself.
var idle: bool = false

var _last: int = 0
var _measured: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# After everything else, so that a whole frame lies between two calls.
	process_priority = 900
	# Drawn by the processor: that is a film being made, or nobody is looking.
	idle = (
		DisplayServer.get_name() == "headless"
		or RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_CPU
	)
	Settings.changed.connect(refresh)
	refresh()


## A new scene, another tier, or another choice in the settings.
func refresh() -> void:
	governor.forget()
	governor.target = _target()
	_last = 0
	var auto: bool = not FIXED.has(Settings.sharpness)
	if _measured != (auto and not idle):
		_measured = auto and not idle
		RenderingServer.viewport_set_measure_render_time(_rid(), _measured)
	if not auto:
		_draw_at(FIXED[Settings.sharpness])
	elif not idle:
		_draw_at(governor.scale)


func _process(_delta: float) -> void:
	if not _measured:
		return
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _last) / 1000.0
	var first: bool = _last == 0
	_last = now
	# Loading a castle is not drawing one, and nobody minds in a small window
	# that is not being looked at.
	if first or took > 250.0 or not get_window().has_focus():
		return
	if governor.feed(took, RenderingServer.viewport_get_measured_render_time_gpu(_rid())):
		_draw_at(governor.scale)
	if governor.beaten:
		governor.beaten = false
		Quality.too_much()


func _draw_at(share: float) -> void:
	var v: Viewport = get_viewport()
	v.scaling_3d_mode = _way(share)
	v.scaling_3d_scale = share


## How the smaller picture is made large again.
static func _way(share: float) -> Viewport.Scaling3DMode:
	if share >= 1.0:
		return Viewport.SCALING_3D_MODE_BILINEAR
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd != null and rd.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL):
		return Viewport.SCALING_3D_MODE_METALFX_SPATIAL
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		return Viewport.SCALING_3D_MODE_FSR
	return Viewport.SCALING_3D_MODE_BILINEAR


## As fast as the screen, up to 120, on a graphics card; 60 is plenty for the
## rest, and kinder to a battery.
static func _target() -> float:
	var screen: float = DisplayServer.screen_get_refresh_rate()
	var most: float = 120.0 if Quality.tier() == StageLight.Tier.HIGH else 60.0
	return clampf(screen, 30.0, most) if screen > 0.0 else 60.0


func _rid() -> RID:
	return get_viewport().get_viewport_rid()
