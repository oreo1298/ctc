# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name MeshKit
extends RefCounted
## Collects bevelled shapes into one mesh surface. Metres, y up, z towards
## the viewer.
##
## Vertex data the surface shader understands:
##   COLOR.rgb  tint, COLOR.a  worn edge (1 on bevels)
##   UV         surface texture, metres
##   UV2        x = damp and moss, y = a random number per element

var verts := PackedVector3Array()
var norms := PackedVector3Array()
var tans := PackedFloat32Array()
var cols := PackedColorArray()
var uvs := PackedVector2Array()
var uv2s := PackedVector2Array()
var idx := PackedInt32Array()

var tint: Color = Color.WHITE
var moss: float = 0.0
var rnd: float = 0.0
var uv_shift: Vector2 = Vector2.ZERO
## Grain runs along local y instead of x.
var turn_uv: bool = false
## Applied to everything added.
var xf: Transform3D = Transform3D.IDENTITY


func commit(material: Material) -> ArrayMesh:
	var m := ArrayMesh.new()
	commit_to(m, material)
	return m


func commit_to(m: ArrayMesh, material: Material) -> void:
	if verts.is_empty():
		return
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = verts
	a[Mesh.ARRAY_NORMAL] = norms
	a[Mesh.ARRAY_TANGENT] = tans
	a[Mesh.ARRAY_COLOR] = cols
	a[Mesh.ARRAY_TEX_UV] = uvs
	a[Mesh.ARRAY_TEX_UV2] = uv2s
	a[Mesh.ARRAY_INDEX] = idx
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(m.get_surface_count() - 1, material)


func _v(p: Vector3, n: Vector3, t: Vector3, uv: Vector2, edge: float) -> void:
	verts.append(xf * p)
	norms.append((xf.basis * n).normalized())
	var tt: Vector3 = (xf.basis * t).normalized()
	tans.append_array([tt.x, tt.y, tt.z, 1.0])
	cols.append(Color(tint.r, tint.g, tint.b, edge))
	uvs.append((Vector2(uv.y, -uv.x) if turn_uv else uv) + uv_shift)
	uv2s.append(Vector2(moss, rnd))


## A quad a-b-c-d, counter-clockwise seen from outside.
func quad(
	a: Vector3, b: Vector3, c: Vector3, d: Vector3, edge_ab: float = 0.0, edge_cd: float = 0.0
) -> void:
	var t: Vector3 = (b - a).normalized()
	var n: Vector3 = (b - a).cross(d - a).normalized()
	if n == Vector3.ZERO:
		n = (c - a).cross(d - a).normalized()
	var u: Vector3 = n.cross(t)
	var i: int = verts.size()
	for k: int in 4:
		var p: Vector3 = [a, b, c, d][k]
		_v(
			p,
			n,
			t,
			Vector2((p - a).dot(t) + a.dot(t), a.dot(u) + (p - a).dot(u)),
			edge_ab if k < 2 else edge_cd
		)
	# Godot's front faces wind clockwise.
	idx.append_array([i, i + 2, i + 1, i, i + 3, i + 2])


## A convex outline (counter-clockwise, y up) pushed from z0 to z1 with a
## bevel round its front edge, and optionally its back edge.
func slab(
	poly: PackedVector2Array,
	z0: float,
	z1: float,
	bevel: float,
	back: bool = false,
	bulge: float = 0.0
) -> void:
	var n: int = poly.size()
	if n < 3:
		return
	var b: float = minf(bevel, (z1 - z0) * 0.45)
	var inner: PackedVector2Array = inset(poly, b)
	var i0: int = verts.size()
	for p: Vector2 in inner:
		_v(Vector3(p.x, p.y, z1), Vector3(0, 0, 1), Vector3(1, 0, 0), p, 0.0)
	if bulge > 0.0:
		var c := Vector2.ZERO
		for p: Vector2 in inner:
			c += p
		c /= n
		_v(Vector3(c.x, c.y, z1 + bulge), Vector3(0, 0, 1), Vector3(1, 0, 0), c, 0.0)
		for k: int in n:
			idx.append_array([i0 + n, i0 + (k + 1) % n, i0 + k])
	else:
		for k: int in range(1, n - 1):
			idx.append_array([i0, i0 + k + 1, i0 + k])
	for k: int in n:
		var j: int = (k + 1) % n
		var o0 := Vector3(poly[k].x, poly[k].y, z1 - b)
		var o1 := Vector3(poly[j].x, poly[j].y, z1 - b)
		quad(
			o0,
			o1,
			Vector3(inner[j].x, inner[j].y, z1),
			Vector3(inner[k].x, inner[k].y, z1),
			1.0,
			0.55
		)
		quad(Vector3(o0.x, o0.y, z0), Vector3(o1.x, o1.y, z0), o1, o0, 0.0, 0.8)
	if back:
		var i1: int = verts.size()
		for p: Vector2 in poly:
			_v(Vector3(p.x, p.y, z0), Vector3(0, 0, -1), Vector3(-1, 0, 0), p, 0.0)
		for k: int in range(1, n - 1):
			idx.append_array([i1, i1 + k, i1 + k + 1])


