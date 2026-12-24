# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Ruin
extends RefCounted
## What is left of a castle, exactly as it came down, so the war table can
## show the player their own wreckage. A castle is a list of pieces:
##   m  surface it is made of     o  outline, metres, anticlockwise, convex
##   p  position                  r  angle                z  depth, from-to

const FOLDER: String = "user://ruins"
const FORMAT: int = 1
## Anything smaller than this many square metres is dust at this size.
const SPECK: float = 0.035


## The castle as it was built.
static func standing(c: CastleData) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for spec: Dictionary in c.parts:
		_cut(out, spec, spec["pos"], deg_to_rad(float(spec.get("rot", 0.0))))
	return out


## The castle as it is now.
static func of(sim: Simulation) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: int in sim.bodies:
		var p := sim.bodies[id] as SimPart
		if p != null and p.area_m2 >= SPECK:
			_cut(out, p.spec, p.pos_m(), -p.rotation)
	return out


static func _cut(out: Array[Dictionary], spec: Dictionary, at: Vector2, angle: float) -> void:
	var whole: Dictionary = spec.get("whole", spec)
	var style: String = str(whole.get("style", ""))
	var m: String = Forge.surface_for(str(whole.get("material", "stone")), style)
	var z: Vector2 = Forge.depth_of(whole)
	var shapes: Array[PackedVector2Array] = []
	if str(spec.get("shape", "rect")) == "sails":
		var long: float = (spec["size"] as Vector2).x * 0.5
		var half: float = float(spec.get("blade", 0.8)) * 0.5
		shapes = [MeshKit.rect(-long, -half, long, half), MeshKit.rect(-half, -long, half, long)]
	else:
		var o := PackedVector2Array()
		for p: Vector2 in ShapeGeometry.polygon_for(spec):
			o.append(Units.to_m(p))
		if MeshKit.area(o) < 0.0:
			o.reverse()
		shapes = [o]
	for o: PackedVector2Array in shapes:
		out.append({"m": m, "o": o, "p": at, "r": angle, "z": z})


## For a castle beaten before anybody kept count: a plausible heap.
static func guess(c: CastleData) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c.id)
	var out: Array[Dictionary] = []
	for p: Dictionary in standing(c):
		var at: Vector2 = p["p"]
		var floor_y: float = c.ground_y(at.x)
		var up: float = at.y - floor_y
		if up > 2.2:
			if rng.randf() < 0.45:
				continue
			at.x += rng.randfn() * minf(up, 6.0) * 0.4
			at.y = c.ground_y(at.x) + rng.randf_range(0.2, 1.7)
			p["r"] = float(p["r"]) + rng.randf_range(-1.4, 1.4)
			p["p"] = at
		out.append(p)
	return out


# ------------------------------------------------------------------ files ---
static func path(castle: String) -> String:
	return "%s/%s.json" % [FOLDER, castle.validate_filename()]


static func keep(castle: String, pieces: Array[Dictionary]) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var f := FileAccess.open(path(castle), FileAccess.WRITE)
	if f == null:
		push_warning("cannot write %s" % path(castle))
		return
	f.store_string(JSON.stringify({"format": FORMAT, "pieces": pieces.map(_pack)}))


## Empty if there is nothing, or nothing sensible, on file.
static func recall(castle: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(path(castle)):
		return out
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path(castle)))
	if not (d is Dictionary) or int((d as Dictionary).get("format", 0)) != FORMAT:
		return out
	for a: Variant in (d as Dictionary).get("pieces", []):
		var p: Dictionary = _unpack(a)
		if not p.is_empty():
			out.append(p)
	return out


static func _pack(p: Dictionary) -> Array:
	var at: Vector2 = p["p"]
	var z: Vector2 = p["z"]
	var a: Array = [p["m"]]
	for v: float in [at.x, at.y, float(p["r"]), z.x, z.y]:
		a.append(snappedf(v, 0.01))
	for q: Vector2 in p["o"]:
		a.append_array([snappedf(q.x, 0.01), snappedf(q.y, 0.01)])
	return a


static func _unpack(v: Variant) -> Dictionary:
	if not (v is Array) or (v as Array).size() < 12 or not ((v as Array)[0] is String):
		return {}
	var a: Array = v
	for i: int in range(1, a.size()):
		if not (a[i] is float) or absf(a[i]) > 500.0:
			return {}
	var o := PackedVector2Array()
	for i: int in range(6, a.size() - 1, 2):
		o.append(Vector2(a[i], a[i + 1]))
	return {"m": a[0], "p": Vector2(a[1], a[2]), "r": a[3], "z": Vector2(a[4], a[5]), "o": o}
