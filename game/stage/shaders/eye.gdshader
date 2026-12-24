// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// An eyeball, drawn on a polar map: the middle of the picture is straight
// ahead. COLOR.rgb is the iris, COLOR.a how badly they slept.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

instance uniform float fear : instance_index(2) = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 q = UV - 0.5;
	float d = length(q) / 0.194;
	float a = atan(q.y, q.x);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 white = mix(vec3(0.5, 0.46, 0.42), vec3(0.34, 0.13, 0.1), smoothstep(1.1, 2.4, d) * (0.35 + COLOR.a * 0.6));
	float vein = smoothstep(0.1, 0.0, abs(noise(vec2(a * 9.0, d * 3.0)) - 0.5)) * smoothstep(1.2, 2.0, d);
	white = mix(white, vec3(0.45, 0.07, 0.05), vein * COLOR.a * 0.8);
	float fibre = noise(vec2(a * 22.0, d * 2.0)) * 0.6 + noise(vec2(a * 51.0, d * 3.0)) * 0.4;
	vec3 iris = tint * (0.3 + 0.8 * fibre) * mix(1.15, 0.45, d);
	iris = mix(iris, tint * 0.05, smoothstep(0.66, 0.95, d));
	float pupil = mix(0.44, 0.24, fear);
	iris *= smoothstep(pupil - 0.05, pupil + 0.05, d);
	vec3 ball = mix(iris, white, smoothstep(0.94, 1.08, d));
	// The upper lid and its lashes keep the top of the eye in shade.
	ALBEDO = ball * mix(0.3, 1.0, smoothstep(-0.2, 0.0, q.y));
	ROUGHNESS = 0.07;
	SPECULAR = 0.55;
	SSS_STRENGTH = 0.1;
}
