// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// What is behind a door: a few worn steps going up into the dark, with a
// lamp somewhere round the corner.
shader_type spatial;
render_mode unshaded;

uniform vec3 stone : source_color = vec3(0.62, 0.46, 0.32);
uniform vec3 lamp : source_color = vec3(1.0, 0.62, 0.28);

void fragment() {
	vec2 p = vec2(UV.x, 1.0 - UV.y);
	// Steps get smaller as they climb.
	float climb = pow(max(p.y, 0.0), 0.8) * 7.0;
	float n = floor(climb);
	float f = fract(climb);
	float tread = smoothstep(0.72, 0.8, f);
	float worn = 0.06 * sin(p.x * 3.14 + n);
	float aside = (p.x - 0.86 + n * 0.03) / 0.42;
	float light = exp(-aside * aside) * exp(-p.y * 1.5);
	vec3 c = stone * (0.05 + light * (0.24 + tread * 0.4 + worn));
	c += lamp * light * 0.07;
	c *= smoothstep(0.0, 0.16, p.x) * 0.85 + 0.15;
	ALBEDO = c * (1.0 - smoothstep(0.45, 0.95, p.y) * 0.85);
}
