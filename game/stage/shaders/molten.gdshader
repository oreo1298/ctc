// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Bronze that is still making up its mind what to be. `melt` cools it: skin
// first, then all of it. Also what is inside a furnace.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 dark : source_color = vec3(0.75, 0.08, 0.01);
uniform vec3 base : source_color = vec3(1.0, 0.38, 0.05);
uniform vec3 light : source_color = vec3(1.0, 0.82, 0.4);
uniform float emit = 3.0;

instance uniform float damage = 0.0;
instance uniform float charred = 0.0;
instance uniform float frost = 0.0;
instance uniform float glow = 0.0;
instance uniform float sheltered = 0.0;
instance uniform float melt = 0.0;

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
}

void fragment() {
	vec3 q = local * 4.0 + vec3(UV2.y * 31.0, TIME * 0.35 * (1.0 - melt), 0.0);
	float heat = noise(q) * 0.6 + noise(q * 2.7 + 4.0) * 0.4;
	// Scum on top, and light between it.
	float crack = 1.0 - smoothstep(0.0, 0.16, abs(heat - 0.5));
	float cold = max(melt, frost);
	float hot = clamp(heat * 1.25 + crack * 0.4 - cold * 1.7, 0.0, 1.0);
	vec3 c = mix(dark, base, smoothstep(0.1, 0.5, hot));
	c = mix(c, light, smoothstep(0.55, 1.0, hot));
	ALBEDO = mix(vec3(0.05, 0.02, 0.01), vec3(0.33, 0.24, 0.12), cold);
	METALLIC = 0.8 * cold;
	ROUGHNESS = mix(0.9, 0.42, cold);
	EMISSION = c * emit * hot * (1.0 - smoothstep(0.75, 1.0, cold));
}
