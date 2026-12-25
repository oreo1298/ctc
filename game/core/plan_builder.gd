# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name PlanBuilder
extends RefCounted
## Builds the castle a plan asks for (see CastlePlan): foundations, courses
## of stone, floors, roofs and the rooms behind them, as an ordinary castle
## file (format 2). Every part carries `el`, the element of the plan that
## wanted it: "room:2", "piece:0".
##
## Whatever has nothing on top gets the roof it asked for, and rooms next to
## each other share one; build on top of it and it turns into a floor.

const SLAB: float = CastlePlan.SLAB
const NEAR: float = CastlePlan.NEAR
## How far floors stick out of a wall.
const OVER: float = 0.3
## Neighbours share a roof no longer than this.
const ROOF_MOST: float = 11.0
const WINDOWED: float = 2.7
## Rooms that nobody has put a lamp in.
const TORCHLIT: Array[String] = ["throne", "brewhouse", "workshop", "crypt", "rough"]
const MERLON := Vector2(0.55, 0.75)
const FOOT: float = 0.22


class Room:
	var i: int
	var box: Rect2
	var thick: float
	var wall: Dictionary
	var look: String
	var top: String
	var dark: bool
	var left: Room = null
	var right: Room = null
	## Its floor lies on earth.
	var grounded: bool = false
	var covered: bool = false

	func shell() -> Rect2:
		return Rect2(
			box.position.x - thick * 0.5, box.position.y, box.size.x + thick, box.size.y + SLAB
		)

	func top_y() -> float:
		return box.end.y + SLAB


var plan: Dictionary
var ground: PackedVector2Array
var rooms: Array[Room] = []

var _parts: Array = []
var _links: Array = []
var _rooms: Array = []
var _actors: Array = []
## What stands about, as boxes: nobody gets a roof through the head.
var _standing: Array[Rect2] = []


static func build(from: Dictionary) -> Dictionary:
	return PlanBuilder.new(from).castle()


func _init(from: Dictionary) -> void:
	plan = from
	ground = CastlePlan.ground_of(plan)
	for r: Dictionary in plan["rooms"]:
		var m := Room.new()
		m.i = rooms.size()
		m.box = CastlePlan.box(r)
		m.thick = float(r["thick"])
		m.wall = Catalogue.find("walls", str(r["wall"]))
		m.look = str(r["look"])
		m.top = str(r["top"])
		m.dark = bool(r.get("dark", false))
		rooms.append(m)
	for a: Room in rooms:
		for b: Room in rooms:
			if a == b or absf(a.box.position.y - b.box.position.y) > NEAR:
				continue
			if absf(a.box.end.x - b.box.position.x) < NEAR:
				a.right = b
				b.left = a
	for p: Dictionary in plan["pieces"]:
		_standing.append(CastlePlan.bounds_of(CastlePlan.outline(p)))
	for p: Dictionary in plan["people"]:
		_standing.append(CastlePlan.person_box(p))
	for r: Room in rooms:
		r.covered = _is_covered(r)


func castle() -> Dictionary:
	_parts.clear()
	_links.clear()
	_rooms.clear()
	_actors.clear()
	var order: Array[Room] = rooms.duplicate()
	order.sort_custom(
		func(a: Room, b: Room) -> bool:
			if absf(a.box.position.y - b.box.position.y) > NEAR:
				return a.box.position.y < b.box.position.y
			return a.box.position.x < b.box.position.x
	)
	for r: Room in order:
		_foundation(r)
	for r: Room in order:
		_walls(r)
		_slab(r)
		_back(r)
	_roofs(order)
	for i: int in (plan["pieces"] as Array).size():
		_piece(i, plan["pieces"][i])
	var guards: int = 0
	for i: int in (plan["people"] as Array).size():
		guards = _person(i, plan["people"][i], guards)
	return {
		"format": CastleData.FORMAT,
		"id": plan["id"],
		"realm": CastlePlan.REALM_OF.get(plan["look"], "greenmantle"),
		"name": plan["name"],
		"grievance": plan["lines"],
		"verdict": plan["verdict"],
		"look": plan["look"],
		"wind": plan["wind"],
		"trebuchet": [0, 0],
		"ground": _pairs(ground),
		"water": CastlePlan.pools(plan, ground),
		"supply": plan["supply"],
		"par": plan.get("par", {"gold": 3, "silver": 5, "bronze": 8}),
		"firm": 4,
		"parts": _parts,
		"links": _links,
		"actors": _actors,
		"rooms": _rooms,
		"dressing": [],
	}


