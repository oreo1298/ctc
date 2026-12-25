// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Rain, snow, ash and sparks: each instance is one drop that falls through a
// box and starts again. INSTANCE_CUSTOM: x phase, y speed, z sway, w size.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0);
uniform vec3 fall = vec3(0.0, -10.0, 0.0);
uniform float tall = 30.0;
uniform float sway = 0.0;
uniform vec2 size = vec2(0.01, 0.4);
uniform float emit = 1.0;
uniform bool streak = false;
// How far from the lens it begins to show, and shows fully.
uniform vec2 clear = vec2(12.0, 26.0);
global uniform vec2 breeze;

varying float seen;
varying float hot;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = TIME * INSTANCE_CUSTOM.y + INSTANCE_CUSTOM.x * 40.0;
	vec3 v = fall + vec3(breeze.x * 1.6, 0.0, 0.0);
	float gone = mod(t * abs(v.y), tall);
	at += v / max(abs(v.y), 0.01) * gone;
	at.x += sin(t * 1.7 + INSTANCE_CUSTOM.x * 50.0) * sway * INSTANCE_CUSTOM.z;
	at.z += cos(t * 1.3 + INSTANCE_CUSTOM.x * 90.0) * sway * INSTANCE_CUSTOM.z;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 upward = streak ? normalize(-v) : INV_VIEW_MATRIX[1].xyz;
	float s = INSTANCE_CUSTOM.w;
	vec3 p = at + right * VERTEX.x * size.x * s + upward * VERTEX.y * size.y * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	seen = smoothstep(0.0, 2.0, gone) * smoothstep(tall, tall - 3.0, gone);
	// Not right in front of the lens.
	seen *= smoothstep(clear.x, clear.y, distance(at, CAMERA_POSITION_WORLD));
	hot = 0.6 + 0.4 * sin(TIME * 9.0 + INSTANCE_CUSTOM.x * 300.0);
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = streak ? (1.0 - abs(q.x)) * (1.0 - q.y * q.y) : smoothstep(1.0, 0.2, length(q));
	ALBEDO = color.rgb * emit * mix(1.0, hot, step(1.5, emit));
	ALPHA = color.a * a * seen;
}