## Box between two corners, bevelled on its front edges.
func box(lo: Vector3, hi: Vector3, bevel: float = 0.02, back: bool = false) -> void:
	slab(rect(lo.x, lo.y, hi.x, hi.y), lo.z, hi.z, bevel, back)


## Rings of points joined into a skin; each ring has the same count.
func skin(rings: Array[PackedVector3Array], closed: bool = true, edges: bool = false) -> void:
	for r: int in rings.size() - 1:
		var a: PackedVector3Array = rings[r]
		var b: PackedVector3Array = rings[r + 1]
		var n: int = a.size()
		for k: int in n if closed else n - 1:
			var j: int = (k + 1) % n
			quad(a[k], a[j], b[j], b[k], 1.0 if edges else 0.0, 1.0 if edges else 0.0)


## A turned shape: `profile` is (radius, height) from bottom to top.
func lathe(profile: PackedVector2Array, at: Vector3, sides: int = 14, squash: float = 1.0) -> void:
	var i0: int = verts.size()
	var m: int = profile.size()
	var widest: float = 0.12
	for p: Vector2 in profile:
		widest = maxf(widest, p.x)
	for r: int in m:
		var prev: Vector2 = profile[maxi(0, r - 1)]
		var next: Vector2 = profile[mini(m - 1, r + 1)]
		var d: Vector2 = (next - prev).normalized()
		for k: int in sides + 1:
			var a: float = TAU * k / sides
			var dir := Vector3(sin(a), 0.0, cos(a) * squash)
			var nrm: Vector3 = (dir * d.y - Vector3(0, d.x, 0)).normalized()
			_v(
				at + dir * profile[r].x + Vector3(0, profile[r].y, 0),
				nrm,
				Vector3(cos(a), 0.0, -sin(a)),
				Vector2(a * widest, profile[r].y),
				0.0
			)
	for r: int in m - 1:
		for k: int in sides:
			var a0: int = i0 + r * (sides + 1) + k
			var b0: int = a0 + sides + 1
			idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])


## A round bar along a path of points.
func tube(path: PackedVector3Array, radius: float, sides: int = 6, taper: float = 1.0) -> void:
	var i0: int = verts.size()
	var n: int = path.size()
	var along: float = 0.0
	for i: int in n:
		var d: Vector3 = (path[mini(i + 1, n - 1)] - path[maxi(i - 1, 0)]).normalized()
		var side: Vector3 = d.cross(Vector3(0.13, 0.31, 0.94)).normalized()
		var up: Vector3 = side.cross(d)
		if i > 0:
			along += path[i].distance_to(path[i - 1])
		var r: float = radius * lerpf(1.0, taper, i / float(n - 1))
		for k: int in sides + 1:
			var a: float = TAU * k / sides
			var o: Vector3 = side * cos(a) + up * sin(a)
			_v(path[i] + o * r, o, d, Vector2(along, a * radius), 0.1)
	for i: int in n - 1:
		for k: int in sides:
			var a0: int = i0 + i * (sides + 1) + k
			var b0: int = a0 + sides + 1
			idx.append_array([a0, a0 + 1, b0, a0 + 1, b0 + 1, b0])


## A soft lump (pillow, loaf, pumpkin): an ellipsoid.
func lump(at: Vector3, size: Vector3, sides: int = 10, square: float = 1.0) -> void:
	var i0: int = verts.size()
	var rows: int = maxi(4, sides / 2 + 1)
	for r: int in rows + 1:
		var a: float = PI * r / rows
		for k: int in sides + 1:
			var b: float = TAU * k / sides
			var n := Vector3(sin(a) * sin(b), -cos(a), sin(a) * cos(b))
			var p := Vector3(
				signf(n.x) * pow(absf(n.x), square),
				signf(n.y) * pow(absf(n.y), square),
				signf(n.z) * pow(absf(n.z), square)
			)
			_v(
				at + p * size,
				(n / size).normalized(),
				Vector3(cos(b), 0, -sin(b)),
				Vector2(b * size.x, a * size.y),
				0.0
			)
	for r: int in rows:
		for k: int in sides:
			var a0: int = i0 + r * (sides + 1) + k
			var b0: int = a0 + sides + 1
			idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])


