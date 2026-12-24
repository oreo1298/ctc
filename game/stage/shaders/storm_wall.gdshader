// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A wall of dust a mile high, still a long way off and in no hurry.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never, fog_disabled;

uniform vec3 lit : source_color = vec3(0.8, 0.6, 0.35);
uniform vec3 dark : source_color = vec3(0.3, 0.2, 0.1);
uniform vec3 haze : source_color = vec3(0.6, 0.5, 0.35);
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

// The nearest of a crowd of round heads: x = how high it stands here,
// yz = which way its surface leans.
vec3 heads(vec2 p) {
	vec2 i = floor(p);
	float sum = 0.0;
	vec3 all = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 c = i + vec2(float(x), float(y));
			vec2 at = c + 0.5 + (vec2(hash(c), hash(c + 17.3)) - 0.5) * 0.9;
			float r = 0.62 + 0.38 * hash(c + 41.7);
			vec2 d = (p - at) / r;
			float h = sqrt(max(0.0, 1.0 - dot(d, d))) * r;
			// Where two meet they run into each other: it is only dust.
			float w = exp(h * 9.0);
			all += vec3(h, d * step(0.001, h)) * w;
			sum += w;
		}
	}
	return all / sum;
}

void fragment() {
	float y = 1.0 - UV.y;
	float t = TIME * 0.01;
	vec2 p = vec2(UV.x * 26.0 - t * 2.0, y * 4.0 - t) + seed;
	p += (vec2(noise(p * 0.9), noise(p * 0.9 + 7.0)) - 0.5) * 0.7;
	float h = 0.0;
	vec2 lean = vec2(0.0);
	float a = 1.0;
	float s = 1.0;
	for (int i = 0; i < 4; i++) {
		vec3 k = heads(p * s + float(i) * 11.3);
		h += k.x * a;
		lean += k.yz * a;
		s *= 2.1;
		a *= 0.52;
	}
	// Highest on the right, where it is coming from.
	float top = mix(0.34, 0.84, smoothstep(0.1, 0.85, UV.x)) * (0.72 + 0.4 * noise(vec2(UV.x * 7.0 + seed, 2.0)));
	float edge = top + (h - 0.8) * 0.13 - y;
	float light = clamp(0.42 + dot(lean, vec2(-0.3, 0.42)) + (h - 0.8) * 0.35, 0.0, 1.0);
	light *= smoothstep(-0.1, 0.9, y / top);
	vec3 c = mix(dark, lit, light);
	ALBEDO = mix(haze, c, smoothstep(0.0, 0.62, y) * 0.8);
	ALPHA = smoothstep(0.0, 0.035, edge) * smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
}
