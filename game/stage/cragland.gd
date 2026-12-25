# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Cragland
extends RefCounted
## Skyreach: rocks as high as anybody has cared to climb, one family on each,
## and nothing but cloud between them (docs/DESIGN.md §2.2). The tops are as
## flat as the simulation says; everything below them is for the eye.

## Where the cloud is, as the simulation has it.
const CLOUD: float = -4.0
const FOOT: float = -13.0
## How far back our own rock goes to the left.
const OURS: float = -26.0
## Metres down at which the sides of a rock are drawn.
const STEPS: Array[float] = [0.0, 0.1, 0.3, 0.62, 1.0, 1.5, 2.1, 2.8, 3.6, 4.6, 5.8, 7.4, 9.6, 13.0]
const LIT := Color(1.0, 0.7, 0.38)


## One rock with a flat top: x from `x0` to `x1`, `top` metres up, reaching
## `deep` metres back.
class Crag:
	var x0: float
	var x1: float
	var top: float
	var deep: float
	var seed: float

	func _init(a: float, b: float, y: float) -> void:
		x0 = a
		x1 = b
		top = y
		deep = clampf(4.6 + 0.26 * (b - a), 4.0, 13.0)
		seed = a * 0.7 + b * 0.3

	## The far edge of the top at `x`.
	func back(x: float) -> float:
		var u: float = clampf((x - x0) / (x1 - x0), 0.0, 1.0) * 2.0 - 1.0
		var bent: float = pow(maxf(1.0 - pow(absf(u), 3.0), 0.0), 0.55)
		var worn: float = 0.86 + 0.12 * sin(x * 0.55 + seed) + 0.08 * sin(x * 1.37 + seed * 3.0)
		return -1.5 - (deep - 1.5) * bent * worn


## The rocks somebody lives on, ours first.
static func crags(c: CastleData) -> Array[Crag]:
	var out: Array[Crag] = []
	var from: float = NAN
	var last := Vector2.ZERO
	for p: Vector2 in c.ground:
		if p.y > CLOUD and is_nan(from):
			from = p.x
		elif p.y <= CLOUD and not is_nan(from):
			out.append(Crag.new(maxf(from, OURS), last.x, last.y))
			from = NAN
		last = p
	return out


static func on(land: Diorama, x: float, z: float) -> Crag:
	for k: Crag in land.rocks:
		if x >= k.x0 and x <= k.x1 and z >= k.back(x) and z <= Diorama.FACE + 0.3:
			return k
	return null


## The height of a top at (x, z), and the bottom of everything elsewhere.
static func height(land: Diorama, x: float, z: float) -> float:
	var k: Crag = on(land, x, z)
	if k == null:
		return FOOT if z <= -1.35 else land.castle.ground_y(x)
	return _lie(land, k, x, z)


## Flat where it matters, and less so towards the back.
static func _lie(land: Diorama, k: Crag, x: float, z: float) -> float:
	var back: float = smoothstep(1.6, 5.0, -z)
	if back <= 0.0:
		return k.top
	var brink: float = smoothstep(0.0, 1.4, z - k.back(x))
	var y: float = maxf(land.rough(x * 3.0 + 50.0, z * 3.0) + 0.25, 0.0) * 1.7
	y += (0.5 - absf(land.fine(x * 0.8, z * 0.8))) * 0.5 + land.fine(x * 2.2, z * 2.2) * 0.14
	return k.top + back * y * lerpf(0.45, 1.0, brink)


static func raise(land: Diorama) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(land.castle.id + "crag")
	var rock: ShaderMaterial = _rock(land)
	for k: Crag in land.rocks:
		_top(land, k)
		_sides(land, k, rock)
	_spires(land, r, rock)
	_pines(land, r)
	_sea(land, r)


