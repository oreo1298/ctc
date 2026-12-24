// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// A photographed sky (180 x 60 degrees), mirrored for the other half of the
// horizon. The lens is long and sees only a few degrees of it, so the picture
// is shown three times smaller than life: whole clouds instead of a blur.
shader_type sky;

uniform sampler2D plate : source_color, filter_linear, repeat_disable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 horizon : source_color;
uniform vec3 sun_glow : source_color;
uniform float glow = 0.15;
// The sun as a pale coin behind the dust: where it hangs (degrees to the
// right, degrees up), how wide, how bright.
uniform vec4 disc = vec4(0.0);
// The moon has seas on it; the sun has not.
uniform float marks = 0.0;
// Set by Weather when lightning strikes.
uniform float flash = 0.0;

float blot(vec2 q, vec2 at, float r) {
	vec2 d = q - at + 0.05 * vec2(sin(q.y * 17.0 + at.x * 9.0), sin(q.x * 19.0 + at.y * 7.0));
	return smoothstep(r, r * 0.45, length(d)) * 0.8;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float zoom = AT_CUBEMAP_PASS ? 1.0 : 3.0;
	float u = atan(d.x, -d.z) * zoom / 3.14159265 + 0.5;
	u = 1.0 - abs(fract(u * 0.5) * 2.0 - 1.0);
	float el = degrees(asin(clamp(d.y, -1.0, 1.0)));
	float v = clamp(1.0 - (el * zoom + 3.0) / 60.0, 0.002, 0.998);
	vec3 c = texture(plate, vec2(u, v)).rgb;
	// Expand the highlights again: the plate is a photograph, not a light.
	float l = dot(c, vec3(0.3, 0.6, 0.1));
	c *= tint * (1.0 + 1.6 * l * l * l);
	c = mix(horizon * 0.8, c, smoothstep(-1.5, 2.5, el));
	c = mix(c, horizon * 0.25, smoothstep(-2.0, -25.0, el));
	c += vec3(0.6, 0.72, 1.0) * flash * (0.35 + l * 2.0);
	if (LIGHT0_ENABLED) {
		float g = max(dot(d, LIGHT0_DIRECTION), 0.0);
		c += sun_glow * glow * (pow(g, 12.0) * 0.5 + pow(g, 220.0) * 2.0);
	}
	if (disc.w > 0.0) {
		vec2 off = vec2(degrees(atan(d.x, -d.z)) - disc.x, el - disc.y);
		float r = length(off);
		vec3 face = sun_glow * disc.w;
		if (marks > 0.0) {
			// Seas, and a face if one has been told to see one.
			vec2 q = off / disc.z;
			float sea = blot(q, vec2(-0.32, 0.34), 0.34) + blot(q, vec2(0.2, 0.42), 0.26) + blot(q, vec2(0.42, 0.05), 0.2)
					+ blot(q, vec2(-0.5, -0.12), 0.36) + blot(q, vec2(-0.08, -0.42), 0.17) + blot(q, vec2(0.12, 0.08), 0.16);
			face *= 1.0 - marks * clamp(sea, 0.0, 1.0);
			face *= 0.82 + 0.18 * sqrt(max(0.0, 1.0 - dot(q, q)));
		}
		c = mix(c, face, smoothstep(disc.z, disc.z * 0.94, r));
		c += sun_glow * disc.w * (0.22 * exp(-r * 0.75) + 0.1 * exp(-r * 0.2)) * (marks > 0.0 ? smoothstep(disc.z * 0.9, disc.z * 1.05, r) : 1.0);
		// Damp air makes a moon out of the whole neighbourhood.
		c += sun_glow * marks * 0.5 * exp(-max(r - disc.z, 0.0) * 0.34) * smoothstep(disc.z * 0.9, disc.z * 1.05, r);
	}
	COLOR = c;
}
