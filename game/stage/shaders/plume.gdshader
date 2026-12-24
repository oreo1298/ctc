// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Smoke from something burning beyond the hill, lit from below.
shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 smoke : source_color = vec3(0.1, 0.08, 0.08);
uniform vec3 fire : source_color = vec3(1.0, 0.35, 0.08);
uniform float seed = 0.0;
uniform float lean = 0.5;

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

float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int i = 0; i < 5; i++) {
		s += a * noise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return s;
}

void fragment() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	vec2 q = vec2(UV.x * 3.0, h * 4.0 - TIME * 0.09) + seed;
	float warp = fbm(q * 1.2) - 0.5;
	float mid = 0.2 + lean * pow(h, 1.4) * 0.55 + warp * 0.16 * (0.2 + h);
	float wide = 0.03 + 0.2 * pow(h, 0.8);
	float body = smoothstep(wide, wide * 0.25, abs(UV.x - mid));
	float puff = fbm(q * 2.6 + warp * 2.0);
	float a = body * smoothstep(0.22, 0.62, puff + 0.22 * (1.0 - h)) * smoothstep(1.0, 0.55, h);
	float heat = pow(1.0 - h, 9.0);
	ALBEDO = mix(smoke * (0.5 + puff * 1.4), fire * 2.2, clamp(heat * 1.4 * puff, 0.0, 1.0));
	ALPHA = a * 0.85;
}
