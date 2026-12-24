// SPDX-FileCopyrightText: 2026 Siegefall contributors
// SPDX-License-Identifier: MIT
//
// Closed-form flight of a mote. See Motes.add for the packing.
uniform float now = 0.0;

struct Flight {
	vec3 pos;
	vec3 vel;
	float age; // 0 to 1; outside = not alive
	float secs;
	float size;
	float seed;
	bool landed;
};

Flight fly(mat4 m, vec4 custom) {
	Flight f;
	vec3 v = m[0].xyz;
	vec3 air = m[1].xyz;
	vec3 turn = m[2].xyz;
	float t = now - custom.x;
	f.age = t / max(custom.y, 0.001);
	f.secs = max(t, 0.0);
	f.seed = turn.y;
	float k = max(air.x, 0.001);
	float e = (1.0 - exp(-k * f.secs)) / k;
	f.pos = m[3].xyz + v * e;
	f.pos.y -= 0.5 * air.y * f.secs * f.secs;
	f.vel = v * exp(-k * f.secs) - vec3(0.0, air.y * f.secs, 0.0);
	f.landed = false;
	if (f.pos.y < air.z && air.y > 0.0) {
		f.landed = true;
		// When did it land? Good enough: solve the fall alone.
		float y0 = m[3].y - air.z;
		float th = (v.y + sqrt(max(v.y * v.y + 2.0 * air.y * y0, 0.0))) / air.y;
		th = min(th, f.secs);
		float eh = (1.0 - exp(-k * th)) / k;
		f.pos.xz = m[3].xz + v.xz * (eh + 0.12 * (1.0 - exp(-(f.secs - th) * 5.0)));
		f.pos.y = air.z;
		f.secs = th;
		f.vel = vec3(0.0);
	}
	f.size = mix(custom.z, custom.w, 1.0 - pow(1.0 - clamp(f.age, 0.0, 1.0), 2.2));
	if (f.age < 0.0 || f.age > 1.0) {
		f.size = 0.0;
	}
	return f;
}
