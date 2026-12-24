// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Tumbling solid bits. Stretch (turn.z) makes a chip into a splinter.
// COLOR.a: 0-1 plain, above 1 glows (sparks), below 0 flutters (feathers).
shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;

#include "res://stage/shaders/mote_common.gdshaderinc"

varying flat vec4 tint;
varying flat float age;

mat3 spin(vec3 axis, float a) {
	float s = sin(a);
	float c = cos(a);
	float o = 1.0 - c;
	return mat3(
		vec3(o * axis.x * axis.x + c, o * axis.x * axis.y + axis.z * s, o * axis.z * axis.x - axis.y * s),
		vec3(o * axis.x * axis.y - axis.z * s, o * axis.y * axis.y + c, o * axis.y * axis.z + axis.x * s),
		vec3(o * axis.z * axis.x + axis.y * s, o * axis.y * axis.z - axis.x * s, o * axis.z * axis.z + c));
}

void vertex() {
	vec3 turn = MODEL_MATRIX[2].xyz;
	Flight f = fly(MODEL_MATRIX, INSTANCE_CUSTOM);
	// Written as paint (sRGB), used as light.
	tint = vec4(pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)), COLOR.a);
	age = clamp(f.age, 0.0, 1.0);
	vec3 axis = normalize(vec3(fract(f.seed * 7.3) - 0.5, fract(f.seed * 13.7) - 0.5, fract(f.seed * 29.1) - 0.5) + 0.001);
	mat3 r = spin(axis, turn.x * f.secs + f.seed * 40.0);
	if (tint.a < 0.0 && !f.landed) {
		f.pos.x += sin(f.secs * 3.1 + f.seed * 9.0) * 0.28 * min(f.secs, 1.0);
		f.pos.z += cos(f.secs * 2.3 + f.seed * 5.0) * 0.2 * min(f.secs, 1.0);
	}
	vec3 v = VERTEX * vec3(turn.z, 1.0, 1.0) / sqrt(max(turn.z, 0.2));
	if (tint.a < 0.0) {
		v.y *= 0.12;
	}
	float gone = 1.0 - smoothstep(0.85, 1.0, age);
	if (tint.a > 1.0) {
		// Sparks stretch along their path.
		vec3 d = normalize(f.vel + vec3(0.0001));
		v = VERTEX * 0.35 + d * VERTEX.x * (0.6 + length(f.vel) * 0.16);
		gone = 1.0 - age;
	} else {
		v = r * v;
		NORMAL = r * NORMAL;
	}
	// The instance's own matrix holds flight data, not a transform: keep it
	// away from the vertex and from the normal, or the light is nonsense.
	MODELVIEW_MATRIX = VIEW_MATRIX;
	MODELVIEW_NORMAL_MATRIX = mat3(VIEW_MATRIX);
	VERTEX = f.pos + v * f.size * gone;
}

void fragment() {
	ALBEDO = tint.rgb;
	ROUGHNESS = 1.0;
	// A little of its own colour in the shade, so rubble stays the colour of
	// the wall it came from instead of taking the sky's.
	EMISSION = tint.rgb * 0.1;
	if (tint.a > 1.0) {
		ALBEDO = vec3(0.0);
		EMISSION = mix(vec3(1.0, 0.75, 0.35), vec3(1.0, 0.25, 0.04), age) * 7.0;
	}
	if (tint.a < 0.0) {
		BACKLIGHT = tint.rgb * 0.5;
	}
}
