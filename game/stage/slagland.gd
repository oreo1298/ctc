# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Slagland
extends RefCounted
## The country round Cinderreach: what comes out of a furnace is tipped on the
## fields, and has been since there were fields (docs/DESIGN.md §2.2). Slag
## heaps that never quite go out, bottle kilns, chimneys, and rows of houses
## with one window lit in each.

const SMOKE := Color(0.12, 0.09, 0.085)
const LIT := Color(1.0, 0.62, 0.3)


static func raise(land: Diorama) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(land.castle.id + "slag")
	var b := Bundle.new()
	b.rng.seed = r.seed + 1
	var taken: Array[Vector3] = []
	_heaps(land, r, taken)
	_kilns(land, b, r, taken)
	_stacks(land, b, r, taken)
	_terraces(land, b, r, taken)
	_tramway(land, b, r)
	land.add_child(b.instance())


## A place for something `wide` between two depths, clear of the rest and not
## right behind the castle.
static func _spot(
	land: Diorama,
	r: RandomNumberGenerator,
	taken: Array[Vector3],
	near: float,
	far: float,
	wide: float
) -> Vector3:
	var home: Rect2 = land.castle.bounds
	for i: int in 60:
		var z: float = -lerpf(near, far, r.randf())
		var spread: float = 30.0 - z * 0.62
		var x: float = 24.0 + r.randf_range(-spread, spread)
		if z > -58.0 and x > home.position.x - wide and x < home.end.x + wide + 4.0:
			continue
		if z > -30.0 and x > -12.0 and x < 16.0:
			continue
		var ok: bool = true
		for t: Vector3 in taken:
			ok = ok and Vector2(t.x - x, (t.y - z) * 0.7).length() > t.z + wide
		if ok:
			taken.append(Vector3(x, z, wide))
			return Vector3(x, land.height(x, z), z)
	return Vector3.INF


# ----------------------------------------------------------------- heaps ---
static func _heaps(land: Diorama, r: RandomNumberGenerator, taken: Array[Vector3]) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/slag.gdshader")
	for i: int in [4, 6, 8][land.tier]:
		var big: float = r.randf_range(9.0, 19.0)
		var at: Vector3 = _spot(land, r, taken, 48.0, 104.0, big * 0.75)
		if not at.is_finite():
			continue
		var kit := MeshKit.new()
		var tall: float = big * r.randf_range(0.5, 0.68)
		var rings: Array[PackedVector3Array] = []
		const ROWS: int = 17
		const SIDES: int = 40
		var lean: float = r.randf_range(-0.25, 0.25) * big
		for j: int in ROWS + 1:
			var t: float = j / float(ROWS)
			var ring := PackedVector3Array()
			for k: int in SIDES:
				var a: float = TAU * k / SIDES
				# Gullies run down it, and it stands at the angle such things do.
				var gully: float = land.rough(cos(a) * 26.0 + i * 40.0, sin(a) * 26.0) * 0.32
				gully += land.fine(cos(a) * 9.0 + i * 7.0, sin(a) * 9.0 + t * 2.0) * 0.13
				var out: float = big * (1.0 - t) * (1.0 + gully * (1.0 - t * 0.5)) + 0.7 * t
				var y: float = tall * (t + 0.05 * sin(t * PI) * gully)
				var p := Vector3(sin(a) * out + lean * t * t, y, cos(a) * out)
				# Tipped on a hillside, it runs down until the hill stops it.
				var under: float = land.height(at.x + p.x, at.z + p.z) - at.y
				p.y += (minf(under, 0.0) - 1.4) * pow(1.0 - t, 1.6)
				ring.append(p)
			rings.append(ring)
		kit.rnd = r.randf()
		kit.skin(rings)
		var mi := MeshInstance3D.new()
		mi.mesh = kit.commit(m)
		mi.position = at
		mi.set_instance_shader_parameter(&"tall", tall)
		# Every other one is still being tipped on.
		mi.set_instance_shader_parameter(&"hot", 1.0 if i % 2 == 0 else 0.35)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		land.add_child(mi)


# ----------------------------------------------------------------- kilns ---
## Bottle ovens: a brick skirt, a shoulder, and a neck that never gets clean.
static func _kilns(
	land: Diorama, b: Bundle, r: RandomNumberGenerator, taken: Array[Vector3]
) -> void:
	var lit: int = 0
	for i: int in [3, 5, 7][land.tier]:
		var s: float = r.randf_range(0.8, 1.25)
		var at: Vector3 = _spot(land, r, taken, 17.0, 62.0, 5.0)
		if not at.is_finite():
			continue
		kiln(b, at - Vector3(0, 0.4, 0), s, r.randf_range(0.8, 1.05))
		_plume(land, at + Vector3(0, 8.7 * s, 0), r.randf_range(13.0, 20.0), 0.16, r)
		if lit < [0, 2, 4][land.tier]:
			lit += 1
			var l := OmniLight3D.new()
			l.position = at + Vector3(0, 1.3, 3.6 * s)
			l.light_color = LIT
			l.light_energy = 2.2
			l.omni_range = 9.0
			l.omni_attenuation = 1.4
			land.add_child(l)


