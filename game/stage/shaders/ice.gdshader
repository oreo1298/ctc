// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Pond ice, sawn and stacked. It is drawn solid, and only pretends to be
// clear: clouds, cracks and bubbles are looked up at several depths behind
// the face, along the line of sight.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dark : source_color = vec3(0.05, 0.12, 0.15);
uniform vec3 base : source_color = vec3(0.25, 0.4, 0.45);
uniform vec3 light : source_color = vec3(0.8, 0.88, 0.92);
uniform float scale = 0.5;
uniform float rough = 0.2;
uniform float relief_depth = 0.4;
uniform float snow = 0.0;
// 0: black ice, 1: old ice, full of air.
uniform float cloudy = 0.5;
// A lake: the wind has swept some of it clean.
uniform float swept = 0.0;

instance uniform float damage = 0.0;
instance uniform float charred = 0.0;
instance uniform float frost = 0.0;
instance uniform float glow = 0.0;
instance uniform float sheltered = 0.0;
// 0 = as it was cut, 1 = a puddle.
instance uniform float melt = 0.0;

varying vec3 local;
varying vec3 eye;
varying vec3 face;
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

// A thin bright sheet wherever the noise crosses its middle.
float vein(vec3 p, float width) {
	float n = noise(p) + 0.35 * noise(p * 2.7 + 4.0);
	return 1.0 - smoothstep(0.0, width, abs(n - 0.68));
}

void vertex() {
	if (melt > 0.0) {
		// Sags at the shoulders, and runs down its own sides.
		float run = noise(VERTEX * 3.1);
		VERTEX.xz *= 1.0 - melt * (0.12 + 0.22 * run);
		VERTEX.y -= melt * (0.08 + 0.3 * run) * smoothstep(-0.4, 0.5, VERTEX.y);
	}
	local = VERTEX;
	vec3 cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	eye = VERTEX - cam;
	face = NORMAL;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
}

void fragment() {
	vec4 p = texture(paint, UV * scale);
	vec3 into = normalize(eye);
	// Bent towards the normal, as light going into ice is.
	into = normalize(into - normalize(face) * 0.6);
	vec3 seed = vec3(UV2.y * 17.0, UV2.y * 5.0, 0.0);

	float cloud = 0.0;
	float crack = 0.0;
	float air = 0.0;
	for (int i = 0; i < 3; i++) {
		float d = 0.05 + 0.17 * float(i);
		vec3 q = local + into * d + seed;
		float fade = 1.0 - 0.28 * float(i);
		cloud += noise(q * vec3(1.9, 3.4, 1.9)) * fade;
		crack += vein(q * vec3(1.3, 1.7, 1.3) + float(i) * 7.0, 0.018 + 0.05 * damage) * fade * (0.5 + 0.5 * cloudy);
		// Bubbles rose in strings while it froze.
		vec3 b = q * vec3(15.0, 4.5, 15.0);
		air += smoothstep(0.86, 0.97, noise(b)) * fade * step(0.55, noise(q * 1.3 + 3.0));
	}
	cloud /= 2.16;
	float body = smoothstep(0.62 - 0.4 * cloudy, 1.0 - 0.32 * cloudy, cloud + (p.a - 0.5) * 0.2);
	vec3 c = mix(dark, base, 0.25 + 0.75 * body) * COLOR.rgb;
	c = mix(c, light, clamp(crack * 0.42 + air * 0.4, 0.0, 0.85));

	// The saw left it rough: hoar in the scratches, clear where hands go.
	float saw = noise(vec3(local.x * 2.0, local.y * 60.0, local.z * 2.0) + seed);
	float hoar = smoothstep(0.42, 0.95, p.a * 0.55 + saw * 0.22 + noise(local * 1.1 + seed) * 0.45) * (0.25 + 0.6 * cloudy) * (1.0 - melt);
	c = mix(c, light * 0.92, hoar * 0.55);
	// Edges are bruised white.
	float edge = clamp(COLOR.a * (0.4 + 0.8 * p.a), 0.0, 1.0);
	c = mix(c, light, edge * 0.75 * (1.0 - melt));
	if (damage > 0.02) {
		// Struck ice goes white from the inside.
		float star = vein(local * 3.1 + seed, 0.03 + 0.1 * damage);
		c = mix(c, light, clamp(star * damage * 1.4 + damage * 0.18, 0.0, 0.9));
	}
	float r = rough + hoar * 0.5 + edge * 0.3 + (p.a - 0.5) * 0.1;
	r = mix(r, 0.05, melt);
	c = mix(c, c * 0.75, melt);
	float depth = relief_depth * (1.0 - 0.6 * melt);
	if (frost > 0.0) {
		c = mix(c, light, frost * 0.35);
		r = mix(r, 0.5, frost * 0.5);
	}
	float lie = smoothstep(0.55, 0.85, up + (noise(local * 7.0) - 0.5) * 0.25) * snow * (1.0 - sheltered) * (1.0 - melt);
	if (swept > 0.0) {
		lie *= smoothstep(0.36, 0.56, noise(vec3(local.x * 0.16, 0.0, local.z * 0.3)) * 0.7 + noise(local * vec3(0.9, 0.0, 1.4)) * 0.3);
	}
	c = mix(c, vec3(0.78, 0.82, 0.88), lie);
	r = mix(r, 0.8, lie);
	c = mix(c, c * 0.2, charred * 0.4);

	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.05, 1.0);
	SPECULAR = 0.55;
	NORMAL_MAP = texture(relief, UV * scale).rgb;
	NORMAL_MAP_DEPTH = depth;
	// What light it lets in comes out again, blue.
	BACKLIGHT = base * (0.3 + 0.3 * cloudy) * (1.0 - lie) * (1.0 - swept);
	EMISSION = base * dark * 0.3 * (1.0 - lie) * (1.0 - swept) + vec3(1.0, 0.45, 0.12) * glow * 0.05;
}
