// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
// The flaps of the king's tent: oiled canvas, laced down the middle.
shader_type canvas_item;

uniform float shut = 0.0;
uniform float aspect = 1.78;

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

void fragment() {
	// 0 at the outer edge, 1 at the middle, for either half.
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float sway = 0.016 * sin(UV.y * 5.0 + shut * 9.0) * (1.0 - shut) + 0.12 * (1.0 - UV.y) * (1.0 - shut);
	float reach = shut * 1.03 + (shut > 0.001 ? sway : -1.0);
	float in_cloth = smoothstep(reach + 0.002, reach - 0.002, side);
	// Folds bunch up as the cloth is drawn aside.
	float u = side / max(reach, 0.02);
	float f = u * 4.0 + 0.4 * sin(UV.y * 2.2 + u * 5.0) + UV.y * 0.6;
	float fold = 0.5 + 0.5 * cos(f * 6.28318);
	float half_id = step(0.5, UV.x);
	vec2 cloth = vec2(u * aspect, UV.y) + half_id * 7.0;
	float stain = noise(cloth * 3.0) * 0.6 + noise(cloth * 11.0) * 0.4;
	float weave = 0.9 + 0.1 * sin(cloth.x * 900.0) * sin(cloth.y * 900.0);
	vec3 col = mix(vec3(0.03, 0.026, 0.022), vec3(0.15, 0.125, 0.095), pow(fold, 1.3) * 0.75 + 0.15);
	col *= mix(0.55, 1.25, stain) * weave;
	// Mud along the bottom, smoke along the top.
	col *= mix(1.0, 0.35, smoothstep(0.75, 1.0, UV.y + stain * 0.12)) * mix(0.6, 1.0, smoothstep(0.0, 0.25, UV.y));
	// A leather edge with eyelets.
	float in_edge = smoothstep(reach - 0.030, reach - 0.027, side);
	col = mix(col, vec3(0.07, 0.042, 0.026) * mix(0.7, 1.3, stain), in_edge);
	vec2 hole = vec2((reach - 0.0145 - side) * 0.5 * aspect, (fract(UV.y * 9.0) - 0.5) / 9.0);
	float r = length(hole);
	col = mix(col, vec3(0.22, 0.17, 0.09), smoothstep(0.0085, 0.0075, r));
	col = mix(col, vec3(0.0), smoothstep(0.0052, 0.0044, r));
	// A soft shadow on the scene beside it.
	float shade = smoothstep(reach + 0.12, reach, side) * 0.55 * step(0.001, shut);
	COLOR = vec4(mix(vec3(0.0), col, in_cloth), max(in_cloth, shade));
}
