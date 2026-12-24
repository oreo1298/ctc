# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name RopeView
extends Node3D
## A rope or chain between two entities. It sags when slack, burns from the
## middle, and falls in two halves when cut.

const LINKS_PER_M: float = 5.0
const SEGMENTS: int = 14

var a: Node3D = null
var b: Node3D = null
var la: Vector2 = Vector2.ZERO
var lb: Vector2 = Vector2.ZERO
var length: float = 1.0
var chain: bool = false
var cut: bool = false
var burning: bool = false

var _mesh: MultiMeshInstance3D
var _count: int = 0
var _pts: PackedVector2Array = PackedVector2Array()
var _old: PackedVector2Array = PackedVector2Array()
var _cut_index: int = -1
var _z: float = 0.0
var _rest: float = 0.0


func setup(e: Dictionary, na: Node3D, nb: Node3D) -> void:
	a = na
	b = nb
	la = e["la"]
	lb = e["lb"]
	chain = bool(e["chain"])
	length = float(e["n"])
	_z = 0.55 if chain else 0.0
	_mesh = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _link_mesh(chain)
	_count = maxi(4, int(length * (6.2 if chain else 9.0)))
	mm.instance_count = _count
	_mesh.multimesh = mm
	add_child(_mesh)
	_lay_out()


static func _link_mesh(is_chain: bool) -> Mesh:
	var kit := MeshKit.new()
	if is_chain:
		for s: float in [-1.0, 1.0]:
			kit.box(
				Vector3(-0.1, s * 0.05 - 0.018, -0.02),
				Vector3(0.1, s * 0.05 + 0.018, 0.02),
				0.012,
				true
			)
			kit.box(
				Vector3(s * 0.09 - 0.018, -0.06, -0.02),
				Vector3(s * 0.09 + 0.018, 0.06, 0.02),
				0.012,
				true
			)
		return kit.commit(Forge.material("iron"))
	# One lay of a twisted rope.
	for k: int in 3:
		var rings: Array[PackedVector3Array] = []
		for i: int in 5:
			var t: float = i / 4.0
			var ang: float = TAU * (k / 3.0 + t / 3.0)
			var c := Vector3(lerpf(-0.065, 0.065, t), sin(ang) * 0.02, cos(ang) * 0.02)
			var ring := PackedVector3Array()
			for j: int in 6:
				var w: float = -TAU * j / 6.0
				ring.append(c + Vector3(0.0, sin(w), cos(w)) * 0.022)
			rings.append(ring)
		kit.rnd = k * 0.3
		kit.skin(rings)
	return kit.commit(Forge.material("rope"))


func anchor_a() -> Vector2:
	return _world(a if is_instance_valid(a) else null, la)


func anchor_b() -> Vector2:
	return _world(b if is_instance_valid(b) else null, lb)


static func _world(n: Node3D, l: Vector2) -> Vector2:
	if n == null:
		return l
	var p: Vector2 = Vector2(n.position.x, n.position.y) + l.rotated(n.rotation.z)
	return p


func cut_at(p: Vector2) -> void:
	if cut:
		return
	cut = true
	_old = _pts.duplicate()
	_cut_index = 0
	var best: float = INF
	for i: int in _pts.size():
		var d: float = _pts[i].distance_to(p)
		if d < best:
			best = d
			_cut_index = i


func show_frame(dt: float) -> void:
	if not cut:
		_lay_out()
		return
	_rest += dt
	if _rest > 6.0:
		return
	_fall(dt)
	_draw()


func _lay_out() -> void:
	var p: Vector2 = anchor_a()
	var q: Vector2 = anchor_b()
	var d: float = p.distance_to(q)
	var slack: float = maxf(0.0, length - d)
	# Parabola with about the right arc length.
	var sag: float = sqrt(maxf(0.0, slack * d * 3.0 / 8.0)) if d > 0.1 else slack * 0.5
	_pts.resize(SEGMENTS + 1)
	for i: int in SEGMENTS + 1:
		var t: float = i / float(SEGMENTS)
		_pts[i] = p.lerp(q, t) + Vector2(0.0, -sag * 4.0 * t * (1.0 - t))
	_draw()


## Verlet: each half hangs from whatever it is still tied to.
func _fall(dt: float) -> void:
	var step: float = length / SEGMENTS
	var n: int = _pts.size()
	var steps: int = clampi(ceili(dt * 60.0), 1, 4)
	for s: int in steps:
		for i: int in n:
			var v: Vector2 = (_pts[i] - _old[i]) * 0.985
			_old[i] = _pts[i]
			_pts[i] += v + Vector2(0.0, -9.8) / 3600.0
		for k: int in 6:
			_pts[0] = anchor_a()
			_pts[n - 1] = anchor_b()
			for i: int in n - 1:
				if i == _cut_index:
					continue
				var e: Vector2 = _pts[i + 1] - _pts[i]
				var l: float = e.length()
				if l < 0.0001:
					continue
				var fix: Vector2 = e * (1.0 - step / l) * 0.5
				_pts[i] += fix
				_pts[i + 1] -= fix


func _draw() -> void:
	var mm: MultiMesh = _mesh.multimesh
	var n: int = _pts.size() - 1
	for i: int in _count:
		var t: float = (i + 0.5) / _count * n
		var k: int = mini(int(t), n - 1)
		if cut and k == _cut_index:
			mm.set_instance_transform(
				i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO)
			)
			continue
		var e: Vector2 = _pts[k + 1] - _pts[k]
		var p: Vector2 = _pts[k] + e * (t - k)
		var turn_by := Basis(Vector3(0, 0, 1), e.angle())
		if chain and i % 2 == 1:
			turn_by = turn_by * Basis(Vector3(1, 0, 0), PI * 0.5)
		mm.set_instance_transform(i, Transform3D(turn_by, Vector3(p.x, p.y, _z)))
