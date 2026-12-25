# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Blueprint
extends RefCounted
## Editing a CastlePlan, without any interface so that it can be tested.
##
## Changes are tried before they are made: `begin`, then `put`, `drag` or
## `stretch` as often as the pointer moves, each starting again from how
## things were, then `commit` or `cancel`. What is chosen is {"kind": "room" |
## "piece" | "person" | "point" | "house", "i": number}, or {}.
##
## Nothing floats. Rooms stand on the ground or on other rooms, furniture
## and people on the highest floor under them, and whatever loses its floor
## comes down. A room takes along everything that stands in it and on it.

signal changed

const NEAR: float = CastlePlan.NEAR
const SLAB: float = CastlePlan.SLAB
## Rooms jump to each other from this far.
const PULL: float = 0.6
const UNDO_MOST: int = 200
const NEW_ROOM := Vector2(4.2, 2.8)
const TURN: float = 15.0

var doc: Dictionary = {}
var sel: Dictionary = {}
## What the next room is built like.
var brush: Dictionary = {"wall": "stone", "top": "slate", "thick": 0.8}

var _base: Dictionary = {}
var _base_sel: Dictionary = {}
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []


func load_plan(plan: Dictionary) -> void:
	doc = plan.duplicate(true)
	sel = {}
	_base = {}
	_undo.clear()
	_redo.clear()
	changed.emit()


# ------------------------------------------------------------ trying things ---
func begin() -> void:
	if _base.is_empty():
		_base = doc.duplicate(true)
		_base_sel = sel.duplicate()


func trying() -> bool:
	return not _base.is_empty()


## Keep it. `same_castle` for changes that make it no harder or easier.
func commit(same_castle: bool = false) -> void:
	if _base.is_empty():
		return
	settle()
	if doc != _base:
		if not same_castle:
			doc.erase("par")
		_undo.append(_base)
		if _undo.size() > UNDO_MOST:
			_undo.remove_at(0)
		_redo.clear()
	_base = {}
	changed.emit()


func cancel() -> void:
	if _base.is_empty():
		return
	doc = _base
	sel = _base_sel
	_base = {}
	changed.emit()


func can_undo() -> bool:
	return not _undo.is_empty()


func can_redo() -> bool:
	return not _redo.is_empty()


func undo() -> void:
	cancel()
	if _undo.is_empty():
		return
	_redo.append(doc)
	doc = _undo.pop_back()
	sel = {}
	changed.emit()


func redo() -> void:
	cancel()
	if _redo.is_empty():
		return
	_undo.append(doc)
	doc = _redo.pop_back()
	sel = {}
	changed.emit()


func _retry() -> void:
	begin()
	doc = _base.duplicate(true)


func choose(s: Dictionary) -> void:
	sel = s
	changed.emit()


func chosen() -> Dictionary:
	return element(sel)


func element(s: Dictionary) -> Dictionary:
	var where: String = (
		{"room": "rooms", "house": "rooms", "piece": "pieces", "person": "people"}
		. get(str(s.get("kind", "")), "")
	)
	if where.is_empty() or int(s["i"]) >= (doc[where] as Array).size():
		return {}
	return doc[where][int(s["i"])]


# ---------------------------------------------------------------- new things ---
func full(section: String) -> bool:
	return (doc[section] as Array).size() >= int(CastlePlan.MOST[section])


## Try something new with its middle at `at`: kind "room", "piece" or
## "person", and which one from the catalogue.
func put(kind: String, id: String, at: Vector2) -> void:
	_retry()
	match kind:
		"room":
			_put_room(id, at)
		"piece":
			var e: Dictionary = Catalogue.find("pieces", id)
			var s: Vector2 = Catalogue.piece_size(e)
			doc["pieces"].append({"kind": id, "at": [at.x, at.y], "size": [s.x, s.y]})
			sel = {"kind": "piece", "i": (doc["pieces"] as Array).size() - 1}
			_stand_piece(int(sel["i"]))
		"person":
			doc["people"].append({"who": id, "at": [at.x, at.y - 0.8], "role": "stand"})
			sel = {"kind": "person", "i": (doc["people"] as Array).size() - 1}
			_stand_person(int(sel["i"]))
	changed.emit()


