# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name CastleData
extends RefCounted
## A 2.0 castle file (docs/LEVEL_FORMAT.md, format 2): parts, links, rooms,
## actors and supplies. Pure data in metres, y up; no nodes.

const FORMAT: int = 2
const SHAPES: Array[String] = ["rect", "tri", "wedge", "circle", "poly", "sails"]
const LINKS: Array[String] = ["hang", "rope", "hinge", "axle"]

var errors: PackedStringArray = PackedStringArray()
var id: String = ""
var realm: String = ""
var name: String = ""
var hook: String = ""
## One line under the name on the title card.
var subtitle: String = ""
var grievance: PackedStringArray = PackedStringArray()
var verdict: String = ""
## Its weather (data/looks).
var look: String = "gloom"
var wind: float = 0.0
## A storm that breathes: {"period": s, "speed": m/s on top of `wind`, "calm":
## share of the period without it}. A shot keeps the wind it was let go in.
var gusts: Dictionary = {}
## What the cold does here (sim/winter.gd); empty everywhere else.
var winter: Dictionary = {}
## What the fen does here (sim/marsh.gd); empty everywhere else.
var marsh: Dictionary = {}
## What people with a trade do here (sim/cinder.gd); empty everywhere else.
var cinder: Dictionary = {}
## What the top of the world does here (sim/heights.gd); empty elsewhere.
var heights: Dictionary = {}
var trebuchet: Vector2 = Vector2.ZERO
var ground: PackedVector2Array = PackedVector2Array()
var water: Array[Dictionary] = []
var parts: Array[Dictionary] = []
var links: Array[Dictionary] = []
var actors: Array[Dictionary] = []
var rooms: Array[Dictionary] = []
var dressing: Array[Dictionary] = []
## ammo id -> count; -1 = as many as you like.
var supply: Dictionary = {}
var par: Dictionary = {"gold": 3, "silver": 5, "bronze": 8}
## Extra rounds the solver spends on every contact: arches, balances and
## tall thin walls want some.
var firm: int = 0
## Stones each mason lays between two shots.
var masons_lay: int = 0
## What the hook is about, for whoever plays the castle to measure its par:
## {part | link, ammo}.
var tells: Array[Dictionary] = []
## Everything worth seeing: parts and actors.
var bounds: Rect2 = Rect2()


static func load_file(path: String) -> CastleData:
	var parsed: Variant = null
	if FileAccess.file_exists(path):
		parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not parsed is Dictionary:
		var c := CastleData.new()
		c.errors.append("cannot read castle %s" % path)
		return c
	return parse(parsed)


func is_valid() -> bool:
	return errors.is_empty()


static func parse(d: Dictionary) -> CastleData:
	var c := CastleData.new()
	if int(d.get("format", 0)) != FORMAT:
		c.errors.append("format must be %d" % FORMAT)
		return c
	c.id = str(d.get("id", ""))
	c.realm = str(d.get("realm", ""))
	c.name = str(d.get("name", ""))
	c.hook = str(d.get("hook", ""))
	c.subtitle = str(d.get("subtitle", ""))
	c.verdict = str(d.get("verdict", ""))
	c.look = str(d.get("look", c.look))
	c.wind = float(d.get("wind", 0.0))
	var g: Variant = d.get("gusts", {})
	c.gusts = g if g is Dictionary else {}
	var w: Variant = d.get("winter", {})
	c.winter = w if w is Dictionary else {}
	var m: Variant = d.get("marsh", {})
	c.marsh = m if m is Dictionary else {}
	var trade: Variant = d.get("cinder", {})
	c.cinder = trade if trade is Dictionary else {}
	var up: Variant = d.get("heights", {})
	c.heights = up if up is Dictionary else {}
	c.firm = int(d.get("firm", 0))
	c.masons_lay = int(d.get("masons_lay", 0))
	c.trebuchet = Units.vec2(d.get("trebuchet"), Vector2.ZERO)
	for s: Variant in _list(d.get("grievance")):
		c.grievance.append(str(s))
	for p: Variant in _list(d.get("ground")):
		c.ground.append(Units.vec2(p))
	for pool: Variant in _list(d.get("water")):
		var x: Vector2 = Units.vec2((pool as Dictionary).get("x"))
		(
			c
			. water
			. append(
				{
					"x0": x.x,
					"x1": x.y,
					"y": float((pool as Dictionary).get("y", 0.0)),
					"bottom": float((pool as Dictionary).get("bottom", -2.0)),
					"kind": str((pool as Dictionary).get("kind", "water")),
				}
			)
		)
	for r: Variant in _list(d.get("rooms")):
		c.rooms.append(r)
	for t: Variant in _list(d.get("tells")):
		c.tells.append(t)
	for r: Variant in _list(d.get("dressing")):
		c.dressing.append(r)
	c.supply = d.get("supply", {"boulder": -1})
	c.par = d.get("par", c.par)
	var names: Dictionary = {}
	for p: Variant in _list(d.get("parts")):
		c._add_part(p, names)
	for a: Variant in _list(d.get("actors")):
		c._add_actor(a, names)
	for l: Variant in _list(d.get("links")):
		c._add_link(l, names)
	if c.ground.size() < 2:
		c.errors.append("ground needs at least two points")
	if c.actors.filter(func(a: Dictionary) -> bool: return a["kind"] == "royal").is_empty():
		c.errors.append("a castle needs at least one royal")
	return c


