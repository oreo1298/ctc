# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Forge
extends RefCounted
## Turns the flat shapes of the simulation into things worth looking at
## (docs/DESIGN.md §6.3): walls stone by stone, floors plank by plank, roofs
## tile by tile. A broken piece is cut from the same stones as its parent.

## Half-depth of a normal wall. Characters stand at z = 0.
const DEPTH: float = 1.15
const MORTAR := Color(0.62, 0.57, 0.5)
## What shows cracks before it breaks. Anything with a grain splits instead.
const BRITTLE: Array[String] = ["stone", "rubble", "plaster", "glaze", "bone"]

static var _layouts: Dictionary = {}
static var _materials: Dictionary = {}
static var _look: String = ""


static func clear() -> void:
	_layouts.clear()
	if _look != Data.look_id:
		_look = Data.look_id
		_materials.clear()


# ------------------------------------------------------------- materials ---
static func material(id: String) -> ShaderMaterial:
	if _materials.has(id):
		return _materials[id]
	if id == "fire":
		_materials[id] = ShaderMaterial.new()
		_materials[id].shader = preload("res://stage/shaders/fire.gdshader")
		return _materials[id]
	if id.begins_with("likeness:"):
		_materials[id] = Likeness.material(id)
		return _materials[id]
	var looks: Dictionary = Data.stage.get("surfaces", {})
	var look: Dictionary = looks.get(id, looks["stone"])
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/surface.gdshader")
	if look.has("shader"):
		m.shader = load("res://stage/shaders/%s.gdshader" % look["shader"])
		m.set_shader_parameter("cloudy", float(look.get("cloudy", 0.5)))
	# A scan keeps its own colours; a texture only lends its light and dark.
	var from: String = "res://art/scans/" + str(look.get("scan", look.get("texture", "")))
	if look.has("scan"):
		m.set_shader_parameter("scanned", true)
		m.set_shader_parameter("tint", Units.color(look["tint"]))
	m.set_shader_parameter("paint", load(from + ".webp"))
	m.set_shader_parameter("relief", load(from + "_n.webp"))
	for k: String in ["grime", "wet", "snow"]:
		m.set_shader_parameter(k, float(Data.look.get(k, 0.0)))
	m.set_shader_parameter("dark", Units.color(look["dark"]))
	m.set_shader_parameter("base", Units.color(look["base"]))
	m.set_shader_parameter("light", Units.color(look["light"]))
	m.set_shader_parameter("scale", float(look.get("scale", 0.5)))
	m.set_shader_parameter("rough", float(look.get("rough", 0.9)))
	m.set_shader_parameter("metal", float(look.get("metal", 0.0)))
	m.set_shader_parameter("relief_depth", float(look.get("relief", 1.0)))
	m.set_shader_parameter("wear", float(look.get("wear", 0.35)))
	m.set_shader_parameter("translucent", float(look.get("translucent", 0.0)))
	m.set_shader_parameter("weather", float(look.get("weather", 1.0)))
	var grain: Array = look.get("grain", [1.0, 1.0])
	m.set_shader_parameter("grain", Vector2(float(grain[0]), float(grain[1])))
	m.set_shader_parameter("brittle", id in BRITTLE)
	m.set_shader_parameter("emit", float(look.get("emit", 0.0)))
	m.set_shader_parameter("flicker", float(look.get("flicker", 1.0)))
	_materials[id] = m
	return m


## Which surface a castle material is painted with.
static func surface_for(material_id: String, style: String) -> String:
	if style == "rubble":
		return "rubble"
	if style in ["brick", "chimney"]:
		return "brick"
	if material_id == "stone":
		return "stone"
	if material_id == "powder":
		return "cask"
	if material_id == "glass":
		return "pane"
	if style in Tinwork.PLATED:
		return "tin"
	if style == "lodestone":
		return "cinder"
	if (
		style
		in ["drawbridge", "beam", "planks", "floor", "post", "timber", "planking", "crane", "prop"]
	):
		return "oak"
	return material_id


