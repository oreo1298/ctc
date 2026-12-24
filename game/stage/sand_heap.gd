# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SandHeap
extends MeshInstance3D
## In the simulation sand is a few dozen round grains the size of a melon.
## On the stage it is one heap: a skin over every grain that lies in the
## pile, sliced open at the front like the land. Grains in the air are clods.

## Emitted for grains on the move: (where, metres a second).
signal stirred_up(at: Vector3, speed: float)

const STEP: float = 0.13
const FRONT: float = 1.1
const BACK: float = -1.4
## Rows from the foot of the slice up and over to the back: (z, how far
## under the surface).
const ROWS: Array[Vector2] = [
	Vector2(FRONT, 0.13),
	Vector2(FRONT - 0.06, 0.04),
	Vector2(FRONT - 0.2, 0.0),
	Vector2(0.3, 0.02),
	Vector2(-0.5, 0.0),
	Vector2(BACK, 0.06)
]

## Snow lies all the way up the hillside behind, and comes down with it.
const DRIFT: Array[Vector2] = [
	Vector2(FRONT + 0.2, 0.2),
	Vector2(FRONT + 0.1, 0.06),
	Vector2(FRONT - 0.2, 0.0),
	Vector2(-0.4, 0.03),
	Vector2(-1.8, 0.0),
	Vector2(-4.5, 0.25)
]

var _rows: Array[Vector2] = ROWS
var _what: String = "sand"
var _castle: CastleData
var _grains: Array[PartView] = []
var _was: PackedVector2Array = PackedVector2Array()
var _frame: int = 0
var _bumps: FastNoiseLite


## Null if this castle has no sand in it.
static func over(
	castle: CastleData, things: Dictionary[int, Node3D], what: String = "sand"
) -> SandHeap:
	var found: Array[PartView] = []
	for v: Node3D in things.values():
		var p := v as PartView
		if p != null and p.style == what:
			found.append(p)
	if found.is_empty():
		return null
	var h := SandHeap.new()
	h._castle = castle
	h._grains = found
	h._what = what
	if what == "snow":
		h._rows = DRIFT
		h._bumps = FastNoiseLite.new()
		h._bumps.frequency = 0.35
	h.material_override = Forge.material(what)
	return h


func show_frame() -> void:
	_frame += 1
	if _frame % 2 == 0 or not _stirred():
		return
	var before: PackedVector2Array = _was
	_was = PackedVector2Array()
	_was.resize(_grains.size())
	for i: int in _grains.size():
		_was[i] = _at(i)
		if before.size() == _was.size() and not is_inf(_was[i].x):
			# Two frames apart, near enough.
			var fast: float = before[i].distance_to(_was[i]) * 30.0
			if fast > 1.5 and fast < 60.0:
				stirred_up.emit(Vector3(_was[i].x, _was[i].y, 0.0), fast)
	_drape(_heaped())


func _at(i: int) -> Vector2:
	var g: PartView = _grains[i]
	if not is_instance_valid(g):
		return Vector2(INF, INF)
	return Vector2(g.position.x, g.position.y)


func _stirred() -> bool:
	if _was.size() != _grains.size():
		return true
	for i: int in _grains.size():
		var p: Vector2 = _at(i)
		if p != _was[i] and (is_inf(p.x) or p.distance_squared_to(_was[i]) > 0.0002):
			return true
	return false


## Which grains touch the ground, or something that does. Also shows and
## hides the clods.
func _heaped() -> Array[int]:
	var todo: Array[int] = []
	var free: Array[int] = []
	for i: int in _grains.size():
		if is_inf(_was[i].x):
			continue
		if _grounded(_was[i], _radius(i)):
			todo.append(i)
		else:
			free.append(i)
	var done: Array[int] = []
	while not todo.is_empty():
		var i: int = todo.pop_back()
		done.append(i)
		_grains[i].visible = false
		for k: int in range(free.size() - 1, -1, -1):
			var j: int = free[k]
			if _was[i].distance_to(_was[j]) < _radius(i) + _radius(j) + 0.1:
				todo.append(j)
				free.remove_at(k)
	for i: int in free:
		_grains[i].visible = true
	return done


