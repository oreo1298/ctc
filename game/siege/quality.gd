# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Quality
extends RefCounted
## What the machine can afford (docs/DESIGN.md §6.5).


static func tier() -> StageLight.Tier:
	var q: String = str(Game.cli.get("quality", Settings.quality))
	match q:
		"low":
			return StageLight.Tier.LOW
		"medium":
			return StageLight.Tier.MEDIUM
		"high":
			return StageLight.Tier.HIGH
	if RenderingServer.get_current_rendering_method() != "forward_plus":
		return StageLight.Tier.LOW
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_DISCRETE_GPU:
			return StageLight.Tier.HIGH
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU:
			return StageLight.Tier.LOW
	return StageLight.Tier.MEDIUM


static func apply(v: Viewport) -> void:
	var t: StageLight.Tier = tier()
	match t:
		StageLight.Tier.HIGH:
			v.msaa_3d = Viewport.MSAA_4X
			v.use_taa = false
			v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			v.positional_shadow_atlas_size = 4096
			RenderingServer.directional_shadow_atlas_set_size(8192, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_HIGH
			)
		StageLight.Tier.MEDIUM:
			v.msaa_3d = Viewport.MSAA_2X
			v.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			v.positional_shadow_atlas_size = 2048
			RenderingServer.directional_shadow_atlas_set_size(4096, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_SOFT_LOW
			)
		StageLight.Tier.LOW:
			v.msaa_3d = Viewport.MSAA_DISABLED
			v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
			v.positional_shadow_atlas_size = 1024
			RenderingServer.directional_shadow_atlas_set_size(2048, true)
			RenderingServer.directional_soft_shadow_filter_set_quality(
				RenderingServer.SHADOW_QUALITY_HARD
			)
