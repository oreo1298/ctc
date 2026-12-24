// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
shader_type spatial;
// Oils, by somebody who was told to hurry. A face over a brown nowhere, laid on
// in short strokes, varnished, and then left above a fire for forty years.

uniform sampler2D sitter : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 ground : source_color = vec3(0.13, 0.10, 0.07);
uniform float age = 1.0;

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

// Where the nearest dab of paint was put down.
vec2 dab(vec2 uv, float n, out float edge) {
	vec2 g = floor(uv * n);
	vec2 f = fract(uv * n);
	float best = 9.0;
	float next = 9.0;
	vec2 at = uv;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 h = o + hash2(g + o);
			vec2 d = (h - f) * mat2(vec2(1.0, 0.45), vec2(-0.45, 0.6));
			float l = dot(d, d);
			if (l < best) {
				next = best;
				best = l;
				at = (g + h) / n;
			} else {
				next = min(next, l);
			}
		}
	}
	edge = clamp(sqrt(next) - sqrt(best), 0.0, 1.0);
	return at;
}

void fragment() {
	float edge;
	vec2 rough = dab(UV, 70.0, edge);
	vec2 near = mix(UV, rough, 0.62);
	vec4 face = texture(sitter, near);
	vec2 c = UV - vec2(0.42, 0.42);
	vec3 back = ground * (1.7 - 2.1 * dot(c, c) * 2.0) * (0.85 + 0.3 * hash2(rough).x);
	vec3 col = mix(max(back, vec3(0.0)), face.rgb, smoothstep(0.25, 0.75, face.a));
	// Fewer colours than nature, and yellower every winter.
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(vec3(l), col, 0.78) * mix(vec3(1.0), vec3(0.95, 0.80, 0.52), age);
	col *= 0.82 + 0.3 * edge;
	// The varnish has crazed.
	float crack;
	dab(UV + 7.0, 17.0, crack);
	col *= mix(1.0, smoothstep(0.0, 0.05, crack), 0.35 * age);
	ALBEDO = col * 0.95;
	// She can be made out in any light.
	EMISSION = col * 0.07;
	ROUGHNESS = 0.42 + 0.2 * edge;
	SPECULAR = 0.4;
	NORMAL_MAP = vec3(0.5 + (hash2(rough) - 0.5) * 0.16, 1.0);
}