static func _pairs(pts: PackedVector2Array) -> Array:
	var out: Array = []
	for p: Vector2 in pts:
		out.append([p.x, p.y])
	return out


static func _r(v: float) -> float:
	return snappedf(v, 0.0001)


func _part(el: String, mid: Vector2, size: Vector2, material: String, more: Dictionary) -> void:
	var p: Dictionary = {
		"material": material,
		"pos": [_r(mid.x), _r(mid.y)],
		"size": [_r(size.x), _r(size.y)],
		"el": el,
	}
	p.merge(more)
	_parts.append(p)


# ------------------------------------------------------------------ rooms ---
## Whether something stands on its ceiling.
func _is_covered(r: Room) -> bool:
	var s: Rect2 = r.shell()
	for o: Room in rooms:
		if o == r or absf(o.box.position.y - r.top_y()) > NEAR:
			continue
		if (
			minf(o.shell().end.x, s.end.x) - maxf(o.shell().position.x, s.position.x)
			> o.thick + 0.1
		):
			return true
	if r.top == "battlements":
		return false
	for b: Rect2 in _standing:
		if (
			absf(b.position.y - r.top_y()) < 0.12
			and b.end.x > s.position.x
			and b.position.x < s.end.x
		):
			return true
	return false


## On a slope a house gets a proper footing.
func _foundation(r: Room) -> void:
	var s: Rect2 = r.shell()
	for o: Room in rooms:
		if o != r and absf(o.top_y() - r.box.position.y) < NEAR:
			if minf(o.shell().end.x, s.end.x) - maxf(o.shell().position.x, s.position.x) > 0.3:
				return
	var low: float = CastlePlan.lie(ground, s.position.x, s.end.x).x
	var high: float = CastlePlan.lie(ground, s.position.x, s.end.x).y
	if high < r.box.position.y - 0.3:
		# On stilts, or on nothing at all; that is between it and gravity.
		return
	r.grounded = true
	if low > r.box.position.y - 0.05:
		return
	var x0: float = r.box.position.x if r.left != null else s.position.x
	var x1: float = r.box.end.x if r.right != null else s.end.x
	var h: float = r.box.position.y - low + FOOT
	_part(
		"room:%d" % r.i,
		Vector2((x0 + x1) * 0.5, r.box.position.y - h * 0.5),
		Vector2(x1 - x0, h),
		"stone",
		{"style": "ashlar", "static": true}
	)


func _walls(r: Room) -> void:
	_wall(r, r.box.position.x, r.left)
	# Next door builds the one we share, unless there is no next door.
	if r.right == null:
		_wall(r, r.box.end.x, null)


func _wall(r: Room, x: float, shared: Room) -> void:
	var t: float = r.thick if shared == null else maxf(r.thick, shared.thick)
	var w: Dictionary = r.wall
	var h: float = r.box.size.y
	var n: int = maxi(1, roundi(h / float(w["course"])))
	var more: Dictionary = {"style": w["style"]}
	for key: String in ["tough", "heavy"]:
		if w.has(key):
			more[key] = w[key]
	for k: int in n:
		_part(
			"room:%d" % r.i,
			Vector2(x, r.box.position.y + (k + 0.5) * h / n),
			Vector2(t, h / n),
			str(w["material"]),
			more
		)


func _half(r: Room, other: Room) -> float:
	return (r.thick if other == null else maxf(r.thick, other.thick)) * 0.5


## How far something at this height may reach to either side of a stretch of
## wall before it meets somebody else's: (from, to).
func _reach(from: float, to: float, y0: float, y1: float, mine: Array[Room]) -> Vector2:
	var mid: float = (from + to) * 0.5
	for o: Room in rooms:
		if o in mine:
			continue
		var s: Rect2 = o.shell()
		if s.position.y >= y1 - 0.01 or s.end.y <= y0 + 0.01:
			continue
		if s.get_center().x > mid:
			to = minf(to, s.position.x - 0.02)
		else:
			from = maxf(from, s.end.x + 0.02)
	return Vector2(from, to)


