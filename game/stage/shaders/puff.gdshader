// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Dust, smoke, steam and fire: gouache blobs lit from the sun's side.
// COLOR.a > 1 means it glows (fire), cooling to smoke.
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled;

#include "res://stage/shaders/mote_common.gdshaderinc"

uniform vec3 sun_color : source_color = vec3(1.0, 0.85, 0.65);
uniform vec3 shade_color : source_color = vec3(0.45, 0.47, 0.6);
uniform vec2 sun_from = vec2(-0.6, 0.6);

varying flat vec4 tint;
varying flat float age;
varying flat float seed;
varying flat float angle;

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

void vertex() {
	Flight f = fly(MODEL_MATRIX, INSTANCE_CUSTOM);
	tint = COLOR;
	age = clamp(f.age, 0.0, 1.0);
	seed = f.seed;
	angle = MODEL_MATRIX[2].x * f.secs + f.seed * 6.28;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 w = f.pos + (right * VERTEX.x + up * VERTEX.y) * f.size;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = w;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float s = sin(angle);
	float c = cos(angle);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	float n = noise(q * 2.1 + seed * 31.0) * 0.62 + noise(q * 4.7 + seed * 17.0) * 0.38;
	float r = length(p);
	float body = 1.0 - r + (n - 0.5) * 0.85;
	// Dissolves into wisps with age instead of just fading.
	float edge = mix(0.12, 0.62, age * age);
	float a = smoothstep(edge, edge + 0.22, body);
	a *= smoothstep(1.0, 0.86, r);
	vec2 nn = p + (vec2(n, noise(q * 2.1 + seed * 53.0)) - 0.5) * 0.9;
	float lit = clamp(dot(normalize(vec3(nn, 0.75)), normalize(vec3(sun_from, 0.45))) * 0.75 + 0.35, 0.0, 1.0);
	vec3 col = tint.rgb * mix(shade_color, sun_color, lit) * 1.25;
	float strength = tint.a;
	if (tint.a > 1.0) {
		float heat = 1.0 - smoothstep(0.05, 0.62, age + (0.5 - n) * 0.35 + r * 0.16);
		vec3 fire = mix(vec3(0.85, 0.12, 0.02), vec3(1.0, 0.5, 0.08), smoothstep(0.1, 0.5, heat));
		fire = mix(fire, vec3(1.0, 0.9, 0.5), smoothstep(0.55, 0.95, heat));
		col = mix(col, fire * (1.2 + heat * 4.0), smoothstep(0.0, 0.25, heat));
		strength = tint.a - 1.0;
	}
	ALBEDO = col;
	ALPHA = a * strength * (1.0 - smoothstep(0.72, 1.0, age));
}