static func kiln(b: Bundle, at: Vector3, s: float, shade: float) -> void:
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s), at)
	# Cleaner the lower one goes, because rain runs down it.
	var bands: Array = [
		[Vector2(3.5, -5.0), Vector2(3.1, 0.0), Vector2(3.05, 0.6), Vector2(2.95, 2.2), 0.8],
		[Vector2(2.95, 2.2), Vector2(2.6, 3.7), Vector2(2.25, 4.5), 0.66],
		[Vector2(2.25, 4.5), Vector2(1.9, 5.2), Vector2(1.25, 6.4), 0.5],
		[Vector2(1.25, 6.4), Vector2(0.95, 7.6), Vector2(0.92, 8.6), 0.36],
		[Vector2(0.92, 8.6), Vector2(1.06, 8.75), Vector2(1.04, 9.0), Vector2(0.8, 9.0), 0.26],
	]
	for band: Array in bands:
		var profile := PackedVector2Array()
		for k: int in band.size() - 1:
			profile.append(band[k])
		var soot: float = float(band[-1])
		b.place("brick", xf, Color(0.92, 0.84, 0.8) * shade * soot).lathe(profile, Vector3.ZERO, 26)
	for y: float in [0.75, 1.9, 3.1]:
		var out: float = 3.08 if y < 1.0 else 3.01 if y < 2.0 else 2.8
		b.place("iron", xf, Color(1.2, 1.0, 0.9)).lathe(
			Props.ring(out, y, 0.12, 0.03), Vector3.ZERO, 26
		)
	# The door they shovel into.
	b.place("cinder", xf).slab(
		PackedVector2Array(
			[
				Vector2(-0.75, 0.3),
				Vector2(0.75, 0.3),
				Vector2(0.75, 1.5),
				Vector2(0.4, 2.05),
				Vector2(-0.4, 2.05),
				Vector2(-0.75, 1.5)
			]
		),
		2.4,
		3.09,
		0.03
	)
	b.place("molten", xf).lump(Vector3(0, 0.75, 3.02), Vector3(0.62, 0.42, 0.16), 10)
	for k: int in 5:
		var a: float = lerpf(-1.1, 1.1, k / 4.0)
		if absf(a) < 0.3:
			continue
		b.place("molten", xf).lump(
			Vector3(sin(a) * 2.97, 0.7, cos(a) * 2.97), Vector3(0.16, 0.24, 0.12), 7
		)
	b.move(Transform3D.IDENTITY)


## Chimneys, for the sake of having them.
static func _stacks(
	land: Diorama, b: Bundle, r: RandomNumberGenerator, taken: Array[Vector3]
) -> void:
	for i: int in [4, 6, 9][land.tier]:
		var at: Vector3 = _spot(land, r, taken, 60.0, 112.0, 4.0)
		if not at.is_finite():
			continue
		var tall: float = r.randf_range(12.0, 23.0)
		var w: float = tall * 0.055
		b.on("brick", Color(0.5, 0.45, 0.43), 0.1).lathe(
			PackedVector2Array(
				[
					Vector2(w * 1.9, -6.0),
					Vector2(w * 1.9, 2.0),
					Vector2(w * 1.35, 2.4),
					Vector2(w, tall - 1.2),
					Vector2(w * 1.25, tall - 0.9),
					Vector2(w * 1.25, tall),
					Vector2(w * 0.8, tall)
				]
			),
			at,
			12
		)
		_plume(land, at + Vector3(0, tall, 0), r.randf_range(22.0, 38.0), 0.05, r)


