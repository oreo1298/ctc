// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Felt hills. COLOR: r = dug earth, g = trodden, b = distance.
shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass_dark : source_color;
uniform vec3 grass : source_color;
uniform vec3 grass_light : source_color;
uniform vec3 soil_dark : source_color;
uniform vec3 soil_mid : source_color;
uniform vec3 soil_light : source_color;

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

vec3 ramp(float v, vec3 a, vec3 b, vec3 c) {
	return v < 0.5 ? mix(a, b, smoothstep(0.08, 0.5, v)) : mix(b, c, smoothstep(0.5, 0.95, v));
}

void fragment() {
	vec2 p = UV;
	vec4 g = texture(turf, p * 0.22);
	vec4 e = texture(soil, p * 0.33);
	float big = noise(p * 0.11) * 0.6 + noise(p * 0.37 + 9.0) * 0.4;
	float gv = clamp(g.g * 0.75 + (big - 0.5) * 0.75 + 0.12, 0.0, 1.0);
	vec3 cg = ramp(gv, grass_dark, grass, grass_light);
	// Fields on the far hills: broad painted patches.
	float field = noise(floor(vec2(p.x * 0.075 + p.y * 0.02, p.y * 0.13)) + 3.0);
	vec3 far_c = mix(cg, mix(grass_light, soil_light, 0.35), step(0.62, field) * 0.55);
	cg = mix(cg, far_c, COLOR.b);
	vec3 ce = ramp(e.g, soil_dark, soil_mid, soil_light);
	float worn = max(COLOR.g * 0.95, COLOR.r);
	float k = smoothstep(0.38, 0.62, worn + (e.a - 0.5) * 0.45 + (big - 0.5) * 0.35);
	ALBEDO = mix(cg, ce, k);
	NORMAL_MAP = mix(texture(turf_n, p * 0.22).rgb, texture(soil_n, p * 0.33).rgb, k);
	NORMAL_MAP_DEPTH = mix(0.8, 1.0, k) * (1.0 - COLOR.b);
	ROUGHNESS = 1.0;
}
