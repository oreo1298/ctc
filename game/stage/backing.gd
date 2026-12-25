# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Backing
extends Node3D
## The far walls of the rooms, with their doors, windows, torches and
## banners. Built in small patches that each lean on the nearest real part:
## when that goes, the patch comes down too. Nothing here can be hit.

## Emitted when a patch lands, for dust: (position, size).
signal landed(at: Vector3, size: float)

const Z: float = -1.12
const THICK: float = 0.32
const PATCH: float = 0.8
const G: float = 9.8
## Rooms with timber on the wall instead of stone.
const BOARDED: Array[String] = ["granary", "outhouse", "cabin", "stand"]
## look: [plaster from this far up, its colour]
const PLASTER: Dictionary = {
	"hall": [0.24, Color(0.93, 0.83, 0.66)],
	"bedchamber": [0.24, Color(0.78, 0.86, 0.8)],
	"cottage": [0.16, Color(1.05, 0.98, 0.84)],
	"counting": [0.42, Color(0.86, 0.72, 0.6)],
	"ledger": [0.1, Color(0.9, 0.9, 0.86)],
	"tiled": [0.0, Color(0.98, 0.92, 0.82)],
	"throne": [0.0, Color(0.9, 0.74, 0.62)],
	"study": [0.0, Color(0.9, 0.9, 0.84)],
	"bazaar": [0.3, Color(1.0, 0.9, 0.76)],
	"gallery": [0.3, Color(0.66, 0.74, 0.76)],
}
## Nothing leans on these.
const LOOSE: Array[String] = [
	"cask",
	"cask_wine",
	"crate",
	"table",
	"bed",
	"bench",
	"bell",
	"chandelier",
	"wardrobe",
	"rack",
	"bathtub",
	"drawbridge",
	"sails",
	"scale_beam",
	"scale_pan",
	"crane",
	"counterweight",
	"pole",
	"clock_door",
	"tray",
	"clockwork",
	"pendulum",
	"balloon",
	"nest",
	"nest_rim",
	"pipe",
	"funnel",
	"drum"
]
const GLASS: Array[Color] = [
	Color(0.4, 0.03, 0.03), Color(0.03, 0.08, 0.38), Color(0.56, 0.33, 0.05), Color(0.04, 0.22, 0.1)
]
## Who furnishes the houses of a realm, unless a room says otherwise.
const DRESSED: Dictionary = {
	"frost": "lodge", "fog": "parlour", "tempest": "garret", "embers": "works"
}
const TIMBERED: Array[String] = ["hall", "bedchamber", "cottage", "counting", "ledger"]


class Patch:
	var node: MeshInstance3D
	var host: int = -1
	var home: Vector3
	var loose: bool = false
	var wait: float = 0.0
	var vel: Vector3
	var spin: Vector3
	var rest: float = -1.0
	## The floor it stands on, if the room moves house along with it.
	var raft: int = -1
	var built: Transform3D


var patches: Array[Patch] = []
var doors: Dictionary[int, Node3D] = {}

var tier: StageLight.Tier
## Room being built: what decides which of the possible things hang there,
## and whether anybody has lit a lamp.
var turn: int = 0
var unlit: bool = false
## Height of the field that people are thrown into.
var field_y: float = Diorama.MEADOW

var _castle: CastleData
var _by_host: Dictionary[int, Array] = {}
var _rng := RandomNumberGenerator.new()
var _falling: int = 0
var _lights: Array[OmniLight3D] = []
## A room in a leaning tower leans with it.
var _tilt: Transform3D = Transform3D.IDENTITY
## Room being built: the part that carries it.
var _raft: PartView
## Part a piece of wall leans on -> the raft both of them ride on.
var _raft_of: Dictionary[int, int] = {}
## The wall of this room is the inside of a dragon.
var _tin: bool = false
var _rafts: Dictionary[int, PartView] = {}
var _ridden: Dictionary[int, Transform3D] = {}


func setup(data: CastleData, parts: Dictionary[int, Node3D], on: StageLight.Tier) -> void:
	_castle = data
	field_y = Diorama.field(data)
	tier = on
	_rng.seed = hash(data.id + "rooms")
	for r: Dictionary in data.rooms:
		_room(r, parts)
	if data.cinder.has("dragon"):
		Workrooms.wings(self, parts)
	for p: Patch in patches:
		_by_host.get_or_add(p.host, []).append(p)


func castle_id() -> String:
	return _castle.id


