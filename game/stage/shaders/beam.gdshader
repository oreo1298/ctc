// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Sunlight thrown by a mirror through dusty air. UV.x runs from the mirror
// to whatever is about to regret it.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, fog_disabled;

uniform vec3 color : source_color = vec3(1.0, 0.82, 0.5);
uniform float strength = 1.0;
uniform float metres = 40.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float y = abs(UV.y * 2.0 - 1.0);
	// Just outside the edge y passes 1, and a power of less than nothing is a
	// black hole in the picture.
	float soft = pow(max(1.0 - y, 0.0), 1.6);
	float core = smoothstep(0.55, 0.0, y);
	vec2 p = vec2(UV.x * metres, UV.y * 2.0);
	float motes = noise(p * vec2(0.5, 1.4) + vec2(TIME * 0.7, TIME * 0.1));
	motes = 0.45 + 0.75 * motes * noise(p * vec2(1.7, 3.0) - vec2(TIME * 1.3, 0.0)) * 1.8;
	float along = mix(1.0, 0.62, UV.x);
	ALBEDO = color * (soft * 0.42 + core * 0.4) * motes * along * strength;
	ALPHA = 1.0;
}
