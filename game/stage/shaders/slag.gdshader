// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A slag heap: clinker, ash, and seams that have not gone out yet. Hottest at
// the top, where the last barrow went over.
shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform vec3 ash : source_color = vec3(0.2, 0.165, 0.15);
uniform vec3 clinker : source_color = vec3(0.055, 0.045, 0.045);
uniform vec3 hot_low : source_color = vec3(0.9, 0.12, 0.02);
uniform vec3 hot_high : source_color = vec3(1.0, 0.55, 0.16);

instance uniform float tall = 10.0;
instance uniform float hot = 1.0;

varying vec3 local;

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(
			mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
				mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
				mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local = VERTEX;
	NORMAL = normalize(NORMAL + (vec3(noise(VERTEX * 0.9), noise(VERTEX * 0.9 + 9.0), noise(VERTEX * 0.9 + 17.0)) - 0.5) * 0.7);
}

void fragment() {
	float up = clamp(local.y / tall, 0.0, 1.0);
	float around = atan(local.x, local.z);
	// Everything on it has rolled down from the top.
	float runs = noise(vec3(around * 9.0, up * 1.3, 3.0)) * 0.6 + noise(vec3(around * 23.0, up * 3.0, 7.0)) * 0.4;
	float grit = noise(local * 2.3) * 0.6 + noise(local * 6.0) * 0.4;
	vec3 c = mix(clinker, ash, smoothstep(0.35, 0.75, runs * 0.6 + grit * 0.5));
	ALBEDO = c;
	ROUGHNESS = 1.0;
	// Two or three rivulets from the lip, breaking up on the way.
	float vein = 1.0 - smoothstep(0.0, 0.022, abs(noise(vec3(around * 3.0 + noise(local * 0.35) * 0.5, up * 0.7, 31.0)) - 0.52));
	float reach = smoothstep(0.35, 1.0, up + (grit - 0.5) * 0.35);
	float breath = 0.75 + 0.25 * sin(TIME * 0.7 + around * 5.0 + up * 9.0);
	float coals = smoothstep(0.7, 0.86, grit) * smoothstep(0.55, 0.95, up);
	float heat = (vein * reach * step(0.36, grit) + coals * 0.8) * hot * breath;
	EMISSION = mix(hot_low, hot_high, clamp(heat, 0.0, 1.0)) * heat * 2.6;
}
