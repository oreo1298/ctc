// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
// A chalk mark that always faces the viewer and is never hidden by walls.
shader_type spatial;
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled, cull_disabled;

uniform float strength = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	float s = length(MODEL_MATRIX[0].xyz);
	mat4 face = mat4(
		INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float edge = 0.8 + 0.09 * sin(a * 5.0 + 1.0) + 0.05 * sin(a * 9.0);
	float d = length(p);
	float ink = smoothstep(edge, edge - 0.22, d);
	float rim = smoothstep(edge + 0.2, edge - 0.05, d) - ink;
	ALBEDO = mix(vec3(0.16, 0.1, 0.07), tint.rgb, ink / max(ink + rim, 0.001));
	ALPHA = (ink + rim * 0.45) * tint.a * strength;
}
