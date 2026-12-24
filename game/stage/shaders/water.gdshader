// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 deep : source_color;
uniform vec3 shallow : source_color;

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

float swell(vec2 p) {
	return noise(p * 1.1 + vec2(TIME * 0.22, TIME * 0.09)) + 0.35 * noise(p * 2.7 - vec2(TIME * 0.26, 0.0));
}

varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w.xz * vec2(1.0, 0.7);
	float h = swell(p);
	vec2 g = vec2(swell(p + vec2(0.05, 0.0)) - h, swell(p + vec2(0.0, 0.05)) - h) * 1.0;
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, clamp(f * 0.8 + (h - 0.75) * 0.7, 0.0, 1.0));
	// A painted glint on the crests.
	ALBEDO = mix(ALBEDO, vec3(0.93, 0.97, 0.9), smoothstep(1.02, 1.09, h) * 0.55);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	ALPHA = 0.94;
}
