# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Likeness
extends RefCounted
## Cousin Maarten's family, life size, in oils on lime board, cut out with a
## fretsaw. From where the King stands you would not know.

## Everybody who has sat for him. `scripts/icons.sh` takes their pictures.
const SAT: Array[String] = ["maarten", "griet", "lotte", "cornelis", "knight"]
const FOLDER: String = "res://art/icons/board_%s.webp"
## A sitting, in heights of the sitter: how much of it there is above and
## below the feet, and how wide it is.
const TALL: float = 1.14
const UNDER: float = 0.03
const WIDE: float = 0.57
const LIME := Color(0.72, 0.68, 0.58)

static var _cut: Dictionary[String, PackedVector2Array] = {}


static func board(b: Bundle, s: Vector2, of: String, stands: bool = true) -> void:
	if of not in SAT:
		of = "knight"
	var tall: float = ActorView.STATURE.get(of, 1.74)
	var foot: float = -s.y * 0.5
	var o := PackedVector2Array()
	for p: Vector2 in _outline(of):
		o.append(Vector2(p.x * tall, foot + maxf(0.0, p.y * tall)))
	b.on("wood", LIME * 0.75, 0.0).slab(o, 0.0, 0.035, 0.006, true)
	b.on("likeness:%s:%.2f" % [of, foot], Color.WHITE, 0.0).slab(o, 0.034, 0.038, 0.001)
	if not stands:
		return
	# What holds the family up.
	b.on("wood").box(Vector3(-0.045, foot, -0.03), Vector3(0.045, foot + tall * 0.7, 0.0), 0.008)
	b.on("wood").tube(
		PackedVector3Array([Vector3(0, foot + tall * 0.6, -0.02), Vector3(0, foot, -0.5)]), 0.022, 5
	)
	b.on("wood").box(Vector3(-0.26, foot, -0.06), Vector3(0.26, foot + 0.07, 0.07), 0.012)


## Round the picture, a pencil line outside the paint. Heights of the
## sitter, from the feet.
static func _outline(of: String) -> PackedVector2Array:
	if _cut.has(of):
		return _cut[of]
	var img: Image = (load(FOLDER % of) as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var size: Vector2i = img.get_size()
	var mask := BitMap.new()
	mask.create_from_image_alpha(img, 0.4)
	mask.grow_mask(roundi(size.y * 0.005), Rect2i(Vector2i.ZERO, size))
	var best := PackedVector2Array()
	var most: float = 0.0
	for poly: PackedVector2Array in mask.opaque_to_polygons(Rect2i(Vector2i.ZERO, size), 2.0):
		var out := PackedVector2Array()
		var area: float = 0.0
		for i: int in poly.size():
			out.append(
				Vector2(
					(poly[i].x / size.x - 0.5) * WIDE, (1.0 - poly[i].y / size.y) * TALL - UNDER
				)
			)
			area += poly[i].cross(poly[(i + 1) % poly.size()])
		if absf(area) > most:
			most = absf(area)
			best = out
			if area > 0.0:
				best.reverse()
	_cut[of] = best
	return best


## `id`: likeness:who:height of the feet.
static func material(id: String) -> ShaderMaterial:
	var of: String = id.get_slice(":", 1)
	var tall: float = ActorView.STATURE.get(of, 1.74)
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/likeness.gdshader")
	m.set_shader_parameter("sitter", load(FOLDER % of))
	m.set_shader_parameter("size", Vector2(WIDE, TALL) * tall)
	m.set_shader_parameter("foot", id.get_slice(":", 2).to_float() - UNDER * tall)
	m.set_shader_parameter("lime", LIME)
	return m