## Smoke that has work to do.
static func _plume(
	land: Diorama, from: Vector3, tall: float, fire: float, r: RandomNumberGenerator
) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(tall * 0.75, tall)
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/plume.gdshader")
	m.set_shader_parameter("seed", r.randf() * 40.0)
	m.set_shader_parameter("lean", r.randf_range(0.6, 1.0))
	m.set_shader_parameter("smoke", SMOKE)
	m.set_shader_parameter("fire", LIT * fire)
	quad.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	# The rope of it starts a fifth of the way across the picture.
	mi.position = from + Vector3(tall * 0.75 * 0.3, tall * 0.47, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(mi)


# ---------------------------------------------------------------- houses ---
static func _terraces(
	land: Diorama, b: Bundle, r: RandomNumberGenerator, taken: Array[Vector3]
) -> void:
	for i: int in [2, 4, 5][land.tier]:
		var n: int = r.randi_range(4, 7)
		var at: Vector3 = _spot(land, r, taken, 34.0, 82.0, n * 1.5)
		if not at.is_finite():
			continue
		var awake: int = r.randi() % n
		for k: int in n:
			# They step down the hill like people in a queue.
			var x: float = at.x + (k - n * 0.5) * 3.1
			var y: float = land.height(x, at.z) - 0.5
			_house(b, Vector3(x, y, at.z), k == awake or r.randf() < 0.2, r)


static func _house(b: Bundle, at: Vector3, lit: bool, r: RandomNumberGenerator) -> void:
	var xf := Transform3D(Basis.IDENTITY, at)
	var v: float = r.randf_range(0.62, 0.85)
	b.place("brick", xf, Color(0.9, 0.8, 0.74) * v).box(
		Vector3(-1.55, -4.0, -2.0), Vector3(1.55, 3.3, 2.0), 0.03
	)
	b.place("slate", xf, Color(0.62, 0.56, 0.55)).slab(
		PackedVector2Array([Vector2(-1.7, 3.25), Vector2(1.7, 3.25), Vector2(0.0, 4.75)]),
		-2.1,
		2.1,
		0.03
	)
	b.place("brick", xf, Color(0.8, 0.7, 0.65) * v).box(
		Vector3(0.75, 3.6, -0.4), Vector3(1.35, 5.3, 0.3), 0.03, true
	)
	for q: Vector2 in [Vector2(-0.75, 2.25), Vector2(0.7, 2.25), Vector2(0.7, 0.95)]:
		var on: bool = lit and q.y > 2.0 and q.x < 0.0
		b.place("lamplight" if on else "cinder", xf, Color(0.95, 0.75, 0.5)).box(
			Vector3(q.x - 0.32, q.y - 0.4, 1.98), Vector3(q.x + 0.32, q.y + 0.4, 2.03), 0.01
		)
	b.place("oak", xf, Color(0.6, 0.4, 0.35)).box(
		Vector3(-1.1, 0.0, 1.98), Vector3(-0.35, 1.75, 2.04), 0.01
	)
	b.move(Transform3D.IDENTITY)


## Rails to everywhere, and nobody has ever seen the tubs move.
static func _tramway(land: Diorama, b: Bundle, r: RandomNumberGenerator) -> void:
	var home: Rect2 = land.castle.bounds
	var z: float = -7.4
	var step: float = 1.15
	var at: Callable = func(x: float, side: float) -> Vector3:
		return Vector3(x, land.height(x, z + side) + 0.05, z + side)
	for side: float in [-0.42, 0.42]:
		var rail := PackedVector3Array()
		for k: int in int(96.0 / step):
			rail.append((at.call(-14.0 + k * step, side) as Vector3) + Vector3(0, 0.09, 0))
		b.on("iron", Color(1.7, 1.35, 1.15)).tube(rail, 0.045, 4)
	for k: int in int(96.0 / step):
		var p: Vector3 = at.call(-14.0 + k * step, 0.0)
		b.on("oak", Color(0.55, 0.48, 0.44), 0.2).box(
			p + Vector3(-0.11, -0.12, -0.72), p + Vector3(0.11, 0.05, 0.72), 0.02
		)
	var from: float = home.end.x + r.randf_range(4.0, 8.0)
	for k: int in 4:
		_tub(b, at.call(from + k * 1.75, 0.0) as Vector3, k)
	_tub(b, at.call(home.position.x - 6.0, 0.0) as Vector3, 1)


static func _tub(b: Bundle, at: Vector3, n: int) -> void:
	var xf := Transform3D(Basis.IDENTITY, at)
	for sz: float in [-1.0, 1.0]:
		b.place("oak", xf, Color(0.75, 0.62, 0.54)).slab(
			PackedVector2Array(
				[Vector2(-0.6, 0.34), Vector2(0.6, 0.34), Vector2(0.75, 1.1), Vector2(-0.75, 1.1)]
			),
			sz * 0.5 - 0.04,
			sz * 0.5 + 0.04,
			0.01,
			true
		)
		b.move(xf)
		for sx: float in [-0.4, 0.4]:
			Cinderwork.wheel(b, at + Vector3(sx, 0.26, sz * 0.44), 0.2)
	b.place("cinder", xf).box(Vector3(-0.66, 0.34, -0.47), Vector3(0.66, 0.92, 0.47), 0.02)
	for k: int in 7:
		b.place("cinder", xf, Color(1.3, 1.25, 1.2)).rock(
			Vector3(lerpf(-0.5, 0.5, k / 6.0), 0.98 + 0.12 * sin(k * 1.4 + n), 0.1 * sin(k * 2.0)),
			0.24,
			b.rng,
			9
		)
	b.place("iron", xf, Color(1.4, 1.15, 1.0)).box(
		Vector3(-0.8, 0.98, 0.52), Vector3(0.8, 1.06, 0.57), 0.01
	)
	b.move(Transform3D.IDENTITY)