static func _list(v: Variant) -> Array:
	return v if v is Array else []


func _add_part(raw: Dictionary, names: Dictionary) -> void:
	var p: Dictionary = raw.duplicate()
	p["shape"] = str(raw.get("shape", "rect"))
	if not p["shape"] in SHAPES:
		errors.append("part %d: unknown shape '%s'" % [parts.size(), p["shape"]])
	p["material"] = str(raw.get("material", "stone"))
	p["pos"] = Units.vec2(raw.get("pos"))
	p["size"] = Units.vec2(raw.get("size"), Vector2.ONE)
	p["rot"] = float(raw.get("rot", 0.0))
	if raw.has("points"):
		var pts := PackedVector2Array()
		for q: Variant in _list(raw["points"]):
			pts.append(Units.vec2(q))
		p["points"] = pts
	var pid: String = str(raw.get("id", ""))
	if not pid.is_empty():
		if names.has(pid):
			errors.append("duplicate part id '%s'" % pid)
		names[pid] = true
	var half: Vector2 = p["size"] * 0.5
	if p["shape"] == "circle":
		half = Vector2.ONE * float(raw.get("radius", 0.5))
		p["size"] = half * 2.0
	var r := Rect2((p["pos"] as Vector2) - half, half * 2.0)
	bounds = r if parts.is_empty() else bounds.merge(r)
	parts.append(p)


func _add_link(raw: Dictionary, names: Dictionary) -> void:
	var l: Dictionary = raw.duplicate()
	l["type"] = str(raw.get("type", "hang"))
	if not l["type"] in LINKS:
		errors.append("link %d: unknown type '%s'" % [links.size(), l["type"]])
	for end: String in ["a", "b"]:
		var n: String = str(raw.get(end, ""))
		if (end == "b" or not n.is_empty()) and not names.has(n):
			errors.append("link %d: no part '%s'" % [links.size(), n])
	l["at_a"] = Units.vec2(raw.get("at_a"))
	l["at_b"] = Units.vec2(raw.get("at_b"), l["at_a"])
	links.append(l)


func _add_actor(raw: Dictionary, names: Dictionary) -> void:
	var a: Dictionary = raw.duplicate()
	a["kind"] = str(raw.get("kind", "royal"))
	if raw.has("id"):
		names[str(raw["id"])] = true
	a["pos"] = Units.vec2(raw.get("pos"))
	var hs: Array[Dictionary] = []
	for h: Variant in _list(raw.get("hideouts")):
		var hd: Dictionary = (h as Dictionary).duplicate()
		hd["pos"] = Units.vec2(hd.get("pos"))
		var f: String = str(hd.get("floor", ""))
		if not f.is_empty() and not names.has(f):
			errors.append("actor '%s': no floor '%s'" % [a.get("name", ""), f])
		hs.append(hd)
	a["hideouts"] = hs
	if not hs.is_empty():
		a["pos"] = hs[0]["pos"]
	bounds = bounds.expand((a["pos"] as Vector2) + Vector2(0.0, 1.8))
	actors.append(a)


## How hard the storm is blowing at a tick, 0-1.
func gust_at(tick: float) -> float:
	if gusts.is_empty():
		return 0.0
	var t: float = fposmod(tick / Units.TICKS_PER_SECOND / float(gusts["period"]), 1.0)
	var calm: float = float(gusts.get("calm", 0.5))
	if t < calm:
		return 0.0
	# Up in a fifth of what is left, down in another, steady in between.
	var u: float = (t - calm) / (1.0 - calm)
	return smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.8, 1.0, u))


func has_gusts() -> bool:
	return not gusts.is_empty()


## Which way the air is going, for sand and flags: -1 towards the trebuchet.
func gust_heading() -> float:
	var way: float = wind + float(gusts.get("speed", 0.0))
	return -1.0 if way < 0.0 else 1.0


## Metres a second at a tick; positive blows away from the trebuchet.
func wind_at(tick: float) -> float:
	return wind + gust_at(tick) * float(gusts.get("speed", 0.0))


func royals() -> int:
	var n: int = 0
	for a: Dictionary in actors:
		if a["kind"] == "royal":
			n += 1
	return n


## Ground height at `x`.
func ground_y(x: float) -> float:
	for i: int in ground.size() - 1:
		var p: Vector2 = ground[i]
		var q: Vector2 = ground[i + 1]
		if x >= p.x and x <= q.x and q.x > p.x:
			return lerpf(p.y, q.y, (x - p.x) / (q.x - p.x))
	return ground[-1].y if x > ground[-1].x else ground[0].y


## Height of the water a pool holds, `k` of the way through a flood.
static func flood_level(from: float, to: float, k: float) -> float:
	var t: float = clampf(k, 0.0, 1.0)
	return lerpf(from, to, 1.0 - (1.0 - t) * (1.0 - t))
