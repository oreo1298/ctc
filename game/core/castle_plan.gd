# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name CastlePlan
extends RefCounted
## A castle on the drawing board (docs/LEVEL_FORMAT.md, "Plans"): rooms, loose
## pieces and people in metres, y up. A plan says what somebody wants;
## PlanBuilder works out the stones. Plans come from strangers, as codes and
## files, so everything in one passes through `clean` first.
##
## A room is [x, y, w, h]: x is the middle of its left wall, w runs to the
## middle of its right one, y is where one stands. Rooms side by side on the
## same level share the wall between them.

const FORMAT: String = "plan"
const VERSION: int = 1
## Every floor and ceiling.
const SLAB: float = 0.34
const NEAR: float = 0.06
## The King's own ground ends here; the plan's begins.
const FREE_FROM: float = 12.0
const FAR: float = 66.0
const HIGHEST: float = 34.0
const LOWEST: float = -9.0
const CLOUD: float = -4.0
const ROOM_MIN := Vector2(2.2, 2.1)
const ROOM_MAX := Vector2(8.0, 5.0)
const THICK := Vector2(0.4, 1.8)
const MOST: Dictionary = {"rooms": 40, "pieces": 160, "people": 24, "ground": 40}
const SUPPLY_MOST: int = 9
const WIND_MOST: float = 12.0
## Blocks of the classic game that match nothing in the catalogue.
const OLD: String = "old"
const OLD_SHAPES: Array[String] = ["rect", "tri", "wedge", "circle", "poly"]
const REALM_OF: Dictionary = {
	"gloom": "greenmantle",
	"dust": "saffron",
	"frost": "frostfang",
	"fog": "mirefen",
	"embers": "cinderreach",
	"tempest": "skyreach",
}


static func fresh(id: String) -> Dictionary:
	return {
		"format": FORMAT,
		"version": VERSION,
		"id": id,
		"name": "My Castle",
		"lines": [],
		"verdict": "",
		"look": "gloom",
		"wind": 0.0,
		"ground": [[24.0, 0.0], [52.0, 0.0]],
		"water": false,
		"rooms": [],
		"pieces": [],
		"people": [],
		"supply": {"boulder": -1, "iron": 2, "keg": 1},
	}


## What is on the board the first time somebody sits down at it.
static func example(id: String) -> Dictionary:
	var p: Dictionary = fresh(id)
	p["rooms"] = [
		_room(30.0, 0.0, 4.0, 2.9, "cellar", "slate"),
		_room(34.0, 0.0, 4.4, 2.9, "hall", "slate"),
		_room(30.0, 3.24, 4.0, 2.7, "study", "battlements"),
	]
	p["pieces"] = [
		{"kind": "barrel", "at": [31.4, 0.5], "size": [0.9, 1.0]},
		{"kind": "table", "at": [36.9, 0.4], "size": [1.6, 0.8]},
	]
	p["people"] = [
		{"who": "odo", "at": [35.3, 0.0], "role": "feast"},
		{"who": "sybil", "at": [32.0, 3.24], "role": "read"},
		{"who": "knight", "at": [27.6, 0.0], "role": "stand"},
	]
	return p


static func _room(x: float, y: float, w: float, h: float, look: String, top: String) -> Dictionary:
	return {"box": [x, y, w, h], "thick": 0.8, "wall": "stone", "look": look, "top": top}


