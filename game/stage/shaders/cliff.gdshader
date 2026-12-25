// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Bare rock from a scan, whichever way it faces, with turf where turf can
// lie, running with rain, and going grey where the cloud laps at it.
// UV.y = metres below the top.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 rock_dark : source_color = vec3(0.1);
uniform vec3 rock_light : source_color = vec3(0.5);
uniform vec3 grass : source_color = vec3(0.3, 0.28, 0.2);
uniform vec3 cloud : source_color = vec3(0.2, 0.25, 0.35);
// What the moonlit cloud throws back at whatever stands in it.
uniform vec3 bounce : source_color = vec3(0.3, 0.36, 0.5);
uniform float cloud_y = -4.0;
uniform float scale = 0.2;
uniform float wet = 0.0;
global uniform float flash;

varying vec3 at;
varying vec3 facing;

vec3 bump(vec2 uv) {
	return texture(rock_n, uv).xyz * 2.0 - 1.0;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 w = pow(abs(n), vec3(5.0));
	w.y *= 0.55;
	w /= w.x + w.y + w.z;
	vec2 px = at.zy * scale + 0.37;
	vec2 py = at.xz * scale;
	vec2 pz = at.xy * scale;
	vec4 r = texture(rock, px) * w.x + texture(rock, py) * w.y + texture(rock, pz) * w.z;
	vec4 far = texture(rock, at.xy * scale * 0.23 + at.z * 0.05);
	float v = dot(r.rgb, vec3(0.35, 0.5, 0.15));
	vec3 c = mix(rock_dark, rock_light, smoothstep(0.06, 0.6, v * (0.7 + far.g * 0.9)));
	// A little of its own rust.
	c = mix(c, c * (r.rgb / max(v, 0.05)), 0.22);
	c *= 0.6 + 0.8 * r.a;
	vec3 bx = bump(px);
	vec3 by = bump(py);
	vec3 bz = bump(pz);
	const float DEEP = 1.5;
	vec3 m = normalize(vec3(0.0, bx.y, bx.x) * DEEP * w.x + vec3(by.x, 0.0, by.y) * DEEP * w.y + vec3(bz.x, bz.y, 0.0) * DEEP * w.z + n);
	// Rain finds the same ways down every time.
	float run = smoothstep(0.5, 0.82, texture(rock, vec2(at.x * 0.31 + at.z * 0.27, at.y * 0.025)).g) * (1.0 - n.y);
	c *= 1.0 - 0.38 * wet - 0.25 * run * wet;
	float lawn = smoothstep(0.62, 0.86, n.y + (r.a - 0.5) * 0.3);
	lawn = max(lawn, smoothstep(0.34, 0.05, UV.y + (r.a - 0.5) * 0.5));
	vec4 g = texture(turf, at.xz * 0.31 + at.y * 0.2);
	c = mix(c, grass * (0.35 + 1.3 * g.g), lawn);
	float lap = smoothstep(cloud_y + 1.9, cloud_y - 1.2, at.y + (far.r - 0.5) * 1.6);
	ALBEDO = c * (1.0 - lap);
	float up = 1.0 + 0.9 * smoothstep(8.0, -1.0, at.y - cloud_y);
	up *= 0.55 + 0.45 * m.z - 0.3 * m.y;
	EMISSION = cloud * lap + c * (1.0 - lap) * (bounce * up + vec3(0.55, 0.66, 1.0) * flash * 1.4);
	NORMAL = normalize((VIEW_MATRIX * vec4(m, 0.0)).xyz);
	ROUGHNESS = mix(0.92, mix(0.62, 0.34, run), wet * (1.0 - lawn));
	SPECULAR = mix(0.3, 0.5, wet) * (1.0 - lap);
}
