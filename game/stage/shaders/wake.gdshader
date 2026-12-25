// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// What a shot leaves hanging in the air behind it (Trail). The pattern belongs
// to the air, not to the shot, so it stays where it is while the shot goes on.
// UV: x = age 0..1, y = 0..1 across. UV2: where in the world, in metres.
shader_type spatial;
render_mode blend_premul_alpha, depth_draw_never, unshaded, cull_disabled, shadows_disabled, fog_disabled;

// Its colour, and how much of it there is.
uniform vec4 air : source_color = vec4(0.8, 0.78, 0.72, 0.2);
// 1 for something that burns on its way.
uniform float burning = 0.0;
uniform vec3 soot : source_color = vec3(0.12, 0.11, 0.1);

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

void fragment() {
	float age = UV.x;
	float off = abs(UV.y * 2.0 - 1.0);
	float n = noise(UV2 * 1.7) * 0.5 + noise(UV2 * 4.1 + 7.0) * 0.33 + noise(UV2 * 9.3 + 3.0) * 0.17;
	// Torn at the edges, and more so the longer it hangs there.
	float body = 1.0 - off + (n - 0.5) * (0.7 + age * 0.9);
	float wisp = smoothstep(age * 0.55, age * 0.55 + 0.75, body) * (1.0 - smoothstep(0.9, 1.0, off));
	float much = wisp * air.a * pow(1.0 - age, 1.4);
	vec3 col = air.rgb * much;
	if (burning > 0.0) {
		float f = age / 0.5;
		float lick = noise(UV2 * vec2(2.3, 2.9) + vec2(0.0, -TIME * 2.6)) * 0.6
				+ noise(UV2 * 6.1 + vec2(0.0, -TIME * 5.0)) * 0.4;
		float flame = 1.05 - f - off * (0.65 + f * 0.7) + (lick - 0.5) * 1.35;
		float fire = smoothstep(0.02, 0.4, flame) * (1.0 - smoothstep(0.8, 1.0, off));
		vec3 c = mix(vec3(0.7, 0.07, 0.01), vec3(1.0, 0.33, 0.04), smoothstep(0.08, 0.4, flame));
		c = mix(c, vec3(1.0, 0.6, 0.18), smoothstep(0.45, 1.0, flame));
		c *= mix(1.1, 2.1, smoothstep(0.2, 1.1, flame));
		float smoke = wisp * 0.75 * smoothstep(0.12, 0.4, age) * (1.0 - smoothstep(0.55, 1.0, age));
		col = soot * smoke * (1.0 - fire) + c * fire;
		much = smoke * (1.0 - fire) + fire * 0.7;
	}
	ALBEDO = col;
	ALPHA = much;
}
