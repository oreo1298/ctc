// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
// Darkens the corners; more so while the player holds their breath.
shader_type canvas_item;
uniform float dark = 0.3;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = dot(p * vec2(0.82, 0.95), p * vec2(0.82, 0.95));
	COLOR = vec4(0.1, 0.03, 0.05, smoothstep(0.55, 1.75, d) * dark);
}
