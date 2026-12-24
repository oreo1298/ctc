// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Bad air: a soft heap of it that fills a cellar and leans out of the windows.
// Drawn plainer than nature intended, since it matters where it ends.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.55, 0.62, 0.2);
uniform float thick = 0.5;
uniform float seed = 0.0;
uniform float floor_y = 0.0;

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

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float d = length(q);
	float a = atan(q.y, q.x);
	float t = TIME * 0.22 + seed;
	vec2 s = q * 2.3 + vec2(sin(t + q.y * 2.0), cos(t * 0.8 + q.x * 2.2)) * 0.35;
	float n = noise(s * 1.3 + seed + vec2(t * 0.5, -t * 0.3)) * 0.55 + noise(s * 3.1 - vec2(t * 0.7, t * 0.4)) * 0.3
			+ noise(s * 7.0 + t) * 0.15;
	float edge = 0.86 + 0.20 * (noise(vec2(cos(a), sin(a)) * 2.4 + seed + t * 0.6) - 0.4);
	float body = smoothstep(edge, edge - 0.35, d) * (0.25 + 1.0 * n);
	// The skin of it, so that one can see how far it has got.
	float rim = smoothstep(0.17, 0.0, abs(d - edge + 0.12)) * (0.2 + 0.7 * n);
	ALBEDO = color * (0.55 + 0.75 * n) + color * rim * 0.5;
	// It is heavier than people think, and lies along the floor.
	float lie = smoothstep(floor_y - 0.05, floor_y + 0.25, w.y) * mix(1.25, 0.75, smoothstep(-0.6, 0.8, -q.y));
	ALPHA = clamp((body * 0.8 + rim * 0.3) * thick * lie, 0.0, 0.85);
}