static func _rock(land: Diorama) -> ShaderMaterial:
	var look: Dictionary = Data.stage["land"]
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/cliff.gdshader")
	m.set_shader_parameter("rock", load("res://art/scans/cliff.webp"))
	m.set_shader_parameter("rock_n", load("res://art/scans/cliff_n.webp"))
	m.set_shader_parameter("turf", load("res://art/scans/grass.webp"))
	for k: String in ["rock_dark", "rock_light", "grass"]:
		m.set_shader_parameter(k, Units.color(look[k]))
	var sea: Array = Data.look["sea"]
	m.set_shader_parameter("cloud", Units.color(sea[1]).lerp(Units.color(sea[0]), 0.3))
	m.set_shader_parameter("bounce", Units.color(sea[0]).lerp(Units.color(sea[2]), 0.3))
	m.set_shader_parameter("cloud_y", CLOUD)
	m.set_shader_parameter("wet", float(Data.look.get("wet", 0.0)) if land.tier > 0 else 0.0)
	return m


# ------------------------------------------------------------ where we stand ---
static func _top(land: Diorama, k: Crag) -> void:
	var xs := PackedFloat32Array()
	var n: int = maxi(8, ceili((k.x1 - k.x0) / 0.5))
	for i: int in n + 1:
		xs.append(lerpf(k.x0, k.x1, i / float(n)))
	const FRONT: Array[float] = [Diorama.FACE, 0.8, 0.0, -1.34]
	const ROWS: int = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r: int in FRONT.size() + ROWS:
		for x: float in xs:
			var z: float = FRONT[mini(r, 3)]
			if r > 3:
				z = lerpf(-1.36, k.back(x), pow((r - 3) / float(ROWS), 1.25))
			st.set_color(Color(0.0, land.trodden(x, z), 0.0, 1.0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, _lie(land, k, x, z), z))
	_grid(st, n + 1, FRONT.size() + ROWS, false)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = land.land_material()
	land.add_child(mi)