# ----------------------------------------------------------------- parts ---
static func part_mesh(
	spec: Dictionary, material_id: String, uv: Transform2D, eid: int
) -> ArrayMesh:
	var whole: Dictionary = spec.get("whole", spec)
	var style: String = str(whole.get("style", ""))
	var kit := MeshKit.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(eid * 7919)
	if spec.has("whole") and Debris.knows(whole, material_id):
		var bits := Bundle.new()
		bits.rng.seed = rng.seed
		var deep: Vector2 = Vector2(-1.0, 1.0) if style == "spire" else depth_of(whole)
		Debris.build(bits, spec, whole, material_id, uv, _outline(spec), deep)
		if not bits.kits.is_empty():
			return bits.commit()
	if spec.has("whole"):
		_piece(kit, spec, whole, style, material_id, uv, rng)
	else:
		if Frostwork.knows(style, material_id):
			var ice := Bundle.new()
			ice.rng.seed = hash(eid * 31 + 7)
			Frostwork.build(ice, spec, material_id, _outline(spec), depth_of(spec))
			return ice.commit()
		if Cinderwork.knows(style):
			var made := Bundle.new()
			made.rng.seed = hash(eid * 31 + 7)
			Cinderwork.build(made, spec, _outline(spec), depth_of(spec))
			return made.commit()
		if Skywork.knows(style):
			var high := Bundle.new()
			high.rng.seed = hash(eid * 31 + 7)
			Skywork.build(high, spec, _outline(spec), depth_of(spec))
			return high.commit()
		if Fenwork.knows(style):
			var fen := Bundle.new()
			fen.rng.seed = hash(eid * 31 + 7)
			Fenwork.build(fen, spec, _outline(spec), depth_of(spec))
			return fen.commit()
		if Props.knows(style):
			return Props.build(style, spec, eid)
		if _has_shape(style):
			var b := Bundle.new()
			b.rng.seed = hash(eid * 31 + 7)
			if style in Works.KNOWN:
				Works.build(b, spec, depth_of(spec))
			elif style in Bazaar.KNOWN:
				Bazaar.build(b, spec)
			elif style in Palace.KNOWN:
				Palace.build(b, spec, depth_of(spec))
			else:
				Furniture.build(b, style, spec["size"])
			return b.commit()
		_whole(kit, spec, style, material_id, eid, rng)
	return kit.commit(material(surface_for(material_id, style)))


## Styles that are more than a wall or a plank.
static func _has_shape(style: String) -> bool:
	for known: Array[String] in [Furniture.KNOWN, Works.KNOWN, Bazaar.KNOWN, Palace.KNOWN]:
		if style in known:
			return true
	return false


static func depth_of(whole: Dictionary) -> Vector2:
	var style: String = str(whole.get("style", ""))
	var d: float = float(whole.get("depth", 0.0))
	var z: float = float(whole.get("z", Works.FORWARD.get(style, 0.0)))
	if d <= 0.0:
		d = (
			{
				"beam": 0.42,
				"pillar": 0.5,
				"post": 0.3,
				"crate": 0.7,
				"table": 1.1,
				"bed": 1.0,
				"wardrobe": 0.8,
				"bench": 0.8,
				"cask": 0.46,
				"cask_wine": 0.62,
				"rack": 0.5,
				"bathtub": 0.95,
				"bell": 1.2,
				"chandelier": 1.2,
				"awning": 2.0,
				"tester": 1.24,
				"thatch": 2.9,
				"drawbridge": 1.9,
				"bracket": 1.9,
				"strap": 0.6,
				"grate": 1.9,
				"chest": 0.72,
				"strongbox": 0.84,
				"counter": 0.8,
				"desk": 0.76,
				"shelves": 0.55,
				"table_small": 0.84,
				"cot": 0.9,
				"chair": 0.5,
				"throne_old": 0.7,
				"sack": 1.3,
				"copper": 1.5,
				"cask_end": 1.84,
				"altar": 1.22,
				"cake": 0.7,
				"organ": 1.4,
				"hopper": 0.9,
				"millstone": 1.7,
				"sails": 0.2,
				"crane": 0.8,
				"counterweight": 1.4,
				"scale_beam": 0.44,
				"scale_pan": 1.9,
				"prop": 1.6,
				"chock": 1.8,
				"stall": 1.7,
				"melon": 1.2,
				"carpet_roll": 2.0,
				"jar": 1.0,
				"divan": 0.95,
				"lamp": 0.6,
				"throne": 1.0,
				"rocket": 0.2,
				"rocket_big": 0.34,
				"rocket_rack": 1.7,
				"rocket_trough": 0.7,
				"wind_wheel": 0.2,
				"mirror": 1.6,
				"mirror_frame": 2.9,
				"ancestor": 1.3,
				"block_figure": 1.0,
				"ram": 1.8,
				"sarcophagus": 1.0,
				"dome": 2.8,
				"finial": 0.5,
				"firewood": 1.5,
				"stove": 0.9,
				"cabinet": 0.6,
				"scaffold": 1.8,
				"her_beam": 1.8,
				"snow_crown": 1.4,
				"bollard": 0.7,
				"gong": 0.2,
			}
			. get(style, DEPTH * 2.0)
		)
	return Vector2(z - d * 0.5, z + d * 0.5)


