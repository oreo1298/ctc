// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Everything built by MeshKit: painted light and dark mapped onto three
// palette colours, worn edges, damp, and what a siege does to it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D paint : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 dark : source_color = vec3(0.3);
uniform vec3 base : source_color = vec3(0.6);
uniform vec3 light : source_color = vec3(0.9);
uniform float scale = 0.5;
uniform float rough = 0.9;
uniform float metal = 0.0;
uniform float relief_depth = 1.0;
uniform float wear = 0.35;
uniform float translucent = 0.0;
uniform float emit = 0.0;
uniform float flicker = 1.0;
uniform float weather = 1.0;
// How damage runs: (1, 1) cracks like stone, anything else splits along the
// grain, in cells this many times narrower along u and v.
uniform vec2 grain = vec2(1.0);
// The realistic looks: colour straight from a scan, dirt, rain and snow.
uniform bool scanned = false;
uniform vec3 tint : source_color = vec3(1.0);
uniform float grime = 0.0;
uniform float wet = 0.0;
uniform float snow = 0.0;

// 0 = fresh, 1 = about to go.
uniform bool brittle = false;
instance uniform float damage = 0.0;
instance uniform float charred = 0.0;
instance uniform float frost = 0.0;
instance uniform float glow = 0.0;
// Indoors or underground: no snow settles here.
instance uniform float sheltered = 0.0;

