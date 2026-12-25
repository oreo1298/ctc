# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Workrooms
extends RefCounted
## Indoors in Cinderreach, where every room is for something: ovens, hearths,
## racks of tools, and a certificate for each of them (docs/DESIGN.md §4.6).

const SOOT := Color(0.62, 0.52, 0.46)
const OILED := Color(0.72, 0.56, 0.44)
const PAPER := Color(1.0, 0.94, 0.8)
## Rooms with bare brick for a wall: they get hot, or dirty, or both.
const BRICK: Array[String] = ["kitchen", "store", "bakery", "forge", "smithy", "burnt"]
const WALLS: Dictionary[String, Array] = {
	"hall": ["diploma", "clock", "bells", "diploma"],
	"study": ["diploma", "patterns", "clock"],
	"bedchamber": ["aprons", "diploma", "clock"],
	"kitchen": ["pans", "loaves", "aprons"],
	"store": ["tools", "shoes", "aprons"],
	"cellar": ["tools"],
	"bakery": ["oven", "loaves", "peels"],
	"smithy": ["hood", "tools", "shoes"],
	"forge": ["hood", "tools", "bells"],
	"magazine": ["slippers", "notice"],
	"bellows_room": ["gauges", "tools"],
	"burnt": ["aprons"],
}


static func furnish(
	to: Backing, box: Rect2, look: String, holes: Array[Rect2], parts: Dictionary
) -> void:
	var foot: float = box.position.y + 0.1
	var top: float = box.end.y - 0.28
	var turn: int = to.turn % 89
	var things: Array = WALLS.get(look, ["diploma"])
	if look == "conservatory":
		_ferns(to, box, parts)
	else:
		var wide: float = 1.15 if str(things[0]) in ["oven", "hood"] else 0.92
		var spots: Array[float] = Decor._free(box, holes, wide, 0.62)
		for i: int in mini(spots.size(), 3):
			var what: String = str(things[i % things.size()])
			if str(things[0]) not in ["oven", "hood"]:
				what = str(things[(i + turn) % things.size()])
			_hang(to, what, Vector2(spots[i], foot), top, turn + i, parts)
	if look == "burnt":
		_embers(to, box, parts)
	if look == "burnt" or to.unlit:
		return
	for x: float in Lodge._lit(box):
		if look == "magazine":
			_safe_lamp(to, Vector2(x, foot + 1.9), parts)
		else:
			Parlour._lamp(to, Vector2(x, top + 0.12), 0.42 if box.size.y > 2.2 else 0.2, parts)


static func _hang(
	to: Backing, what: String, at: Vector2, top: float, n: int, parts: Dictionary
) -> void:
	match what:
		"oven":
			_oven(to, at, parts)
		"hood":
			_hood(to, at, top, parts)
		"diploma":
			_diploma(to, Vector2(at.x, minf(at.y + 1.72, top - 0.4)), n, parts)
		"clock":
			Parlour._clock(to, at, parts)
		"pans":
			Parlour._pans(to, Vector2(at.x, at.y + 1.75), parts)
		"tools":
			_tools(to, Vector2(at.x, at.y + 1.8), parts)
		"aprons":
			_aprons(to, Vector2(at.x, at.y + 1.75), n, parts)
		"shoes":
			_shoes(to, Vector2(at.x, at.y + 1.7), parts)
		"bells":
			_bells(to, Vector2(at.x, at.y + 1.9), parts)
		"patterns":
			_patterns(to, Vector2(at.x, at.y + 1.62), n, parts)
		"loaves":
			_loaves(to, Vector2(at.x, at.y + 1.15), parts)
		"peels":
			_peels(to, at, parts)
		"slippers":
			_slippers(to, Vector2(at.x, at.y + 0.5), parts)
		"notice":
			Decor._notice(to, Vector2(at.x, at.y + 1.6), parts)
		"gauges":
			_gauges(to, Vector2(at.x, at.y + 1.6), parts)