func _slab(r: Room) -> void:
	var x0: float = r.box.position.x + 0.005
	var x1: float = r.box.end.x - 0.005
	if r.left == null:
		x0 = r.box.position.x - r.thick * 0.5 - _overhang(r, -1.0)
	if r.right == null:
		x1 = r.box.end.x + r.thick * 0.5 + _overhang(r, 1.0)
	var more: Dictionary = {"id": "s%d" % r.i}
	var material: String = "wood"
	if str(r.wall["floor"]) == "ice":
		material = "glacier"
		more.merge({"style": "ice_slab", "tough": 1.3, "heavy": 1.4})
	elif r.top == "battlements" and not r.covered:
		material = "stone"
		more.merge({"style": "cornice", "tough": 2.0})
	else:
		more.merge({"style": "floor", "tough": 2.2})
	_part(
		"room:%d" % r.i,
		Vector2((x0 + x1) * 0.5, r.box.end.y + SLAB * 0.5),
		Vector2(x1 - x0, SLAB),
		material,
		more
	)


## Two towers standing close leave each other half of the gap.
func _overhang(r: Room, side: float) -> float:
	var face: float = (
		r.box.end.x + r.thick * 0.5 if side > 0.0 else r.box.position.x - r.thick * 0.5
	)
	var out: float = OVER
	for o: Room in rooms:
		var s: Rect2 = o.shell()
		if o == r or s.position.y >= r.top_y() - 0.01 or s.end.y <= r.box.end.y + 0.01:
			continue
		var gap: float = (s.position.x - face) if side > 0.0 else (face - s.end.x)
		if gap > -0.05:
			out = minf(out, maxf(0.0, gap * 0.5 - 0.02))
	for b: Rect2 in _standing:
		if b.position.y < r.top_y() - 0.02 and b.end.y > r.box.end.y + 0.02:
			var gap: float = (b.position.x - face) if side > 0.0 else (face - b.end.x)
			if gap > -0.05:
				out = minf(out, maxf(0.0, gap - 0.02))
	return out


func _back(r: Room) -> void:
	var x0: float = r.box.position.x + _half(r, r.left)
	var x1: float = r.box.end.x - _half(r, r.right)
	var of: Dictionary = Catalogue.find("rooms", r.look)
	var m: Dictionary = {
		"rect": [_r(x0), _r(r.box.position.y), _r(x1), _r(r.box.end.y - 0.1)],
		"look": of["look"],
		"dress": of["dress"],
		"on": "s%d" % r.i,
		"el": "room:%d" % r.i,
		# The same things on the wall wherever it is dragged to.
		"turn": r.i * 131 + absi(hash(r.look)) % 997 + roundi(r.box.size.x * 20.0),
	}
	var wide: float = x1 - x0
	var mid: float = (x0 + x1) * 0.5
	if r.dark:
		m["dark"] = true
	elif bool(of.get("window", false)):
		if wide > WINDOWED * 1.7:
			m["windows"] = [_r(x0 + wide * 0.28), _r(x0 + wide * 0.72)]
		elif wide > 2.0:
			# To one side, so that something else can hang on the other.
			m["windows"] = [_r(x0 + wide * (0.3 if int(m["turn"]) % 2 == 0 else 0.7))]
		elif wide > 1.3:
			m["windows"] = [_r(mid)]
	if r.look in TORCHLIT and not r.dark:
		m["torch"] = [_r(x0 + wide * 0.2), _r(x1 - wide * 0.2)]
	_rooms.append(m)


# ------------------------------------------------------------------ roofs ---
func _roofs(order: Array[Room]) -> void:
	var done: Dictionary = {}
	for r: Room in order:
		if done.has(r.i) or r.covered:
			continue
		if r.top == "battlements":
			_battlements(r)
			continue
		if r.top == "flat":
			continue
		# As many neighbours as want the same.
		var under: Array[Room] = [r]
		done[r.i] = true
		while r.top != "spire":
			var next: Room = under[-1].right
			if next == null or next.covered or next.top != r.top or done.has(next.i):
				break
			if next.box.end.x - r.box.position.x > ROOF_MOST:
				break
			under.append(next)
			done[next.i] = true
		_roof(under)


