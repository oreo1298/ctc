// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
// A chalk mark that always faces the viewer and is never hidden by walls. It
// writes depth, or the depth of field would take it for sky and smear it away.
shader_type spatial;
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled, cull_disabled;

uniform float strength = 1.0;
varying vec4 tint;

void vertex() {
	tint = COLOR;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 at = MODEL_MATRIX[3].xyz;
	// Nearer the viewer along the line of sight, so nothing on stage covers it.
	vec3 eye = CAMERA_POSITION_WORLD - at;
	float near = min(4.0, length(eye) * 0.3) / length(eye);
	at += eye * near;
	size *= 1.0 - near;
	vec3 w = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = w;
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
	if (ALPHA < 0.04) {
		discard;
	}
}