# ----------------------------------------------------------------- walls ---
func _room(r: Dictionary, parts: Dictionary[int, Node3D]) -> void:
	var q: Array = r["rect"]
	var box := Rect2(float(q[0]), float(q[1]), float(q[2]) - float(q[0]), float(q[3]) - float(q[1]))
	# Tuck in behind the walls and floors around it.
	box = box.grow_individual(0.25, 0.1, 0.25, 0.12)
	var look: String = str(r.get("look", "hall"))
	if look == "bedroom":
		look = "bedchamber"
	_tin = str(r.get("wall", "")) == "tin"
	turn = absi(int(r["turn"]) if r.has("turn") else hash(str(box)))
	unlit = bool(r.get("dark", false))
	_tilt = Transform3D.IDENTITY
	_raft = null
	if r.has("on"):
		for v: Node3D in parts.values():
			if v is PartView and str((v as PartView).spec.get("id", "")) == str(r["on"]):
				_raft = v as PartView
				_rafts[_raft.eid] = _raft
				_ridden[_raft.eid] = Transform3D.IDENTITY
	if r.has("lean"):
		var pivot := Vector3(float(r["lean"][0]), float(r["lean"][1]), 0.0)
		_tilt = Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(float(r["lean"][2]))), pivot)
		_tilt = _tilt * Transform3D(Basis.IDENTITY, -pivot)
	var holes: Array[Rect2] = []
	for x: Variant in r.get("windows", []):
		var h: float = minf(1.5, box.size.y * 0.42)
		var w: float = 0.78 if box.size.x > 2.4 else 0.5
		var sill: float = 0.42
		if look == "nave":
			h = 4.6
			w = 1.3
			sill = 0.4
		holes.append(Rect2(float(x) - w * 0.5, box.position.y + box.size.y * sill, w, h))
	var door_x: float = float(r.get("door", INF))
	if is_finite(door_x):
		holes.append(Rect2(door_x - 0.48, box.position.y + 0.1, 0.96, 1.95))
	var framed: int = holes.size()
	if look == "conservatory":
		Workrooms.glazing(self, box, parts)
		Workrooms.furnish(self, box, look, holes, parts)
		return
	if look == "stand":
		# Open to the view, down to where people lean.
		holes.append(Rect2(box.position.x - 1.0, box.position.y + 1.05, box.size.x + 2.0, 99.0))
	var nx: int = maxi(1, roundi(box.size.x / PATCH))
	var ny: int = maxi(1, roundi(box.size.y / PATCH))
	var stones: Array[Dictionary] = (
		_planks(box.size, look in ["outhouse", "stand"])
		if look in BOARDED
		else Forge._stones(
			box.size.x,
			box.size.y,
			"rubble" if look in ["cellar", "brewhouse", "rough", "cistern", "powder_works"] else "",
			int(r["turn"]) if r.has("turn") else hash(str(q))
		)
	)
	var bins: Dictionary[int, Array] = {}
	var c: Vector2 = box.get_center()
	for st: Dictionary in stones:
		var mid := Vector2.ZERO
		for p: Vector2 in st["poly"]:
			mid += p * 0.25
		var ix: int = clampi(int((mid.x / box.size.x + 0.5) * nx), 0, nx - 1)
		var iy: int = clampi(int((mid.y / box.size.y + 0.5) * ny), 0, ny - 1)
		bins.get_or_add(iy * nx + ix, []).append(st)
	for key: int in bins:
		var at := Vector2(
			box.position.x + (key % nx + 0.5) * box.size.x / nx,
			box.position.y + (key / nx + 0.5) * box.size.y / ny
		)
		var b := Bundle.new()
		b.rng.seed = hash(key)
		if look not in BOARDED or look == "cabin":
			# Mortar, so that daylight stays outside.
			var cell := Vector2(box.size.x / nx, box.size.y / ny) * 0.5
			for piece: PackedVector2Array in _minus(
				MeshKit.rect(-cell.x, -cell.y, cell.x, cell.y), at, holes
			):
				var here := PackedVector2Array()
				for p: Vector2 in piece:
					here.append(p - at)
				if look == "cabin":
					# Moss, stuffed in with a stick.
					b.on("thatch", Color(0.24, 0.25, 0.2), 0.0).slab(here, -0.15, -0.04, 0.0, false)
				elif look == "ice":
					b.on("packed", Color(0.8, 0.86, 0.9), 0.0).slab(
						here, -THICK * 0.8, -0.03, 0.0, false
					)
				else:
					b.on("plaster", Color(0.36, 0.34, 0.31), 0.0).slab(
						here, -THICK * 0.8, -0.05, 0.0, false
					)
		for st: Dictionary in bins[key]:
			for piece: PackedVector2Array in _minus(st["poly"], c, holes):
				var here := PackedVector2Array()
				for p: Vector2 in piece:
					here.append(p - at)
				_wall_piece(b, st, here, look, (at.y - box.position.y) / box.size.y)
		if not b.kits.is_empty():
			_patch(b, Vector3(at.x, at.y, Z), parts)
	for h: Rect2 in holes.slice(0, framed):
		var is_door: bool = is_finite(door_x) and absf(h.get_center().x - door_x) < 0.01
		_surround(h, is_door, parts, {"ice": "glacier", "cabin": "oak"}.get(look, "stone"))
		if is_door:
			_door(h)
		elif look == "nave":
			_stained_glass(h, parts)
	_fittings(r, box, look, holes, parts)


func _wall_piece(
	b: Bundle, st: Dictionary, poly: PackedVector2Array, look: String, up: float
) -> void:
	var surface: String = "stone"
	var tint: Color = st["tint"]
	var out: float = float(st["out"]) * 0.5
	if _tin:
		Workrooms.tin_piece(b, st, poly)
		return
	if look == "cabin":
		# Whole trunks, as they came, with the bark off.
		var trunk: MeshKit = b.on("wood", tint * Color(0.74, 0.8, 0.88), 0.03)
		trunk.uv_shift = st["uv"]
		trunk.slab(poly, -0.16, 0.06 + out, 0.085, false)
		return
	if look in BOARDED:
		var w: MeshKit = b.on("oak", tint * 0.94, 0.02)
		w.uv_shift = st["uv"]
		w.turn_uv = look in ["outhouse", "stand"]
		w.slab(poly, -0.1, out, 0.01, false)
		return
	match look:
		"cellar", "brewhouse", "powder_works":
			surface = "rubble"
			tint = tint * 0.82
		"cistern":
			# Damp up to here.
			surface = "rubble"
			tint = tint * (Color(0.5, 0.58, 0.55) if up < 0.45 else Color(0.8, 0.8, 0.76))
		"ice":
			surface = "glacier"
			tint = tint * 0.96
		"rough":
			# Not pointed yet. Nor will it be this year.
			surface = "rubble"
			tint = tint * 1.08
			out = float(st["out"]) * 1.6
		"passage":
			tint = tint * 0.8
		"nave":
			tint = tint * 1.04
		_:
			tint = tint * 0.92
	if Data.look_id == "embers" and look in Workrooms.BRICK:
		surface = "brick"
		# Soot gathers under a ceiling, and so does everything else.
		var black: float = 0.32 if look == "burnt" else 0.8
		tint = Color(0.95, 0.88, 0.82) * lerpf(1.0, 0.62, up) * black
		out *= 0.3
	if PLASTER.has(look) and up > float(PLASTER[look][0]):
		surface = "plaster"
		tint = PLASTER[look][1]
		out = 0.0
		poly = MeshKit.inset(poly, -0.02)
	elif look == "counting":
		surface = "wood"
	var k: MeshKit = b.on(surface, tint, 0.02)
	if surface != "plaster":
		k.uv_shift = st["uv"]
	else:
		k.uv_shift = Vector2.ZERO
	k.slab(poly, -THICK, out, 0.03 if surface != "plaster" else 0.004, false)


