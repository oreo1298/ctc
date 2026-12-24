# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Battlefield
extends RefCounted
## What three weeks of siege leave lying about in the darker looks: stakes,
## spears, arrows, a wheel, a few graves, and crows.

const GRAVES: Array[Vector2] = [
	Vector2(-8.6, -4.6), Vector2(-7.2, -5.1), Vector2(-5.7, -4.7), Vector2(-9.7, -6.0)
]


static func dress(land: Diorama) -> void:
	var b := Bundle.new()
	b.rng.seed = 77
	var r: RandomNumberGenerator = b.rng
	_stakes(land, b, Vector2(6.4, -2.6), Vector2(15.2, -4.4), 11)
	_stakes(land, b, Vector2(4.0, -6.2), Vector2(13.4, -8.8), 10)
	var far: bool = _dry(land, 45.0) and _dry(land, 48.5) and _dry(land, 52.0)
	if far:
		_stakes(land, b, Vector2(45.6, -1.8), Vector2(51.0, -3.6), 7)
	for i: int in 22:
		var x: float = r.randf_range(3.6, 16.0) if i < 15 else r.randf_range(44.5, 52.0)
		var z: float = r.randf_range(-7.5, -1.6)
		if not _dry(land, x):
			continue
		if i % 3 == 0:
			_spear(b, Vector3(x, land.height(x, z), z), r)
		else:
			_arrow(b, Vector3(x, land.height(x, z), z), r)
	for g: Vector2 in GRAVES:
		if _dry(land, g.x):
			_grave(b, Vector3(g.x, land.height(g.x, g.y), g.y), r)
	if _dry(land, 9.3):
		_wheel(b, Vector3(9.3, land.height(9.3, -3.3), -3.3))
	var mi: MeshInstance3D = b.instance()
	land.add_child(mi)
	var c := Bundle.new()
	c.rng.seed = 5
	for i: int in 13:
		var x: float = r.randf_range(2.0, 15.5) if i < 9 else r.randf_range(44.5, 50.0)
		var z: float = r.randf_range(-6.0, -1.6)
		if not _dry(land, x):
			continue
		_crow(c, Vector3(x, land.height(x, z), z), r.randf() * TAU, r.randf_range(0.8, 1.1))
	land.add_child(c.instance())


## Nobody has ever stormed a lake, or not for long.
static func _dry(land: Diorama, x: float) -> bool:
	for w: Dictionary in land.castle.water:
		if x > float(w["x0"]) - 0.8 and x < float(w["x1"]) + 0.8:
			return false
	return true


static func _stakes(land: Diorama, b: Bundle, from: Vector2, to: Vector2, n: int) -> void:
	for i: int in n:
		var p: Vector2 = from.lerp(to, (i + b.rng.randf_range(-0.25, 0.25)) / (n - 1))
		var at := Vector3(p.x, land.height(p.x, p.y) - 0.2, p.y)
		var lean := Vector3(b.rng.randf_range(0.55, 0.95), 1.0, b.rng.randf_range(-0.2, 0.35))
		var l: float = b.rng.randf_range(1.25, 1.85)
		var tip: Vector3 = at + lean.normalized() * l
		var k: MeshKit = b.on("oak", Color(0.8, 0.76, 0.72), 0.12)
		k.turn_uv = true
		k.tube(PackedVector3Array([at, at.lerp(tip, 0.8)]), 0.075, 7, 0.92)
		k = b.on("wood", Color(1.05, 1.0, 0.92), 0.08)
		k.tube(PackedVector3Array([at.lerp(tip, 0.8), tip]), 0.069, 7, 0.06)


static func _spear(b: Bundle, at: Vector3, r: RandomNumberGenerator) -> void:
	var up := Vector3(r.randf_range(-0.45, 0.45), 1.0, r.randf_range(-0.3, 0.3)).normalized()
	b.on("wood").tube(PackedVector3Array([at - up * 0.1, at + up * 1.75]), 0.02, 6, 0.9)
	b.on("iron").tube(
		PackedVector3Array([at + up * 1.72, at + up * 1.84, at + up * 2.05]), 0.042, 4, 0.05
	)


static func _arrow(b: Bundle, at: Vector3, r: RandomNumberGenerator) -> void:
	var up := Vector3(r.randf_range(-0.9, -0.3), 1.0, r.randf_range(-0.3, 0.3)).normalized()
	b.on("wood").tube(PackedVector3Array([at - up * 0.05, at + up * 0.62]), 0.011, 5)
	var side: Vector3 = up.cross(Vector3(0, 0, 1)).normalized()
	for s: Vector3 in [side, -side, up.cross(side)]:
		b.on("linen", Color(0.8, 0.76, 0.7), 0.1).quad(
			at + up * 0.45, at + up * 0.45 + s * 0.045, at + up * 0.62 + s * 0.05, at + up * 0.6
		)


static func _grave(b: Bundle, at: Vector3, r: RandomNumberGenerator) -> void:
	b.on("earth", Color.WHITE, 0.05).lump(
		at + Vector3(0.0, 0.02, 0.75), Vector3(0.42, 0.2, 0.95), 12
	)
	var tilt := Basis(Vector3(0, 0, 1), r.randf_range(-0.16, 0.16))
	var k: MeshKit = b.on("oak", Color(0.85, 0.8, 0.74), 0.1)
	k.xf = Transform3D(tilt, at)
	k.box(Vector3(-0.05, -0.2, -0.03), Vector3(0.05, 1.0, 0.03), 0.012, true)
	k.box(Vector3(-0.3, 0.62, -0.035), Vector3(0.3, 0.72, 0.035), 0.012, true)
	k.xf = Transform3D.IDENTITY


static func _wheel(b: Bundle, at: Vector3) -> void:
	var lie := Transform3D(Basis(Vector3(1, 0, 0), 1.05), at + Vector3(0.0, 0.28, 0.0))
	var k: MeshKit = b.on("oak", Color(0.9, 0.85, 0.8), 0.05)
	k.xf = lie
	k.lathe(Props.ring(0.62, 0.0, 0.09, 0.05), Vector3.ZERO, 22)
	for i: int in 7:
		if i == 2:
			continue
		var a: float = TAU * i / 7.0
		k.tube(
			PackedVector3Array([Vector3.ZERO, Vector3(cos(a), 0.0, sin(a)) * 0.6]), 0.03, 6, 0.85
		)
	k.lump(Vector3.ZERO, Vector3(0.12, 0.1, 0.12), 10)
	k.xf = Transform3D.IDENTITY


static func _crow(b: Bundle, at: Vector3, turn: float, size: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), at)
	var k: MeshKit = b.on("leather", Color(0.12, 0.12, 0.15), 0.0)
	k.xf = xf
	k.lump(Vector3(0.0, 0.2, 0.0), Vector3(0.085, 0.09, 0.17), 10)
	k.lump(Vector3(0.0, 0.31, 0.15), Vector3(0.055, 0.058, 0.07), 9)
	k.tube(PackedVector3Array([Vector3(0, 0.305, 0.2), Vector3(0, 0.285, 0.3)]), 0.022, 5, 0.1)
	k.box(Vector3(-0.045, 0.15, -0.34), Vector3(0.045, 0.18, -0.1), 0.01, true)
	for s: float in [-0.03, 0.03]:
		k.tube(PackedVector3Array([Vector3(s, 0.0, 0.03), Vector3(s, 0.13, 0.0)]), 0.008, 4)
	k.xf = Transform3D.IDENTITY
