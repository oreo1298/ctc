# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Carving
extends RefCounted
## Castles whittled small for the war table: the same pieces as the real
## thing, as plain slabs on a piece of board. Metres, at the castle's own
## size; the table shrinks them.

const HALF_DEPTH: float = 1.9
const BAIZE: Dictionary[String, Color] = {
	"gloom": Color(0.5, 0.56, 0.32),
	"dust": Color(0.95, 0.72, 0.42),
	"frost": Color(1.15, 1.2, 1.28),
	"fog": Color(0.3, 0.34, 0.27),
	"embers": Color(0.34, 0.27, 0.24),
	"tempest": Color(0.44, 0.48, 0.64),
}
## Board left over on either side of the castle, and below the ground.
const SPARE: float = 1.6
const THICK: float = 1.1


## A castle's place on its board: middle of the castle at x = 0, the ground
## it stands on at y = 0.
static func origin(c: CastleData) -> Vector2:
	var span: Vector2 = width(c)
	var mid: float = (span.x + span.y) * 0.5
	var low: float = INF
	for p: Vector2 in _floor(c):
		low = minf(low, p.y)
	return Vector2(mid, low - THICK)


static func width(c: CastleData) -> Vector2:
	var span := Vector2(INF, -INF)
	for s: Dictionary in c.parts:
		var half: float = (s.get("size", Vector2.ONE) as Vector2).x * 0.5
		var x: float = (s["pos"] as Vector2).x
		if str(s.get("shape", "rect")) == "sails":
			half = 0.0
		span = Vector2(minf(span.x, x - half), maxf(span.y, x + half))
	return span + Vector2(-SPARE, SPARE)


static func height(c: CastleData) -> float:
	var top: float = 0.0
	for s: Dictionary in c.parts:
		top = maxf(top, (s["pos"] as Vector2).y)
	return top - origin(c).y


## The ground under the castle, corner by corner.
static func _floor(c: CastleData) -> PackedVector2Array:
	var span: Vector2 = width(c)
	var out := PackedVector2Array([Vector2(span.x, c.ground_y(span.x))])
	for g: Vector2 in c.ground:
		if g.x > span.x + 0.01 and g.x < span.y - 0.01:
			out.append(g)
	out.append(Vector2(span.y, c.ground_y(span.y)))
	# Nobody whittles a whole mountain. It stops where the clouds begin.
	for i: int in out.size():
		out[i].y = maxf(out[i].y, _clouds(c) - 0.6)
	return out


static func _clouds(c: CastleData) -> float:
	for w: Dictionary in c.water:
		if str(w.get("kind", "")) == "cloud":
			return float(w["y"])
	return -INF


## Cotton wool, out of the medicine chest, all round the foot of the board.
static func _wool(b: Bundle, c: CastleData, z: float) -> void:
	var span: Vector2 = width(c)
	var from: Vector2 = origin(c)
	var y: float = _clouds(c) - from.y
	var x: float = span.x - from.x - 0.8
	while x < span.y - from.x + 1.2:
		for side: float in [-1.0, 1.0]:
			var r: float = b.rng.randf_range(0.9, 1.6)
			var at := Vector3(x + b.rng.randf_range(-0.4, 0.4), y - 0.5, z * side + 0.35 * side)
			b.on("linen", Color(1.25, 1.27, 1.32), 0.05).lump(
				at, Vector3(r * 1.25, r * 0.8, r * 0.9), 10
			)
		x += 1.5
	for end: float in [span.x - from.x - 0.6, span.y - from.x + 0.6]:
		for k: int in 3:
			b.on("linen", Color(1.25, 1.27, 1.32), 0.05).lump(
				Vector3(end, y - 0.6, (k - 1) * z * 0.8), Vector3(1.4, 1.0, 1.5), 10
			)


static func board(c: CastleData, painted: bool) -> MeshInstance3D:
	var b := Bundle.new()
	b.rng.seed = hash(c.id)
	var from: Vector2 = origin(c)
	var edge: PackedVector2Array = _floor(c)
	var z: float = HALF_DEPTH + 0.7
	for i: int in edge.size() - 1:
		var p: Vector2 = edge[i] - from
		var q: Vector2 = edge[i + 1] - from
		if q.x - p.x < 0.02:
			continue
		var block := PackedVector2Array([Vector2(p.x, 0), Vector2(q.x, 0), q, p])
		b.on("oak", Color(0.95, 0.86, 0.72), 0.0).slab(block, -z, z, 0.09, true)
		if painted:
			# Green baize, sacking or a bedsheet, depending on the country.
			var top := PackedVector2Array(
				[
					p + Vector2(0, -0.02),
					q + Vector2(0, -0.02),
					q + Vector2(0, 0.1),
					p + Vector2(0, 0.1)
				]
			)
			b.on("linen", BAIZE.get(c.look, BAIZE["gloom"]), 0.0).slab(
				top, -z + 0.12, z - 0.12, 0.04, true
			)
	if _clouds(c) > -INF:
		_wool(b, c, z)
	for w: Dictionary in c.water:
		if str(w.get("kind", "")) == "cloud":
			continue
		var y: float = float(w["y"]) - from.y
		b.on("glaze", Color(0.3, 0.42, 0.46), 0.0).box(
			Vector3(float(w["x0"]) - from.x, y - 0.5, -z + 0.15),
			Vector3(float(w["x1"]) - from.x, y, z - 0.15),
			0.05
		)
	return b.instance()