# ----------------------------------------------------------------- walls ---
## The far side of a glass house: iron, glass, and a good view of who is not
## working.
static func glazing(to: Backing, box: Rect2, parts: Dictionary) -> void:
	var nx: int = maxi(1, roundi(box.size.x / 0.72))
	var ny: int = maxi(1, roundi(box.size.y / 0.86))
	for i: int in nx:
		for j: int in ny:
			var lo := Vector2(
				lerpf(box.position.x, box.end.x, i / float(nx)),
				lerpf(box.position.y, box.end.y, j / float(ny))
			)
			var hi := Vector2(
				lerpf(box.position.x, box.end.x, (i + 1) / float(nx)),
				lerpf(box.position.y, box.end.y, (j + 1) / float(ny))
			)
			var at: Vector2 = (lo + hi) * 0.5
			var h: Vector2 = (hi - lo) * 0.5
			var b := Bundle.new()
			b.rng.seed = hash(at)
			b.on("pane", Cinderwork.GREEN, 0.12).box(
				Vector3(-h.x, -h.y, -0.03), Vector3(h.x, h.y, -0.015), 0.004
			)
			for sx: float in [-1.0, 1.0]:
				b.on("iron", SOOT).box(
					Vector3(sx * h.x - 0.022, -h.y, -0.06),
					Vector3(sx * h.x + 0.022, h.y, 0.02),
					0.008
				)
			b.on("iron", SOOT).box(Vector3(-h.x, h.y - 0.03, -0.06), Vector3(h.x, h.y, 0.02), 0.008)
			if j == ny - 1:
				# A pointed head to every light, and a fleur in the point.
				for sx: float in [-1.0, 1.0]:
					var arc := PackedVector3Array()
					for k: int in 7:
						var a: float = k / 6.0
						arc.append(
							Vector3(sx * h.x * (1.0 - a * a), h.y - 0.42 + 0.4 * sqrt(a), 0.0)
						)
					b.on("iron", SOOT).tube(arc, 0.014, 5)
			to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## A piece of the inside of a dragon: the back of its scales, and the rivets.
static func tin_piece(b: Bundle, st: Dictionary, poly: PackedVector2Array) -> void:
	var v: float = float(st["rnd"])
	var tint := Color(0.75, 0.72, 0.64) * (0.7 + 0.5 * v)
	if v > 0.86:
		tint = Color(1.0, 0.62, 0.42) * 0.8
	var k: MeshKit = b.on("tin", tint, 0.03)
	k.uv_shift = st["uv"]
	k.slab(poly, -0.12, float(st["out"]) * 1.2, 0.02, false)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in poly:
		lo = lo.min(p)
		hi = hi.max(p)
	if hi.x - lo.x < 0.22:
		return
	for x: float in [lo.x + 0.06, hi.x - 0.06]:
		b.on("iron", Color(1.7, 1.5, 1.3)).lump(
			Vector3(x, hi.y - 0.06, float(st["out"]) * 1.2), Vector3.ONE * 0.017, 5
		)


# ------------------------------------------------------------------ heat ---
static func _arch(b: Bundle, r: float, y: float, z: float, tint: Color) -> void:
	for k: int in 9:
		var a: float = PI * k / 8.0
		(
			b
			. place(
				"brick",
				Transform3D(
					Basis(Vector3(0, 0, 1), a - PI * 0.5),
					Vector3(cos(a) * r, y + sin(a) * r * 0.9, z)
				),
				tint * b.rng.randf_range(0.8, 1.1)
			)
			. box(Vector3(-0.085, -0.02, -0.1), Vector3(0.085, 0.17, 0.09), 0.012)
		)
	b.move(Transform3D.IDENTITY)


