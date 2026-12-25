// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Dust, smoke, steam and fire: gouache blobs lit from the sun's side.
// COLOR.a > 1 means it glows (fire), cooling to smoke. Above 2 it is a billow
// of burning powder: a solid lump of it, white inside, black in the creases.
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
varying flat float ground;
varying float high;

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
	ground = MODEL_MATRIX[1].z;
	high = w.y;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = w;
}

// Its colour, and how much of it there is.
vec4 billow(vec2 p, vec2 q, float r) {
	// It turns itself inside out as it goes up.
	vec2 fold = vec2(noise(q * 2.2 + seed * 31.0 - age * 1.4), noise(q * 2.2 + seed * 57.0 + age * 1.1)) - 0.5;
	vec2 w = q + fold * 0.34;
	// Round lumps with sharp creases between them: noise folded at its middle.
	float big = 1.0 - abs(noise(w * 2.8 + seed * 13.0) * 2.0 - 1.0);
	float small = 1.0 - abs(noise(w * 6.6 + seed * 71.0) * 2.0 - 1.0);
	float tiny = 1.0 - abs(noise(w * 15.0 + seed * 5.0) * 2.0 - 1.0);
	float lumps = 0.12 + 0.9 * (big * 0.42 + small * 0.36 + tiny * 0.22);
	float body = 1.0 - r + (lumps - 0.5) * 0.75;
	float bulge = sqrt(max(1.0 - r * r, 0.0));
	float crease = 1.0 - smoothstep(0.24, 0.5, lumps);
	float heat = 1.12 - age * 1.75 + (bulge - 0.7) * 0.5 + (lumps - 0.5) * 1.1 - crease * (0.3 + age * 0.7);
	vec3 soot = tint.rgb * mix(0.13, 0.34, clamp(0.4 + p.y * 0.5 + (lumps - 0.5), 0.0, 1.0)) * sun_color;
	vec3 c = mix(soot, vec3(0.42, 0.035, 0.006), smoothstep(0.02, 0.22, heat));
	c = mix(c, vec3(0.95, 0.2, 0.018), smoothstep(0.2, 0.48, heat));
	c = mix(c, vec3(1.25, 0.52, 0.09), smoothstep(0.46, 0.78, heat));
	c = mix(c, vec3(1.6, 1.15, 0.55), smoothstep(0.85, 1.25, heat));
	float edge = mix(0.16, 0.6, age * age);
	return vec4(c, smoothstep(edge, edge + 0.13, body) * smoothstep(1.0, 0.9, r));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	p.y = -p.y;
	float s = sin(angle);
	float c = cos(angle);
	vec2 q = mat2(vec2(c, s), vec2(-s, c)) * p;
	float n = noise(q * 2.1 + seed * 31.0) * 0.62 + noise(q * 4.7 + seed * 17.0) * 0.38;
	float r = length(p);
	if (tint.a > 1.0) {
		// Tongues, not balls: they taper upwards and lick.
		vec2 t = vec2((p.x + sin(p.y * 3.0 + seed * 40.0 + age * 9.0) * 0.16) / (0.86 - 0.42 * p.y), p.y);
		n = noise(vec2(t.x * 2.3, t.y * 1.7 - age * 3.0) + seed * 31.0) * 0.6
				+ noise(vec2(t.x * 5.0, t.y * 3.6 - age * 7.0) + seed * 17.0) * 0.4;
		r = mix(length(t), r, smoothstep(0.35, 0.75, age));
	}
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
		vec3 fire = mix(vec3(0.75, 0.07, 0.01), vec3(1.0, 0.33, 0.03), smoothstep(0.1, 0.55, heat));
		fire = mix(fire, vec3(1.0, 0.5, 0.06), smoothstep(0.6, 1.0, heat));
		col = mix(col, fire * (0.95 + heat * 0.75), smoothstep(0.0, 0.25, heat));
		strength = tint.a - 1.0;
	}
	if (tint.a > 2.0) {
		vec4 b = billow(p, q, length(p));
		col = b.rgb;
		a = b.a;
		strength = tint.a - 2.0;
	}
	if (ground > -90.0) {
		// The ground keeps it on its own side.
		a *= smoothstep(ground - 0.35, ground + 0.15, high);
	}
	ALBEDO = col;
	ALPHA = a * strength * (1.0 - smoothstep(0.72, 1.0, age));
}
