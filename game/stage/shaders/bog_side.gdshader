// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// The bog seen through the slice. It is not a thing one sees through.
shader_type spatial;
render_mode specular_disabled, shadows_disabled;

uniform vec3 mud : source_color = vec3(0.05, 0.045, 0.035);
uniform vec3 weed : source_color = vec3(0.2, 0.25, 0.09);
uniform float surface_y = 0.0;

varying vec3 w;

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
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float top = surface_y - 0.02 + sin(w.x * 1.7 + TIME * 0.5) * 0.02;
	if (w.y > top) {
		discard;
	}
	float d = top - w.y;
	// Peat: hundreds of years of the same summer, laid flat.
	float lie = w.y + 0.25 * noise(vec2(w.x * 0.22, w.y * 0.4)) + 0.05 * noise(vec2(w.x * 1.7, 2.0));
	float bed = noise(vec2(w.x * 0.12, lie * 5.0)) * 0.55 + noise(vec2(w.x * 0.5, lie * 17.0)) * 0.3
			+ noise(vec2(w.x * 6.0, lie * 38.0)) * 0.15;
	vec3 c = mix(mud * 0.7, vec3(0.115, 0.082, 0.05), smoothstep(0.35, 0.75, bed));
	c *= mix(1.25, 0.6, smoothstep(0.0, 5.5, d));
	// The top of it is not so much ground as an opinion.
	float wet = smoothstep(1.7, 0.2, d + 0.5 * noise(vec2(w.x * 0.7 + TIME * 0.03, 3.0)));
	c = mix(c, vec3(0.055, 0.062, 0.036) * (0.7 + 0.8 * noise(vec2(w.x * 1.6 + TIME * 0.05, w.y * 1.6))), wet);
	// Whatever is coming up for air.
	for (int i = 0; i < 3; i++) {
		float s = 1.1 + float(i) * 0.7;
		vec2 q = vec2(w.x * s + float(i) * 3.7, w.y * s - TIME * (0.35 + 0.1 * float(i)));
		vec2 cell = floor(q);
		vec2 at = vec2(hash(cell), hash(cell + 5.1)) * 0.6 + 0.2;
		float r = 0.05 + 0.06 * hash(cell + 2.2);
		float e = length(fract(q) - at);
		float on = step(0.72, hash(cell + 9.4));
		c += on * smoothstep(r, r * 0.7, e) * smoothstep(r * 0.35, r * 0.95, e) * vec3(0.10, 0.10, 0.07);
	}
	c = mix(c, weed * 0.8, 1.0 - smoothstep(0.03, 0.12, d + 0.05 * noise(vec2(w.x * 9.0, 1.0))));
	ALBEDO = c;
	EMISSION = c * 0.12;
	ROUGHNESS = 1.0;
}