static func _outline(spec: Dictionary) -> PackedVector2Array:
	var px: PackedVector2Array = ShapeGeometry.polygon_for(spec)
	var out := PackedVector2Array()
	for p: Vector2 in px:
		out.append(Units.to_m(p))
	if MeshKit.area(out) < 0.0:
		out.reverse()
	return out


static func _vary(kit: MeshKit, rng: RandomNumberGenerator, amount: float = 0.09) -> void:
	var v: float = 1.0 + rng.randf_range(-amount, amount)
	var warm: float = rng.randf_range(-amount, amount) * 0.35
	kit.tint = Color(v * (1.0 + warm), v, v * (1.0 - warm))
	kit.rnd = rng.randf()
	kit.uv_shift = Vector2(rng.randf() * 7.0, rng.randf() * 7.0)


static func _whole(
	kit: MeshKit, spec: Dictionary, style: String, mat: String, eid: int, rng: RandomNumberGenerator
) -> void:
	var z: Vector2 = depth_of(spec)
	var s: Vector2 = spec["size"]
	match style:
		"pillar":
			_pillar(kit, s, rng)
		"spire":
			_spire(kit, s, rng)
		"thatch":
			_thatch(kit, _outline(spec), z, rng)
		"floor", "planks":
			_floor(kit, s, z, rng, style == "floor")
		"beam":
			_beam(kit, s, z, rng)
		"post":
			for sz: float in [-0.75, 0.75]:
				_vary(kit, rng)
				kit.turn_uv = true
				kit.slab(_outline(spec), sz - 0.13, sz + 0.13, 0.03, true)
		"drawbridge":
			_drawbridge(kit, s, z, rng)
		"grate":
			_grate(kit, s, z, rng)
		"crate":
			_crate(kit, s, z, rng)
		"merlon":
			_masonry(kit, spec, _outline(spec), eid, z)
			_vary(kit, rng)
			var hw: float = s.x * 0.5 + 0.05
			kit.slab(
				PackedVector2Array(
					[
						Vector2(-hw, s.y * 0.5 - 0.12),
						Vector2(hw, s.y * 0.5 - 0.12),
						Vector2(hw - 0.12, s.y * 0.5 + 0.03),
						Vector2(-hw + 0.12, s.y * 0.5 + 0.03)
					]
				),
				z.x - 0.05,
				z.y + 0.05,
				0.03
			)
		"cornice", "flags":
			_masonry(kit, spec, _outline(spec), eid, z + Vector2(-0.05, 0.05))
			if style == "cornice":
				_corbels(kit, s, z, rng)
		_:
			if mat == "stone":
				_masonry(kit, spec, _outline(spec), eid, z)
			else:
				_vary(kit, rng)
				kit.turn_uv = s.y > s.x
				kit.slab(_outline(spec), z.x, z.y, 0.03)


## A broken piece: the stones (or boards) of the whole, cut to the cell.
static func _piece(
	kit: MeshKit,
	spec: Dictionary,
	whole: Dictionary,
	style: String,
	mat: String,
	uv: Transform2D,
	rng: RandomNumberGenerator
) -> void:
	var cell: PackedVector2Array = _outline(spec)
	var z: Vector2 = depth_of(whole)
	if style == "spire":
		z = Vector2(-1.0, 1.0)
	var size: float = sqrt(maxf(0.0001, MeshKit.area(cell)))
	var full: float = z.y - z.x
	if mat == "cloth":
		_vary(kit, rng, 0.04)
		kit.slab(cell, z.x, z.y, 0.01)
		return
	if mat == "thatch":
		_bale(kit, cell, z, size, rng)
		return
	if mat in ["packed", "snow"]:
		_clods(kit, cell, z, size, rng)
		return
	# A chunk is not as deep as the wall it came from: show it as a few
	# lumps, one behind the other.
	var n: int = clampi(roundi(full / maxf(0.35, size * 1.5)), 1, 3)
	for k: int in n:
		var lump: float = full / n
		var a: float = z.x + lump * k + rng.randf_range(0.0, lump * 0.18)
		var b: float = z.x + lump * (k + 1) - rng.randf_range(0.02, lump * 0.2)
		var shape: PackedVector2Array = cell
		if n > 1:
			shape = _roughen(cell, rng, size * 0.12)
		if (
			mat == "stone"
			and k == n - 1
			and whole.has("size")
			and str(whole["shape"]) == "rect"
			and not Fenwork.knows(style)
			and not Cinderwork.knows(style)
		):
			var to_whole: Transform2D = (spec["whole_uv"] as Transform2D).affine_inverse() * uv
			_masonry_cut(kit, whole, int(spec["seed"]), shape, to_whole, a, b, rng)
		else:
			_vary(kit, rng, 0.12)
			kit.turn_uv = (
				whole.has("size") and (whole["size"] as Vector2).y > (whole["size"] as Vector2).x
			)
			kit.slab(shape, a, b, minf(0.05, size * 0.12), true, 0.0)