varying vec3 local;
varying float up;
varying float height;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	return vec2(hash(p), hash(p + 17.7));
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Distance to the nearest crack: borders of jittered cells.
float cracks(vec2 p) {
	vec2 g = floor(p);
	vec2 f = p - g;
	float d1 = 9.0;
	float d2 = 9.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			float d = length(o + hash2(g + o) - f);
			if (d < d1) {
				d2 = d1;
				d1 = d;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return d2 - d1;
}

void vertex() {
	local = VERTEX;
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec4 p = texture(paint, UV * scale);
	float v = p.r * 0.3 + p.g * 0.59 + p.b * 0.11;
	vec3 c = v < 0.5 ? mix(dark, base, smoothstep(0.05, 0.5, v)) : mix(base, light, smoothstep(0.5, 0.98, v));
	c *= mix(vec3(1.0), p.rgb / max(v, 0.05), 0.5);
	if (scanned) {
		c = pow(p.rgb, vec3(2.2)) * tint * 1.5;
	}
	c *= COLOR.rgb;
	// Hand-worn edges.
	float edge = COLOR.a * (0.55 + 0.6 * p.a);
	c = mix(c, scanned ? c * 1.7 : light * COLOR.rgb * 1.05, clamp(edge * wear, 0.0, 1.0));
	// Moss and damp near the ground and on ledges.
	float damp = clamp(UV2.x + smoothstep(1.1, -0.6, height) * 0.5, 0.0, 1.0) * weather;
	float moss = damp * smoothstep(0.35, 0.75, p.a + up * 0.35 - 0.1) * (1.0 - metal);
	c = mix(c, c * vec3(0.62, 0.72, 0.42), moss * 0.8);
	c *= mix(1.0, 0.8, damp * 0.6);

	float r = rough - (p.a - 0.5) * 0.15 - damp * 0.08;
	vec3 n = texture(relief, UV * scale).rgb;
	float depth = relief_depth;
	float soaked = 0.0;
	if (grime > 0.0) {
		// Soot and damp: broad stains, and streaks where rain runs down.
		float stain = noise(local.xy * 0.85 + local.z) * 0.6 + noise(local.xy * 2.9 + 7.0) * 0.4;
		float run = noise(vec2(local.x * 5.0 + local.z * 3.0, local.y * 0.55)) * 0.65 + noise(vec2(local.x * 13.0, local.y * 0.9 + 3.0)) * 0.35;
		float dirt = smoothstep(0.38, 0.78, stain * 0.55 + run * 0.45 + (0.5 - p.a) * 0.22) * weather;
		c = mix(c, c * vec3(0.36, 0.34, 0.31), dirt * grime);
		c *= mix(1.0, 0.72 + 0.5 * hash(vec2(UV2.y * 91.0, 3.0)), 0.5 * weather);
		soaked = wet * weather * clamp(0.45 + run * 0.5 + max(up, 0.0) * 0.5, 0.0, 1.0) * (1.0 - metal);
		c *= 1.0 - 0.45 * soaked;
		r = mix(r, 0.3, soaked * smoothstep(0.75, 0.25, p.a) * 0.85 + soaked * 0.15);
	}

	if (damage > 0.02 && grain != vec2(1.0)) {
		// Straw and timber do not crack, they part: long dark gaps along the
		// grain, in patches, with bruised fibres around them.
		float near = cracks(UV * 2.4 * grain + p.rg * 0.25);
		float patchy = smoothstep(0.75 - damage * 0.7, 1.0 - damage * 0.35, hash(floor(UV * grain * 0.9)) * 0.45 + p.a * 0.75);
		float gap = (1.0 - smoothstep(damage * 0.05, damage * 0.16, near)) * patchy;
		c = mix(c, c * vec3(0.7, 0.62, 0.52), damage * 0.45 * patchy);
		c = mix(c, dark * 0.3, gap * 0.9);
	} else if (damage > 0.02 && !brittle) {
		// Canvas, slates and iron do not crack. They get dirty.
		c *= 1.0 - damage * 0.3 * smoothstep(0.35, 0.8, p.a);
	} else if (damage > 0.02) {
		vec2 q = local.xy * 2.1 + local.z * 0.7 + UV2.y * 5.0 * 0.0;
		float near = cracks(q + p.rg * 0.35);
		float wide = damage * 0.11;
		float line = 1.0 - smoothstep(wide * 0.35, wide, near);
		float fine = 1.0 - smoothstep(0.0, damage * 0.07, cracks(local.xy * 5.3 + local.z));
		float k = max(line, fine * 0.55 * smoothstep(0.3, 0.8, damage));
		c = mix(c, dark * 0.32, k);
		c = mix(c, light * COLOR.rgb, smoothstep(wide, wide * 1.8, near) * (1.0 - smoothstep(wide * 1.8, wide * 3.2, near)) * damage * 0.45);
	}
	if (charred > 0.0) {
		float k = smoothstep(0.0, 0.75, charred + (p.a - 0.5) * 0.4);
		c = mix(c, vec3(0.028, 0.024, 0.022) + v * 0.04, k);
		// Red in the cracks of the char, here and there, breathing.
		float near = cracks(UV * 3.2 * mix(vec2(1.0), grain, 0.6) + p.rg * 0.2);
		float hot = smoothstep(0.42, 0.7, noise(local.xy * 2.3 + local.z * 1.7 + TIME * 0.12));
		float ember = (1.0 - smoothstep(0.015, 0.13, near)) * hot * smoothstep(0.0, 0.25, charred);
		EMISSION = vec3(1.0, 0.2, 0.025) * ember * glow * (2.2 + 0.8 * sin(TIME * 3.1 + UV2.y * 40.0));
	}
	if (frost > 0.0) {
		float k = frost * smoothstep(0.15, 0.7, p.a * 0.5 + up * 0.35 + 0.35);
		c = mix(c, vec3(0.78, 0.9, 0.98), k);
		r = mix(r, 0.22, k);
	}
	if (snow * (1.0 - sheltered) > 0.0) {
		// It lies on what is nearly level, and slides off what is not.
		float lie = smoothstep(0.62, 0.86, up + (noise(local.xz * 9.0 + local.y * 5.0) - 0.5) * 0.2 + (p.a - 0.5) * 0.25) * snow;
		// A dusting caught on rough faces.
		lie = max(lie, smoothstep(0.86, 1.0, p.a + noise(local.xy * 1.7) * 0.2) * 0.4 * snow * smoothstep(-0.1, 0.4, up)) * weather * (1.0 - sheltered);
		c = mix(c, vec3(0.78, 0.82, 0.88), lie);
		r = mix(r, 0.75, lie);
		depth *= 1.0 - lie * 0.7;
	}
	if (emit > 0.0) {
		EMISSION += c * emit * (1.0 - flicker * (0.15 - 0.15 * sin(TIME * 13.0 + UV2.y * 40.0)));
	}
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.08, 1.0);
	METALLIC = metal;
	SPECULAR = 0.35;
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = depth;
	if (translucent > 0.0) {
		BACKLIGHT = c * translucent;
	}
}
