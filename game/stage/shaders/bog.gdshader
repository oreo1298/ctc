// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A bog: mud with a skin on it, duckweed, and something coming up for air.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform vec3 mud : source_color = vec3(0.05, 0.045, 0.035);
uniform vec3 weed : source_color = vec3(0.2, 0.25, 0.09);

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

float bubble(vec2 p) {
	vec2 q = p * 0.9;
	vec2 c = floor(q);
	float t = TIME * 0.35 + hash(c) * 9.0;
	vec2 at = vec2(hash(c + floor(t)), hash(c + floor(t) + 3.3)) * 0.6 + 0.2;
	float f = fract(t);
	float d = length(fract(q) - at);
	// It swells, thinks about it, and goes; then a ring.
	float r = 0.13 * smoothstep(0.0, 0.5, f) * step(f, 0.62);
	float dome = sqrt(max(0.0, 1.0 - d * d / max(r * r, 0.00001))) * step(d, r);
	float g = (f - 0.62) / 0.38;
	float ring = smoothstep(0.035, 0.0, abs(d - 0.12 - g * 0.3)) * step(0.0, g) * (1.0 - g);
	return dome * 0.7 + ring * 0.35;
}

float lie(vec2 p) {
	return noise(p * 0.8 + TIME * 0.015) * 0.6 + noise(p * 3.1) * 0.18 + bubble(p) * 0.8 + bubble(p * 1.7 + 4.4) * 0.4;
}

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = w.xz;
	float h = lie(p);
	vec3 n = normalize(vec3((h - lie(p + vec2(0.04, 0.0))) * 6.0, 1.0, (h - lie(p + vec2(0.0, 0.04))) * 6.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float patches = noise(p * 0.55 + 7.0) * 0.7 + noise(p * 1.9) * 0.3;
	float grain = noise(p * 26.0) * 0.6 + noise(p * 61.0) * 0.4;
	float green = smoothstep(0.5, 0.62, patches + (grain - 0.5) * 0.3) * smoothstep(0.25, 0.5, grain);
	ALBEDO = mix(mud * (0.7 + 0.6 * noise(p * 5.0)), weed * (0.55 + 0.8 * grain), green);
	ROUGHNESS = mix(0.12, 0.8, green);
	SPECULAR = 0.6;
}
