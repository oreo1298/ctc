// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Looking into the moat through the slice.
shader_type spatial;
render_mode specular_disabled, shadows_disabled;

uniform vec3 deep : source_color;
uniform vec3 shallow : source_color;
uniform float surface_y = 0.0;
uniform float foam = 1.0;

varying vec3 w;

void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float line = surface_y - 0.03 + sin(w.x * 3.1 + TIME * 1.3) * 0.022 + sin(w.x * 7.3 - TIME * 1.9) * 0.012;
	if (w.y > line) {
		discard;
	}
	float d = line - w.y;
	vec3 c = mix(shallow, deep, smoothstep(0.0, 1.5, d));
	float ray = sin(w.x * 2.3 + d * 0.9 + sin(TIME * 0.4) * 0.8) * sin(w.x * 5.7 - d * 0.6 + TIME * 0.3);
	c += shallow * max(ray, 0.0) * 0.22 * exp(-d * 1.1);
	c = mix(c, vec3(0.93, 0.97, 0.92), (1.0 - smoothstep(0.025, 0.06, d)) * foam);
	ALBEDO = c;
	EMISSION = c * 0.1;
	ROUGHNESS = 1.0;
	ALPHA = mix(0.6, 0.86, smoothstep(0.0, 1.6, d));
	ALPHA = max(ALPHA, 1.0 - smoothstep(0.03, 0.06, d));
}