## Boards, laid like stones so that they fall like stones.
func _planks(size: Vector2, upright: bool) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var across: float = size.x if upright else size.y
	var along: float = size.y if upright else size.x
	var n: int = maxi(1, roundi(across / 0.23))
	for k: int in n:
		var a: float = lerpf(-across * 0.5, across * 0.5, k / float(n)) + 0.004
		var b: float = lerpf(-across * 0.5, across * 0.5, (k + 1) / float(n)) - 0.004
		var t: float = -along * 0.5
		while t < along * 0.5 - 0.02:
			var u: float = minf(along * 0.5, t + _rng.randf_range(0.9, 1.7))
			if along * 0.5 - u < 0.4:
				u = along * 0.5
			var v: float = _rng.randf_range(0.8, 1.12)
			(
				out
				. append(
					{
						"poly":
						(
							MeshKit.rect(a, t + 0.003, b, u - 0.003)
							if upright
							else MeshKit.rect(t + 0.003, a, u - 0.003, b)
						),
						"tint": Color(v, v * 0.98, v * 0.95),
						"out": _rng.randf_range(-0.015, 0.02),
						"rnd": _rng.randf(),
						"uv": Vector2(_rng.randf() * 9.0, _rng.randf() * 9.0),
					}
				)
			)
			t = u
	return out


## A convex stone minus rectangular openings: up to four pieces per opening.
func _minus(
	poly: PackedVector2Array, offset: Vector2, holes: Array[Rect2]
) -> Array[PackedVector2Array]:
	var moved := PackedVector2Array()
	for p: Vector2 in poly:
		moved.append(p + offset)
	var out: Array[PackedVector2Array] = [moved]
	for h: Rect2 in holes:
		var next: Array[PackedVector2Array] = []
		for q: PackedVector2Array in out:
			if (
				MeshKit
				. clip(q, MeshKit.rect(h.position.x, h.position.y, h.end.x, h.end.y))
				. is_empty()
			):
				next.append(q)
				continue
			for side: PackedVector2Array in [
				MeshKit.rect(-1e3, -1e3, h.position.x, 1e3),
				MeshKit.rect(h.end.x, -1e3, 1e3, 1e3),
				MeshKit.rect(h.position.x, -1e3, h.end.x, h.position.y),
				MeshKit.rect(h.position.x, h.end.y, h.end.x, 1e3)
			]:
				var cut: PackedVector2Array = MeshKit.clip(q, side)
				if cut.size() >= 3 and MeshKit.area(cut) > 0.002:
					next.append(cut)
		out = next
	return out


## Round-arched dressed stone around an opening.
func _surround(
	h: Rect2, is_door: bool, parts: Dictionary[int, Node3D], of: String = "stone"
) -> void:
	var b := Bundle.new()
	b.rng.seed = hash(str(h))
	var c: Vector2 = h.get_center()
	var r: float = h.size.x * 0.5
	var spring: float = h.size.y * 0.5 - r
	var frame: float = 0.15
	var n: int = 7
	for k: int in n:
		var a0: float = PI * k / n
		var a1: float = PI * (k + 1) / n
		var m: float = (a0 + a1) * 0.5
		var o: float = r + (0.26 if k == n / 2 else 0.19)
		var poly := PackedVector2Array(
			[
				Vector2(cos(a0), sin(a0)) * (r - 0.02) + Vector2(0, spring),
				Vector2(cos(a0), sin(a0)) * o * 1.05 + Vector2(0, spring),
				Vector2(cos(m), sin(m)) * o * 1.08 + Vector2(0, spring),
				Vector2(cos(a1), sin(a1)) * o * 1.05 + Vector2(0, spring),
				Vector2(cos(a1), sin(a1)) * (r - 0.02) + Vector2(0, spring),
			]
		)
		b.on(of, Color(1.06, 1.04, 1.0), 0.1).slab(poly, -THICK, 0.09, 0.03)
	for sx: float in [-1.0, 1.0]:
		var y: float = -h.size.y * 0.5
		while y < spring - 0.05:
			var hh: float = minf(0.36, spring - y)
			var x0: float = sx * (r - 0.02)
			var x1: float = sx * (r + frame + (0.06 if int(y * 10.0) % 2 == 0 else 0.0))
			b.on(of, Color(1.06, 1.04, 1.0), 0.1).box(
				Vector3(minf(x0, x1), y + 0.008, -THICK),
				Vector3(maxf(x0, x1), y + hh - 0.008, 0.08),
				0.025
			)
			y += hh
	if not is_door:
		b.on(of).box(
			Vector3(-r - 0.2, -h.size.y * 0.5 - 0.1, -THICK),
			Vector3(r + 0.2, -h.size.y * 0.5 + 0.02, 0.16),
			0.03
		)
		if Data.look_id == "dust":
			_lattice(b, h)
			_patch(b, Vector3(c.x, c.y, Z), parts)
			return
		b.on("iron").box(
			Vector3(-0.018, -h.size.y * 0.5, -0.2),
			Vector3(0.018, h.size.y * 0.5, -0.165),
			0.008,
			true
		)
		for y: float in [-0.28, 0.12]:
			b.on("iron").box(
				Vector3(-r, y - 0.015, -0.2), Vector3(r, y + 0.015, -0.17), 0.008, true
			)
	_patch(b, Vector3(c.x, c.y, Z), parts)


