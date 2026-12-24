// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Small lights over a bog that go out when they are looked at for long.
// INSTANCE_CUSTOM: x phase, y pace, z kind, w size.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never, fog_disabled;

varying float lit;
varying float kind;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float ph = INSTANCE_CUSTOM.x * 90.0;
	float t = TIME * INSTANCE_CUSTOM.y * 0.35 + ph;
	at += vec3(sin(t) * 1.6 + sin(t * 2.7) * 0.5, sin(t * 1.9 + ph) * 0.45, cos(t * 0.8) * 1.0);
	// One in six is a big slow one; the rest are only insects.
	kind = step(0.84, INSTANCE_CUSTOM.z);
	float s = INSTANCE_CUSTOM.w * mix(0.055, 0.42, kind);
	vec3 p = at + INV_VIEW_MATRIX[0].xyz * VERTEX.x * s + INV_VIEW_MATRIX[1].xyz * VERTEX.y * s;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	float on = sin(TIME * INSTANCE_CUSTOM.y * mix(1.7, 0.5, kind) + ph * 3.0);
	lit = smoothstep(-0.1, 0.7, on) * smoothstep(9.0, 20.0, distance(at, CAMERA_POSITION_WORLD));
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float core = smoothstep(mix(0.5, 0.2, kind), 0.0, d);
	float halo = pow(max(0.0, 1.0 - d), 2.5);
	vec3 c = mix(vec3(0.85, 1.0, 0.35), vec3(0.45, 0.95, 0.75), kind);
	ALBEDO = c * (core * mix(2.4, 1.1, kind) + halo * mix(0.35, 0.28, kind)) * lit;
}
