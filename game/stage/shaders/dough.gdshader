// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Dough: pale, tight, dusted with flour, and never quite still. `melt` bakes
// it, from the outside in, to a crust with splits in it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 dark : source_color = vec3(0.45, 0.33, 0.2);
uniform vec3 base : source_color = vec3(0.8, 0.68, 0.5);
uniform vec3 light : source_color = vec3(0.95, 0.88, 0.75);

instance uniform float damage = 0.0;
instance uniform float charred = 0.0;
instance uniform float frost = 0.0;
instance uniform float glow = 0.0;
instance uniform float sheltered = 0.0;
instance uniform float melt = 0.0;

varying vec3 local;
varying float up;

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
	// It breathes.
	float slow = noise(VERTEX * 0.9 + vec3(0.0, TIME * 0.22, 0.0));
	VERTEX += NORMAL * (slow - 0.5) * 0.12 * (1.0 - melt) * (1.0 - frost);
	local = VERTEX;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	float broad = noise(local * 1.7 + 3.0);
	float skin = noise(local * 9.0) * 0.5 + noise(local * 23.0) * 0.5;
	vec3 c = mix(base, light, smoothstep(0.35, 0.75, broad * 0.6 + skin * 0.4));
	// Bubbles just under the surface.
	float b = noise(local * 5.2 + vec3(0.0, TIME * 0.05 * (1.0 - melt), 0.0));
	float blister = smoothstep(0.72, 0.8, b);
	c = mix(c, light, blister * 0.5 * (1.0 - melt));
	c = mix(c, dark * 1.5, smoothstep(0.64, 0.7, b) * (1.0 - blister) * 0.3 * (1.0 - melt));
	float flour = smoothstep(0.35, 0.9, up) * smoothstep(0.35, 0.6, skin * 0.7 + broad * 0.5);
	c = mix(c, vec3(0.93, 0.9, 0.84), flour * 0.6 * (1.0 - melt * 0.5));
	float r = mix(0.62, 0.95, flour);
	if (melt > 0.0) {
		float done = smoothstep(0.0, 0.6, melt * 1.5 - 0.5 + (skin - 0.5) * 0.4 + (broad - 0.4) * 0.5 + max(up, 0.0) * 0.2);
		vec3 crust = mix(vec3(0.42, 0.2, 0.07), vec3(0.16, 0.06, 0.02), smoothstep(0.4, 0.75, broad + (skin - 0.5) * 0.5));
		c = mix(c, crust, done);
		// Where it went on rising after the outside had made up its mind.
		float split = abs(noise(local * vec3(1.6, 0.8, 1.6) + 11.0) - 0.5);
		float crumb = (1.0 - smoothstep(0.012, 0.05, split)) * melt;
		c = mix(c, vec3(0.85, 0.7, 0.45), crumb);
		r = mix(r, 0.55, done * (1.0 - crumb));
	}
	c = mix(c, vec3(0.8, 0.86, 0.92), frost * 0.45);
	c = mix(c, vec3(0.03, 0.02, 0.02), charred * 0.7);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = r;
	SPECULAR = 0.35;
	BACKLIGHT = base * 0.25 * (1.0 - melt);
	NORMAL = normalize(NORMAL + vec3(noise(local * 13.0) - 0.5, noise(local * 13.0 + 5.0) - 0.5, 0.0) * 0.35);
}