func _put_room(look: String, at: Vector2) -> void:
	var size: Vector2 = NEW_ROOM
	var x: float = at.x - size.x * 0.5
	# On top of another it is as wide as that one; next door, as high.
	var under: int = -1
	for i: int in (doc["rooms"] as Array).size():
		var s: Rect2 = CastlePlan.shell(doc["rooms"][i])
		if at.x > s.position.x and at.x < s.end.x and s.end.y < at.y + 0.3:
			if under < 0 or s.end.y > CastlePlan.shell(doc["rooms"][under]).end.y:
				under = i
	var thick: float = float(brush["thick"])
	if under >= 0:
		var b: Rect2 = CastlePlan.box(doc["rooms"][under])
		size.x = b.size.x
		x = b.position.x
		thick = maxf(CastlePlan.THICK.x, minf(thick, float(doc["rooms"][under]["thick"])))
	var room: Dictionary = {
		"box": [x, at.y - size.y * 0.5, size.x, size.y],
		"thick": thick,
		"wall": brush["wall"],
		"look": look,
		"top": brush["top"],
	}
	doc["rooms"].append(room)
	sel = {"kind": "room", "i": (doc["rooms"] as Array).size() - 1}
	_plant(int(sel["i"]), [])


# --------------------------------------------------------------- moving about ---
## Try the chosen thing `by` this far from where it was.
func drag(by: Vector2) -> void:
	var s: Dictionary = sel
	_retry()
	sel = s
	var i: int = int(s["i"])
	match str(s["kind"]):
		"room":
			var gang: Dictionary = riders([i])
			var was: Rect2 = CastlePlan.box(doc["rooms"][i])
			CastlePlan.set_box(doc["rooms"][i], Rect2(was.position + by, was.size))
			_plant(i, gang["rooms"])
			var now: Rect2 = CastlePlan.box(doc["rooms"][i])
			gang["rooms"].erase(i)
			_shift(gang, now.position - was.position, was.end.y, now.size.y - was.size.y)
		"house":
			var all: Array = house(i)
			var gang: Dictionary = riders(all)
			var e: Vector2 = CastlePlan.extent(doc)
			by.x = clampf(by.x, CastlePlan.FREE_FROM + 0.5 - e.x, CastlePlan.FAR - e.y)
			_shift(gang, Vector2(snappedf(by.x, 0.05), by.y))
			settle()
		"piece":
			var p: Dictionary = doc["pieces"][i]
			var at: Vector2 = Units.vec2(p["at"]) + by
			p["at"] = [at.x, at.y]
			_stand_piece(i)
		"person":
			var p: Dictionary = doc["people"][i]
			var at: Vector2 = Units.vec2(p["at"]) + by
			p["at"] = [at.x, at.y]
			_stand_person(i)
		"point":
			_drag_point(i, by)
	changed.emit()


## Put room `n` where it belongs near where it is: against or on top of its
## neighbours, leaving out the ones in `gang`, which come along with it.
func _plant(n: int, gang: Array) -> void:
	var rooms: Array = doc["rooms"]
	var r: Rect2 = CastlePlan.box(rooms[n])
	r.position.x = clampf(r.position.x, CastlePlan.FREE_FROM + 1.0, CastlePlan.FAR - r.size.x)
	var free: Array = []
	for i: int in rooms.size():
		if i != n and not i in gang:
			free.append(i)
	var ground: PackedVector2Array = CastlePlan.ground_of(doc)
	var best: float = PULL
	var x: float = r.position.x
	var beside: int = -1
	for i: int in free:
		var o: Rect2 = CastlePlan.box(rooms[i])
		if absf(o.position.y - r.position.y) < maxf(1.3, r.size.y * 0.5):
			for to: float in [o.position.x - r.size.x, o.end.x]:
				var d: float = absf(to - r.position.x)
				var high: float = CastlePlan.lie(ground, to, to + r.size.x).y
				if (
					d < best
					and high < o.position.y + 0.05
					and not _taken(Rect2(Vector2(to, o.position.y), r.size), free)
				):
					best = d
					x = to
					beside = i
	if beside < 0:
		for i: int in free:
			var o: Rect2 = CastlePlan.shell(rooms[i])
			if o.end.y > r.position.y + r.size.y * 0.5:
				continue
			var b: Rect2 = CastlePlan.box(rooms[i])
			for to: float in [b.position.x, b.end.x, b.end.x - r.size.x, b.position.x - r.size.x]:
				var d: float = absf(to - r.position.x)
				if d < best:
					best = d
					x = to
	r.position.x = x
	if beside >= 0:
		var o: Rect2 = CastlePlan.box(rooms[beside])
		r.position.y = o.position.y
		r.size.y = o.size.y
	else:
		r.position.y = _foot(rooms[n], r, free)
		if _taken(r, free):
			r = _make_way(rooms[n], r, free)
	CastlePlan.set_box(rooms[n], r)