func _roof(under: Array[Room]) -> void:
	var a: Room = under[0]
	var z: Room = under[-1]
	var y: float = a.top_y()
	var x0: float = a.box.position.x
	var x1: float = z.box.end.x
	# Out over the wall, unless the neighbour has something up there as well.
	if a.left == null or a.left.covered or a.left.top == "flat":
		x0 -= _half(a, a.left) + (OVER if a.left == null else 0.0)
	if z.right == null or z.right.covered or z.right.top == "flat":
		x1 += _half(z, z.right) + (OVER if z.right == null else 0.0)
	var guess: float = (x1 - x0) * 0.4
	var clear: Vector2 = _reach(x0, x1, y, y + maxf(1.2, guess), under)
	x0 = clear.x
	x1 = clear.y
	var w: float = x1 - x0 - 0.02
	if w < 1.2:
		return
	var h: float = clampf(w * 0.42, 1.2, 3.4)
	var more: Dictionary = {"shape": "tri", "style": "roof", "tough": 2.2, "heavy": 0.5}
	var material: String = "slate"
	match a.top:
		"spire":
			h = clampf(w * 0.95, 1.8, 5.4)
			more.merge({"style": "spire", "tough": 1.5}, true)
		"thatch":
			h = clampf(w * 0.44, 1.2, 3.2)
			more.merge({"style": "thatch", "tough": 1.1, "heavy": 0.6}, true)
			material = "thatch"
	_part("room:%d" % a.i, Vector2((x0 + x1) * 0.5, y + h * 0.5), Vector2(w, h), material, more)


func _battlements(r: Room) -> void:
	var y: float = r.top_y()
	var x0: float = r.box.position.x + (0.0 if r.left != null else -r.thick * 0.5 - 0.1)
	var x1: float = r.box.end.x + (0.0 if r.right != null else r.thick * 0.5 + 0.1)
	var clear: Vector2 = _reach(x0, x1, y, y + MERLON.y, [r])
	x0 = clear.x
	x1 = clear.y
	var gap: float = 0.5
	var n: int = maxi(2, int((x1 - x0 + gap) / (MERLON.x + gap)))
	var step: float = (x1 - x0 - MERLON.x) / (n - 1)
	for i: int in n:
		var at := Vector2(x0 + MERLON.x * 0.5 + i * step, y + MERLON.y * 0.5)
		var b := Rect2(at - MERLON * 0.5, MERLON).grow(0.03)
		var free: bool = true
		for s: Rect2 in _standing:
			free = free and not s.intersects(b)
		if free:
			_part("room:%d" % r.i, at, MERLON, "stone", {"style": "merlon"})


# ----------------------------------------------------- everything that is loose ---
func _piece(i: int, p: Dictionary) -> void:
	var at: Vector2 = Units.vec2(p["at"])
	var size: Vector2 = Units.vec2(p["size"])
	var el: String = "piece:%d" % i
	var more: Dictionary = {"id": "p%d" % i}
	if p.has("rot"):
		more["rot"] = p["rot"]
	if bool(p.get("nailed", false)):
		more["static"] = true
	if p["kind"] == CastlePlan.OLD:
		more.merge({"shape": p["shape"], "style": old_style(p)})
		if p.has("points"):
			more["points"] = p["points"]
		if p["shape"] == "circle":
			more["radius"] = size.x * 0.5
		_part(el, at, size, str(p["of"]), more)
		return
	var e: Dictionary = Catalogue.find("pieces", str(p["kind"]))
	more["style"] = e["style"]
	more["tag"] = str(e["id"])
	for key: String in ["tough", "heavy", "stiff", "shape"]:
		if e.has(key):
			more[key] = e[key]
	if str(e.get("shape", "")) == "circle":
		more["radius"] = size.x * 0.5
	_part(el, at, size, str(e["material"]), more)
	if bool(e.get("hang", false)) and not more.has("static"):
		_hang(i, at, size)