## A bread oven in the thickness of the wall, with tomorrow's in it.
static func _oven(to: Backing, foot: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 5
	_arch(b, 0.36, 1.05, 0.1, Color(0.95, 0.8, 0.7))
	b.on("cinder").slab(
		PackedVector2Array(
			[
				Vector2(-0.36, 0.86),
				Vector2(0.36, 0.86),
				Vector2(0.36, 1.08),
				Vector2(0.2, 1.36),
				Vector2(-0.2, 1.36),
				Vector2(-0.36, 1.08)
			]
		),
		0.0,
		0.04,
		0.0
	)
	b.on("stone", Color(0.9, 0.8, 0.7)).box(
		Vector3(-0.56, 0.78, 0.0), Vector3(0.56, 0.87, 0.3), 0.02
	)
	b.on("molten", Color.WHITE, 0.0).lump(Vector3(0, 0.9, 0.05), Vector3(0.32, 0.06, 0.03), 9)
	for k: int in 3:
		Cinderwork.loaf(b, Vector3((k - 1) * 0.22, 0.95, 0.08), 0.11, k)
	b.on("cinder", Color(1.2, 1.1, 1.0)).slab(
		PackedVector2Array(
			[Vector2(-0.3, 1.52), Vector2(0.3, 1.52), Vector2(0.12, 2.3), Vector2(-0.16, 2.3)]
		),
		0.0,
		0.012,
		0.0
	)
	var p: Backing.Patch = to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)
	to._glow(p.node, Vector3(0, 1.1, 0.7), 1.5, 4.0, false)


## A smith's hearth under its hood.
static func _hood(to: Backing, foot: Vector2, top: float, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 8
	b.on("brick", Color(0.9, 0.8, 0.72)).box(
		Vector3(-0.6, 0.0, 0.0), Vector3(0.6, 0.78, 0.55), 0.03
	)
	b.on("stone", Color(0.8, 0.7, 0.62)).box(
		Vector3(-0.66, 0.78, 0.0), Vector3(0.66, 0.86, 0.6), 0.02
	)
	b.on("cinder").lump(Vector3(0, 0.88, 0.3), Vector3(0.42, 0.13, 0.2), 10)
	b.on("molten", Color.WHITE, 0.0).lump(Vector3(0, 0.94, 0.33), Vector3(0.26, 0.09, 0.14), 9)
	for k: int in 3:
		Props.flame(b, Vector3(-0.14 + k * 0.14, 0.98, 0.32), [2.6, 3.8, 2.9][k])
	var h: float = minf(2.7, top - foot.y)
	b.on("tin", Color(0.55, 0.5, 0.46)).slab(
		PackedVector2Array(
			[Vector2(-0.68, 1.62), Vector2(0.68, 1.62), Vector2(0.24, h), Vector2(-0.24, h)]
		),
		0.0,
		0.5,
		0.05
	)
	b.on("iron", Color(1.3, 1.2, 1.1)).box(
		Vector3(-0.71, 1.56, 0.0), Vector3(0.71, 1.65, 0.54), 0.015
	)
	# Something in the fire that is nearly ready.
	b.on("molten", Color.WHITE, 0.0).tube(
		PackedVector3Array([Vector3(0.05, 0.98, 0.36), Vector3(0.34, 1.02, 0.46)]), 0.028, 6
	)
	b.on("iron", Color(1.4, 1.3, 1.2)).tube(
		PackedVector3Array([Vector3(0.34, 1.02, 0.46), Vector3(0.86, 1.1, 0.66)]), 0.022, 6
	)
	var p: Backing.Patch = to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)
	to._glow(p.node, Vector3(0, 1.25, 0.95), 2.4, 5.0, false)