## Turned wood in place of glass: lets the breeze in and the relatives out of
## sight.
func _lattice(b: Bundle, h: Rect2) -> void:
	var w: float = h.size.x * 0.5
	var step: float = 0.13
	for way: float in [-1.0, 1.0]:
		var d := Vector2(1.0, way).normalized()
		var n := Vector2(-d.y, d.x)
		for k: int in range(-14, 15):
			var line: Vector2 = n * step * k
			var hit := Vector2(INF, -INF)
			for i: int in 41:
				var p: Vector2 = line + d * lerpf(-1.4, 1.4, i / 40.0)
				var arch: float = h.size.y * 0.5 - w + sqrt(maxf(0.0, w * w - p.x * p.x))
				if absf(p.x) < w and p.y > -h.size.y * 0.5 and p.y < arch:
					var t: float = lerpf(-1.4, 1.4, i / 40.0)
					hit = Vector2(minf(hit.x, t), maxf(hit.y, t))
			if hit.y - hit.x < 0.08:
				continue
			var a: Vector2 = line + d * hit.x
			var c: Vector2 = line + d * hit.y
			var z: float = -0.19 + 0.012 * way
			b.on("oak", Color(0.7, 0.55, 0.45), 0.08).tube(
				PackedVector3Array([Vector3(a.x, a.y, z), Vector3(c.x, c.y, z)]), 0.013, 5
			)


func _door(h: Rect2) -> void:
	# A stair beyond.
	var dark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = h.size + Vector2(0.3, 0.3)
	dark.mesh = quad
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/passage.gdshader")
	dark.material_override = m
	dark.transform = (
		_tilt
		* Transform3D(Basis.IDENTITY, Vector3(h.get_center().x, h.get_center().y, Z - THICK - 0.02))
	)
	add_child(dark)
	var hinge := Node3D.new()
	hinge.transform = (
		_tilt * Transform3D(Basis.IDENTITY, Vector3(h.position.x, h.position.y, Z - 0.06))
	)
	add_child(hinge)
	var b := Bundle.new()
	b.rng.seed = 3
	var w: float = h.size.x
	var rad: float = w * 0.5
	var spring: float = h.size.y - rad
	for k: int in 5:
		var x0: float = w * k / 5.0
		var x1: float = w * (k + 1) / 5.0
		var y0: float = spring + sqrt(maxf(0.0, rad * rad - pow(x0 - rad, 2.0)))
		var y1: float = spring + sqrt(maxf(0.0, rad * rad - pow(x1 - rad, 2.0)))
		var plank: MeshKit = b.on("oak", Color(1.25, 1.1, 1.0), 0.14)
		plank.turn_uv = true
		plank.slab(
			PackedVector2Array(
				[
					Vector2(x0 + 0.006, 0.02),
					Vector2(x1 - 0.006, 0.02),
					Vector2(x1 - 0.006, y1),
					Vector2(x0 + 0.006, y0)
				]
			),
			-0.05,
			0.02,
			0.014,
			true
		)
	for y: float in [0.32, spring - 0.05]:
		b.on("iron").box(Vector3(0.0, y - 0.05, 0.015), Vector3(w * 0.86, y + 0.05, 0.035), 0.01)
		for k: int in 4:
			b.on("iron").lump(Vector3(0.1 + k * 0.2, y, 0.036), Vector3.ONE * 0.024, 6)
	b.on("iron").lump(Vector3(w * 0.84, spring * 0.52, 0.05), Vector3.ONE * 0.045, 8)
	hinge.add_child(b.instance())
	doors[roundi(h.get_center().x * 100.0) * 1000 + roundi(h.position.y * 10.0)] = hinge


## The door whose foot is nearest to (x, y), or null.
func door_near(x: float, y: float) -> Node3D:
	var best: Node3D = null
	var d: float = 1.2
	for k: int in doors:
		var n: Node3D = doors[k]
		var e: float = Vector2(n.position.x + 0.48, n.position.y).distance_to(Vector2(x, y))
		if e < d:
			d = e
			best = n
	return best


