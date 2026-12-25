// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Cards of drawn strands. The light runs across them, not at one spot.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled, alpha_to_coverage;

uniform sampler2D strands : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float wet = 0.0;
uniform float snow = 0.0;

instance uniform float sheltered : instance_index(0) = 0.0;

void fragment() {
	vec4 s = texture(strands, UV);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float rain = wet * (1.0 - sheltered);
	ALBEDO = mix(tint * (0.35 + 1.5 * s.r * s.r), vec3(0.8, 0.83, 0.88), snow * (1.0 - sheltered) * 0.25 * s.r) * (1.0 - 0.3 * rain);
	// Mipmaps thin the strands out; hold their weight at a distance.
	// (textureQueryLod would say the same, but not in OpenGL.)
	vec2 texel = UV * vec2(textureSize(strands, 0));
	vec2 wide = max(abs(dFdx(texel)), abs(dFdy(texel)));
	float level = max(log2(max(max(wide.x, wide.y), 0.001)), 0.0);
	ALPHA = clamp(s.a * (1.1 + level * 0.3), 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.4;
	ALPHA_ANTIALIASING_EDGE = 0.25;
	ALPHA_TEXTURE_COORDINATE = texel;
	ROUGHNESS = mix(0.68, 0.45, rain);
	SPECULAR = 0.22;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	BACKLIGHT = tint * 0.35;
}
