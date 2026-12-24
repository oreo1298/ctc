# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Debris
extends RefCounted
## Broken pieces of things that are more than a lump of one material: the bars
## of a lattice and the slates of a roof, cut to the shape of the piece.


static func knows(whole: Dictionary, material_id: String) -> bool:
	return str(whole.get("style", "")) == "sails" or material_id in ["slate", "tile"]


static func build(
	b: Bundle,
	spec: Dictionary,
	whole: Dictionary,
	material_id: String,
	uv: Transform2D,
	cell: PackedVector2Array,
	z: Vector2
) -> void:
	if str(whole.get("style", "")) == "sails":
		var there: Transform2D = (spec["whole_uv"] as Transform2D).affine_inverse() * uv
		_lattice(b, whole, there, cell)
	else:
		_courses(b, material_id, cell, z)


## The parts of `shape` that lie inside the piece.
static func _cut(shape: PackedVector2Array, cell: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for p: PackedVector2Array in Geometry2D.intersect_polygons(shape, cell):
		var a: float = MeshKit.area(p)
		if absf(a) < 0.0012:
			continue
		if a < 0.0:
			p.reverse()
		out.append(p)
	return out


## Stocks, laths and rags of canvas (Works._sails draws the whole thing).
static func _lattice(
	b: Bundle, whole: Dictionary, to_whole: Transform2D, cell: PackedVector2Array
) -> void:
	var back: Transform2D = to_whole.affine_inverse()
	var far: float = (whole["size"] as Vector2).x * 0.5
	var half: float = float(whole.get("blade", 1.0)) * 0.5
	var front: float = float(Works.FORWARD["sails"])
	for k: int in 4:
		var bars: Array[Array] = [["wood", Rect2(0.0, -0.09, far, 0.18), -0.08, 0.08]]
		for y: float in [-half + 0.02, -half * 0.45, half * 0.45, half - 0.02]:
			bars.append(["oak", Rect2(0.95, y - 0.022, far - 0.99, 0.044), -0.03, 0.02])
		for i: int in 11:
			var x: float = lerpf(0.97, far - 0.06, i / 10.0)
			bars.append(["oak", Rect2(x - 0.02, -half, 0.04, half * 2.0), -0.02, 0.035])
		if k != 2:
			# What the wind has left of the canvas.
			for i: int in 3:
				var x: float = lerpf(1.1, far - 0.7, b.rng.randf())
				var y: float = b.rng.randf_range(-half + 0.03, 0.0)
				bars.append(["linen", Rect2(x, y, 0.5, half * 0.9), 0.045, 0.06])
		var turn := Transform2D(k * PI * 0.5, Vector2.ZERO)
		for bar: Array in bars:
			var r: Rect2 = bar[1]
			var here := PackedVector2Array()
			for p: Vector2 in MeshKit.rect(r.position.x, r.position.y, r.end.x, r.end.y):
				here.append(Units.to_m(back * Units.to_px(turn * p)))
			for piece: PackedVector2Array in _cut(here, cell):
				b.on(str(bar[0]), Color.WHITE, 0.16).slab(
					piece, front + float(bar[2]), front + float(bar[3]), 0.006, true
				)


## Boards with what is still nailed to them.
static func _courses(b: Bundle, material_id: String, cell: PackedVector2Array, z: Vector2) -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p: Vector2 in cell:
		lo = lo.min(p)
		hi = hi.max(p)
	var size: float = sqrt(maxf(0.0001, MeshKit.area(cell)))
	var layers: int = clampi(roundi((z.y - z.x) / maxf(0.5, size * 1.4)), 1, 3)
	for l: int in layers:
		var z0: float = lerpf(z.x, z.y, l / float(layers)) + b.rng.randf_range(0.0, 0.12)
		var z1: float = lerpf(z.x, z.y, (l + 1) / float(layers)) - b.rng.randf_range(0.03, 0.16)
		var shape: PackedVector2Array = Forge._roughen(cell, b.rng, size * 0.16)
		if MeshKit.area(shape) < 0.002:
			continue
		b.on("oak", Color(0.8, 0.78, 0.76), 0.15).slab(shape, z0, z1, 0.02, true)
		var rows: int = maxi(1, ceili((hi.y - lo.y) / 0.2))
		for r: int in rows:
			var y: float = lo.y + 0.2 * r
			var x: float = lo.x - b.rng.randf() * 0.3
			while x < hi.x:
				var w: float = b.rng.randf_range(0.24, 0.33)
				if b.rng.randf() > 0.13:
					var slate := MeshKit.rect(x, y - 0.05, x + w - 0.012, y + 0.2)
					var out: float = z1 + 0.012 + 0.022 * b.rng.randf()
					for piece: PackedVector2Array in _cut(slate, shape):
						b.on(material_id, Color.WHITE, 0.24).slab(piece, z1 - 0.01, out, 0.006)
				x += w