## Where the floor of a room comes to lie.
func _foot(room: Dictionary, r: Rect2, free: Array) -> float:
	var t: float = float(room["thick"]) * 0.5
	var x0: float = r.position.x - t
	var x1: float = r.end.x + t
	var out: float = CastlePlan.lie(CastlePlan.ground_of(doc), x0, x1).y
	var most: float = r.position.y + r.size.y * 0.5
	for i: int in free:
		var s: Rect2 = CastlePlan.shell(doc["rooms"][i])
		if s.end.y <= most and minf(x1, s.end.x) - maxf(x0, s.position.x) > 0.4:
			out = maxf(out, s.end.y)
	for p: Dictionary in doc["pieces"]:
		if not PlanBuilder.bears(p):
			continue
		var b: Rect2 = CastlePlan.bounds_of(CastlePlan.outline(p))
		if b.end.y <= most and minf(x1, b.end.x) - maxf(x0, b.position.x) > 0.1:
			# Not on top of what is standing inside another room.
			if not _indoors(b.get_center()):
				out = maxf(out, b.end.y)
	return snappedf(out, 0.01)


func _indoors(at: Vector2) -> bool:
	for r: Dictionary in doc["rooms"]:
		if CastlePlan.box(r).has_point(at):
			return true
	return false


func _taken(r: Rect2, free: Array) -> bool:
	for i: int in free:
		if CastlePlan.box(doc["rooms"][i]).grow(-0.12).intersects(r.grow(-0.12)):
			return true
	return false


## To whichever side of what is in the way is nearer and empty.
func _make_way(room: Dictionary, r: Rect2, free: Array) -> Rect2:
	var best: Rect2 = r
	var least: float = INF
	for i: int in free:
		var o: Rect2 = CastlePlan.box(doc["rooms"][i])
		for x: float in [o.position.x - r.size.x, o.end.x]:
			if x < CastlePlan.FREE_FROM + 1.0 or x > CastlePlan.FAR:
				continue
			var there := Rect2(Vector2(x, r.position.y), r.size)
			there.position.y = _foot(room, there, free)
			var d: float = absf(x - r.position.x)
			if absf(there.position.y - o.position.y) < NEAR:
				there.size.y = o.size.y
			if d < least and not _taken(there, free):
				least = d
				best = there
	return best


## Everything that goes along when these rooms are moved: what stands on them
## and in them, as {"rooms", "pieces", "people"}.
func riders(these: Array) -> Dictionary:
	var rooms: Array = doc["rooms"]
	var up: Array = these.duplicate()
	var k: int = 0
	while k < up.size():
		var s: Rect2 = CastlePlan.shell(rooms[up[k]])
		k += 1
		for i: int in rooms.size():
			if i in up:
				continue
			var o: Rect2 = CastlePlan.shell(rooms[i])
			if absf(o.position.y - s.end.y) > NEAR or _shared(o, s) < 0.3:
				continue
			# Unless somebody else holds up more of it.
			var others: float = 0.0
			for j: int in rooms.size():
				var q: Rect2 = CastlePlan.shell(rooms[j])
				if not j in up and j != i and absf(q.end.y - o.position.y) < NEAR:
					others = maxf(others, _shared(o, q))
			if _shared(o, s) >= others:
				up.append(i)
	var out: Dictionary = {"rooms": up, "pieces": [], "people": []}
	for i: int in (doc["pieces"] as Array).size():
		var b: Rect2 = CastlePlan.bounds_of(CastlePlan.outline(doc["pieces"][i]))
		if _rides(b, up):
			out["pieces"].append(i)
	for i: int in (doc["people"] as Array).size():
		if _rides(CastlePlan.person_box(doc["people"][i]), up):
			out["people"].append(i)
	return out


static func _shared(a: Rect2, b: Rect2) -> float:
	return minf(a.end.x, b.end.x) - maxf(a.position.x, b.position.x)


func _rides(b: Rect2, up: Array) -> bool:
	var c: Vector2 = b.get_center()
	for i: int in up:
		var s: Rect2 = CastlePlan.shell(doc["rooms"][i])
		if c.x < s.position.x or c.x > s.end.x or c.y < s.position.y:
			continue
		if c.y < s.end.y:
			return true
		if b.position.y < s.end.y + 4.0 and not _indoors(c):
			return true
	return false


## Everything in `gang` by this much; what was above `level` another `lift`.
func _shift(gang: Dictionary, by: Vector2, level: float = INF, lift: float = 0.0) -> void:
	for i: int in gang["rooms"]:
		var r: Rect2 = CastlePlan.box(doc["rooms"][i])
		var up: float = lift if r.position.y > level - 0.05 else 0.0
		r.position += by + Vector2(0.0, up)
		CastlePlan.set_box(doc["rooms"][i], r)
	for where: String in ["pieces", "people"]:
		for i: int in gang[where]:
			var at: Vector2 = Units.vec2(doc[where][i]["at"])
			at += by + Vector2(0.0, lift if at.y > level - 0.05 else 0.0)
			doc[where][i]["at"] = [at.x, at.y]


