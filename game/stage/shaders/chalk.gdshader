// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
// A chalk mark that always faces the viewer and is never hidden by walls.
// It is solid and shrinks away instead of fading: anything see-through would be
// taken for sky by the depth of field and smeared.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, cull_disabled;

uniform float strength = 1.0;
varying vec3 tint;

void vertex() {
	tint = COLOR.rgb;
	vec3 at = MODEL_MATRIX[3].xyz;
	// Nearer the viewer along the line of sight, so nothing on stage covers it.
	vec3 eye = CAMERA_POSITION_WORLD - at;
	float near = min(4.0, length(eye) * 0.3) / length(eye);
	float size = length(MODEL_MATRIX[0].xyz) * (1.0 - near) * sqrt(clamp(COLOR.a * strength, 0.0, 1.0));
	at += eye * near;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = at + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float d = length(p) / (0.92 + 0.05 * sin(a * 5.0 + 1.0) + 0.03 * sin(a * 9.0));
	if (d > 1.0) {
		discard;
	}
	ALBEDO = mix(tint, vec3(0.2, 0.13, 0.1), smoothstep(0.78, 0.86, d));
}