## A torn-off lump of roof: a soft core with straw sticking out all round.
static func _bale(
	kit: MeshKit, cell: PackedVector2Array, z: Vector2, size: float, rng: RandomNumberGenerator
) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in cell:
		c += p / cell.size()
	var layers: int = clampi(roundi((z.y - z.x) / maxf(0.5, size * 1.2)), 1, 4)
	for l: int in layers:
		var a: float = lerpf(z.x, z.y, l / float(layers)) + rng.randf_range(0.0, 0.1)
		var b: float = lerpf(z.x, z.y, (l + 1) / float(layers)) - rng.randf_range(0.0, 0.1)
		_vary(kit, rng, 0.14)
		kit.slab(_roughen(cell, rng, size * 0.3), a, b, minf(0.14, size * 0.24), true, 0.0)
	var around: float = 0.0
	for i: int in cell.size():
		around += cell[i].distance_to(cell[(i + 1) % cell.size()])
	for k: int in clampi(int(around * size / 0.012), 24, 240):
		var i: int = rng.randi() % cell.size()
		var rim: Vector2 = cell[i].lerp(cell[(i + 1) % cell.size()], rng.randf())
		# Rooted anywhere between the middle and the rim, combed outwards.
		var root: Vector2 = c.lerp(rim, sqrt(rng.randf()) * 0.95)
		var out: Vector2 = ((rim - c).normalized() + Vector2(0.0, -0.45)).rotated(
			rng.randfn() * 0.35
		)
		var length_m: float = rng.randf_range(0.14, 0.34)
		var w: Vector2 = -out.orthogonal().normalized() * rng.randf_range(0.014, 0.032)
		var zz: float = z.y + rng.randf_range(-0.06, 0.03)
		var tip: Vector2 = root + out.normalized() * length_m
		_vary(kit, rng, 0.24)
		kit.quad(
			Vector3(root.x - w.x, root.y - w.y, zz),
			Vector3(tip.x - w.x * 0.3, tip.y - w.y * 0.3, zz + 0.07),
			Vector3(tip.x + w.x * 0.3, tip.y + w.y * 0.3, zz + 0.07),
			Vector3(root.x + w.x, root.y + w.y, zz)
		)


## Snow does not splinter. It comes apart in lumps.
static func _clods(
	kit: MeshKit, cell: PackedVector2Array, z: Vector2, size: float, rng: RandomNumberGenerator
) -> void:
	var c := Vector2.ZERO
	for p: Vector2 in cell:
		c += p / cell.size()
	var n: int = clampi(roundi((z.y - z.x) / maxf(0.4, size * 1.3)), 1, 4)
	for k: int in n:
		var at: float = lerpf(z.x, z.y, (k + 0.5) / n) + rng.randf_range(-0.1, 0.1)
		_vary(kit, rng, 0.05)
		kit.tint *= Color(1.3, 1.34, 1.42)
		var r: float = size * rng.randf_range(0.5, 0.62)
		kit.blob(
			Vector3(c.x, c.y, at),
			Vector3(r, r * rng.randf_range(0.8, 1.0), r),
			2.6,
			r * 0.5,
			rng.randi() % 1000,
			4
		)


static func _roughen(
	poly: PackedVector2Array, rng: RandomNumberGenerator, amount: float
) -> PackedVector2Array:
	var c := Vector2.ZERO
	for p: Vector2 in poly:
		c += p
	c /= poly.size()
	var out := PackedVector2Array()
	for p: Vector2 in poly:
		out.append(p.move_toward(c, rng.randf() * amount))
	return out


