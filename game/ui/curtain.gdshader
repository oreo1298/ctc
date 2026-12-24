// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
// Two halves of heavy crimson velvet with a gold hem.
shader_type canvas_item;

uniform float shut = 0.0;
uniform float aspect = 1.78;

void fragment() {
	// 0 at the outer edge, 1 at the middle, for either half.
	float side = 1.0 - abs(UV.x * 2.0 - 1.0);
	float sway = 0.016 * sin(UV.y * 5.0 + shut * 9.0) * (1.0 - shut) + 0.05 * (1.0 - UV.y) * (1.0 - shut);
	float reach = shut * 1.03 + (shut > 0.001 ? sway : -1.0);
	float in_cloth = smoothstep(reach + 0.002, reach - 0.002, side);
	// Folds bunch up as the cloth is drawn aside.
	float u = side / max(reach, 0.02);
	float f = u * 9.0 + 0.25 * sin(UV.y * 3.0 + u * 7.0);
	float fold = 0.5 + 0.5 * cos(f * 6.28318);
	float deep = 0.5 + 0.5 * cos(f * 6.28318 * 0.5 + 1.0);
	vec3 col = mix(vec3(0.17, 0.012, 0.03), vec3(0.62, 0.055, 0.075), pow(fold, 1.4) * 0.8 + 0.2 * deep);
	col += vec3(0.22, 0.07, 0.05) * pow(fold, 9.0);
	col *= mix(1.0, 0.55, UV.y * UV.y) * mix(0.75, 1.0, smoothstep(0.0, 0.12, UV.y));
	float hem = smoothstep(0.925, 0.93, UV.y) - smoothstep(0.965, 0.97, UV.y);
	float tassel = step(0.97, UV.y) * step(0.35, fract(UV.x * aspect * 46.0));
	vec3 gold = mix(vec3(0.42, 0.24, 0.06), vec3(1.0, 0.8, 0.36), fold);
	col = mix(col, gold, max(hem, tassel * 0.9));
	float lip = smoothstep(reach - 0.018, reach - 0.012, side) * (1.0 - step(0.97, UV.y));
	col = mix(col, gold * 0.9, lip * (1.0 - smoothstep(0.985, 1.0, shut)));
	// A soft shadow on the scene beside it.
	float shade = smoothstep(reach + 0.09, reach, side) * 0.45 * step(0.001, shut);
	COLOR = vec4(mix(vec3(0.0), col, in_cloth), max(in_cloth, shade));
}
