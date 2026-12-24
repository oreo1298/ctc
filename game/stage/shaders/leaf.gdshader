// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Leaves, blades and petals. UV.y = shade to light, UV.x = petal,
// COLOR.a (vertex) = how far it swings, instance colour = tint and phase.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec3 shade : source_color;
uniform vec3 lit : source_color;
uniform vec3 petal : source_color = vec3(1.0);
uniform float sway = 0.05;
uniform float backlit = 0.4;
global uniform vec2 breeze;

varying vec3 tint;

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float swing = COLOR.a;
	vec3 inst = COLOR.rgb;
	float t = TIME * 1.4 + w.x * 0.35 + w.z * 0.22;
	float gust = sin(t) * 0.6 + sin(t * 2.3 + w.x) * 0.3 + sin(t * 5.1 + w.z * 3.0) * 0.12;
	float push = (gust * (0.6 + abs(breeze.x) * 0.25) + breeze.x * 0.8) * sway * swing;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * vec3(push, -abs(push) * 0.25, push * 0.3));
	tint = inst;
}

void fragment() {
	vec3 c = mix(shade, lit, smoothstep(0.0, 1.0, UV.y)) * tint;
	c = mix(c, petal, step(0.5, UV.x));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	BACKLIGHT = c * backlit;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	// Light foliage by its form, not by which way each leaf faces.
}
