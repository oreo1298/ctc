// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A black moat: almost all of its colour is what it reflects.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 deep : source_color;
uniform vec3 shallow : source_color;
uniform float rain = 0.0;

varying vec3 w;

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
	return noise(p * 0.9 + vec2(TIME * 0.1, TIME * 0.05)) + 0.4 * noise(p * 2.9 - vec2(TIME * 0.2, 0.0))
			+ 0.22 * noise(p * 8.0 + vec2(0.0, TIME * 0.5));
}

float rings(vec2 p) {
	float s = 0.0;
	for (int i = 0; i < 2; i++) {
		vec2 q = p * (2.2 + float(i)) + float(i) * 7.7;
		vec2 c = floor(q);
		float t = TIME * 1.3 + hash(c) * 9.0;
		vec2 at = vec2(hash(c + floor(t)), hash(c + floor(t) + 3.3)) * 0.6 + 0.2;
		float d = length(fract(q) - at);
		float f = fract(t);
		s += sin((d - f * 0.45) * 60.0) * smoothstep(0.06, 0.0, abs(d - f * 0.45)) * (1.0 - f);
	}
	return s;
}

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w.xz * vec2(1.0, 0.7);
	float h = swell(p) + rings(w.xz) * rain * 0.12;
	float hx = swell(p + vec2(0.04, 0.0)) + rings(w.xz + vec2(0.04, 0.0)) * rain * 0.12;
	float hy = swell(p + vec2(0.0, 0.04)) + rings(w.xz + vec2(0.0, 0.04)) * rain * 0.12;
	vec3 n = normalize(vec3((h - hx) * 1.3, 1.0, (h - hy) * 1.3));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(deep, shallow, f * 0.5);
	ROUGHNESS = 0.07;
	SPECULAR = 0.7;
	ALPHA = 0.97;
}