# --------------------------------------------------------------- cleaning ---
## A plan with nothing in it but what a plan may have, in sensible amounts;
## {} if it was never a plan.
static func clean(raw: Variant) -> Dictionary:
	if not raw is Dictionary or str((raw as Dictionary).get("format", "")) != FORMAT:
		return {}
	var d: Dictionary = raw
	if _i(d.get("version")) != VERSION:
		return {}
	var out: Dictionary = fresh(slug(str(d.get("id", ""))))
	var given: String = words(d.get("name"), 40)
	if not given.is_empty():
		out["name"] = given
	for l: Variant in _list(d.get("lines")).slice(0, 3):
		var line: String = words(l, 120)
		if not line.is_empty():
			(out["lines"] as Array).append(line)
	out["verdict"] = words(d.get("verdict"), 120)
	out["look"] = Catalogue.or_first("skies", str(d.get("look", "")))
	out["wind"] = snappedf(clampf(_f(d.get("wind")), -WIND_MOST, WIND_MOST), 0.1)
	out["water"] = d.get("water") is bool and d["water"]
	out["ground"] = _ground(d.get("ground"))
	for r: Variant in _list(d.get("rooms")).slice(0, MOST["rooms"]):
		var room: Dictionary = _clean_room(r)
		if not room.is_empty():
			(out["rooms"] as Array).append(room)
	_even_rows(out["rooms"])
	for p: Variant in _list(d.get("pieces")).slice(0, MOST["pieces"]):
		var piece: Dictionary = _clean_piece(p)
		if not piece.is_empty():
			(out["pieces"] as Array).append(piece)
	var met: Dictionary = {}
	for p: Variant in _list(d.get("people")).slice(0, MOST["people"]):
		var one: Dictionary = _clean_person(p)
		if not one.is_empty() and not met.has(one["who"]):
			(out["people"] as Array).append(one)
			# There is only one of most of them.
			met[one["who"]] = one["who"] != "knight"
			if one["who"] == "knight":
				met.erase("knight")
	out["supply"] = {"boulder": -1}
	if d.get("supply") is Dictionary:
		for id: String in Data.ammo_by_id:
			var n: int = clampi(_i((d["supply"] as Dictionary).get(id)), 0, SUPPLY_MOST)
			if id != "boulder" and n > 0:
				out["supply"][id] = n
	var par: Variant = d.get("par")
	if par is Dictionary and _i((par as Dictionary).get("gold")) > 0:
		out["par"] = par_from(_i((par as Dictionary)["gold"]))
	return out


## Whoever drew it needed this many; others get a little longer.
static func par_from(best: int) -> Dictionary:
	var g: int = clampi(best, 1, 60)
	return {"gold": g, "silver": g + maxi(1, roundi(g * 0.4)), "bronze": g + maxi(3, g)}


