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
// Set by Weather when lightning strikes.
uniform float flash = 0.0;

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
	COLOR = c;
}
