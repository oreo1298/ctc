// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// The ground cut open. UV = world x, y; UV2.x = depth below the surface here,
// UV2.y = depth below the turf line.
shader_type spatial;
render_mode diffuse_burley, specular_disabled;

uniform sampler2D soil : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass : source_color;
uniform vec3 soil_dark : source_color;
uniform vec3 soil_mid : source_color;
uniform vec3 soil_light : source_color;
uniform vec3 rock_dark : source_color;
uniform vec3 rock_light : source_color;
// How deep the winter is, in metres.
uniform float snow = 0.0;

float wave(float x, float s) {
	return sin(x * 0.31 + s) * 0.22 + sin(x * 0.83 + s * 2.0) * 0.1 + sin(x * 2.1 + s * 5.0) * 0.045;
}

void fragment() {
	vec4 e = texture(soil, UV * 0.4);
	vec4 r = texture(rock, UV * vec2(0.22, 0.3));
	float d = UV2.y + (e.a - 0.5) * 0.12;
	vec3 humus = mix(soil_dark * 0.7, soil_dark * 1.5, e.g);
	vec3 clay = mix(soil_dark, soil_light, smoothstep(0.15, 0.85, e.g));
	vec3 sand = mix(soil_mid, soil_light * 1.12, smoothstep(0.2, 0.8, e.g));
	vec3 bed = mix(rock_dark, rock_light, smoothstep(0.2, 0.8, r.g));
	vec3 c = mix(humus, clay, smoothstep(0.36, 0.52, d + wave(UV.x, 0.0)));
	c = mix(c, sand, smoothstep(1.32, 1.42, d + wave(UV.x, 2.0)) * (1.0 - smoothstep(1.82, 1.92, d + wave(UV.x, 3.1))));
	c = mix(c, bed, smoothstep(2.95, 3.1, d + wave(UV.x, 4.4) * 1.6));
	c = mix(grass * 0.8, c, smoothstep(0.04, 0.14, UV2.x + (e.a - 0.5) * 0.1));
	if (snow > 0.0) {
		float deep = snow * (0.75 + 0.7 * sin(UV.x * 0.9) * sin(UV.x * 0.37 + 1.0)) + (e.a - 0.5) * 0.05;
		float lie = 1.0 - smoothstep(deep - 0.02, deep + 0.015, UV2.x);
		// Bluer and harder the deeper it is packed.
		c = mix(c, mix(vec3(0.62, 0.66, 0.72), vec3(0.4, 0.46, 0.55), UV2.x / max(deep, 0.01)) * (0.85 + 0.3 * e.g), lie);
	}
	// Darker towards the bottom: the eye belongs up on the castle.
	c *= mix(1.0, 0.55, smoothstep(1.0, 5.0, UV2.y));
	ALBEDO = c;
	NORMAL_MAP = texture(soil_n, UV * 0.4).rgb;
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = 1.0;
}