# --------------------------------------------------------------- masonry ---
## Stones covering a w x h rectangle: rows of uneven blocks, slightly out of
## true. Cached per size, style and variant.
static func _stones(w: float, h: float, style: String, seed_value: int) -> Array[Dictionary]:
	var variant: int = posmod(seed_value, 16)
	var key: String = "%.2f|%.2f|%s|%d" % [w, h, style, variant]
	if _layouts.has(key):
		return _layouts[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)
	var out: Array[Dictionary] = []
	var rough: bool = style == "rubble"
	var row_h: float = 0.36 if rough else 0.46
	var rows: int = maxi(1, roundi(h / row_h))
	var y: float = -h * 0.5
	var heights := PackedFloat32Array()
	var total: float = 0.0
	for r: int in rows:
		var q: float = rng.randf_range(0.82, 1.18)
		heights.append(q)
		total += q
	for r: int in rows:
		var rh: float = h * heights[r] / total
		var target: float = rng.randf_range(0.42, 0.6) if rough else rng.randf_range(0.55, 0.85)
		var cols: int = maxi(1, roundi(w / target))
		var cuts := PackedFloat32Array()
		var sum: float = 0.0
		for c: int in cols:
			var q: float = rng.randf_range(0.6, 1.4)
			cuts.append(q)
			sum += q
		var x: float = -w * 0.5
		for c: int in cols:
			var cw: float = w * cuts[c] / sum
			var g: float = 0.014 if not rough else 0.022
			var j: float = 0.012 if not rough else 0.035
			var p := PackedVector2Array(
				[
					Vector2(x + g + rng.randf() * j, y + g + rng.randf() * j),
					Vector2(x + cw - g - rng.randf() * j, y + g + rng.randf() * j),
					Vector2(x + cw - g - rng.randf() * j, y + rh - g - rng.randf() * j),
					Vector2(x + g + rng.randf() * j, y + rh - g - rng.randf() * j),
				]
			)
			var v: float = rng.randf_range(0.86, 1.13)
			var warm: float = rng.randf_range(-0.05, 0.06)
			if rng.randf() < 0.12:
				v *= 0.84
			(
				out
				. append(
					{
						"poly": p,
						"tint": Color(v * (1.0 + warm), v, v * (1.0 - warm * 1.4)),
						"out": rng.randf_range(-0.03, 0.05) * (1.6 if rough else 1.0),
						"rnd": rng.randf(),
						"uv": Vector2(rng.randf() * 9.0, rng.randf() * 9.0),
					}
				)
			)
			x += cw
		y += rh
	_layouts[key] = out
	return out


static func _masonry(
	kit: MeshKit, spec: Dictionary, outline: PackedVector2Array, eid: int, z: Vector2
) -> void:
	var s: Vector2 = spec["size"]
	if str(spec["shape"]) != "rect":
		kit.tint = MORTAR
		kit.moss = 0.0
		kit.slab(MeshKit.inset(outline, 0.012), z.x + 0.05, z.y - 0.05, 0.01)
		for st: Dictionary in _stones(s.x, s.y, str(spec.get("style", "")), eid):
			var cut: PackedVector2Array = MeshKit.clip(st["poly"], outline)
			if cut.size() >= 3 and MeshKit.area(cut) > 0.004:
				_lay(kit, st, cut, z.x, z.y, float(spec.get("damp", 0.0)))
		return
	# Mortar core, set back from the faces of the stones.
	kit.tint = MORTAR
	kit.moss = 0.0
	kit.slab(MeshKit.inset(outline, 0.012), z.x + 0.05, z.y - 0.05, 0.01)
	for st: Dictionary in _stones(s.x, s.y, str(spec.get("style", "")), eid):
		_lay(kit, st, st["poly"], z.x, z.y, float(spec.get("damp", 0.0)))


static func _lay(
	kit: MeshKit, st: Dictionary, poly: PackedVector2Array, z0: float, z1: float, damp: float
) -> void:
	kit.tint = st["tint"]
	kit.rnd = st["rnd"]
	kit.uv_shift = st["uv"]
	kit.moss = damp
	kit.slab(poly, z0, z1 + float(st["out"]), 0.035, false, 0.012)


static func _masonry_cut(
	kit: MeshKit,
	whole: Dictionary,
	seed_value: int,
	cell: PackedVector2Array,
	to_whole: Transform2D,
	z0: float,
	z1: float,
	rng: RandomNumberGenerator
) -> void:
	var s: Vector2 = whole["size"]
	# Cell in the whole's frame (metres, y up), then back again.
	var there := PackedVector2Array()
	for p: Vector2 in cell:
		there.append(Units.to_m(to_whole * Units.to_px(p)))
	if MeshKit.area(there) < 0.0:
		there.reverse()
	var back: Transform2D = to_whole.affine_inverse()
	kit.tint = MORTAR * 1.05
	kit.rnd = rng.randf()
	kit.slab(MeshKit.inset(cell, 0.02), z0, z1 - 0.05, 0.02, true)
	for st: Dictionary in _stones(s.x, s.y, str(whole.get("style", "")), seed_value):
		var cut: PackedVector2Array = MeshKit.clip(st["poly"], there)
		if cut.size() < 3 or MeshKit.area(cut) < 0.004:
			continue
		var here := PackedVector2Array()
		for p: Vector2 in cut:
			here.append(Units.to_m(back * Units.to_px(p)))
		if MeshKit.area(here) < 0.0:
			here.reverse()
		_lay(kit, st, here, z0 + 0.03, z1, 0.0)


