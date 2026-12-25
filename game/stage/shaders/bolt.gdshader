// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Lightning, and the blue fire that sits on what it will strike next: a white
// thread in a glow. UV.x across, UV.y along.
shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 core : source_color = vec3(0.92, 0.95, 1.0);
uniform vec3 halo : source_color = vec3(0.32, 0.45, 1.0);
uniform float power = 1.0;
uniform float thread = 0.1;

void fragment() {
	float d = abs(UV.x * 2.0 - 1.0);
	float glow = pow(clamp(1.0 - d, 0.0, 1.0), 2.6);
	float line = smoothstep(thread, thread * 0.35, d);
	ALBEDO = (halo * glow * 1.6 + core * line * 9.0) * power * COLOR.a;
}
