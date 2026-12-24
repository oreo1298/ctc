// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A column of hot water on its way somewhere. UV.y runs from the top down.
shader_type spatial;
render_mode cull_disabled, shadows_disabled, depth_draw_never, specular_schlick_ggx;

uniform float power = 1.0;
uniform float tall = 10.0;
uniform float seed = 0.0;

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
	float up = (1.0 - UV.y);
	float y = up * tall;
	float x = UV.x * 2.0 - 1.0;
	float t = TIME * 11.0;
	float n = noise(vec2(x * 3.0 + seed, y * 0.55 - t)) * 0.5 + noise(vec2(x * 7.0 - seed, y * 1.3 - t * 1.5)) * 0.32
			+ noise(vec2(x * 17.0, y * 3.0 - t * 2.1)) * 0.18;
	float wide = mix(0.52, 0.95, smoothstep(0.0, 1.0, up)) + 0.18 * (n - 0.5);
	float a = smoothstep(wide, wide - 0.42, abs(x));
	a *= smoothstep(1.0, 0.55, up + (n - 0.5) * 0.7);
	a *= 0.4 + 0.9 * n;
	vec3 c = mix(vec3(0.32, 0.48, 0.5), vec3(0.95, 1.0, 1.0), smoothstep(0.35, 0.75, n));
	ALBEDO = c;
	EMISSION = c * 0.16;
	ROUGHNESS = 0.3;
	ALPHA = clamp(a * power, 0.0, 0.95);
}