# -------------------------------------------------------------- fittings ---
func _fittings(
	r: Dictionary, box: Rect2, look: String, holes: Array[Rect2], parts: Dictionary[int, Node3D]
) -> void:
	for x: Variant in r.get("torch", []):
		var at := Vector3(float(x), box.position.y + minf(2.0, box.size.y * 0.66), Z)
		var b := Bundle.new()
		b.on("iron").box(Vector3(-0.04, -0.14, 0.0), Vector3(0.04, 0.1, 0.05), 0.012)
		b.on("iron").tube(
			PackedVector3Array(
				[Vector3(0, -0.06, 0.03), Vector3(0, -0.05, 0.16), Vector3(0, 0.03, 0.2)]
			),
			0.018
		)
		b.on("iron").lathe(
			PackedVector2Array([Vector2(0.03, 0.0), Vector2(0.07, 0.08), Vector2(0.06, 0.08)]),
			Vector3(0, 0.02, 0.2),
			9
		)
		b.on("oak").lathe(
			PackedVector2Array([Vector2(0.03, -0.2), Vector2(0.045, 0.12), Vector2(0.0, 0.13)]),
			Vector3(0, 0.02, 0.2),
			8
		)
		Props.flame(b, Vector3(0, 0.12, 0.2), 2.6)
		var p: Patch = _patch(b, at, parts)
		_glow(p.node, Vector3(0, 0.3, 0.45), 1.6, 3.6)
	if r.has("hearth"):
		_hearth(float(r["hearth"]), box, parts)
	for x: Variant in r.get("banners", []):
		_banner(Vector3(float(x), box.end.y - 0.5, Z + 0.06), minf(2.6, box.size.y * 0.55), parts)
	if look in TIMBERED:
		_half_timber(box, r, parts)
	if look in ["store", "cellar", "brewhouse", "ledger"] and box.size.x > 1.9:
		var x: float = box.get_center().x + (1.6 if look == "cellar" else 0.5)
		if look == "ledger" and not (r.get("windows", []) as Array).is_empty():
			x = box.position.x + 0.85
		var way: float = float(r.get("door", INF))
		if absf(x - way) < 1.1:
			# Not across the doorway.
			x = way + (1.15 if box.end.x - way > way - box.position.x else -1.15)
		if x > box.position.x + 0.45 and x < box.end.x - 0.45:
			_shelf(Vector3(x, box.position.y + 1.55, Z), look == "ledger", parts)
	if r.has("portrait"):
		var hung: Rect2 = Lodge.sitter(self, r["portrait"], box, parts)
		holes = holes.duplicate()
		holes.append(hung)
	match str(r.get("dress", DRESSED.get(Data.look_id, "decor"))):
		"lodge":
			Lodge.furnish(self, r, box, look, holes, parts)
		"parlour":
			Parlour.furnish(self, r, box, look, holes, parts)
		"garret":
			# Up there they have quilts.
			var room: String = "bedroom" if look == "bedchamber" else look
			Garret.furnish(self, r, box, room, holes, parts)
		"works":
			Workrooms.furnish(self, box, look, holes, parts)
		"decor":
			if look in Decor.ROOMS:
				Decor.furnish(self, r, box, look, holes, parts)
	if look == "cottage" or look == "brewhouse":
		_hang(box, look == "brewhouse", parts)
	if look == "outhouse":
		_moon(Vector3(box.get_center().x, box.end.y - 0.62, Z), parts)


func _half_timber(box: Rect2, r: Dictionary, parts: Dictionary[int, Node3D]) -> void:
	var y: float = box.position.y + box.size.y * 0.26
	var n: int = maxi(1, roundi(box.size.x / 1.7))
	for k: int in n:
		var x0: float = lerpf(box.position.x, box.end.x, k / float(n))
		var x1: float = lerpf(box.position.x, box.end.x, (k + 1) / float(n))
		var door_x: float = float(r.get("door", INF))
		if (
			absf((x0 + x1) * 0.5 - door_x) > 0.9
			and absf(x0 - door_x) > 0.55
			and absf(x1 - door_x) > 0.55
		):
			var b := Bundle.new()
			b.rng.seed = k
			b.on("oak").box(
				Vector3(x0 - x1, -0.2, 0.0) * 0.5 + Vector3(0, 0.1, 0),
				Vector3(x1 - x0, 0.2, 0.0) * 0.5 + Vector3(0, 0, 0.07),
				0.02
			)
			_patch(b, Vector3((x0 + x1) * 0.5, y, Z), parts)
		if k > 0 and absf(x0 - door_x) > 0.75:
			var clear: bool = true
			for wx: Variant in r.get("windows", []):
				clear = clear and absf(float(wx) - x0) > 0.6
			if clear:
				var p := Bundle.new()
				p.rng.seed = k + 50
				var h: float = box.end.y - y
				var post: MeshKit = p.on("oak")
				post.turn_uv = true
				post.box(Vector3(-0.09, -h * 0.5, 0.0), Vector3(0.09, h * 0.5, 0.06), 0.02)
				_patch(p, Vector3(x0, y + h * 0.5, Z), parts)


