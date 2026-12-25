// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Water out of a hose. The strip is bent along the path one drop would take:
// a rod at the nozzle, strings by the middle, rain by the end.
shader_type spatial;
render_mode blend_mix, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform vec3 from;
uniform vec3 going;
uniform float flight = 1.0;
uniform float fall = 9.0;
uniform float drag = 0.25;
// 1 with the pump at work; what is left in the hose after that.
uniform float strength = 1.0;
uniform vec4 body : source_color = vec4(0.52, 0.47, 0.49, 0.62);
uniform vec4 shine : source_color = vec4(1.0, 0.86, 0.72, 1.0);

varying float along;

vec3 path(float t) {
	float e = (1.0 - exp(-drag * t)) / drag;
	return from + vec3(going.x * e, (going.y + fall / drag) * e - fall * t / drag, going.z * e);
}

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
	along = UV.x;
	float t = UV.x * flight;
	vec3 at = path(t);
	// It comes in pushes, one for each time the lever goes down.
	at.y += 0.05 * UV.x * sin(TIME * 8.8 - t * 9.0);
	vec3 way = normalize(path(t + 0.02) - path(t - 0.02));
	vec3 side = normalize(cross(way, CAMERA_POSITION_WORLD - at));
	float wide = mix(0.045, 0.34, UV.x * UV.x) * mix(0.6, 1.0, strength);
	VERTEX = at + side * (UV.y - 0.5) * 2.0 * wide;
	MODELVIEW_MATRIX = VIEW_MATRIX;
}

void fragment() {
	float v = abs(UV.y - 0.5) * 2.0;
	float run = along * flight - TIME * 1.0;
	float strings = noise(vec2(run * 7.0, UV.y * 5.0)) * 0.6 + noise(vec2(run * 19.0, UV.y * 13.0 + 7.0)) * 0.4;
	float beads = noise(vec2(run * 46.0, UV.y * 21.0));
	float loose = smoothstep(0.12, 0.95, along);
	float keep = mix(1.0, smoothstep(0.42, 0.62, mix(strings, beads, loose * 0.55)), loose);
	float edge = 1.0 - smoothstep(mix(0.7, 0.25, loose), 1.0, v);
	float glint = smoothstep(0.6, 0.86, strings) * mix(0.8, 0.45, loose);
	ALBEDO = mix(body.rgb, shine.rgb, glint);
	ALPHA = clamp(body.a + glint * 0.4, 0.0, 1.0) * keep * edge * strength * (1.0 - 0.5 * smoothstep(0.85, 1.0, along));
}