static func _corbels(kit: MeshKit, s: Vector2, z: Vector2, rng: RandomNumberGenerator) -> void:
	var n: int = maxi(2, roundi(s.x / 0.55))
	for k: int in n:
		var x: float = lerpf(-s.x * 0.5 + 0.16, s.x * 0.5 - 0.16, k / float(n - 1))
		_vary(kit, rng)
		var y: float = -s.y * 0.5
		kit.slab(
			PackedVector2Array(
				[
					Vector2(x - 0.07, y - 0.2),
					Vector2(x + 0.07, y - 0.2),
					Vector2(x + 0.11, y),
					Vector2(x - 0.11, y)
				]
			),
			z.y - 0.3,
			z.y + 0.1,
			0.02
		)


static func _pillar(kit: MeshKit, s: Vector2, rng: RandomNumberGenerator) -> void:
	var r: float = s.x * 0.5
	var h: float = s.y * 0.5
	for sz: float in [0.72, -0.85]:
		_vary(kit, rng, 0.07)
		var w: float = rng.randf_range(0.93, 1.0)
		kit.lathe(
			PackedVector2Array(
				[
					Vector2(r * w * 0.96, -h + 0.005),
					Vector2(r * w, -h + 0.035),
					Vector2(r * w, h - 0.035),
					Vector2(r * w * 0.96, h - 0.005),
					Vector2(0.0, h - 0.005)
				]
			),
			Vector3(0, 0, sz),
			12
		)


# ---------------------------------------------------------------- timber ---
static func _floor(
	kit: MeshKit, s: Vector2, z: Vector2, rng: RandomNumberGenerator, joists: bool
) -> void:
	var top: float = s.y * 0.5
	var board: float = minf(0.09, s.y * 0.5)
	var x: float = -s.x * 0.5
	while x < s.x * 0.5 - 0.05:
		var w: float = minf(rng.randf_range(0.2, 0.3), s.x * 0.5 - x)
		if s.x * 0.5 - x - w < 0.1:
			w = s.x * 0.5 - x
		_vary(kit, rng, 0.14)
		kit.turn_uv = true
		kit.box(
			Vector3(x + 0.006, top - board, z.x),
			Vector3(x + w - 0.006, top - rng.randf() * 0.012, z.y + rng.randf_range(-0.04, 0.05)),
			0.014
		)
		x += w
	if not joists:
		return
	kit.turn_uv = false
	_vary(kit, rng)
	kit.box(Vector3(-s.x * 0.5, -s.y * 0.5, z.x), Vector3(s.x * 0.5, top - board, z.y - 0.32), 0.01)
	var n: int = maxi(2, roundi(s.x / 0.52))
	for k: int in n:
		var cx: float = lerpf(-s.x * 0.5 + 0.13, s.x * 0.5 - 0.13, k / float(n - 1))
		_vary(kit, rng, 0.12)
		kit.box(
			Vector3(cx - 0.085, -s.y * 0.5, z.y - 0.6),
			Vector3(cx + 0.085, top - board, z.y - 0.04 + rng.randf() * 0.05),
			0.02
		)


static func _beam(kit: MeshKit, s: Vector2, z: Vector2, rng: RandomNumberGenerator) -> void:
	kit.turn_uv = false
	var o: PackedVector2Array = MeshKit.rect(-s.x * 0.5, -s.y * 0.5, s.x * 0.5, s.y * 0.5)
	if s.y > 0.3:
		for sz: float in [0.8, -0.9]:
			_vary(kit, rng)
			kit.slab(o, sz - 0.2, sz + 0.2, 0.035, true)
		var n: int = maxi(2, roundi(s.x / 0.95))
		for k: int in n:
			var cx: float = lerpf(-s.x * 0.5 + 0.3, s.x * 0.5 - 0.3, k / float(n - 1))
			_vary(kit, rng, 0.14)
			kit.box(
				Vector3(cx - 0.09, s.y * 0.1, -1.0),
				Vector3(cx + 0.09, s.y * 0.5 - 0.01, 0.98),
				0.02
			)
	else:
		_vary(kit, rng)
		kit.slab(o, z.x, z.y, 0.035, true)


