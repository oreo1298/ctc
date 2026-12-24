// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Candles, torches and hearths. Each flame is one card that turns to the
// camera and stands upright whatever its holder does (Props.flame).
// UV: x -1..1 across, y 0..1 up. UV2: x = size, y = a random number.
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled;

varying flat vec2 kind;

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
	kind = UV2;
	vec2 span = vec2(0.05, 0.17) * UV2.x;
	vec3 root = (MODEL_MATRIX * vec4(VERTEX - vec3(UV * span, 0.0), 1.0)).xyz;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = root + right * UV.x * span.x + vec3(0.0, UV.y * span.y, 0.0);
}

void fragment() {
	float wild = smoothstep(0.9, 2.6, kind.x);
	float t = TIME * mix(1.1, 1.9, wild) + kind.y * 57.0;
	float y = UV.y;
	float n = noise(vec2(UV.x * 1.3 + kind.y * 9.0, y * 2.4 - t * 1.7)) - 0.5;
	float m = noise(vec2(UV.x * 3.1 + kind.y * 5.0, y * 5.0 - t * 3.3)) - 0.5;
	float x = UV.x + (n * 1.1 + m * 0.5) * y * mix(0.35, 1.1, wild) + sin(t * 1.3) * 0.12 * y;
	// A drop: round at the wick, drawn out at the tip.
	float wide = pow(max(y, 0.0), 0.42) * pow(max(1.0 - y, 0.0), mix(1.0, 0.75, wild)) * 1.35;
	float d = abs(x) / max(wide, 0.001);
	float body = 1.0 - smoothstep(mix(0.62, 0.35, wild), 1.0, d);
	// Big fires tear into tongues.
	float torn = noise(vec2(x * 2.6 + kind.y * 31.0, y * 3.2 - t * 2.4)) + noise(vec2(x * 6.0, y * 7.0 - t * 4.6)) * 0.4;
	body *= mix(1.0, smoothstep(0.2, 0.62, torn + 0.75 - y * 0.95), wild);
	float heat = body * (1.0 - 0.75 * y) * (1.0 - 0.45 * d);
	vec3 c = mix(vec3(0.85, 0.12, 0.015), vec3(1.0, 0.42, 0.07), smoothstep(0.08, 0.35, heat));
	c = mix(c, vec3(1.0, 0.78, 0.36), smoothstep(0.35, 0.7, heat));
	// The blue at the foot of a candle.
	c = mix(c, vec3(0.12, 0.2, 0.6), (1.0 - wild) * smoothstep(0.16, 0.02, y));
	ALBEDO = c * mix(1.5, 5.0, smoothstep(0.1, 0.75, heat));
	ALPHA = clamp(body * mix(1.0, 0.9, wild), 0.0, 1.0);
}
