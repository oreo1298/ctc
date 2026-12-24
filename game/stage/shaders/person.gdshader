// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// What people wear, and their skin: a scanned weave coloured per vertex, or a
// painted skin. COLOR.a is how muddy it is.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Repeats per metre; 0 = this is a skin, with its own unwrapped picture.
uniform float scale = 4.0;
// How bright the picture is on average, so that the vertex colour decides.
uniform float mean = 0.25;
uniform float contrast = 1.0;
uniform float depth = 1.0;
uniform float rough = 0.85;
uniform float metal = 0.0;
uniform float sheen = 0.0;
uniform vec3 base : source_color = vec3(1.0);
uniform float flesh = 0.0;
uniform float wet = 0.0;
uniform float snow = 0.0;
uniform float grime = 0.0;
uniform vec3 mud : source_color = vec3(0.2, 0.15, 0.1);

instance uniform float charred : instance_index(1) = 0.0;
instance uniform float sheltered : instance_index(0) = 0.0;

varying float up;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	up = (MODEL_NORMAL_MATRIX * NORMAL).y;
	// Where the weave has no direction, give it one: a missing tangent is a
	// black hole on the screen.
	vec3 t = TANGENT - NORMAL * dot(NORMAL, TANGENT);
	if (!(dot(t, t) > 0.01)) {
		t = cross(NORMAL, abs(NORMAL.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0));
	}
	TANGENT = normalize(t);
	vec3 b = cross(NORMAL, TANGENT);
	BINORMAL = dot(b, BINORMAL) < 0.0 ? -b : b;
}

void fragment() {
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * base;
	vec2 uv = scale > 0.0 ? UV * scale : UV;
	vec4 p = texture(paint, uv);
	vec3 c = p.rgb * tint;
	float r = rough;
	float raised = 0.5;
	if (scale > 0.0) {
		raised = p.a;
		float v = dot(p.rgb, vec3(0.3, 0.59, 0.11)) / mean;
		c = tint * pow(max(v, 0.02), contrast);
		// Worn, faded and stained: never one flat colour.
		float worn = noise(UV * 7.0) * 0.6 + noise(UV * 23.0) * 0.4;
		c *= mix(0.6, 1.3, worn);
		float dirt = clamp(COLOR.a * (0.5 + 1.1 * worn) + (worn - 0.62) * 0.8, 0.0, 1.0) * grime;
		c = mix(c, mud * (0.6 + 0.6 * p.a), dirt * (1.0 - 0.6 * metal));
		r = mix(r, 0.95, dirt * 0.6);
	}
	c = mix(c, vec3(0.02), charred * 0.85);
	float rain = wet * (1.0 - sheltered);
	c *= 1.0 - 0.35 * rain * (1.0 - metal) * (1.0 - flesh);
	r = mix(r, r * 0.6, rain * (0.4 + 0.6 * smoothstep(0.0, 0.8, up)));
	float white = snow * (1.0 - sheltered) * smoothstep(0.55, 0.85, up + (raised - 0.5) * 0.3) * (1.0 - flesh * 0.8);
	c = mix(c, vec3(0.8, 0.83, 0.88), white * 0.85);
	ALBEDO = c;
	ROUGHNESS = clamp(r, 0.05, 1.0);
	METALLIC = metal * (1.0 - white);
	SPECULAR = mix(mix(0.18, 0.5, max(metal, step(rough, 0.6))), 0.35, flesh);
	if (!(abs(dot(NORMAL, NORMAL) + dot(TANGENT, TANGENT) + dot(BINORMAL, BINORMAL) - 3.0) < 0.1)) {
		NORMAL = vec3(0.0, 0.0, 1.0);
		TANGENT = vec3(1.0, 0.0, 0.0);
		BINORMAL = vec3(0.0, 1.0, 0.0);
	}
	NORMAL_MAP = texture(relief, uv).rgb;
	NORMAL_MAP_DEPTH = depth;
	// Threads standing up catch the light at the edge.
	RIM = sheen;
	RIM_TINT = 0.8;
	SSS_STRENGTH = flesh * 0.35;
	// Light comes through ears and nostrils.
	BACKLIGHT = vec3(0.07, 0.015, 0.01) * flesh;
	if (scale > 0.0) {
		AO = mix(1.0, 0.55 + 0.45 * raised, 0.7);
		AO_LIGHT_AFFECT = 0.4;
	}
}