## All the rooms that hold together with this one.
func house(n: int) -> Array:
	var rooms: Array = doc["rooms"]
	var out: Array = [n]
	var k: int = 0
	while k < out.size():
		var s: Rect2 = CastlePlan.shell(rooms[out[k]])
		for i: int in rooms.size():
			if i in out:
				continue
			var o: Rect2 = CastlePlan.shell(rooms[i])
			var stacked: bool = (
				_shared(o, s) > 0.3
				and (absf(o.position.y - s.end.y) < NEAR or absf(s.position.y - o.end.y) < NEAR)
			)
			if stacked or CastlePlan.next_door(rooms[i], rooms[out[k]]):
				out.append(i)
		k += 1
	return out


# ----------------------------------------------------------------- stretching ---
## Try pulling one side ("left", "right" or "top") of the chosen thing to a
## place. A wall takes along the walls it stands on and those on top of it.
func stretch(side: String, to: Vector2) -> void:
	var s: Dictionary = sel
	_retry()
	sel = s
	if s["kind"] == "room":
		if side == "top":
			_raise(int(s["i"]), to.y)
		else:
			_push_wall(int(s["i"]), side, to.x)
	elif s["kind"] == "piece":
		_stretch_piece(int(s["i"]), side, to)
	changed.emit()


func _raise(n: int, y: float) -> void:
	var rooms: Array = doc["rooms"]
	var was: Rect2 = CastlePlan.box(rooms[n])
	var h: float = clampf(y - was.position.y, CastlePlan.ROOM_MIN.y, CastlePlan.ROOM_MAX.y)
	h = snappedf(h, 0.05)
	var row: Array = []
	for r: Array in CastlePlan.rows(rooms):
		if n in r:
			row = r
	var gang: Dictionary = riders(row)
	for i: int in row:
		var b: Rect2 = CastlePlan.box(rooms[i])
		b.size.y = h
		CastlePlan.set_box(rooms[i], b)
		gang["rooms"].erase(i)
	_shift(gang, Vector2.ZERO, was.end.y, h - was.size.y)


func _push_wall(n: int, side: String, x: float) -> void:
	var rooms: Array = doc["rooms"]
	var b: Rect2 = CastlePlan.box(rooms[n])
	var was: float = b.end.x if side == "right" else b.position.x
	var lefts: Array = []
	var rights: Array = []
	for i: int in house(n):
		var o: Rect2 = CastlePlan.box(rooms[i])
		if absf(o.position.x - was) < NEAR:
			lefts.append(i)
		elif absf(o.end.x - was) < NEAR:
			rights.append(i)
	# Somebody else's wall, if one is near enough to line up with.
	var pull: float = 0.25
	var goal: float = snappedf(x, 0.05)
	for i: int in rooms.size():
		if i in lefts or i in rights:
			continue
		var o: Rect2 = CastlePlan.box(rooms[i])
		for w: float in [o.position.x, o.end.x]:
			if absf(w - x) < pull:
				pull = absf(w - x)
				goal = w
	var lo: float = CastlePlan.FREE_FROM + 1.0
	var hi: float = CastlePlan.FAR
	for i: int in lefts:
		var o: Rect2 = CastlePlan.box(rooms[i])
		lo = maxf(lo, o.end.x - CastlePlan.ROOM_MAX.x)
		hi = minf(hi, o.end.x - CastlePlan.ROOM_MIN.x)
	for i: int in rights:
		var o: Rect2 = CastlePlan.box(rooms[i])
		lo = maxf(lo, o.position.x + CastlePlan.ROOM_MIN.x)
		hi = minf(hi, o.position.x + CastlePlan.ROOM_MAX.x)
	goal = clampf(goal, lo, hi)
	for i: int in lefts:
		var o: Rect2 = CastlePlan.box(rooms[i])
		CastlePlan.set_box(rooms[i], Rect2(goal, o.position.y, o.end.x - goal, o.size.y))
	for i: int in rights:
		var o: Rect2 = CastlePlan.box(rooms[i])
		CastlePlan.set_box(
			rooms[i], Rect2(o.position.x, o.position.y, goal - o.position.x, o.size.y)
		)


