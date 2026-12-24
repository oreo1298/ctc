// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Sand on the wind: grains as short streaks, and wide thin veils that run
// along the ground. INSTANCE_CUSTOM: x phase, y pace, z bob, w size.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;

uniform vec4 color : source_color = vec4(1.0);
// How far the wind has carried things since the start, metres, and how hard
// it blows now: 0 calm, 1 the worst of a gust.
uniform float carried = 0.0;
uniform float gust = 0.0;
uniform float heading = 1.0;
uniform vec2 size = vec2(0.3, 0.012);
uniform bool veil = false;

varying float seen;
varying float seed;

const float WIDE = 120.0;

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
	vec3 at = MODEL_MATRIX[3].xyz;
	float way = mod(INSTANCE_CUSTOM.x * WIDE + carried * INSTANCE_CUSTOM.y, WIDE);
	at.x = 24.0 + (way - WIDE * 0.5) * heading;
	at.y += sin(way * 0.21 + INSTANCE_CUSTOM.x * 50.0) * INSTANCE_CUSTOM.z;
	float s = INSTANCE_CUSTOM.w;
	vec2 e = size * s;
	e.x *= veil ? 1.0 : 0.5 + gust * 1.6;
	vec3 along = normalize(vec3(heading, cos(way * 0.21 + INSTANCE_CUSTOM.x * 50.0) * INSTANCE_CUSTOM.z * 0.21, 0.0));
	vec3 p = at + along * VERTEX.x * e.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y * e.y;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
	seen = smoothstep(0.0, 8.0, way) * smoothstep(WIDE, WIDE - 8.0, way);
	seen *= smoothstep(12.0, 24.0, distance(at, CAMERA_POSITION_WORLD));
	seen *= mix(0.4, 1.0, gust);
	seed = INSTANCE_CUSTOM.x * 91.0;
}

void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float a = (1.0 - q.y * q.y) * (1.0 - q.x * q.x);
	if (veil) {
		float n = noise(vec2(UV.x * 5.0 - carried * 0.12, UV.y * 2.0) + seed);
		n = n * 0.6 + 0.4 * noise(vec2(UV.x * 16.0 - carried * 0.3, UV.y * 5.0) + seed);
		a *= smoothstep(0.3, 0.85, n) * a;
	}
	ALBEDO = color.rgb;
	ALPHA = color.a * a * seen;
}
