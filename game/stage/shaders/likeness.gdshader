// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Half the family, in oils on board. Where the paint stops there is a finger's
// width of lime, which is the only honest thing about it.
shader_type spatial;

uniform sampler2D sitter : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(0.9, 1.9);
uniform float foot = -0.8;
uniform vec3 lime : source_color = vec3(0.72, 0.68, 0.58);

varying vec2 spot;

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

void vertex() {
	spot = VERTEX.xy;
}

void fragment() {
	vec2 uv = vec2(spot.x / size.x + 0.5, 1.0 - (spot.y - foot) / size.y);
	float edge;
	// Dabs as wide as they are tall: the picture is not square.
	vec2 way = vec2(size.x / size.y, 1.0);
	vec2 rough = dab(uv * way, 95.0, edge) / way;
	vec4 face = textureLod(sitter, mix(uv, rough, 0.55), 0.0);
	vec3 col = face.rgb;
	float l = dot(col, vec3(0.3, 0.59, 0.11));
	// He ran out of black, and of white.
	col = mix(vec3(l), col, 1.12);
	col = mix(vec3(0.010, 0.009, 0.010), col * vec3(1.02, 0.96, 0.84), smoothstep(-0.02, 0.05, l) * 0.9 + 0.1);
	// Kept a little under life, or the moon would find them out at once.
	col *= (0.86 + 0.25 * edge) * 0.72;
	float on = smoothstep(0.35, 0.65, face.a);
	ALBEDO = mix(lime * 0.6 * (0.85 + 0.2 * hash2(floor(spot * 60.0)).x), col, on);
	EMISSION = ALBEDO * 0.05;
	ROUGHNESS = mix(0.9, 0.45 + 0.2 * edge, on);
	SPECULAR = 0.35;
}
