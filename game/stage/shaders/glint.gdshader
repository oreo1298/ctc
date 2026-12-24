// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A lantern's light lying on water, broken up by the ripples.
shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.6, 0.3);
uniform float bright = 1.6;

void fragment() {
	vec2 q = vec2(UV.x * 2.0 - 1.0, UV.y);
	// Slices, each knocked sideways by its own small wave.
	float row = q.y * 26.0;
	float t = TIME * 1.5;
	float off = sin(row * 1.7 + t * 1.9) * 0.24 + sin(row * 0.6 - t * 1.1) * 0.18;
	float wide = mix(0.2, 0.55, q.y);
	float a = smoothstep(wide, 0.0, abs(q.x + off * q.y));
	a *= 0.45 + 0.55 * smoothstep(-0.3, 0.8, sin(row * 3.1 - t * 2.3) + 0.5 * sin(row * 1.3 + t));
	a *= pow(1.0 - q.y, 1.6) * smoothstep(0.0, 0.05, q.y);
	ALBEDO = color * bright * a;
}