func _hearth(x: float, box: Rect2, parts: Dictionary[int, Node3D]) -> void:
	var b := Bundle.new()
	b.rng.seed = 9
	for sx: float in [-1.0, 1.0]:
		for k: int in 3:
			b.on("stone", Color.WHITE, 0.12).box(
				Vector3(sx * 0.62 - 0.17, 0.42 * k, 0.0),
				Vector3(sx * 0.62 + 0.17, 0.42 * (k + 1) - 0.015, 0.36),
				0.035
			)
	b.on("stone", Color(1.05, 1.03, 1.0)).box(
		Vector3(-0.92, 1.26, 0.0), Vector3(0.92, 1.45, 0.46), 0.04
	)
	b.on("stone", Color(0.95, 0.94, 0.92)).slab(
		PackedVector2Array(
			[Vector2(-0.75, 1.45), Vector2(0.75, 1.45), Vector2(0.42, 2.7), Vector2(-0.42, 2.7)]
		),
		0.0,
		0.3,
		0.05
	)
	b.on("cinder").box(Vector3(-0.46, 0.0, 0.01), Vector3(0.46, 1.26, 0.03), 0.004)
	for k: int in 3:
		(
			b
			. place(
				"bark",
				Transform3D(
					Basis(Vector3.UP, k * 1.1 - 0.9) * Basis(Vector3(0, 0, 1), PI * 0.5 + 0.1 * k),
					Vector3(0.0, 0.1 + 0.07 * k, 0.17)
				)
			)
			. lathe(
				PackedVector2Array(
					[
						Vector2(0.0, -0.32),
						Vector2(0.06, -0.32),
						Vector2(0.055, 0.32),
						Vector2(0.0, 0.32)
					]
				),
				Vector3.ZERO,
				7
			)
		)
	b.move(Transform3D.IDENTITY)
	for k: int in 5:
		Props.flame(
			b, Vector3(-0.24 + k * 0.12, 0.17, 0.17 + 0.03 * (k % 2)), [3.0, 4.2, 5.2, 4.0, 3.2][k]
		)
	# The shield over the fire.
	b.on("linen", Props.CRIMSON).slab(
		PackedVector2Array(
			[
				Vector2(-0.3, 2.35),
				Vector2(-0.28, 1.95),
				Vector2(0.0, 1.66),
				Vector2(0.28, 1.95),
				Vector2(0.3, 2.35)
			]
		),
		0.3,
		0.38,
		0.05
	)
	b.on("gold").slab(
		PackedVector2Array(
			[
				Vector2(-0.15, 2.0),
				Vector2(0.15, 2.0),
				Vector2(0.19, 2.22),
				Vector2(0.08, 2.12),
				Vector2(0.0, 2.27),
				Vector2(-0.08, 2.12),
				Vector2(-0.19, 2.22)
			]
		),
		0.38,
		0.41,
		0.012
	)
	var p: Patch = _patch(b, Vector3(x, box.position.y + 0.1, Z), parts)
	# No shadows: the table stands right in front of it.
	_glow(p.node, Vector3(0, 0.6, 0.8), 4.2, 6.0, false)


func _banner(at: Vector3, h: float, parts: Dictionary[int, Node3D]) -> void:
	var b := Bundle.new()
	var w: float = 0.32
	b.on("linen", Props.CRIMSON, 0.0).slab(
		PackedVector2Array(
			[
				Vector2(-w, 0.0),
				Vector2(-w, -h + 0.25),
				Vector2(0.0, -h),
				Vector2(w, -h + 0.25),
				Vector2(w, 0.0)
			]
		),
		0.0,
		0.025,
		0.006
	)
	for sx: float in [-1.0, 1.0]:
		b.on("gold").slab(
			PackedVector2Array(
				[
					Vector2(sx * w - 0.02, 0.0),
					Vector2(sx * w - 0.02, -h + 0.25),
					Vector2(sx * w + 0.02, -h + 0.25),
					Vector2(sx * w + 0.02, 0.0)
				]
			),
			0.0,
			0.034,
			0.005
		)
	# A goose: the arms of the Greenmantles.
	b.on("linen", Props.CREAM * 0.7, 0.0).lump(
		Vector3(-0.01, -h * 0.5, 0.058), Vector3(0.15, 0.1, 0.006), 12
	)
	b.on("linen", Props.CREAM * 0.7, 0.0).tube(
		PackedVector3Array(
			[
				Vector3(0.1, -h * 0.5 + 0.04, 0.062),
				Vector3(0.14, -h * 0.5 + 0.17, 0.062),
				Vector3(0.12, -h * 0.5 + 0.25, 0.062)
			]
		),
		0.025,
		6
	)
	b.on("linen", Props.CREAM * 0.7, 0.0).lump(
		Vector3(0.135, -h * 0.5 + 0.27, 0.062), Vector3(0.05, 0.035, 0.006), 9
	)
	b.on("gold").slab(
		PackedVector2Array(
			[
				Vector2(0.18, -h * 0.5 + 0.25),
				Vector2(0.25, -h * 0.5 + 0.265),
				Vector2(0.18, -h * 0.5 + 0.285)
			]
		),
		0.058,
		0.066,
		0.004
	)
	b.on("oak").tube(
		PackedVector3Array([Vector3(-w - 0.1, 0.02, 0.03), Vector3(w + 0.1, 0.02, 0.03)]), 0.025
	)
	_patch(b, at, parts)


func _shelf(at: Vector3, books: bool, parts: Dictionary[int, Node3D]) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 10.0)
	b.on("oak").box(Vector3(-0.6, -0.03, 0.0), Vector3(0.6, 0.03, 0.3), 0.015)
	for x: float in [-0.45, 0.45]:
		b.on("oak").slab(
			PackedVector2Array(
				[
					Vector2(x - 0.03, -0.2),
					Vector2(x + 0.03, -0.2),
					Vector2(x + 0.03, -0.03),
					Vector2(x - 0.03, -0.03)
				]
			),
			0.0,
			0.2,
			0.01
		)
	if books:
		var bx: float = -0.54
		while bx < 0.5:
			var w: float = b.rng.randf_range(0.035, 0.075)
			b.on("leather", Furniture.cover_of(b)).box(
				Vector3(bx, 0.03, 0.03),
				Vector3(bx + w, 0.03 + b.rng.randf_range(0.2, 0.32), 0.24),
				0.01
			)
			bx += w + (0.007 if b.rng.randf() < 0.85 else 0.12)
	for k: int in 0 if books else 5:
		var x: float = -0.48 + k * 0.23
		var r: float = b.rng.randf_range(0.06, 0.09)
		var h: float = b.rng.randf_range(0.14, 0.26)
		(
			b
			. on(
				"glaze",
				[Color(0.55, 0.3, 0.2), Color(0.35, 0.45, 0.4), Color(0.8, 0.65, 0.4)][k % 3]
			)
			. lathe(
				PackedVector2Array(
					[
						Vector2(r * 0.7, 0.0),
						Vector2(r, h * 0.45),
						Vector2(r * 0.55, h * 0.85),
						Vector2(r * 0.65, h),
						Vector2(0.0, h * 0.97)
					]
				),
				Vector3(x, 0.03, 0.15),
				10
			)
		)
	_patch(b, at, parts)