## What is left of the room they have stopped using.
static func _embers(to: Backing, box: Rect2, parts: Dictionary) -> void:
	for k: int in 3:
		var b := Bundle.new()
		b.rng.seed = 40 + k
		var long: float = minf(2.1, box.size.y * 0.8)
		(
			b
			. place(
				"cinder", Transform3D(Basis(Vector3(0, 0, 1), [0.6, -0.35, 1.0][k]), Vector3.ZERO)
			)
			. box(Vector3(-0.08, -0.1, 0.1), Vector3(0.08, long, 0.28), 0.02, true)
		)
		b.move(Transform3D.IDENTITY)
		for i: int in 7:
			b.on("molten", Color.WHITE, 0.0).lump(
				Vector3(b.rng.randf_range(-0.6, 0.6), 0.02, b.rng.randf_range(0.1, 0.5)),
				Vector3(0.07, 0.04, 0.07) * b.rng.randf_range(0.6, 1.6),
				6
			)
		var x: float = lerpf(box.position.x + 0.7, box.end.x - 0.7, k / 2.0)
		var p: Backing.Patch = to._patch(
			b, Vector3(x, box.position.y + 0.16, Backing.Z + 0.05), parts
		)
		if k == 1:
			to._glow(p.node, Vector3(0, 0.7, 1.0), 2.8, 5.5, false)


## Behind glass, outside the window, on the end of a hook: Myfanwy's rules.
static func _safe_lamp(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("bronze", Cinderwork.COPPER).box(Vector3(-0.17, -0.2, 0.0), Vector3(0.17, 0.2, 0.14), 0.02)
	b.on("lamplight", Color(0.9, 0.7, 0.45), 0.0).box(
		Vector3(-0.12, -0.15, 0.12), Vector3(0.12, 0.15, 0.15), 0.01
	)
	for x: float in [-0.06, 0.0, 0.06]:
		b.on("bronze", Cinderwork.COPPER).box(
			Vector3(x - 0.007, -0.16, 0.14), Vector3(x + 0.007, 0.16, 0.165), 0.003
		)
	var p: Backing.Patch = to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)
	to._glow(p.node, Vector3(0, 0, 0.6), 0.7, 3.4, false)