static func _drawbridge(kit: MeshKit, s: Vector2, z: Vector2, rng: RandomNumberGenerator) -> void:
	# Boards run across the bridge (along z); two rails run its length.
	var y: float = -s.y * 0.5
	while y < s.y * 0.5 - 0.05:
		var h: float = minf(rng.randf_range(0.26, 0.36), s.y * 0.5 - y)
		_vary(kit, rng, 0.14)
		kit.turn_uv = false
		kit.box(
			Vector3(-s.x * 0.5, y + 0.008, z.x), Vector3(s.x * 0.2, y + h - 0.008, z.y), 0.02, true
		)
		y += h
	kit.turn_uv = true
	for sz: float in [z.y - 0.16, z.x + 0.16]:
		_vary(kit, rng)
		kit.box(
			Vector3(-s.x * 0.1, -s.y * 0.5, sz - 0.1),
			Vector3(s.x * 0.5 + 0.03, s.y * 0.5, sz + 0.13),
			0.03,
			true
		)


static func _crate(kit: MeshKit, s: Vector2, z: Vector2, rng: RandomNumberGenerator) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var n: int = 3
	for k: int in n:
		_vary(kit, rng, 0.14)
		kit.turn_uv = false
		var y0: float = -hh + s.y * k / n
		kit.box(
			Vector3(-hw + 0.02, y0 + 0.006, z.x),
			Vector3(hw - 0.02, y0 + s.y / n - 0.006, z.y - 0.04),
			0.012
		)
	for sx: float in [-1.0, 1.0]:
		_vary(kit, rng)
		kit.turn_uv = true
		var cx: float = sx * (hw - 0.06)
		kit.box(Vector3(cx - 0.06, -hh, z.y - 0.1), Vector3(cx + 0.06, hh, z.y), 0.014)
	for sy: float in [-1.0, 1.0]:
		_vary(kit, rng)
		kit.turn_uv = false
		var cy: float = sy * (hh - 0.055)
		kit.box(
			Vector3(-hw + 0.12, cy - 0.055, z.y - 0.1),
			Vector3(hw - 0.12, cy + 0.055, z.y - 0.01),
			0.014
		)


static func _grate(kit: MeshKit, s: Vector2, z: Vector2, rng: RandomNumberGenerator) -> void:
	_vary(kit, rng, 0.05)
	var hw: float = s.x * 0.5
	var t: float = 0.05
	for sz: float in [z.x + 0.06, z.y - 0.06]:
		kit.box(Vector3(-hw, -s.y * 0.5, sz - 0.07), Vector3(hw, s.y * 0.5, sz + 0.07), 0.02, true)
	var n: int = 8
	for k: int in n:
		var x: float = lerpf(-hw + t, hw - t, k / float(n - 1))
		kit.box(Vector3(x - t * 0.6, -0.02, z.x), Vector3(x + t * 0.6, s.y * 0.5 - 0.02, z.y), 0.01)
	for k: int in 6:
		var zz: float = lerpf(z.x + 0.15, z.y - 0.15, k / 5.0)
		kit.box(Vector3(-hw, 0.0, zz - 0.03), Vector3(hw, s.y * 0.5 - 0.05, zz + 0.03), 0.01)