## From whatever is above it.
func _hang(i: int, at: Vector2, size: Vector2) -> void:
	var hook: Dictionary = hook_above(at.x, at.y + size.y * 0.5, i)
	if hook.is_empty():
		return
	var y: float = float(hook["y"])
	(
		_links
		. append(
			{
				"type": "rope",
				"a": hook["id"],
				"b": "p%d" % i,
				"at_a": [_r(at.x), _r(y)],
				"at_b": [_r(at.x), _r(minf(y - 0.05, at.y + size.y * 0.5))],
				"chain": true,
				"tough": 1.6,
			}
		)
	)


## The nearest ceiling or beam over a place: {"id", "y"}, or {}.
func hook_above(x: float, y: float, but: int = -1) -> Dictionary:
	var best: Dictionary = {}
	for r: Room in rooms:
		var s: Rect2 = r.shell()
		if x > s.position.x and x < s.end.x and r.box.end.y > y - 0.1:
			if best.is_empty() or r.box.end.y < float(best["y"]):
				best = {"id": "s%d" % r.i, "y": r.box.end.y}
	for k: int in (plan["pieces"] as Array).size():
		var p: Dictionary = plan["pieces"][k]
		if k == but or not bears(p):
			continue
		var b: Rect2 = CastlePlan.bounds_of(CastlePlan.outline(p))
		if x > b.position.x and x < b.end.x and b.position.y > y - 0.1:
			if best.is_empty() or b.position.y < float(best["y"]):
				best = {"id": "p%d" % k, "y": b.position.y}
	return best


## Whether one may build on it.
static func bears(p: Dictionary) -> bool:
	if absf(fposmod(float(p.get("rot", 0.0)) + 45.0, 90.0) - 45.0) > 1.0:
		return false
	if p["kind"] == CastlePlan.OLD:
		return p["shape"] == "rect"
	var e: Dictionary = Catalogue.find("pieces", str(p["kind"]))
	return str(e["group"]) == "masonry" and str(e.get("shape", "rect")) == "rect"


func _person(i: int, p: Dictionary, guards: int) -> int:
	var e: Dictionary = Catalogue.find("people", str(p["who"]))
	var b: Rect2 = CastlePlan.person_box(p)
	var kind: String = str(e.get("kind", "royal"))
	var a: Dictionary = {
		"name": e["name"],
		"kind": kind,
		"pos": p["at"],
		"look": p["who"],
		"role": p["role"],
		"height": b.size.y,
		"el": "person:%d" % i,
	}
	if b.size.x != 0.62:
		a["width"] = b.size.x
	if bool(p.get("flip", false)):
		a["flip"] = true
	if kind == "knight":
		a["name"] = Catalogue.guard_name(guards)
		guards += 1
		if p["role"] == "stand":
			a["role"] = "guard"
	elif kind == "goat":
		a["role"] = "graze"
	_actors.append(a)
	return guards


## What a block of the classic game looks like these days.
static func old_style(p: Dictionary) -> String:
	var s: Vector2 = Units.vec2(p["size"])
	var rect: bool = p["shape"] == "rect"
	match str(p["of"]):
		"stone":
			if not rect:
				return "ashlar"
			if s.y <= 0.42 and s.x > 1.2:
				return "cornice"
			return "pillar" if s.x <= 0.62 and s.y > s.x * 1.8 else "ashlar"
		"wood":
			if p["shape"] == "circle":
				return "cask_end"
			if not rect:
				return ""
			if s.y <= 0.42 and s.x > s.y * 2.0:
				return "beam" if s.y >= 0.3 and s.x > 3.0 else "planks"
			if s.x <= 0.5 and s.y > s.x * 1.8:
				return "timber"
			return "crate" if absf(s.x - s.y) < 0.45 and s.x <= 1.3 else "timber"
		"thatch":
			return "thatch"
		"glass":
			return "glass_floor" if s.x > s.y else "glass_wall"
		"ice":
			return "ice_slab" if s.x > s.y * 2.0 else "ice_block"
		"powder":
			return "keg"
	return ""