# ------------------------------------------------------------- on the wall ---
## Master glazier, master baker, master of the hammer. The King has none, and
## has noticed.
static func _diploma(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = n
	var w: float = 0.33 if n % 2 == 0 else 0.25
	var h: float = 0.25 if n % 2 == 0 else 0.34
	b.on("gold", Color(0.7, 0.58, 0.42)).box(Vector3(-w, -h, 0.0), Vector3(w, h, 0.05), 0.02)
	b.on("linen", PAPER, 0.0).box(
		Vector3(-w + 0.045, -h + 0.045, 0.04), Vector3(w - 0.045, h - 0.045, 0.056), 0.003
	)
	var ink := Color(0.12, 0.07, 0.05)
	for k: int in 5:
		var y: float = lerpf(h * 0.42, -h * 0.45, k / 4.0)
		var half: float = (w - 0.09) * b.rng.randf_range(0.55, 1.0) * (0.6 if k == 0 else 1.0)
		b.on("linen", ink, 0.0).box(
			Vector3(-half, y - (0.02 if k == 0 else 0.008), 0.054),
			Vector3(half, y + (0.02 if k == 0 else 0.008), 0.058),
			0.001
		)
	# The seal, and it is a real one.
	b.on("wax", Color(0.75, 0.08, 0.06), 0.0).lump(
		Vector3(w * 0.55, -h * 0.72, 0.06), Vector3(0.05, 0.05, 0.015), 10
	)
	for sx: float in [-0.03, 0.03]:
		b.on("linen", Color(0.6, 0.06, 0.05), 0.0).box(
			Vector3(w * 0.55 + sx - 0.012, -h * 0.72 - 0.17, 0.054),
			Vector3(w * 0.55 + sx + 0.012, -h * 0.72, 0.06),
			0.002
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _tools(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 17
	b.on("oak", OILED).box(Vector3(-0.5, -0.04, 0.0), Vector3(0.5, 0.05, 0.04), 0.01)
	for k: int in 5:
		var x: float = lerpf(-0.42, 0.42, k / 4.0)
		var y: float = -0.02
		b.on("iron").lump(Vector3(x, 0.01, 0.05), Vector3(0.018, 0.018, 0.03), 6)
		match k:
			0, 3:
				# Hammers, head up.
				b.on("wood", OILED).tube(
					PackedVector3Array([Vector3(x, y - 0.03, 0.06), Vector3(x, y - 0.6, 0.06)]),
					0.017,
					6
				)
				b.on("iron", Color(1.5, 1.4, 1.35)).box(
					Vector3(x - 0.1, y - 0.12, 0.02), Vector3(x + 0.08, y - 0.02, 0.11), 0.015
				)
			1, 4:
				# Tongs.
				for sx: float in [-1.0, 1.0]:
					b.on("iron", Color(1.4, 1.3, 1.25)).tube(
						PackedVector3Array(
							[
								Vector3(x + sx * 0.035, y, 0.055),
								Vector3(x - sx * 0.012, y - 0.42, 0.055),
								Vector3(x - sx * 0.05, y - 0.52, 0.055),
								Vector3(x - sx * 0.01, y - 0.62, 0.055)
							]
						),
						0.012,
						5
					)
			2:
				# A saw that has cut something it should not have.
				b.on("steel").slab(
					PackedVector2Array(
						[
							Vector2(x - 0.1, y - 0.6),
							Vector2(x + 0.02, y - 0.62),
							Vector2(x + 0.06, y - 0.1),
							Vector2(x - 0.02, y - 0.1)
						]
					),
					0.045,
					0.055,
					0.003
				)
				b.on("wood", OILED).box(
					Vector3(x - 0.04, y - 0.12, 0.03), Vector3(x + 0.08, y + 0.01, 0.075), 0.015
				)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Leather, with a history.
static func _aprons(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = n
	b.on("oak", OILED).box(Vector3(-0.42, -0.03, 0.0), Vector3(0.42, 0.05, 0.035), 0.01)
	for k: int in 2:
		var x: float = -0.21 + k * 0.42
		b.on("iron").tube(
			PackedVector3Array(
				[Vector3(x, 0.02, 0.03), Vector3(x, 0.0, 0.1), Vector3(x, 0.05, 0.12)]
			),
			0.01,
			5
		)
		var rings: Array[PackedVector3Array] = []
		for j: int in 8:
			var t: float = j / 7.0
			var w: float = 0.05 + 0.16 * smoothstep(0.0, 0.35, t)
			var row := PackedVector3Array()
			for i: int in 9:
				var u: float = lerpf(-1.0, 1.0, i / 8.0)
				row.append(
					Vector3(x + u * w, 0.02 - t * 0.98, 0.07 + 0.035 * cos(u * 7.0 + k * 2.0) * t)
				)
			row.reverse()
			rings.append(row)
		var c: Color = [Color(0.7, 0.44, 0.3), Color(0.5, 0.36, 0.28)][(k + n) % 2]
		b.on("leather", c, 0.0).skin(rings, false)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _shoes(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 3
	for row: int in 2:
		b.on("oak", OILED).box(
			Vector3(-0.45, -row * 0.42 - 0.02, 0.0), Vector3(0.45, -row * 0.42 + 0.03, 0.03), 0.008
		)
		for k: int in 5:
			var x: float = lerpf(-0.36, 0.36, k / 4.0)
			var arc := PackedVector3Array()
			for i: int in 11:
				var a: float = lerpf(-0.6, PI + 0.6, i / 10.0)
				arc.append(Vector3(x + cos(a) * 0.07, -row * 0.42 - 0.1 + sin(a) * 0.08, 0.045))
			b.on("iron", Color(1.5, 1.35, 1.25), 0.2).tube(arc, 0.014, 5)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## An octave, less one. Emrys knows which.
static func _bells(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("oak", OILED).box(Vector3(-0.52, -0.03, 0.0), Vector3(0.52, 0.05, 0.14), 0.012)
	for k: int in 6:
		if k == 4:
			continue
		var r: float = lerpf(0.105, 0.05, k / 5.0)
		var x: float = lerpf(-0.42, 0.44, k / 5.0)
		b.on("rope").tube(PackedVector3Array([Vector3(x, 0, 0.1), Vector3(x, -0.1, 0.1)]), 0.008, 4)
		b.on("bronze", Color(1.2, 1.05, 0.85)).lathe(
			PackedVector2Array(
				[
					Vector2(r, 0.0),
					Vector2(r * 0.95, r * 0.25),
					Vector2(r * 0.65, r * 0.9),
					Vector2(r * 0.5, r * 1.5),
					Vector2(0.0, r * 1.7)
				]
			),
			Vector3(x, -0.1 - r * 1.7, 0.11),
			14
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Drawings of crowns. The size has been crossed out, and larger ones put.
static func _patterns(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = n
	for k: int in 3:
		var turn := Transform3D(
			Basis(Vector3(0, 0, 1), [0.06, -0.08, 0.03][k]),
			Vector3([-0.27, 0.05, 0.32][k], [0.08, -0.12, 0.13][k], 0.004 + 0.006 * k)
		)
		b.place("linen", turn, PAPER * [0.95, 1.0, 0.88][k]).box(
			Vector3(-0.19, -0.24, 0.0), Vector3(0.19, 0.24, 0.006), 0.001
		)
		var ink := Color(0.2, 0.12, 0.1)
		var size: float = [0.07, 0.1, 0.13][k]
		var zig := PackedVector3Array()
		for i: int in 9:
			zig.append(
				Vector3(
					lerpf(-size, size, i / 8.0), 0.04 + (size if i % 2 == 1 else size * 0.4), 0.009
				)
			)
		b.place("linen", turn, ink).tube(zig, 0.004, 3)
		b.place("linen", turn, ink).box(
			Vector3(-size, 0.02, 0.006), Vector3(size, 0.03, 0.01), 0.001
		)
		b.place("linen", turn, Color(0.7, 0.08, 0.05)).box(
			Vector3(-0.1, -0.13, 0.006), Vector3(0.1, -0.12, 0.01), 0.001
		)
	b.move(Transform3D.IDENTITY)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _loaves(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 6
	for row: int in 3:
		var y: float = row * 0.42
		b.on("oak", OILED).box(Vector3(-0.5, y - 0.03, 0.0), Vector3(0.5, y, 0.3), 0.008)
		for k: int in 4:
			if b.rng.randf() < 0.16:
				continue
			Cinderwork.loaf(
				b,
				Vector3(lerpf(-0.36, 0.36, k / 3.0), y + 0.075, 0.16),
				b.rng.randf_range(0.095, 0.125),
				k
			)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _peels(to: Backing, foot: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	for k: int in 2:
		var turn := Transform3D(
			Basis(Vector3(0, 0, 1), [0.1, -0.07][k]), Vector3(-0.14 + k * 0.3, 0, 0.05)
		)
		b.place("oak", turn, Color(1.1, 0.95, 0.8)).tube(
			PackedVector3Array([Vector3(0, 0.0, 0), Vector3(0, 1.5, 0)]), 0.02, 6
		)
		b.place("oak", turn, Color(1.1, 0.95, 0.8)).slab(
			PackedVector2Array(
				[
					Vector2(-0.05, 1.45),
					Vector2(0.05, 1.45),
					Vector2(0.16, 1.62),
					Vector2(0.15, 1.98),
					Vector2(-0.15, 1.98),
					Vector2(-0.16, 1.62)
				]
			),
			-0.012,
			0.012,
			0.006
		)
	b.move(Transform3D.IDENTITY)
	to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)


## Felt, seven pairs, and a peg for whoever is not coming back for theirs.
static func _slippers(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 12
	for row: int in 2:
		var y: float = row * 0.36
		b.on("oak", OILED).box(Vector3(-0.46, y - 0.03, 0.0), Vector3(0.46, y, 0.32), 0.008)
		for k: int in 6:
			if row == 1 and k == 5:
				continue
			var x: float = lerpf(-0.38, 0.38, k / 5.0)
			var c: Color = [Color(0.46, 0.14, 0.12), Color(0.24, 0.3, 0.26), Color(0.4, 0.34, 0.2)][
				k / 2
			]
			b.on("linen", c, 0.06).lump(Vector3(x, y + 0.045, 0.2), Vector3(0.048, 0.042, 0.11), 9)
			b.on("cinder").lump(Vector3(x, y + 0.075, 0.15), Vector3(0.032, 0.02, 0.05), 7)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## All of them say the same thing, which is: more.
static func _gauges(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("bronze", Cinderwork.COPPER).tube(
		PackedVector3Array(
			[
				Vector3(-0.55, -1.4, 0.08),
				Vector3(-0.55, 0.0, 0.08),
				Vector3(0.0, 0.02, 0.08),
				Vector3(0.6, 0.02, 0.08),
				Vector3(0.6, 0.8, 0.08)
			]
		),
		0.045,
		8
	)
	for k: int in 2:
		var x: float = -0.25 + k * 0.5
		var xf := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(x, 0.02, 0.1))
		b.place("bronze", xf, Color(1.3, 1.1, 0.8)).lathe(
			PackedVector2Array(
				[Vector2(0.17, 0.0), Vector2(0.17, 0.06), Vector2(0.14, 0.07), Vector2(0.0, 0.05)]
			),
			Vector3.ZERO,
			18
		)
		b.place("linen", xf, PAPER).lathe(
			PackedVector2Array([Vector2(0.14, 0.056), Vector2(0.0, 0.056)]), Vector3.ZERO, 16
		)
		b.move(Transform3D.IDENTITY)
		var a: float = [-0.7, -1.0][k]
		b.on("iron", Color(0.6, 0.2, 0.2)).tube(
			PackedVector3Array(
				[Vector3(x, 0.02, 0.165), Vector3(x + cos(a) * 0.11, 0.02 + sin(a) * 0.11, 0.165)]
			),
			0.008,
			4
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Potted, and doing better than anybody else who lives here.
static func _ferns(to: Backing, box: Rect2, parts: Dictionary) -> void:
	var n: int = maxi(1, int(box.size.x / 1.7))
	for i: int in n:
		var b := Bundle.new()
		b.rng.seed = hash(str(box) + str(i))
		var tall: float = b.rng.randf_range(0.65, 1.25)
		b.on("tile", Color(0.9, 0.62, 0.46)).lathe(
			PackedVector2Array(
				[
					Vector2(0.0, 0.0),
					Vector2(0.15, 0.0),
					Vector2(0.2, 0.26),
					Vector2(0.23, 0.27),
					Vector2(0.23, 0.33),
					Vector2(0.0, 0.32)
				]
			),
			Vector3(0, 0, 0.3),
			14
		)
		for k: int in 11:
			var a: float = k * 2.4 + b.rng.randf()
			var out := Vector3(cos(a), 0, sin(a) * 0.45) * b.rng.randf_range(0.25, 0.5)
			var up: float = tall * b.rng.randf_range(0.65, 1.0)
			var stem := PackedVector3Array()
			for j: int in 6:
				var t: float = j / 5.0
				stem.append(
					Vector3(out.x * t * t, 0.3 + up * (t - 0.42 * t * t * t), 0.3 + out.z * t * t)
				)
			var green := Color(0.3, 0.46, 0.2) * b.rng.randf_range(0.7, 1.2)
			b.on("linen", green, 0.1).tube(stem, 0.012, 4, 0.3)
			for j: int in range(1, 6):
				for sx: float in [-1.0, 1.0]:
					var p: Vector3 = stem[j]
					var long: float = 0.15 * (1.15 - j / 6.0)
					var tip: Vector3 = p + Vector3(sx * long, -0.03, 0.03)
					var under: Vector3 = p + Vector3(sx * long * 0.5, -0.045, 0.01)
					var over: Vector3 = p + Vector3(sx * long * 0.5, 0.03, 0.02)
					var leaf: MeshKit = b.on("linen", green * 1.15, 0.15)
					if sx > 0.0:
						leaf.quad(p, under, tip, over)
					else:
						leaf.quad(p, over, tip, under)
		var x: float = (
			lerpf(box.position.x, box.end.x, (i + 0.5) / n) + b.rng.randf_range(-0.3, 0.3)
		)
		to._patch(b, Vector3(x, box.position.y + 0.1, Backing.Z), parts)


# ----------------------------------------------------------------- wings ---
## Sailcloth on ash poles, folded back. They have been up once, in March,
## with the dragon still on the ground.
static func wings(to: Backing, parts: Dictionary) -> void:
	var back: PartView = null
	for v: Node3D in parts.values():
		var p := v as PartView
		if p != null and str(p.spec.get("id", "")) == "t1":
			back = p
	if back == null:
		return
	var root := Vector2(back.position.x - 1.2, back.position.y)
	var fingers: Array[Vector2] = [
		Vector2(-2.6, 6.4),
		Vector2(1.6, 7.6),
		Vector2(5.4, 7.0),
		Vector2(8.6, 5.0),
		Vector2(10.4, 2.2)
	]
	for far: int in 2:
		var z: float = Backing.Z - 0.55 - far * 0.9
		var lean := Vector2(-1.7, 0.7) * far
		for k: int in fingers.size():
			var b := Bundle.new()
			b.rng.seed = 60 + k + far * 10
			var tip: Vector2 = fingers[k] * (1.0 - 0.1 * far) + lean
			var bend: Vector2 = tip * 0.5 + Vector2(-0.5, 0.75)
			b.on("oak", Color(0.75, 0.62, 0.5)).tube(
				PackedVector3Array(
					[Vector3.ZERO, Vector3(bend.x, bend.y, 0.05), Vector3(tip.x, tip.y, 0)]
				),
				0.1,
				7,
				0.35
			)
			b.on("steel", Color(0.9, 0.82, 0.7)).tube(
				PackedVector3Array(
					[Vector3(tip.x, tip.y, 0), Vector3(tip.x + 0.1, tip.y + 0.4, 0.04)]
				),
				0.05,
				6,
				0.1
			)
			if k < fingers.size() - 1:
				_membrane(b, tip, fingers[k + 1] * (1.0 - 0.1 * far) + lean, far)
			to._patch(b, Vector3(root.x, root.y, z), parts)


static func _membrane(b: Bundle, a: Vector2, c: Vector2, far: int) -> void:
	const N: int = 8
	var rings: Array[PackedVector3Array] = []
	for j: int in N + 1:
		var t: float = j / float(N)
		var row := PackedVector3Array()
		for i: int in N + 1:
			var u: float = i / float(N)
			var along_a: Vector2 = _bow(a, t)
			var along_c: Vector2 = _bow(c, t)
			var p: Vector2 = along_a.lerp(along_c, u)
			# Scalloped at the edge.
			p -= p * 0.2 * sin(PI * u) * t * t
			row.append(Vector3(p.x, p.y, -0.04 - 0.22 * sin(PI * u) * t))
		rings.append(row)
	var tint: Color = Color(0.62, 0.2, 0.12) * (1.0 - 0.35 * far)
	b.on("linen", tint, 0.08).skin(rings, false)
	# Mended with whatever there was.
	if b.rng.randf() < 0.75:
		var at: Vector2 = _bow(a, 0.6).lerp(_bow(c, 0.6), 0.5)
		b.on("linen", [Color(0.3, 0.34, 0.45), Color(0.6, 0.5, 0.3)][far], 0.0).box(
			Vector3(at.x - 0.42, at.y - 0.34, -0.17), Vector3(at.x + 0.4, at.y + 0.36, -0.155), 0.01
		)


static func _bow(tip: Vector2, t: float) -> Vector2:
	var bend: Vector2 = tip * 0.5 + Vector2(-0.5, 0.75)
	return bend * 2.0 * t * (1.0 - t) + tip * t * t