## Something patted into shape by hand: a ball (`square` 2) or a cushion
## (more), as uneven as `rough`.
func blob(
	at: Vector3, half: Vector3, square: float = 2.0, rough: float = 0.04, seed: int = 0, n: int = 9
) -> void:
	var bumps := FastNoiseLite.new()
	bumps.seed = seed
	bumps.frequency = 0.9
	bumps.fractal_octaves = 3
	var big: float = maxf(half.x, maxf(half.y, half.z))
	var on: Callable = func(d: Vector3) -> Vector3:
		var e: Vector3 = d.abs()
		var k: float = pow(pow(e.x, square) + pow(e.y, square) + pow(e.z, square), -1.0 / square)
		var p: Vector3 = d * k * half
		return p * (1.0 + bumps.get_noise_3dv(p * 1.3) * rough / big * 2.0)
	for side: int in 6:
		var w: Vector3 = (
			[Vector3.RIGHT, Vector3.UP, Vector3.BACK][side / 2] * (1.0 - 2.0 * (side % 2))
		)
		var u: Vector3 = Vector3(w.y, w.z, w.x)
		var v: Vector3 = w.cross(u)
		var i0: int = verts.size()
		for j: int in n + 1:
			for i: int in n + 1:
				var q := Vector2(
					tan((i / float(n) - 0.5) * PI * 0.5), tan((j / float(n) - 0.5) * PI * 0.5)
				)
				var d: Vector3 = (w + u * q.x + v * q.y).normalized()
				var p: Vector3 = on.call(d)
				var a: Vector3 = on.call((d + u * 0.03).normalized()) - p
				var b: Vector3 = on.call((d + v * 0.03).normalized()) - p
				_v(at + p, a.cross(b).normalized(), u, Vector2(p.dot(u), p.dot(v)), 0.0)
		for j: int in n:
			for i: int in n:
				var a0: int = i0 + j * (n + 1) + i
				var b0: int = a0 + n + 1
				idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])


## A boulder: a ball with `cuts` flat faces knocked off it.
func rock(at: Vector3, r: float, rng: RandomNumberGenerator, cuts: int = 16) -> void:
	const N: int = 9
	var planes: Array[Plane] = []
	for i: int in cuts:
		# Spread evenly, then jittered, so that no side is left round.
		var y: float = 1.0 - 2.0 * (i + 0.5) / cuts
		var a: float = i * 2.39996 + rng.randf_range(-0.35, 0.35)
		var s: float = sqrt(1.0 - y * y)
		var n := Vector3(cos(a) * s, y + rng.randf_range(-0.15, 0.15), sin(a) * s).normalized()
		planes.append(Plane(n, r * rng.randf_range(0.8, 0.93)))
	for side: int in 6:
		var w: Vector3 = (
			[Vector3.RIGHT, Vector3.UP, Vector3.BACK][side / 2] * (1.0 - 2.0 * (side % 2))
		)
		var u: Vector3 = Vector3(w.y, w.z, w.x)
		var v: Vector3 = w.cross(u)
		var shift := Vector2(rng.randf(), rng.randf()) * 3.0
		var i0: int = verts.size()
		for j: int in N + 1:
			for i: int in N + 1:
				var q := Vector2(
					tan((i / float(N) - 0.5) * PI * 0.5), tan((j / float(N) - 0.5) * PI * 0.5)
				)
				var p: Vector3 = (w + u * q.x + v * q.y).normalized() * r
				var n: Vector3 = p.normalized()
				for c: Plane in planes:
					var over: float = c.distance_to(p)
					if over > 0.0:
						p -= c.normal * over
						n = n.lerp(c.normal, clampf(over / (r * 0.03), 0.0, 0.85))
				_v(at + p, n.normalized(), u, Vector2(p.dot(u), p.dot(v)) + shift, 0.0)
		for j: int in N:
			for i: int in N:
				var a0: int = i0 + j * (N + 1) + i
				var b0: int = a0 + N + 1
				idx.append_array([a0, b0, a0 + 1, a0 + 1, b0, b0 + 1])


static func rect(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


## Shrink a convex counter-clockwise outline by `d` on every side.
static func inset(poly: PackedVector2Array, d: float) -> PackedVector2Array:
	var n: int = poly.size()
	var out := PackedVector2Array()
	out.resize(n)
	var c := Vector2.ZERO
	for p: Vector2 in poly:
		c += p
	c /= n
	for k: int in n:
		var p0: Vector2 = poly[(k + n - 1) % n]
		var p1: Vector2 = poly[k]
		var p2: Vector2 = poly[(k + 1) % n]
		var e0: Vector2 = (p1 - p0).normalized()
		var e1: Vector2 = (p2 - p1).normalized()
		var n0 := Vector2(-e0.y, e0.x)
		var n1 := Vector2(-e1.y, e1.x)
		var bis: Vector2 = n0 + n1
		var l: float = bis.length_squared()
		var q: Vector2 = p1 + (bis * 2.0 / l * d if l > 0.2 else n0 * d)
		# Never past the middle: thin slivers just get thinner.
		var lim: float = (c - p1).length() * 0.7
		if q.distance_to(p1) > lim:
			q = p1 + (c - p1).normalized() * lim
		out[k] = q
	return out


static func area(poly: PackedVector2Array) -> float:
	var a: float = 0.0
	for i: int in poly.size():
		a += poly[i].cross(poly[(i + 1) % poly.size()])
	return a * 0.5


## Intersection of two convex counter-clockwise outlines.
static func clip(subject: PackedVector2Array, window: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = subject
	var n: int = window.size()
	for k: int in n:
		var a: Vector2 = window[k]
		var e: Vector2 = window[(k + 1) % n] - a
		out = Fracture.clip_half_plane(out, a, Vector2(e.y, -e.x))
		if out.size() < 3:
			return PackedVector2Array()
	return out