## `painted` off: bare wood, for places nobody has got to yet.
static func castle(
	c: CastleData, pieces: Array[Dictionary], painted: bool, rooms: bool
) -> MeshInstance3D:
	var b := Bundle.new()
	b.rng.seed = hash(c.id) + 1
	var from: Vector2 = origin(c)
	for p: Dictionary in pieces:
		var k: MeshKit = _paint(b, str(p["m"]), painted)
		k.xf = Transform3D(
			Basis(Vector3.BACK, float(p["r"])),
			Vector3((p["p"] as Vector2).x - from.x, (p["p"] as Vector2).y - from.y, 0.0)
		)
		var z: Vector2 = p["z"]
		k.slab(p["o"], maxf(z.x, -HALF_DEPTH), minf(z.y, HALF_DEPTH), 0.05, true)
	if rooms:
		for r: Dictionary in c.rooms:
			var lo := Vector2(float(r["rect"][0]), float(r["rect"][1])) - from
			var hi := Vector2(float(r["rect"][2]), float(r["rect"][3])) - from
			var k: MeshKit = _paint(b, "stone", painted)
			if painted:
				k.tint = k.tint * 0.42
			k.xf = Transform3D.IDENTITY
			k.box(Vector3(lo.x, lo.y, -1.0), Vector3(hi.x, hi.y, -0.8), 0.0)
	return b.instance()


static func _paint(b: Bundle, surface: String, painted: bool) -> MeshKit:
	if painted:
		return b.on(surface, Color(1.12, 1.08, 1.0), 0.12)
	return b.on("wood", Color(0.62, 0.56, 0.5), 0.1)


## A royal, as a pawn with a very small crown.
static func pawn(b: Bundle, at: Vector3, tint: Color) -> void:
	b.on("wood", tint, 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.52, 0.0),
				Vector2(0.5, 0.18),
				Vector2(0.24, 0.42),
				Vector2(0.17, 1.0),
				Vector2(0.3, 1.1),
				Vector2(0.16, 1.18),
				Vector2(0.33, 1.45),
				Vector2(0.3, 1.72),
				Vector2(0.0, 1.86)
			]
		),
		at,
		14
	)
	b.on("gold", Color.WHITE, 0.0).lathe(
		PackedVector2Array([Vector2(0.3, 1.62), Vector2(0.4, 1.95), Vector2(0.33, 1.95)]), at, 8
	)


## Pressed sealing wax with the King's crown on it, a hand's width across.
static func seal(tone: Color) -> Node3D:
	var b := Bundle.new()
	var blob := PackedVector2Array()
	for i: int in 40:
		var a: float = TAU * i / 40.0
		blob.append(
			Vector2.from_angle(a) * (1.0 + 0.045 * sin(a * 3.0 + 0.6) + 0.035 * sin(a * 7.0))
		)
	b.on("wax", tone, 0.0).slab(blob, -0.12, 0.06, 0.09)
	(
		b
		. place(
			"wax", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, 0.05)), tone * 0.62
		)
		. lathe(
			PackedVector2Array(
				[
					Vector2(0.8, 0.0),
					Vector2(0.77, 0.07),
					Vector2(0.7, 0.07),
					Vector2(0.67, 0.0),
					Vector2(0.0, -0.01)
				]
			),
			Vector3.ZERO,
			40
		)
	)
	b.move(Transform3D.IDENTITY)
	(
		b
		. on("wax", tone * 1.35, 0.0)
		. slab(
			PackedVector2Array(
				[
					Vector2(-0.42, -0.34),
					Vector2(0.42, -0.34),
					Vector2(0.5, 0.28),
					Vector2(0.23, 0.02),
					Vector2(0.0, 0.42),
					Vector2(-0.23, 0.02),
					Vector2(-0.5, 0.28),
				]
			),
			0.05,
			0.14,
			0.035
		)
	)
	for p: Vector2 in [Vector2(-0.5, 0.33), Vector2(0.0, 0.47), Vector2(0.5, 0.33)]:
		b.on("wax", tone * 1.35, 0.0).lump(Vector3(p.x, p.y, 0.09), Vector3(0.075, 0.075, 0.06), 12)
	return b.instance()