func _stretch_piece(i: int, side: String, to: Vector2) -> void:
	var p: Dictionary = doc["pieces"][i]
	var lim: Rect2 = limits(p)
	if lim.size == Vector2.ZERO:
		return
	var at: Vector2 = Units.vec2(p["at"])
	var s: Vector2 = Units.vec2(p["size"])
	var turn: float = deg_to_rad(float(p.get("rot", 0.0)))
	var q: Vector2 = (to - at).rotated(-turn)
	var was: Vector2 = s
	var push := Vector2.ZERO
	match side:
		"left", "right":
			var sign_x: float = 1.0 if side == "right" else -1.0
			s.x = snappedf(clampf(q.x * sign_x + s.x * 0.5, lim.position.x, lim.end.x), 0.05)
			push.x = sign_x
		"top":
			s.y = snappedf(clampf(q.y + s.y * 0.5, lim.position.y, lim.end.y), 0.05)
			push.y = 1.0
	if CastlePlan.is_loose_round(p):
		s = Vector2.ONE * (s.x if push.x != 0.0 else s.y)
	# The other side stays where it is.
	at += ((s - was) * 0.5 * push).rotated(turn)
	p["size"] = [s.x, s.y]
	p["at"] = [at.x, at.y]
	_stand_piece(i)


## Smallest size and how much there is on top of it; nothing if a thing only
## comes in one.
static func limits(p: Dictionary) -> Rect2:
	if p["kind"] == CastlePlan.OLD:
		return Rect2() if p.has("points") else Rect2(0.2, 0.2, 11.8, 7.8)
	var e: Dictionary = Catalogue.find("pieces", str(p["kind"]))
	if not e.has("min"):
		return Rect2()
	var lo: Vector2 = Catalogue.piece_size(e, "min")
	return Rect2(lo, Catalogue.piece_size(e, "max") - lo)


# -------------------------------------------------------- everything on a button ---
func turn_chosen(steps: int) -> void:
	if sel.get("kind") != "piece":
		flip()
		return
	begin()
	var p: Dictionary = chosen()
	var rot: float = fposmod(float(p.get("rot", 0.0)) + TURN * steps, 360.0)
	p.erase("rot")
	if rot != 0.0:
		p["rot"] = rot
	commit()


func flip() -> void:
	if sel.get("kind") != "person":
		return
	begin()
	var p: Dictionary = chosen()
	if not p.erase("flip"):
		p["flip"] = true
	commit(true)


## Set (or with null: forget) something about the chosen thing.
func set_field(key: String, value: Variant) -> void:
	if chosen().is_empty() or chosen().get(key) == value:
		return
	begin()
	var e: Dictionary = chosen()
	if value == null:
		e.erase(key)
	else:
		e[key] = value
	if sel["kind"] == "room" and brush.has(key):
		brush[key] = value
	commit(key in ["look", "dark", "role"])


func remove() -> void:
	begin()
	match str(sel.get("kind", "")):
		"room":
			doc["rooms"].remove_at(int(sel["i"]))
		"house":
			var gang: Dictionary = riders(house(int(sel["i"])))
			for where: String in gang:
				var gone: Array = gang[where]
				gone.sort()
				gone.reverse()
				for i: int in gone:
					doc[where].remove_at(i)
		"piece":
			doc["pieces"].remove_at(int(sel["i"]))
		"person":
			doc["people"].remove_at(int(sel["i"]))
		"point":
			if (doc["ground"] as Array).size() > 2:
				doc["ground"].remove_at(int(sel["i"]))
	sel = {}
	commit()


## Another one, next to it.
func copy() -> void:
	var e: Dictionary = chosen()
	if e.is_empty() or sel["kind"] in ["house", "point"]:
		return
	if sel["kind"] == "person" and e["who"] != "knight":
		return
	var where: String = {"room": "rooms", "piece": "pieces", "person": "people"}[sel["kind"]]
	if full(where):
		return
	begin()
	var twin: Dictionary = e.duplicate(true)
	doc[where].append(twin)
	var i: int = (doc[where] as Array).size() - 1
	match str(sel["kind"]):
		"room":
			var b: Rect2 = CastlePlan.box(e)
			twin["box"][0] = b.end.x
			sel = {"kind": "room", "i": i}
			_plant(i, [])
		"piece":
			twin["at"][0] = float(twin["at"][0]) + float(twin["size"][0]) + 0.1
			sel = {"kind": "piece", "i": i}
			_stand_piece(i)
		"person":
			twin["at"][0] = float(twin["at"][0]) + 0.9
			sel = {"kind": "person", "i": i}
			_stand_person(i)
	commit()


func set_plan(key: String, value: Variant) -> void:
	if doc.get(key) == value:
		return
	begin()
	doc[key] = value
	commit(key in ["name", "lines", "verdict"])


