// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Trampled ground from scans: withered grass, churned mud, standing water and
// snow. COLOR: r = dug earth, g = trodden, b = distance.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D drift : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass_dark : source_color;
uniform vec3 grass : source_color;
uniform vec3 grass_light : source_color;
uniform float shade = 1.0;
uniform vec3 soil_tint : source_color = vec3(1.0);
uniform float wet = 0.0;
uniform float snow = 0.0;
// Sand that the wind has combed.
uniform float ripples = 0.0;

varying float up;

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

// Colour as light, height as it is.
vec4 scan(sampler2D t, vec2 uv) {
	vec4 c = texture(t, uv);
	return vec4(pow(c.rgb, vec3(2.2)), c.a);
}

void vertex() {
	up = NORMAL.y;
}

void fragment() {
	vec2 p = UV;
	vec4 g = scan(turf, p * 0.31);
	vec4 g2 = scan(turf, p.yx * 0.083 + 0.3);
	vec4 e = scan(soil, p * 0.29);
	vec4 e2 = scan(soil, p.yx * 0.071 + 0.6);
	float big = noise(p * 0.13) * 0.5 + noise(p * 0.41 + 9.0) * 0.3 + noise(p * 1.3 + 4.0) * 0.2;
	float gv = clamp(g.g * 0.5 + g2.g * 0.5 - 0.1, 0.0, 1.0);
	vec3 cg = mix(mix(grass_dark, grass, smoothstep(0.05, 0.3, gv)), grass_light, smoothstep(0.2, 0.55, gv + (big - 0.5) * 0.5));
	cg *= 0.5 + 1.1 * g.r;
	vec3 ce = e.rgb * (0.9 + e2.g * 5.0) * soil_tint;
	float worn = max(COLOR.g * 1.15, COLOR.r) + 0.24;
	float k = smoothstep(0.34, 0.6, worn + (e.a - 0.5) * 0.4 + (big - 0.5) * 1.1);
	vec3 c = mix(cg, ce, k) * shade;
	vec3 n = mix(texture(turf_n, p * 0.31).rgb, texture(soil_n, p * 0.29).rgb, k);
	float depth = mix(1.2, 1.9, k) * (1.0 - COLOR.b * 0.8);
	if (ripples > 0.0) {
		vec2 q = p + vec2(noise(p * 0.35), noise(p * 0.35 + 7.0)) * 2.2;
		float fork = noise(p * 0.9 + 3.0) * 2.6;
		float ph = q.x * 7.5 + q.y * 2.2 + fork;
		float flat_ = (1.0 - k) * ripples * smoothstep(0.25, 0.6, noise(p * 0.22 + 5.0)) * (1.0 - COLOR.b);
		n.x += cos(ph) * 0.24 * flat_;
		c *= 1.0 + sin(ph) * 0.13 * flat_;
		// The lee of a dune is loose and lies darker.
		c *= mix(1.0, 0.74 + 0.3 * smoothstep(0.72, 0.97, up), 1.0 - COLOR.r);
	}
	float r = 0.95;
	c *= 1.0 - 0.35 * wet;
	r = mix(r, 0.55, wet * k);
	// Water stands in the ruts.
	float pool = smoothstep(0.42, 0.24, e.a * 0.6 + e2.a * 0.25 + (1.0 - big) * 0.3) * k * wet * smoothstep(0.93, 0.99, up) * (1.0 - COLOR.r);
	c = mix(c, c * 0.35, pool);
	r = mix(r, 0.05, pool);
	depth *= 1.0 - pool;
	if (snow > 0.0) {
		vec4 s = scan(drift, p * 0.21);
		float lie = smoothstep(0.3, 0.62, snow * 1.05 - k * 0.55 * (0.4 + e.a) + (big - 0.5) * 0.7 - (1.0 - up) * 1.2);
		lie *= 1.0 - COLOR.r * 0.8;
		c = mix(c, s.rgb * vec3(1.75, 1.85, 2.0) * shade, lie);
		r = mix(r, 0.7, lie);
		depth = mix(depth, 0.5, lie);
	}
	ALBEDO = c;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = depth;
	ROUGHNESS = r;
	SPECULAR = mix(0.25, 0.5, max(pool, wet * k * 0.6));
}