## Sides that are out of true, in ledges, and wider the further down they go,
## but never where the simulation knows better.
static func _sides(land: Diorama, k: Crag, rock: ShaderMaterial) -> void:
	var rim := PackedVector3Array()
	var n: int = maxi(8, ceili((k.x1 - k.x0) / 0.42))
	for i: int in n + 1:
		rim.append(Vector3(lerpf(k.x0, k.x1, i / float(n)), 0.0, Diorama.FACE))
	for z: float in [1.2, 0.6, 0.0, -0.6, -1.2]:
		rim.append(Vector3(k.x1, 0.0, z))
	for i: int in n + 1:
		var x: float = lerpf(k.x1, k.x0, i / float(n))
		rim.append(Vector3(x, 0.0, k.back(x)))
	for z: float in [-1.2, -0.6, 0.0, 0.6, 1.2]:
		rim.append(Vector3(k.x0, 0.0, z))
	var m: int = rim.size()
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in m:
		var along: Vector3 = rim[(i + 2) % m] - rim[(i - 2 + m) % m]
		out.append(Vector3(-along.z, 0.0, along.x).normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for d: float in STEPS:
		for i: int in m:
			var p: Vector3 = rim[i]
			var face: Vector3 = out[i]
			var side: float = absf(face.x)
			var push: float = _bulge(land, p + Vector3(k.seed * 7.0, 0, 0), d) * minf(d * 1.6, 1.0)
			# As the ground falls there, so things roll where it looks as if they would.
			var allowed: float = d * 0.11 + 0.16
			push = lerpf(push + d * 0.1, clampf(push * 0.4, -0.1, 0.2) + d * 0.11, side)
			push = minf(push, lerpf(2.9, allowed, side))
			var at: Vector3 = p + face * push
			at.y = _lie(land, k, p.x, p.z) - d
			at.y += land.fine(p.x * 1.4 + p.z, d * 2.0) * 0.3 * minf(d, 1.0)
			st.set_uv(Vector2(i * 0.42, d))
			st.add_vertex(at)
	_grid(st, m, STEPS.size(), true)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = rock
	land.add_child(mi)


static func _bulge(land: Diorama, p: Vector3, d: float) -> float:
	var s: float = p.x + p.z * 1.3
	var y: float = d + land.fine(s * 0.5, 7.0) * 0.8
	var ledge: float = 0.0
	for f: float in [0.45, 1.15]:
		ledge += pow(fposmod(y * f + land.rough(s * 2.0, f * 90.0) * 1.5, 1.0), 2.2) * 0.32 / f
	var rib: float = land.rough(s * 5.0, d * 3.0) * 1.5 + land.fine(s * 1.7, d * 1.1) * 0.5
	return ledge + rib


## Open: a top, seen from above. Closed: sides, seen from outside.
static func _grid(st: SurfaceTool, across: int, rows: int, closed: bool) -> void:
	for r: int in rows - 1:
		for k: int in across if closed else across - 1:
			var j: int = (k + 1) % across
			var a: int = r * across + (j if closed else k)
			var b: int = r * across + (k if closed else j)
			for i: int in [a, a + across, b, b, a + across, b + across]:
				st.add_index(i)
	st.generate_normals()


# --------------------------------------------------------- everybody else's ---
## More rocks, thinner and higher, on most of which there is somebody.
static func _spires(land: Diorama, r: RandomNumberGenerator, rock: ShaderMaterial) -> void:
	var home: Rect2 = land.castle.bounds
	var b := Bundle.new()
	b.rng.seed = r.seed + 5
	var taken: Array[Vector3] = []
	var tops: Array[Vector3] = []
	for i: int in [8, 12, 17][land.tier]:
		var wide: float = r.randf_range(2.6, 6.8)
		var at := Vector3.INF
		for t: int in 50:
			var z: float = -lerpf(27.0, 128.0, pow(r.randf(), 1.2))
			var spread: float = 26.0 - z * 0.68
			var x: float = 24.0 + r.randf_range(-spread, spread)
			# The castle keeps its outline.
			if z > -86.0 and _behind(home, x, 5.0 + wide):
				continue
			if taken.all(
				func(o: Vector3) -> bool:
					return Vector2(o.x - x, (o.y - z) * 0.8).length() > (o.z + wide) * 1.25
			):
				at = Vector3(x, 0.0, z)
				break
		if not at.is_finite():
			continue
		taken.append(Vector3(at.x, at.z, wide))
		at.y = r.randf_range(-1.5, 6.0) + -at.z * r.randf_range(0.02, 0.15)
		var hidden: bool = _behind(home, at.x, 6.0 + wide)
		if hidden:
			at.y = r.randf_range(-2.0, 2.0)
		_spire(land, at, wide, r, rock)
		tops.append(at)
		if i % 4 != 3 and not hidden:
			_house(b, at, wide, r)
	_bridges(b, tops)
	land.add_child(b.instance())


static func _behind(home: Rect2, x: float, margin: float) -> bool:
	return x > home.position.x - margin and x < home.end.x + margin


static func _spire(
	land: Diorama, at: Vector3, wide: float, r: RandomNumberGenerator, rock: ShaderMaterial
) -> void:
	const SIDES: int = 44
	const DOWN: Array[float] = [-0.35, 0.0, 0.3, 0.9, 1.8, 3.0, 4.6, 6.6, 9.0, 12.0, 16.0, 22.0]
	var odd: float = r.randf() * 300.0
	# Under the cloud it draws its feet in, or they come out of the next bank.
	var wet: float = maxf(at.y - _brim(at.z) + 1.5, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in DOWN.size():
		var d: float = DOWN[j]
		for i: int in SIDES:
			var a: float = TAU * i / SIDES
			var way := Vector3(sin(a), 0.0, cos(a) * 0.75)
			var out: float = wide * (0.72 + 0.32 * land.rough(way.x * 38.0 + odd, way.z * 38.0))
			if j == 0:
				out *= 0.45
			else:
				var s := Vector3(way.x * wide * 1.6 + odd, 0.0, way.z * wide * 1.6)
				out += (_bulge(land, s, d) * 0.9 + d * 0.13) * minf(d, 1.0)
				out += wide * 0.3 * land.rough(way.x * 60.0 + odd, d * 4.0 + way.z * 60.0)
				out = lerpf(out, wide * 0.35, smoothstep(wet, wet + 4.0, d))
			var y: float = -d + land.fine(way.x * 7.0 + odd, way.z * 7.0) * 0.5
			st.set_uv(Vector2(i * 0.4, maxf(d, 0.0) * 0.6))
			st.add_vertex(at + way * maxf(out, 0.4) + Vector3(0.0, y, 0.0))
	st.add_vertex(at + Vector3(0.0, 0.4, 0.0))
	var mid: int = DOWN.size() * SIDES
	for i: int in SIDES:
		st.add_index(mid)
		st.add_index((i + 1) % SIDES)
		st.add_index(i)
	_grid(st, SIDES, DOWN.size(), true)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = rock
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.add_child(mi)


## A tower or two, a hall, and somebody still up.
static func _house(b: Bundle, at: Vector3, wide: float, r: RandomNumberGenerator) -> void:
	var n: int = r.randi_range(2, 4) if wide > 4.6 else r.randi_range(1, 2)
	var x: float = -wide * 0.42
	for i: int in n:
		var w: float = wide * r.randf_range(0.18, 0.3)
		var h: float = r.randf_range(3.2, 9.5) * (1.0 if i != 1 else 1.35)
		var p: Vector3 = at + Vector3(x + w, -1.0, r.randf_range(-0.5, 0.5))
		x += w * 2.0 + r.randf_range(-0.2, 0.5)
		if x > wide * 0.75:
			break
		var tone := Color.WHITE * r.randf_range(0.6, 0.85)
		if r.randf() < 0.6:
			b.on("rubble", tone).lathe(
				PackedVector2Array(
					[Vector2(w * 1.06, 0), Vector2(w, 1.4), Vector2(w * 0.95, h + 1)]
				),
				p,
				14
			)
			b.on("slate", tone).lathe(
				PackedVector2Array([Vector2(w * 1.24, h + 0.9), Vector2(0.02, h + 1 + w * 2.7)]),
				p,
				14
			)
		else:
			b.on("rubble", tone).box(p + Vector3(-w, 0, -w), p + Vector3(w, h + 1.0, w), 0.05)
			var k: MeshKit = b.on("slate", tone)
			var y: float = p.y + h + 0.9
			var e: float = w * 1.2
			for s: float in [-1.0, 1.0]:
				k.quad(
					Vector3(p.x - s * e, y, p.z + s * e),
					Vector3(p.x + s * e, y, p.z + s * e),
					Vector3(p.x + s * e, y + w * 1.9, p.z),
					Vector3(p.x - s * e, y + w * 1.9, p.z)
				)
		for s: int in maxi(1, int(h / 2.6)):
			if r.randf() < 0.42:
				continue
			var q: Vector3 = p + Vector3(r.randf_range(-0.4, 0.4) * w, 2.0 + s * 2.4, w + 0.03)
			b.on("lamplight", LIT * 0.8).quad(
				q + Vector3(-0.17, 0, 0),
				q + Vector3(0.17, 0, 0),
				q + Vector3(0.17, 0.62, 0),
				q + Vector3(-0.17, 0.62, 0)
			)


## Between those who are on speaking terms.
static func _bridges(b: Bundle, tops: Array[Vector3]) -> void:
	var made: int = 0
	for i: int in tops.size():
		for j: int in range(i + 1, tops.size()):
			var a: Vector3 = tops[i]
			var c: Vector3 = tops[j]
			var gap: float = a.distance_to(c)
			if made >= 4 or gap > 34.0 or gap < 11.0 or absf(a.y - c.y) > 7.0:
				continue
			made += 1
			for lift: float in [0.0, 1.0]:
				var path := PackedVector3Array()
				for k: int in 17:
					var t: float = k / 16.0
					var sag: float = 4.0 * t * (1.0 - t) * gap * 0.08
					path.append(a.lerp(c, t) + Vector3(0.0, 0.1 + lift - sag, 0.0))
				b.on("wood", Color.WHITE * 0.6).tube(path, 0.13 if lift == 0.0 else 0.05, 5)


## What grows up here grows sideways.
static func _pines(land: Diorama, r: RandomNumberGenerator) -> void:
	var xf: Array[Transform3D] = []
	var tint := PackedColorArray()
	for k: Crag in land.rocks:
		for i: int in int((k.x1 - k.x0) * 0.34):
			var x: float = r.randf_range(k.x0 + 1.5, k.x1 - 1.5)
			var z: float = k.back(x) + r.randf_range(0.8, 2.6)
			if (
				z > -4.6
				or (x > land.castle.bounds.position.x - 2.0 and x < land.castle.bounds.end.x)
			):
				continue
			var s: float = r.randf_range(0.42, 0.75)
			var lean := Basis(Vector3(0, 0, 1), r.randf_range(-0.34, -0.14))
			xf.append(
				Transform3D(
					lean * Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s),
					Vector3(x, height(land, x, z) - 0.2, z)
				)
			)
			tint.append(Color(1, 1, 1, r.randf()))
	land.scatter(Greenery.bare_tree(1), xf, tint)


# --------------------------------------------------------------- the cloud ---
static func _brim(z: float) -> float:
	var near: float = 1.5 - z * 0.14 if z > 0.0 else 0.0
	return CLOUD + near + maxf(-z - 3.0, 0.0) * 0.062


## Bank behind bank to the horizon, each going its own way at its own pace.
static func _sea(land: Diorama, r: RandomNumberGenerator) -> void:
	var zs: Array[float] = [
		21.0,
		15.0,
		10.5,
		7.6,
		5.4,
		-3.2,
		-7.0,
		-11.5,
		-17.0,
		-24.0,
		-33.0,
		-44.0,
		-58.0,
		-76.0,
		-100.0,
		-132.0,
		-176.0
	]
	var tones: Array = Data.look["sea"]
	for i: int in zs.size():
		if land.tier == StageLight.Tier.LOW and i % 2 == 0:
			continue
		var z: float = zs[i]
		var wide: float = 24.0 if z > -4.0 else 24.0 + (-z - 4.0) * 0.72
		var tall: float = wide * 0.3125
		var size := Vector2(170.0 if z > -4.0 else 170.0 - z * 2.6, tall + 14.0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://stage/shaders/cloud_bank.gdshader")
		# The first has towers with sheer sides, which close by look cut off.
		var which: int = i % 3 if z < 0.0 else 1 + i % 2
		m.set_shader_parameter("bank", load("res://art/scans/clouds_%d.webp" % which))
		# The nearest are out of the moon: what matters is behind them.
		var dim: float = lerpf(1.0, 0.34, smoothstep(2.0, 12.0, z))
		m.set_shader_parameter("lit", Units.color(tones[0]) * dim)
		m.set_shader_parameter("shade", Units.color(tones[1]))
		m.set_shader_parameter("sky", Units.color(tones[2]) * lerpf(1.0, dim, 0.7))
		m.set_shader_parameter("wide", wide)
		m.set_shader_parameter("size", size)
		m.set_shader_parameter("shift", r.randf())
		m.set_shader_parameter("drift", r.randf_range(0.2, 0.6))
		m.set_shader_parameter("soft", clampf(-z * 0.05, 1.2, 5.0))
		# On Low there are gaps right through to the horizon.
		if land.tier == StageLight.Tier.LOW and z < -70.0:
			m.set_shader_parameter("mist", 1.0)
		m.render_priority = zs.size() - i - 10
		var quad := QuadMesh.new()
		quad.size = size
		quad.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Half of the picture is cloud; lower towards us, so as to hide nothing.
		var brim: float = _brim(z)
		mi.position = Vector3(24.0, brim + tall * 0.42 - size.y * 0.5, z)
		land.add_child(mi)
