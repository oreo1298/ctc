// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform vec3 color : source_color;
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
global uniform vec2 breeze;

varying float fold;

void vertex() {
	float u = UV.x;
	float speed = 4.0 + abs(breeze.x) * 1.5;
	float w = u * 7.0 - TIME * speed + MODEL_MATRIX[3].x;
	float amp = 0.17 * u * (0.7 + 0.3 * sin(TIME * 0.7));
	VERTEX.z += sin(w) * amp;
	VERTEX.y += sin(w * 0.6 + 1.0) * amp * 0.4 - u * u * 0.16 / (1.0 + abs(breeze.x));
	fold = cos(w) * amp * 7.0;
	NORMAL = normalize(vec3(-fold * 0.8, 0.0, 1.0));
}

void fragment() {
	float v = texture(weave, UV * vec2(3.0, 2.0)).g;
	vec3 c = color * (0.75 + v * 0.5);
	// It has been to several of these.
	float torn = texture(weave, UV * vec2(0.9, 0.7)).g + texture(weave, UV.yx * 2.3).g * 0.5;
	if (UV.x > 1.06 - 0.16 * torn) {
		discard;
	}
	float hem = step(0.93, abs(UV.y * 2.0 - 1.0));
	c = mix(c, vec3(0.33, 0.23, 0.1), hem);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	BACKLIGHT = c * 0.5;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