## Onions and sage, or hops: whatever they hang up here.
func _hang(box: Rect2, hops: bool, parts: Dictionary[int, Node3D]) -> void:
	var b := Bundle.new()
	b.rng.seed = 21
	b.on("oak").tube(PackedVector3Array([Vector3(-0.7, 0, 0.16), Vector3(0.7, 0, 0.16)]), 0.025, 7)
	for k: int in 5:
		var x: float = -0.56 + k * 0.28
		var long: float = b.rng.randf_range(0.34, 0.6)
		b.on("rope").tube(
			PackedVector3Array([Vector3(x, 0, 0.17), Vector3(x, -long, 0.17)]), 0.008, 5
		)
		for i: int in 11:
			var t: float = (i + 1.0) / 12.0
			var a: float = i * 2.4
			if hops or k % 2 == 1:
				b.on("thatch", Color(0.62, 0.8, 0.4), 0.2).lump(
					Vector3(x + cos(a) * 0.05, -long * t, 0.17 + sin(a) * 0.05),
					Vector3(0.045, 0.055, 0.045),
					7
				)
			else:
				b.on("glaze", Color(1.05, 0.66, 0.32), 0.14).lump(
					Vector3(x + cos(a) * 0.045, -long * t, 0.17 + sin(a) * 0.045),
					Vector3.ONE * 0.042,
					9
				)
	_patch(b, Vector3(box.position.x + box.size.x * 0.4, box.end.y - 0.3, Z), parts)


func _moon(at: Vector3, parts: Dictionary[int, Node3D]) -> void:
	var b := Bundle.new()
	for k: int in 7:
		var a0: float = lerpf(-1.9, 1.9, k / 7.0) + PI
		var a1: float = lerpf(-1.9, 1.9, (k + 1) / 7.0) + PI
		var poly := PackedVector2Array()
		for q: Vector2 in [Vector2(a0, 0.15), Vector2(a1, 0.15)]:
			poly.append(Vector2(cos(q.x), sin(q.x)) * q.y)
		for q: Vector2 in [Vector2(a1, 0.13), Vector2(a0, 0.13)]:
			poly.append(Vector2(cos(q.x) * q.y * 0.86 + 0.055, sin(q.x) * q.y))
		b.on("sky").slab(poly, 0.0, 0.026, 0.002)
	_patch(b, at, parts)


## Leaded lights: the only thing anyone in the family ever paid for in full.
func _stained_glass(h: Rect2, parts: Dictionary[int, Node3D]) -> void:
	var rows: int = 6
	var cols: int = 3
	var r: float = h.size.x * 0.5
	var spring: float = h.size.y * 0.5 - r
	var arch := PackedVector2Array([Vector2(-r, -h.size.y * 0.5), Vector2(r, -h.size.y * 0.5)])
	for k: int in 9:
		var a: float = PI * k / 8.0
		arch.append(Vector2(cos(a) * r, spring + sin(a) * r))
	for half: int in 2:
		var b := Bundle.new()
		b.rng.seed = hash(str(h)) + half
		var mid: float = -h.size.y * 0.5 + h.size.y * (0.25 + 0.5 * half)
		for row: int in range(half * rows / 2, (half + 1) * rows / 2):
			for col: int in cols:
				var y0: float = lerpf(-h.size.y * 0.5, h.size.y * 0.5, row / float(rows))
				var x0: float = lerpf(-r, r, col / float(cols))
				var y1: float = y0 + h.size.y / rows
				var x1: float = x0 + 2.0 * r / cols
				var c := Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
				var rim: Array[Vector2] = [
					Vector2(x0, y0),
					Vector2(c.x, y0),
					Vector2(x1, y0),
					Vector2(x1, c.y),
					Vector2(x1, y1),
					Vector2(c.x, y1),
					Vector2(x0, y1),
					Vector2(x0, c.y)
				]
				for i: int in 8:
					var pane: PackedVector2Array = MeshKit.clip(
						PackedVector2Array([c, rim[i], rim[(i + 1) % 8]]), arch
					)
					if pane.size() < 3 or MeshKit.area(pane) < 0.001:
						continue
					var here := PackedVector2Array()
					for p: Vector2 in MeshKit.inset(pane, 0.008):
						here.append(p - Vector2(0, mid))
					var tint: Color = GLASS[(i % 2) * 2 + (row + col) % 2]
					tint = tint * b.rng.randf_range(0.6, 1.35)
					b.on("glass", tint, 0.1).slab(here, -0.2, -0.185, 0.001)
		for k: int in 4:
			var y: float = lerpf(-h.size.y * 0.25, h.size.y * 0.25, k / 3.0)
			if absf(y + mid) < h.size.y * 0.5 - 0.3:
				b.on("iron").box(
					Vector3(-r, y - 0.018, -0.21), Vector3(r, y + 0.018, -0.165), 0.005
				)
		_patch(b, Vector3(h.get_center().x, h.get_center().y + mid, Z), parts)


