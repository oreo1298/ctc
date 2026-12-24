# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Monuments
extends RefCounted
## What earlier relatives left standing in Saffron Reach: tombs on the
## horizon, needles, a colonnade up to its neck, and two vast feet.


static func raise(land: Diorama) -> void:
	var b := Bundle.new()
	b.rng.seed = hash(land.castle.id + "tombs")
	var r: RandomNumberGenerator = b.rng
	var side: float = 1.0 if r.randf() < 0.5 else -1.0
	var mid: float = land.castle.bounds.get_center().x
	for i: int in 3:
		var z: float = [-96.0, -112.0, -122.0][i]
		var x: float = mid + side * [34.0, 58.0, -52.0][i] + r.randf_range(-5.0, 5.0)
		_tomb(b, Vector3(x, land.height(x, z) - 2.5, z), [15.0, 20.0, 12.0][i])
	var x1: float = mid - side * r.randf_range(26.0, 30.0)
	_needle(b, Vector3(x1, land.height(x1, -46.0) - 0.6, -46.0), r.randf_range(-0.09, 0.09))
	_needle(b, Vector3(x1 + 6.0, land.height(x1 + 6.0, -50.0) - 2.6, -50.0), 0.24)
	var x2: float = -5.0 + r.randf_range(-3.0, 3.0)
	_feet(b, Vector3(x2, land.height(x2, -25.0) - 0.7, -25.0))
	var x3: float = land.castle.bounds.end.x + 9.0
	for i: int in 6:
		var at := Vector3(x3 + i * 2.7, 0.0, -21.0 - i * 1.5)
		at.y = land.height(at.x, at.z) - r.randf_range(0.8, 2.4)
		_column(b, at, r)
	land.add_child(b.instance())


## In courses, because nobody could agree on a ramp.
static func _tomb(b: Bundle, at: Vector3, tall: float) -> void:
	var n: int = 15
	for i: int in n:
		var w: float = tall * 0.82 * (1.0 - i / float(n)) + 0.3
		var y: float = tall * i / n
		b.on("stone", Color(0.92, 0.88, 0.82), 0.1).box(
			at + Vector3(-w, y, -w), at + Vector3(w, y + tall / n + 0.05, w), 0.05
		)


static func _needle(b: Bundle, at: Vector3, lean: float) -> void:
	var k: MeshKit = b.on("stone", Color(0.95, 0.88, 0.8), 0.05)
	k.xf = Transform3D(Basis(Vector3(0, 0, 1), lean), at)
	for i: int in 6:
		var w: float = 0.72 - i * 0.065
		k.box(Vector3(-w, i * 1.5, -w), Vector3(w, i * 1.5 + 1.52, w), 0.04)
	var tip := Vector3(0, 10.0, 0)
	var w0: float = 0.36
	var c: Array[Vector3] = [
		Vector3(-w0, 9.0, w0), Vector3(w0, 9.0, w0), Vector3(w0, 9.0, -w0), Vector3(-w0, 9.0, -w0)
	]
	for i: int in 4:
		k.quad(c[i], c[(i + 1) % 4], tip, tip)
	k.xf = Transform3D.IDENTITY


static func _column(b: Bundle, at: Vector3, r: RandomNumberGenerator) -> void:
	var tall: float = r.randf_range(2.2, 5.2)
	var k: MeshKit = b.on("stone", Color(1.0, 0.94, 0.86), 0.08)
	k.xf = Transform3D(Basis(Vector3(0, 0, 1), r.randf_range(-0.07, 0.07)), at)
	var y: float = 0.0
	while y < tall:
		var h: float = r.randf_range(0.7, 0.95)
		k.tube(PackedVector3Array([Vector3(0, y, 0), Vector3(0, y + h - 0.03, 0)]), 0.52, 14, 0.98)
		y += h
	if tall > 4.0:
		k.box(Vector3(-0.75, y, -0.75), Vector3(0.75, y + 0.35, 0.75), 0.05)
	k.xf = Transform3D.IDENTITY


## The rest of him was a loan.
static func _feet(b: Bundle, at: Vector3) -> void:
	var k: MeshKit = b.on("stone", Color(0.98, 0.9, 0.82), 0.06)
	k.xf = Transform3D(Basis(Vector3.UP, 0.35), at)
	k.box(Vector3(-3.4, 0.0, -2.6), Vector3(3.4, 1.7, 2.9), 0.12)
	for s: float in [-1.0, 1.0]:
		var x: float = s * 1.5
		k.lump(Vector3(x, 2.15, 0.7), Vector3(0.82, 0.62, 1.75), 14)
		for t: int in 5:
			var w: float = 0.24 if t > 0 else 0.33
			var tx: float = x - s * 0.62 + s * t * 0.33
			k.lump(Vector3(tx, 1.95, 2.35 - t * 0.12), Vector3(w * 0.8, w, w * 1.5), 9)
		var tall: float = 3.3 if s < 0.0 else 5.4
		k.tube(
			PackedVector3Array(
				[
					Vector3(x, 1.9, -0.55),
					Vector3(x, 3.4, -0.6),
					Vector3(x + s * 0.1, 1.7 + tall, -0.5)
				]
			),
			0.72,
			14,
			1.3
		)
	k.xf = Transform3D.IDENTITY
