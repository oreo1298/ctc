// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// One bank of the sea of cloud: an upright sheet with a picture of billows on
// it that was lit when it was painted (tools/textures/clouds.py). Things stand
// in it softly, and lightning shows it from the inside.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D bank : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 lit : source_color = vec3(0.6, 0.7, 0.95);
uniform vec3 shade : source_color = vec3(0.04, 0.06, 0.1);
uniform vec3 sky : source_color = vec3(0.2, 0.25, 0.38);
// Metres of cloud in one picture, and across the sheet.
uniform float wide = 26.0;
uniform vec2 size = vec2(100.0, 20.0);
uniform float shift = 0.0;
uniform float drift = 0.2;
uniform float soft = 1.6;
// How much mist lies in the gaps. Where few banks stand behind each other there
// is nothing else to see through them.
uniform float mist = 0.0;
global uniform float flash;

varying float way;

void vertex() {
	way = -(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z;
}

void fragment() {
	vec2 m = vec2(UV.x * size.x, (1.0 - UV.y) * size.y);
	float tall = wide * 0.3125;
	// The picture hangs from the top; below it is the lower half of it again,
	// there and back.
	float v = 1.0 - (m.y - (size.y - tall)) / tall;
	const float LOW = 0.62;
	const float END = 0.95;
	float fold = v < END ? v : LOW + abs(mod(v - END, 2.0 * (END - LOW)) - (END - LOW));
	vec2 uv = vec2(m.x / wide + shift + TIME * drift / wide, max(fold, 0.004));
	vec4 b = texture(bank, uv);
	b.a = mix(b.a, 1.0, smoothstep(0.55, 0.8, v));
	float down = max(v - 0.985, 0.0) * tall;
	vec3 c = shade + lit * b.r * 0.95 + sky * b.g * 0.7;
	c *= 1.0 / (1.0 + down * 0.35);
	float fill = mist * smoothstep(0.26, 0.5, v) * (1.0 - b.a);
	c = mix(c, shade + lit * 0.2 + sky * 0.42, fill);
	b.a += fill;
	c += vec3(0.55, 0.66, 1.0) * flash * (b.g * 0.8 + b.b * 0.9) * (0.4 + 0.6 * b.r);
	float d = texture(depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	d = d * 2.0 - 1.0;
#endif
	vec4 at = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float behind = -at.z / at.w - way;
	ALBEDO = c;
	ALPHA = b.a * smoothstep(0.0, soft, behind);
}
