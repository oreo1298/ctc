// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A bank of mist lying on the water: a long upright sheet, thick at the
// bottom, frayed at the top, and going nowhere in particular.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.4, 0.5, 0.5);
uniform float thick = 0.4;
uniform vec2 size = vec2(100.0, 3.0);
uniform float seed = 0.0;
uniform float drift = 0.2;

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
	vec2 p = vec2(UV.x * size.x, (1.0 - UV.y) * size.y);
	float t = TIME * drift;
	float big = noise(vec2(p.x * 0.09 - t * 0.3, 3.0) + seed);
	float n = noise(vec2(p.x * 0.35 - t, p.y * 0.8 - t * 0.12) + seed) * 0.55
			+ noise(vec2(p.x * 0.9 - t * 1.7, p.y * 1.9) + seed * 1.7) * 0.3
			+ noise(vec2(p.x * 2.4 - t * 2.4, p.y * 4.1) + seed * 2.9) * 0.15;
	float up = p.y / size.y;
	float a = smoothstep(0.15 + big * 0.9, 0.0, up - n * 0.3) * smoothstep(0.0, 0.16, up);
	a *= 0.45 + 0.9 * n;
	a *= smoothstep(0.0, 0.08, UV.x) * smoothstep(1.0, 0.92, UV.x);
	ALBEDO = color;
	ALPHA = clamp(a * thick, 0.0, 1.0);
}