## On the ground, also when the ground is a hillside.
func _grounded(p: Vector2, r: float) -> bool:
	for dx: float in [0.0, -0.75, 0.75]:
		var under: float = p.y - r * sqrt(1.0 - dx * dx)
		if under < _castle.ground_y(p.x + dx * r) + 0.16:
			return true
	return false


func _radius(i: int) -> float:
	return float(_grains[i].spec["size"].x) * 0.5


func _drape(heaped: Array[int]) -> void:
	if heaped.is_empty():
		mesh = null
		return
	var lo: float = INF
	var hi: float = -INF
	for i: int in heaped:
		lo = minf(lo, _was[i].x - _radius(i) * 1.3)
		hi = maxf(hi, _was[i].x + _radius(i) * 1.3)
	lo = floorf(lo / STEP) * STEP
	var n: int = int((hi - lo) / STEP) + 2
	var foot := PackedFloat32Array()
	var top := PackedFloat32Array()
	for k: int in n:
		foot.append(_castle.ground_y(lo + k * STEP))
		top.append(foot[k])
	for i: int in heaped:
		var r: float = _radius(i) * 1.3
		var from: int = maxi(0, ceili((_was[i].x - r - lo) / STEP))
		var to: int = mini(n - 1, floori((_was[i].x + r - lo) / STEP))
		for k: int in range(from, to + 1):
			var d: float = lo + k * STEP - _was[i].x
			top[k] = maxf(top[k], _was[i].y + sqrt(maxf(0.0, r * r - d * d)) * 0.8)
	for smoothing: int in 3:
		var next: PackedFloat32Array = top.duplicate()
		for k: int in range(1, n - 1):
			next[k] = top[k - 1] * 0.25 + top[k] * 0.5 + top[k + 1] * 0.25
		top = next
	_skin(lo, n, foot, top)


func _skin(lo: float, n: int, foot: PackedFloat32Array, top: PackedFloat32Array) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var tangents := PackedFloat32Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var rows: int = _rows.size() + 1
	for k: int in n:
		var x: float = lo + k * STEP
		var slope: float = (top[mini(k + 1, n - 1)] - top[maxi(k - 1, 0)]) / (2.0 * STEP)
		var up := Vector3(-slope, 1.0, 0.0).normalized()
		for r: int in rows:
			var q: Vector2 = Vector2(_rows[0].x, 0.0) if r == 0 else _rows[r - 1]
			var y: float = foot[k] - 0.05 if r == 0 else maxf(foot[k] - 0.05, top[k] - q.y)
			var z: float = q.x
			if _bumps != null and r > 0:
				# Blown into ridges, and never cut quite clean.
				y = maxf(foot[k] - 0.05, y + _bumps.get_noise_2d(x * 1.6, z * 2.0) * 0.32)
				z += _bumps.get_noise_2d(x * 2.4 + 40.0, y * 2.4) * 0.22 if r < 3 else 0.0
			verts.append(Vector3(x, y, z))
			var face: float = [1.0, 0.9, 0.45, 0.1, 0.0, 0.0, 0.0][r]
			normals.append(up.lerp(Vector3(0, 0, 1), face).normalized())
			tangents.append_array([1.0, 0.0, 0.0, 1.0])
			uvs.append(Vector2(x, y) if r < 2 else Vector2(x, top[k] - (q.x - _rows[0].x)))
			# Damp and darker towards the foot of the slice.
			var deep: float = 1.0 if r > 0 else 0.62
			if _what == "snow":
				colors.append(Color(1.3, 1.34, 1.42, 0.0) * (1.0 if r > 0 else 0.7))
			else:
				colors.append(Color(deep, deep, deep, 0.0))
		if k == 0:
			continue
		for r: int in rows - 1:
			var a: int = (k - 1) * rows + r
			var b: int = k * rows + r
			idx.append_array([a, a + 1, b, b, a + 1, b + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh = m
