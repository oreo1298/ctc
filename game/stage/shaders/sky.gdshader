// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// The painted backcloth: a soft gradient and gouache clouds with flat bases,
// different for every castle (seed).
shader_type sky;
render_mode use_quarter_res_pass;

uniform vec3 top : source_color;
uniform vec3 middle : source_color;
uniform vec3 horizon : source_color;
uniform vec3 cloud : source_color;
uniform vec3 cloud_shade : source_color;
uniform vec3 sun_glow : source_color;
uniform float cover = 0.5;
uniform float seed = 0.0;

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

// Heaped clouds: overlapping round puffs on a flat base at height `base`.
float bank(vec2 uv, float base, float size, float s, out float shade) {
	vec2 q = vec2(uv.x / size, (uv.y - base) / size);
	q += (vec2(fbm(q * 2.3 + s), fbm(q * 2.3 - s)) - 0.5) * 0.34;
	float d = -9.0;
	shade = 0.0;
	float cell = floor(q.x);
	for (int i = -2; i <= 2; i++) {
		float c = cell + float(i);
		// Which heap this puff belongs to, and how big that heap is.
		float heap = noise(vec2(c * 0.23 + s * 5.0, s));
		float big = smoothstep(1.0 - cover, 1.25 - cover, heap);
		if (big <= 0.0) {
			continue;
		}
		for (int k = 0; k < 2; k++) {
			float h1 = hash(vec2(c, s + float(k) * 3.0));
			float h2 = hash(vec2(c + 0.5, s + float(k) * 7.0));
			float r = (0.45 + 0.55 * h1) * big * (k == 0 ? 1.0 : 0.72);
			vec2 at = vec2(c + 0.5 + (h2 - 0.5) * 0.9, r * 0.55 + float(k) * big * 0.62 * h2);
			float e = r - length(q - at);
			if (e > d) {
				d = e;
			}
			shade = max(shade, smoothstep(-0.2, 0.9, (q.y - at.y) / max(r, 0.05) + 0.25) * smoothstep(-0.05, 0.1, e));
		}
	}
	float low = smoothstep(-0.02, 0.09, q.y);
	return smoothstep(0.0, 0.09, d) * low;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = d.y;
	vec3 c = mix(horizon, middle, smoothstep(-0.02, 0.13, h));
	c = mix(c, top, smoothstep(0.1, 0.5, h));
	// Brush streaks in the wash.
	vec2 uv = vec2(atan(d.x, -d.z), h);
	c *= 0.985 + 0.03 * fbm(vec2(uv.x * 5.0 + seed, uv.y * 60.0));
	if (h > -0.02) {
		float sh;
		for (int i = 0; i < 3; i++) {
			float s = seed + float(i) * 7.31;
			float base = 0.02 + 0.06 * float(i) + 0.02 * hash(vec2(s, 2.0));
			float size = 0.03 + 0.022 * float(i);
			float a = bank(uv, base, size, s, sh);
			vec3 lit = mix(cloud_shade, cloud, smoothstep(0.15, 0.75, sh));
			lit = mix(lit, horizon, 0.45 - 0.16 * float(i));
			c = mix(c, lit, a * 0.93);
		}
	}
	if (LIGHT0_ENABLED) {
		float g = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += sun_glow * (pow(g, 24.0) * 0.12 + pow(g, 700.0) * 2.0);
	}
	COLOR = c;
}