# ----------------------------------------------------------------- roofs ---
static func _spire(kit: MeshKit, s: Vector2, rng: RandomNumberGenerator) -> void:
	var rows: int = maxi(5, roundi(s.y / 0.33))
	var sides: int = 8
	var h: float = s.y
	var radius: float = s.x * 0.5
	kit.tint = Color(0.5, 0.48, 0.48)
	kit.lathe(
		PackedVector2Array([Vector2(radius * 0.96, -h * 0.5), Vector2(0.02, h * 0.5 - 0.06)]),
		Vector3.ZERO,
		sides
	)
	for r: int in rows:
		var y0: float = -h * 0.5 + h * r / rows
		var y1: float = y0 + h / rows * 1.5
		var r0: float = radius * (1.0 - float(r) / rows) + 0.05
		var r1: float = maxf(0.02, radius * (1.0 - (r + 1.5) / rows) + 0.015)
		var n: int = maxi(sides, roundi(TAU * r0 / 0.34))
		var off: float = 0.5 * (r % 2)
		for k: int in n:
			var a0: float = TAU * (k + off + 0.04) / n
			var a1: float = TAU * (k + off + 0.96) / n
			var mid: float = (a0 + a1) * 0.5
			if cos(mid) < -0.35:
				continue
			_vary(kit, rng, 0.17)
			var drop: float = rng.randf() * 0.04
			var lift: float = rng.randf() * 0.025
			var p0 := Vector3(sin(a0) * (r0 + lift), y0 - drop, cos(a0) * (r0 + lift))
			var p1 := Vector3(sin(a1) * (r0 + lift), y0 - drop, cos(a1) * (r0 + lift))
			var q0 := Vector3(sin(a0) * r1, y1, cos(a0) * r1)
			var q1 := Vector3(sin(a1) * r1, y1, cos(a1) * r1)
			var out: Vector3 = (p1 - p0).cross(q0 - p0).normalized() * 0.045
			kit.quad(p0 + out, p1 + out, q1 + out * 0.3, q0 + out * 0.3, 1.0, 0.0)
			kit.quad(p0, p1, p1 + out, p0 + out, 0.6, 1.0)
	_vary(kit, rng)
	kit.lathe(
		PackedVector2Array(
			[
				Vector2(0.1, h * 0.5 - 0.22),
				Vector2(0.12, h * 0.5 - 0.08),
				Vector2(0.05, h * 0.5),
				Vector2(0.1, h * 0.5 + 0.1),
				Vector2(0.03, h * 0.5 + 0.2),
				Vector2(0.0, h * 0.5 + 0.42)
			]
		),
		Vector3.ZERO,
		8
	)


static func _thatch(
	kit: MeshKit, o: PackedVector2Array, z: Vector2, rng: RandomNumberGenerator
) -> void:
	_vary(kit, rng, 0.05)
	kit.turn_uv = false
	kit.slab(o, z.x, z.y, 0.09, false, 0.05)
	# Straw ends: along the bottom edge, and shaggy layers down the front.
	var lo: float = INF
	var hi: float = -INF
	for p: Vector2 in o:
		lo = minf(lo, p.y)
		hi = maxf(hi, p.y)
	var layers: int = maxi(2, roundi((hi - lo) / 0.42))
	for l: int in layers + 1:
		var y: float = lerpf(lo + 0.02, hi - 0.1, l / float(layers))
		var span: Vector2 = _span(o, y)
		if span.y - span.x < 0.3:
			continue
		# In from a sloping edge, so that the rake stays straight.
		var up: Vector2 = _span(o, minf(y + 0.2, hi - 0.01))
		span += Vector2(
			0.05 if absf(up.x - span.x) > 0.02 else 0.0,
			-0.05 if absf(up.y - span.y) > 0.02 else 0.0
		)
		for k: int in int((span.y - span.x) / 0.05):
			_straw(kit, Vector2(lerpf(span.x, span.y, rng.randf()), y), z.y, rng)
	# Knitted to the next bundle all the way up.
	for side: int in 2:
		var y: float = lo
		while y < hi - 0.1:
			var here: float = _span(o, y + 0.05)[side]
			if absf(here - _span(o, y + 0.15)[side]) < 0.005:
				for k: int in 3:
					var x: float = here + rng.randf_range(-0.13, 0.13)
					_straw(kit, Vector2(x, y + rng.randf() * 0.1), z.y, rng)
			y += 0.1


static func _straw(kit: MeshKit, at: Vector2, z: float, rng: RandomNumberGenerator) -> void:
	_vary(kit, rng, 0.2)
	var w: float = rng.randf_range(0.018, 0.04)
	var length_m: float = rng.randf_range(0.18, 0.34)
	var zz: float = z - 0.02 + rng.randf() * 0.05
	var tip := Vector3(at.x + rng.randf_range(-0.06, 0.06), at.y - length_m * 0.6, zz + 0.09)
	var root := Vector3(at.x, at.y + length_m * 0.4, zz - 0.02)
	kit.quad(
		root + Vector3(-w, 0, 0),
		tip + Vector3(-w * 0.4, 0, 0),
		tip + Vector3(w * 0.4, 0, 0),
		root + Vector3(w, 0, 0),
		0.0,
		0.0
	)


static func _span(o: PackedVector2Array, y: float) -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	for k: int in o.size():
		var a: Vector2 = o[k]
		var b: Vector2 = o[(k + 1) % o.size()]
		if (a.y <= y and b.y >= y) or (b.y <= y and a.y >= y):
			var t: float = 0.5 if is_equal_approx(a.y, b.y) else (y - a.y) / (b.y - a.y)
			var x: float = lerpf(a.x, b.x, t)
			lo = minf(lo, x)
			hi = maxf(hi, x)
	return Vector2(lo, hi)