static func _clean_room(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = raw
	var b: Array = _list(d.get("box"))
	if b.size() != 4:
		return {}
	var out: Dictionary = {
		"box":
		[
			_m(b[0], FREE_FROM, FAR),
			_m(b[1], LOWEST, HIGHEST),
			_m(b[2], ROOM_MIN.x, ROOM_MAX.x),
			_m(b[3], ROOM_MIN.y, ROOM_MAX.y),
		],
		"thick": _m(d.get("thick", 0.8), THICK.x, THICK.y),
		"wall": Catalogue.or_first("walls", str(d.get("wall", ""))),
		"look": Catalogue.or_first("rooms", str(d.get("look", ""))),
		"top": Catalogue.or_first("tops", str(d.get("top", ""))),
	}
	if d.get("dark") is bool and d["dark"]:
		out["dark"] = true
	return out


static func _clean_piece(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = raw
	var kind: String = str(d.get("kind", ""))
	var at: Vector2 = _at(d.get("at"))
	var out: Dictionary = {"kind": kind, "at": [at.x, at.y]}
	var size: Vector2 = _v(d.get("size"))
	if kind == OLD:
		var mat: String = str(d.get("of", "wood"))
		var shape: String = str(d.get("shape", "rect"))
		if not Data.materials.has(mat) or not shape in OLD_SHAPES:
			return {}
		out["of"] = mat
		out["shape"] = shape
		size = size.clamp(Vector2.ONE * 0.12, Vector2(14.0, 14.0))
		if shape == "poly":
			var pts: Array = []
			for q: Variant in _list(d.get("points")).slice(0, 12):
				var v: Vector2 = _v(q).clamp(Vector2.ONE * -8.0, Vector2.ONE * 8.0)
				pts.append([v.x, v.y])
			if not _convex(pts):
				return {}
			out["points"] = pts
	else:
		var e: Dictionary = Catalogue.find("pieces", kind)
		if e.is_empty():
			return {}
		var least: Vector2 = Catalogue.piece_size(e, "min")
		if size == Vector2.ZERO:
			size = Catalogue.piece_size(e)
		size = size.clamp(least, Catalogue.piece_size(e, "max"))
	out["size"] = [snappedf(size.x, 0.01), snappedf(size.y, 0.01)]
	var rot: float = snappedf(fposmod(_f(d.get("rot")), 360.0), 0.1)
	if rot != 0.0:
		out["rot"] = rot
	if d.get("nailed") is bool and d["nailed"]:
		out["nailed"] = true
	return out


## Something the solver can push about: three corners or more, going one way
## round, with some size to it.
static func _convex(pts: Array) -> bool:
	if pts.size() < 3:
		return false
	var way: float = 0.0
	var area: float = 0.0
	for i: int in pts.size():
		var a: Vector2 = Units.vec2(pts[i])
		var b: Vector2 = Units.vec2(pts[(i + 1) % pts.size()])
		var c: Vector2 = Units.vec2(pts[(i + 2) % pts.size()])
		var turn: float = (b - a).cross(c - b)
		if absf(turn) > 1e-5:
			if way * turn < 0.0:
				return false
			way = turn
		area += a.cross(b) * 0.5
	return absf(area) > 0.02


static func _clean_person(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var d: Dictionary = raw
	var who: String = str(d.get("who", ""))
	if not Catalogue.has("people", who):
		return {}
	var at: Vector2 = _at(d.get("at"))
	var out: Dictionary = {
		"who": who, "at": [at.x, at.y], "role": Catalogue.or_first("roles", str(d.get("role", "")))
	}
	if d.get("flip") is bool and d["flip"]:
		out["flip"] = true
	return out


static func _ground(raw: Variant) -> Array:
	var out: Array = []
	var last: float = FREE_FROM
	for p: Variant in _list(raw).slice(0, MOST["ground"]):
		var v: Vector2 = _v(p)
		v.x = snappedf(clampf(v.x, last + 0.1, 90.0), 0.01)
		v.y = snappedf(clampf(v.y, LOWEST, 16.0), 0.01)
		last = v.x
		out.append([v.x, v.y])
	return out if out.size() >= 2 else [[24.0, 0.0], [52.0, 0.0]]


## Rooms that share a wall are equally high.
static func _even_rows(rooms: Array) -> void:
	for row: Array in rows(rooms):
		var h: float = 0.0
		for i: int in row:
			h = maxf(h, float(rooms[i]["box"][3]))
		for i: int in row:
			rooms[i]["box"][3] = h


## Text from a stranger: one line of it, without surprises.
static func words(v: Variant, most: int) -> String:
	if not v is String:
		return ""
	var out: String = ""
	for ch: String in (v as String).strip_edges():
		var n: int = ch.unicode_at(0)
		# No control characters, and nothing that turns the text around.
		var odd: bool = (
			n < 32 or n == 127 or n in range(0x202A, 0x202F) or n in range(0x2066, 0x206A)
		)
		out += " " if odd else ch
	return out.left(most).strip_edges()


## Lower-case letters, digits and dashes: for ids, which become file names.
static func slug(s: String) -> String:
	var out: String = ""
	for ch: String in s.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		elif not out.ends_with("-"):
			out += "-"
	out = out.trim_prefix("-").left(48).trim_suffix("-")
	return out if not out.is_empty() else "castle"


static func _list(v: Variant) -> Array:
	return v if v is Array else []


## JSON has no infinities, but a clever file might get close.
static func _f(v: Variant) -> float:
	if not (v is float or v is int) or not is_finite(float(v)):
		return 0.0
	return float(v)


static func _i(v: Variant) -> int:
	return int(clampf(_f(v), -1e6, 1e6))


static func _m(v: Variant, lo: float, hi: float) -> float:
	return snappedf(clampf(_f(v), lo, hi), 0.01)


static func _v(v: Variant) -> Vector2:
	var a: Array = _list(v)
	return Vector2(_f(a[0]), _f(a[1])) if a.size() == 2 else Vector2.ZERO


static func _at(v: Variant) -> Vector2:
	var p: Vector2 = _v(v)
	return Vector2(_m(p.x, FREE_FROM, FAR + 8.0), _m(p.y, LOWEST, HIGHEST))


# --------------------------------------------------------------- geometry ---
static func box(room: Dictionary) -> Rect2:
	var b: Array = room["box"]
	return Rect2(float(b[0]), float(b[1]), float(b[2]), float(b[3]))


static func set_box(room: Dictionary, r: Rect2) -> void:
	room["box"] = [
		snappedf(r.position.x, 0.01),
		snappedf(r.position.y, 0.01),
		snappedf(r.size.x, 0.01),
		snappedf(r.size.y, 0.01)
	]


## A room with its walls and its ceiling.
static func shell(room: Dictionary) -> Rect2:
	var b: Rect2 = box(room)
	var t: float = float(room["thick"])
	return Rect2(b.position.x - t * 0.5, b.position.y, b.size.x + t, b.size.y + SLAB)


static func next_door(a: Dictionary, b: Dictionary) -> bool:
	var p: Rect2 = box(a)
	var q: Rect2 = box(b)
	if absf(p.position.y - q.position.y) > NEAR:
		return false
	return absf(p.end.x - q.position.x) < NEAR or absf(q.end.x - p.position.x) < NEAR


## Rooms that share walls, as lists of numbers.
static func rows(rooms: Array) -> Array[Array]:
	var out: Array[Array] = []
	var seen: Dictionary = {}
	for i: int in rooms.size():
		if seen.has(i):
			continue
		var row: Array = [i]
		seen[i] = true
		var k: int = 0
		while k < row.size():
			for j: int in rooms.size():
				if not seen.has(j) and next_door(rooms[row[k]], rooms[j]):
					seen[j] = true
					row.append(j)
			k += 1
		out.append(row)
	return out


static func is_loose_round(piece: Dictionary) -> bool:
	return _spec_shape(piece) == "circle"


static func _spec_shape(piece: Dictionary) -> String:
	if piece["kind"] == OLD:
		return str(piece["shape"])
	return str(Catalogue.find("pieces", str(piece["kind"])).get("shape", "rect"))


## Corners of a piece where it stands, going round once.
static func outline(piece: Dictionary) -> PackedVector2Array:
	var at: Vector2 = Units.vec2(piece["at"])
	var s: Vector2 = Units.vec2(piece["size"])
	var spec: Dictionary = {"shape": _spec_shape(piece), "size": s, "radius": s.x * 0.5}
	if piece.has("points"):
		var pts := PackedVector2Array()
		for q: Variant in piece["points"]:
			pts.append(Units.vec2(q))
		spec["points"] = pts
	var turn: float = deg_to_rad(float(piece.get("rot", 0.0)))
	var out := PackedVector2Array()
	for p: Vector2 in ShapeGeometry.polygon_for(spec):
		out.append(Units.to_m(p).rotated(turn) + at)
	return out


static func bounds_of(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		r = r.expand(p)
	return r


## The room a person takes up, from the soles upwards.
static func person_box(one: Dictionary) -> Rect2:
	var e: Dictionary = Catalogue.find("people", str(one["who"]))
	var r: Dictionary = Catalogue.find("roles", str(one["role"]))
	var w: float = float(e.get("width", r.get("width", 0.62)))
	var h: float = float(e.get("height", r.get("height", 1.6)))
	var at: Vector2 = Units.vec2(one["at"])
	return Rect2(at.x - w * 0.5, at.y, w, h)


## From the leftmost thing to the rightmost.
static func extent(plan: Dictionary) -> Vector2:
	var lo: float = INF
	var hi: float = -INF
	for r: Dictionary in plan["rooms"]:
		var s: Rect2 = shell(r)
		lo = minf(lo, s.position.x)
		hi = maxf(hi, s.end.x)
	for p: Dictionary in plan["pieces"]:
		var b: Rect2 = bounds_of(outline(p))
		lo = minf(lo, b.position.x)
		hi = maxf(hi, b.end.x)
	for p: Dictionary in plan["people"]:
		var b: Rect2 = person_box(p)
		lo = minf(lo, b.position.x)
		hi = maxf(hi, b.end.x)
	return Vector2(lo, hi) if lo < hi else Vector2(29.0, 41.0)


# ----------------------------------------------------------------- ground ---
## The whole lie of the land, the King's side included. In Skyreach there is
## none, except directly under a castle.
static func ground_of(plan: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-60.0, 0.0), Vector2(FREE_FROM, 0.0)])
	for p: Variant in plan["ground"]:
		out.append(Units.vec2(p))
	out.append(Vector2(maxf(96.0, out[-1].x + 1.0), out[-1].y))
	if str(plan["look"]) != "tempest":
		return out
	var e: Vector2 = extent(plan)
	var x0: float = maxf(FREE_FROM + 5.0, floorf((e.x - 2.2) * 0.5) * 2.0)
	var x1: float = maxf(x0 + 6.0, ceilf((e.y + 2.2) * 0.5) * 2.0)
	var top: float = clampf(height_at(out, (e.x + e.y) * 0.5), -1.0, 9.0)
	return PackedVector2Array(
		[
			Vector2(-60.0, 0.0),
			Vector2(FREE_FROM, 0.0),
			Vector2(FREE_FROM + 1.6, -11.0),
			Vector2(x0 - 1.4, -11.0),
			Vector2(x0, top),
			Vector2(x1, top),
			Vector2(x1 + 1.8, -11.0),
			Vector2(maxf(96.0, x1 + 9.0), -11.0),
		]
	)


static func height_at(ground: PackedVector2Array, x: float) -> float:
	for i: int in ground.size() - 1:
		var a: Vector2 = ground[i]
		var b: Vector2 = ground[i + 1]
		if x >= a.x and x <= b.x and b.x > a.x:
			return lerpf(a.y, b.y, (x - a.x) / (b.x - a.x))
	return ground[-1].y if x > ground[-1].x else ground[0].y


## Highest and lowest ground between two places: (low, high).
static func lie(ground: PackedVector2Array, x0: float, x1: float) -> Vector2:
	var a: float = height_at(ground, x0)
	var b: float = height_at(ground, x1)
	var out := Vector2(minf(a, b), maxf(a, b))
	for p: Vector2 in ground:
		if p.x > x0 and p.x < x1:
			out = Vector2(minf(out.x, p.y), maxf(out.y, p.y))
	return out


## Water, where there is any: every hollow filled to just below its rim.
static func pools(plan: Dictionary, ground: PackedVector2Array) -> Array:
	var out: Array = []
	if str(plan["look"]) == "tempest":
		for i: int in range(1, ground.size() - 1):
			if ground[i].y <= CLOUD and ground[i + 1].y <= CLOUD:
				var x0: float = ground[i].x - 1.05
				var x1: float = minf(96.0, ground[i + 1].x + 0.95)
				out.append({"x": [x0, x1], "y": CLOUD, "bottom": -11, "kind": "cloud"})
		return out
	if not bool(plan["water"]):
		return out
	const STEP: float = 0.25
	var n: int = int((96.0 - FREE_FROM) / STEP)
	var y := PackedFloat32Array()
	var right := PackedFloat32Array()
	right.resize(n + 1)
	for i: int in n + 1:
		y.append(height_at(ground, FREE_FROM + i * STEP))
	right[n] = y[n]
	for i: int in range(n - 1, -1, -1):
		right[i] = maxf(right[i + 1], y[i])
	var left: float = y[0]
	var from: int = -1
	for i: int in n + 1:
		left = maxf(left, y[i])
		var wet: bool = minf(left, right[i]) - 0.45 > y[i] + 0.15
		if wet and from < 0:
			from = i
		elif not wet and from >= 0:
			var low: float = INF
			for k: int in range(from, i):
				low = minf(low, y[k])
			var level: float = minf(left, right[from]) - 0.45
			if i - from > 3:
				(
					out
					. append(
						{
							"x": [FREE_FROM + from * STEP - 0.2, FREE_FROM + i * STEP + 0.2],
							"y": snappedf(level, 0.01),
							"bottom": low,
						}
					)
				)
			from = -1
	return out


## Ready-made ground for a castle that stands between x0 and x1.
static func site(id: String, x0: float, x1: float) -> Array:
	var a: float = maxf(x0, FREE_FROM + 11.0)
	var b: float = maxf(x1, a + 4.0)
	match id:
		"hill":
			return [[a - 8.5, 0.0], [a - 2.0, 4.0], [b + 2.0, 4.0], [b + 9.0, 0.0]]
		"cliff":
			return [[a - 3.6, 0.0], [a - 1.8, 6.0], [b + 6.0, 6.0]]
		"moat":
			return [
				[a - 7.6, 0.0], [a - 6.8, -2.8], [a - 2.6, -2.8], [a - 1.8, 0.0], [b + 4.0, 0.0]
			]
		"hollow":
			return [[a - 8.0, 0.0], [a - 2.4, -3.6], [b + 2.4, -3.6], [b + 8.0, 0.0]]
	return [[24.0, 0.0], [maxf(52.0, b), 0.0]]