func _glow(on: Node3D, at: Vector3, energy: float, reach: float, shadows: bool = true) -> void:
	# A small lamp without a shadow costs little, and a dark room hides a target.
	if tier == StageLight.Tier.LOW and _lights.size() >= 6:
		return
	var l := OmniLight3D.new()
	l.position = at
	var lamps: float = float(Data.look.get("lamps", 1.0))
	l.light_color = Color(1.0, 0.6, 0.26) if lamps <= 1.0 else Color(1.0, 0.68, 0.4)
	l.light_energy = energy * lamps
	l.omni_range = reach * (1.35 if lamps > 1.0 else 1.0)
	l.omni_attenuation = 1.3
	# Firelight that throws shadows, where it is the main light.
	l.shadow_enabled = (
		shadows and lamps > 1.0 and tier == StageLight.Tier.HIGH and _lights.size() < 6
	)
	l.set_meta(&"e", energy * lamps)
	on.add_child(l)
	_lights.append(l)


# ---------------------------------------------------------------- falling ---
func _patch(b: Bundle, at: Vector3, parts: Dictionary[int, Node3D]) -> Patch:
	var p := Patch.new()
	p.node = b.instance()
	p.node.set_instance_shader_parameter(&"sheltered", 1.0)
	at = _tilt * at
	p.node.transform = Transform3D(_tilt.basis, at)
	p.home = at
	add_child(p.node)
	var best: float = INF
	for id: int in parts:
		var v: PartView = parts[id] as PartView
		if v == null or v.generation > 0 or not v.spec.has("size"):
			continue
		if v.style in LOOSE or v.style in Furniture.KNOWN or v.style in Bazaar.KNOWN:
			continue
		var half: Vector2 = (v.spec["size"] as Vector2) * 0.5
		var off := Vector2(absf(at.x - v.position.x), absf(at.y - v.position.y)) - half
		var d: float = Vector2(maxf(off.x, 0.0), maxf(off.y, 0.0)).length()
		if d < best:
			best = d
			p.host = id
	p.built = p.node.transform
	if _raft != null:
		p.raft = _raft.eid
		_raft_of[p.host] = _raft.eid
	patches.append(p)
	return p


## How far a raft has carried its rooms from where they were built.
static func _carried(raft: PartView) -> Transform3D:
	var was := Transform3D(Basis(Vector3(0, 0, 1), raft.home_turn), raft.home)
	return Transform3D(raft.basis.orthonormalized(), raft.position) * was.affine_inverse()


## True once a part is no longer where the wall behind it needs it.
func strayed(v: PartView) -> bool:
	var at: Vector3 = v.home
	var raft: PartView = _rafts.get(_raft_of.get(v.eid, -1))
	if raft != null:
		if absf(raft.rotation.z - raft.home_turn) > 0.3:
			return true
		at = _carried(raft) * at
	return v.position.distance_squared_to(at) > 0.2


func _ride() -> void:
	for raft: int in _rafts:
		var by: Transform3D = _carried(_rafts[raft])
		if by.is_equal_approx(_ridden[raft]):
			continue
		_ridden[raft] = by
		for p: Patch in patches:
			if p.raft == raft and not p.loose and p.node != null:
				p.node.transform = by * p.built


## The part `id` has broken or left its place.
func let_go(id: int, push: Vector3 = Vector3.ZERO) -> void:
	if _rafts.erase(id):
		for host: int in _raft_of:
			if _raft_of[host] == id and host != id:
				let_go(host, push)
	if not _by_host.has(id):
		return
	for p: Patch in _by_host[id]:
		if p.loose:
			continue
		p.loose = true
		p.wait = _rng.randf_range(0.0, 0.16) + maxf(0.0, p.home.y) * 0.006
		p.vel = push * 0.25 + Vector3(_rng.randf_range(-0.5, 0.5), 0.0, _rng.randf_range(0.1, 0.9))
		p.spin = Vector3(
			_rng.randf_range(-1.6, 1.6), _rng.randf_range(-0.7, 0.7), _rng.randf_range(-1.6, 1.6)
		)
		_falling += 1
	_by_host.erase(id)


func show_frame(dt: float) -> void:
	for l: OmniLight3D in _lights:
		if is_instance_valid(l):
			var t: float = Time.get_ticks_msec() * 0.001 + l.get_instance_id() % 97
			l.light_energy = (
				float(l.get_meta(&"e")) * (0.86 + 0.1 * sin(t * 9.1) + 0.07 * sin(t * 23.0))
			)
	_ride()
	if _falling <= 0:
		return
	for p: Patch in patches:
		if not p.loose or p.node == null:
			continue
		if p.wait > 0.0:
			p.wait -= dt
			continue
		if p.rest >= 0.0:
			p.rest += dt
			if p.rest > 5.0:
				p.node.position.y -= dt * 0.25
			if p.rest > 9.0:
				p.node.queue_free()
				p.node = null
				_falling -= 1
			continue
		p.vel.y -= G * dt
		p.node.position += p.vel * dt
		p.node.rotation += p.spin * dt
		var floor_y: float = _castle.ground_y(p.node.position.x) + 0.12
		if p.node.position.y < floor_y:
			p.node.position.y = floor_y
			if p.vel.y < -3.0:
				landed.emit(p.node.position, PATCH)
				p.vel = Vector3(p.vel.x * 0.4, -p.vel.y * 0.18, p.vel.z * 0.5)
				p.spin *= 0.4
			else:
				p.rest = 0.0