func supply(ammo: String, n: int) -> void:
	begin()
	doc["supply"].erase(ammo)
	if n > 0:
		doc["supply"][ammo] = mini(n, CastlePlan.SUPPLY_MOST)
	commit()


# --------------------------------------------------------------------- ground ---
func use_site(id: String) -> void:
	begin()
	var e: Vector2 = CastlePlan.extent(doc)
	doc["ground"] = CastlePlan.site(id, e.x, e.y)
	doc["water"] = id == "moat"
	sel = {}
	commit()


## A new corner in the ground, if there is no other close by. Chosen at once.
func add_point(at: Vector2) -> bool:
	var pts: Array = doc["ground"]
	if at.x < CastlePlan.FREE_FROM + 0.6 or at.x > CastlePlan.FAR or full("ground"):
		return false
	var i: int = 0
	while i < pts.size() and float(pts[i][0]) < at.x:
		i += 1
	for k: int in [i - 1, i]:
		if k >= 0 and k < pts.size() and absf(float(pts[k][0]) - at.x) < 0.5:
			return false
	pts.insert(
		i,
		[
			snappedf(at.x, 0.05),
			snappedf(CastlePlan.height_at(CastlePlan.ground_of(doc), at.x), 0.05)
		]
	)
	sel = {"kind": "point", "i": i}
	return true


func _drag_point(i: int, by: Vector2) -> void:
	var pts: Array = doc["ground"]
	var v: Vector2 = Units.vec2(pts[i]) + by
	var lo: float = CastlePlan.FREE_FROM + 0.5 if i == 0 else float(pts[i - 1][0]) + 0.2
	var hi: float = CastlePlan.FAR + 8.0 if i == pts.size() - 1 else float(pts[i + 1][0]) - 0.2
	v.x = snappedf(clampf(v.x, lo, hi), 0.05)
	v.y = snappedf(clampf(v.y, -6.0, 14.0), 0.1)
	pts[i] = [v.x, v.y]


# ------------------------------------------------------------------- settling ---
## Highest thing to stand on between two places, no higher than `most`.
func surface(x0: float, x1: float, most: float, but: int = -1) -> float:
	var out: float = CastlePlan.lie(CastlePlan.ground_of(doc), x0, x1).y
	for r: Dictionary in doc["rooms"]:
		var s: Rect2 = CastlePlan.shell(r)
		if minf(x1, s.end.x) - maxf(x0, s.position.x) <= 0.02:
			continue
		if s.end.y <= most:
			out = maxf(out, s.end.y)
		elif s.position.y <= most:
			out = maxf(out, s.position.y)
	for i: int in (doc["pieces"] as Array).size():
		if i == but:
			continue
		var top: float = _top_over(CastlePlan.outline(doc["pieces"][i]), x0, x1)
		if top <= most:
			out = maxf(out, top)
	return out


## Highest point of an outline between two places; -INF if it is not there.
static func _top_over(pts: PackedVector2Array, x0: float, x1: float) -> float:
	var out: float = -INF
	for i: int in pts.size():
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i + 1) % pts.size()]
		if a.x > b.x:
			var c: Vector2 = a
			a = b
			b = c
		if b.x <= x0 + 0.01 or a.x >= x1 - 0.01:
			continue
		for x: float in [maxf(a.x, x0), minf(b.x, x1)]:
			var k: float = 0.0 if b.x - a.x < 1e-6 else (x - a.x) / (b.x - a.x)
			out = maxf(out, lerpf(a.y, b.y, k))
	return out


func _stand_piece(i: int) -> void:
	var p: Dictionary = doc["pieces"][i]
	var at: Vector2 = Units.vec2(p["at"])
	var b: Rect2 = CastlePlan.bounds_of(CastlePlan.outline(p))
	at.x = clampf(at.x, CastlePlan.FREE_FROM + b.size.x * 0.5, CastlePlan.FAR + 6.0)
	if not PlanBuilder.bears(p):
		at.x = _tuck(at, b.size.x)
	p["at"] = [snappedf(at.x, 0.01), at.y]
	b = CastlePlan.bounds_of(CastlePlan.outline(p))
	if bool(p.get("nailed", false)):
		p["at"][1] = snappedf(at.y, 0.05)
		return
	if hangs(p):
		var hook: Dictionary = PlanBuilder.new(doc).hook_above(at.x, at.y, i)
		if not hook.is_empty():
			var most: float = float(hook["y"]) - 0.2 - b.size.y * 0.5
			var least: float = surface(b.position.x, b.end.x, at.y, i) + b.size.y * 0.5 + 0.02
			p["at"][1] = snappedf(clampf(at.y, minf(least, most), most), 0.01)
			return
	var y: float = surface(b.position.x + 0.03, b.end.x - 0.03, at.y, i)
	p["at"][1] = snappedf(at.y + y - b.position.y, 0.001)


