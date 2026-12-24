// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Window glass, blown and spun by hand: green at the edge, not quite flat,
// and most of what one sees in it is the sky.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx, shadows_disabled;

uniform vec3 dark : source_color = vec3(0.03, 0.07, 0.05);
uniform vec3 base : source_color = vec3(0.2, 0.32, 0.26);
uniform vec3 light : source_color = vec3(1.0, 0.75, 0.5);
uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rough = 0.06;

instance uniform float damage = 0.0;
instance uniform float charred = 0.0;
instance uniform float frost = 0.0;
instance uniform float glow = 0.0;
instance uniform float sheltered = 0.0;

varying vec3 local;
varying vec3 world;
varying vec3 out_there;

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

// Lines from a blow at `c`, and rings round it.
float star(vec2 p, vec2 c, float seed) {
	vec2 d = p - c;
	float a = atan(d.y, d.x) + noise(d * 3.0 + seed) * 0.35;
	float r = length(d);
	float spokes = abs(fract(a * 1.9 + seed) - 0.5) * r;
	float rings = abs(fract(r * 2.3 + noise(vec2(a * 2.0, seed)) * 0.5) - 0.5) / 2.3;
	return max(1.0 - smoothstep(0.004, 0.012, spokes), (1.0 - smoothstep(0.003, 0.01, rings)) * 0.6 * step(0.45, noise(d * 2.0 + seed)));
}

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_there = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 eye = normalize(world - CAMERA_POSITION_WORLD);
	vec3 n = normalize(out_there);
	if (dot(n, eye) > 0.0) {
		n = -n;
	}
	// Every sheet leans its own way, and none of them is flat.
	float seed = UV2.y * 19.0;
	n += vec3(noise(UV * 1.1 + seed) - 0.5, noise(UV * 1.3 + seed + 7.0) - 0.5, 0.0) * 0.16;
	n = normalize(n);
	float fres = 0.05 + 0.95 * pow(1.0 - clamp(-dot(n, eye), 0.0, 1.0), 3.5);
	vec3 r = reflect(eye, n);
	// The sunset, as far as a window can remember it.
	float up = r.y + 0.12 * noise(vec2(r.x * 5.0 + seed, r.y * 9.0));
	vec3 sky = mix(mix(light, base, 0.35), base * 0.9, smoothstep(0.02, 0.45, up));
	sky = mix(dark * 1.5, sky, smoothstep(-0.2, 0.04, up));
	// Bars of light across it, where the clouds have gaps.
	float bars = smoothstep(0.62, 0.8, noise(vec2((UV.x + UV.y * 0.8) * 1.4 + seed, seed)));
	float dirt = texture(paint, UV * 0.4 + seed).a;
	float edge = COLOR.a;
	float a = clamp(0.06 + fres * 0.42 + bars * 0.1 + edge * 0.4 + (1.0 - dirt) * 0.07, 0.0, 0.8);
	vec3 c = sky * (0.22 + fres * 0.34 + bars * 0.2) + light * edge * 0.12 + base * edge * 0.4;
	if (damage > 0.02) {
		vec2 at = vec2(noise(vec2(seed, 1.0)) - 0.5, noise(vec2(seed, 5.0)) - 0.5) * 1.4;
		float s = star(UV, at, seed) * smoothstep(0.0, 0.3, damage);
		a = clamp(a + s * 0.8, 0.0, 0.95);
		c = mix(c, vec3(0.9, 0.92, 0.88) * 0.6, s * 0.7);
	}
	if (frost > 0.0) {
		float rime = smoothstep(0.25, 0.7, noise(UV * 7.0 + seed) * 0.6 + noise(UV * 23.0) * 0.4 + frost * 0.2);
		a = mix(a, 0.85, rime * frost);
		c = mix(c, vec3(0.75, 0.84, 0.9) * 0.7, rime * frost);
	}
	c = mix(c, dark, charred * 0.7);
	a = mix(a, max(a, 0.6), charred);
	ALBEDO = base * 0.3 * COLOR.rgb;
	EMISSION = c * COLOR.rgb * 0.45;
	ALPHA = a;
	ROUGHNESS = rough;
	// What it reflects is worked out above. Twice is too much sky.
	SPECULAR = 0.0;
}