static func hangs(p: Dictionary) -> bool:
	return bool(Catalogue.find("pieces", str(p["kind"])).get("hang", false))


func _stand_person(i: int) -> void:
	var p: Dictionary = doc["people"][i]
	var b: Rect2 = CastlePlan.person_box(p)
	var at := Vector2(b.get_center().x, b.position.y)
	at.x = clampf(at.x, CastlePlan.FREE_FROM + 0.5, CastlePlan.FAR + 6.0)
	at.x = _tuck(at + Vector2(0.0, 0.3), b.size.x)
	var y: float = surface(at.x - b.size.x * 0.3, at.x + b.size.x * 0.3, at.y + b.size.y * 0.5)
	p["at"] = [snappedf(at.x, 0.01), snappedf(y, 0.001)]


## Between the walls of the room it is in, if it fits.
func _tuck(at: Vector2, w: float) -> float:
	var rooms: Array = doc["rooms"]
	for i: int in rooms.size():
		var b: Rect2 = CastlePlan.box(rooms[i])
		if at.y < b.position.y or at.y > b.end.y or at.x < b.position.x or at.x > b.end.x:
			continue
		var l: float = float(rooms[i]["thick"])
		var r: float = l
		for o: Dictionary in rooms:
			if CastlePlan.next_door(o, rooms[i]):
				if absf(CastlePlan.box(o).end.x - b.position.x) < NEAR:
					l = maxf(l, float(o["thick"]))
				if absf(CastlePlan.box(o).position.x - b.end.x) < NEAR:
					r = maxf(r, float(o["thick"]))
		var lo: float = b.position.x + (l + w) * 0.5 + 0.03
		var hi: float = b.end.x - (r + w) * 0.5 - 0.03
		return clampf(at.x, lo, hi) if lo < hi else b.get_center().x
	return at.x


## Let everything that hangs in the air come down, and everything that is
## stuck in the ground come up.
func settle() -> void:
	for again: int in 2:
		_settle_rooms()
		for where: String in ["pieces", "people"]:
			var order: Array = range((doc[where] as Array).size())
			order.sort_custom(
				func(a: int, b: int) -> bool:
					return float(doc[where][a]["at"][1]) < float(doc[where][b]["at"][1])
			)
			for i: int in order:
				if where == "pieces":
					_stand_piece(i)
				else:
					_stand_person(i)


func _settle_rooms() -> void:
	var rooms: Array = doc["rooms"]
	var all: Array[Array] = CastlePlan.rows(rooms)
	all.sort_custom(
		func(a: Array, b: Array) -> bool:
			return float(rooms[a[0]]["box"][1]) < float(rooms[b[0]]["box"][1])
	)
	for row: Array in all:
		var free: Array = []
		for i: int in rooms.size():
			if not i in row:
				free.append(i)
		var foot: float = -INF
		for i: int in row:
			foot = maxf(foot, _foot(rooms[i], CastlePlan.box(rooms[i]), free))
		var by: float = foot - float(rooms[row[0]]["box"][1])
		if absf(by) > 0.005:
			_shift(riders(row), Vector2(0.0, by))


# ------------------------------------------------------------------- pointing ---
## What is at a place, people first. `near` is a fingertip, in metres.
func pick(at: Vector2, near: float) -> Dictionary:
	for i: int in range((doc["people"] as Array).size() - 1, -1, -1):
		if CastlePlan.person_box(doc["people"][i]).grow(near * 0.4).has_point(at):
			return {"kind": "person", "i": i}
	var best: Dictionary = {}
	var least: float = near * 0.5
	for i: int in (doc["pieces"] as Array).size():
		var pts: PackedVector2Array = CastlePlan.outline(doc["pieces"][i])
		if Geometry2D.is_point_in_polygon(at, pts):
			return {"kind": "piece", "i": i}
		for k: int in pts.size():
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(
				at, pts[k], pts[(k + 1) % pts.size()]
			)
			if q.distance_to(at) < least:
				least = q.distance_to(at)
				best = {"kind": "piece", "i": i}
	if not best.is_empty():
		return best
	for i: int in (doc["rooms"] as Array).size():
		if CastlePlan.shell(doc["rooms"][i]).has_point(at):
			return {"kind": "room", "i": i}
	return {}


func pick_point(at: Vector2, near: float) -> Dictionary:
	var best: Dictionary = {}
	for i: int in (doc["ground"] as Array).size():
		var d: float = Units.vec2(doc["ground"][i]).distance_to(at)
		if d < near:
			near = d
			best = {"kind": "point", "i": i}
	return best


# --------------------------------------------------------------------- faults ---
## What is wrong with it: [{"text", "els": elements of the plan, "stop": it
## cannot be besieged like this}].
func faults() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var royals: int = 0
	for p: Dictionary in doc["people"]:
		if not Catalogue.find("people", str(p["who"])).has("kind"):
			royals += 1
	if royals == 0:
		out.append(
			{
				"text": I18n.tr_noop("There is nobody in it. Invite a relative."),
				"els": [],
				"stop": true
			}
		)
	var built: Dictionary = PlanBuilder.build(doc)
	var clash: Dictionary = clashes(built)
	if not clash.is_empty():
		out.append(
			{
				"text": I18n.tr_noop("Two things are in the same place. One of them will leave."),
				"els": clash.keys(),
				"stop": false
			}
		)
	var falling: Array = []
	var b := PlanBuilder.new(doc)
	for i: int in (doc["pieces"] as Array).size():
		var p: Dictionary = doc["pieces"][i]
		if (
			hangs(p)
			and not p.has("nailed")
			and b.hook_above(float(p["at"][0]), float(p["at"][1]), i).is_empty()
		):
			falling.append("piece:%d" % i)
	if not falling.is_empty():
		out.append(
			{
				"text": I18n.tr_noop("That is meant to hang from something."),
				"els": falling,
				"stop": false
			}
		)
	return out


## Elements that start inside each other: {el: depth}.
static func clashes(castle: Dictionary) -> Dictionary:
	var solid: Array[Dictionary] = []
	for p: Dictionary in castle["parts"]:
		var pts := PackedVector2Array()
		var spec: Dictionary = {
			"shape": p.get("shape", "rect"),
			"size": Units.vec2(p["size"]),
			"radius": float(p.get("radius", 0.5)),
		}
		if p.has("points"):
			var raw := PackedVector2Array()
			for q: Variant in p["points"]:
				raw.append(Units.vec2(q))
			spec["points"] = raw
		var turn: float = deg_to_rad(float(p.get("rot", 0.0)))
		for q: Vector2 in ShapeGeometry.polygon_for(spec):
			pts.append(Units.to_m(q).rotated(turn) + Units.vec2(p["pos"]))
		solid.append(
			{"el": p["el"], "pts": pts, "box": CastlePlan.bounds_of(pts), "fixed": p.has("static")}
		)
	for a: Dictionary in castle["actors"]:
		var w: float = float(a.get("width", 0.62))
		var at: Vector2 = Units.vec2(a["pos"])
		var h: float = float(a["height"])
		var pts := PackedVector2Array(
			[
				at + Vector2(-w * 0.5, 0.0),
				at + Vector2(w * 0.5, 0.0),
				at + Vector2(w * 0.5, h),
				at + Vector2(-w * 0.5, h)
			]
		)
		solid.append({"el": a["el"], "pts": pts, "box": CastlePlan.bounds_of(pts), "fixed": false})
	var out: Dictionary = {}
	for i: int in solid.size():
		for j: int in i:
			var p: Dictionary = solid[i]
			var q: Dictionary = solid[j]
			if p["el"] == q["el"] or p["fixed"] and q["fixed"]:
				continue
			if not (p["box"] as Rect2).intersects(q["box"]):
				continue
			var deep: float = overlap(p["pts"], q["pts"])
			if deep > 0.045:
				for el: String in [p["el"], q["el"]]:
					out[el] = maxf(deep, float(out.get(el, 0.0)))
	return out


## How deep two convex outlines are in each other; 0 if they are not.
static func overlap(p: PackedVector2Array, q: PackedVector2Array) -> float:
	var deep: float = INF
	for poly: PackedVector2Array in [p, q]:
		for i: int in poly.size():
			var n: Vector2 = (poly[(i + 1) % poly.size()] - poly[i]).orthogonal().normalized()
			if n == Vector2.ZERO:
				continue
			var a := Vector2(INF, -INF)
			var b := Vector2(INF, -INF)
			for v: Vector2 in p:
				a = Vector2(minf(a.x, v.dot(n)), maxf(a.y, v.dot(n)))
			for v: Vector2 in q:
				b = Vector2(minf(b.x, v.dot(n)), maxf(b.y, v.dot(n)))
			deep = minf(deep, minf(a.y - b.x, b.y - a.x))
			if deep <= 0.0:
				return 0.0
	return deep
