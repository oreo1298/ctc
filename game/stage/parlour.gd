# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Parlour
extends RefCounted
## What hangs on the walls in Mirefen: good blue china, eels, and the late
## King, who is out in the yard loading a trebuchet.

const TILE: float = 0.17
const WHITE := Color(1.0, 0.98, 0.93)
const BLUE := Color(0.13, 0.24, 0.52)
const NIGHT := Color(0.07, 0.065, 0.08)
const EBONY := Color(0.3, 0.27, 0.25)
## What goes with which room.
const WALLS: Dictionary[String, Array] = {
	"hall": ["king", "china", "clock", "mirror"],
	"study": ["king", "clock", "noses", "china"],
	"bedchamber": ["mirror", "king", "clock"],
	"kitchen": ["china", "eels", "pans"],
	"store": ["net", "eels", "oars"],
	"cellar": ["eels"],
	"passage": ["king", "oars"],
	"tiled": ["pipes", "towels"],
}


static func furnish(
	to: Backing, r: Dictionary, box: Rect2, look: String, holes: Array[Rect2], parts: Dictionary
) -> void:
	var foot: float = box.position.y + 0.1
	var top: float = box.end.y - 0.28
	var turn: int = to.turn % 89
	var taken: Array[Rect2] = holes.duplicate()
	if look in ["kitchen", "tiled", "hall"]:
		_delft(to, box, holes, 1.55 if look == "tiled" else 0.86, parts)
	var things: Array = WALLS.get(look, ["king"])
	if to.castle_id() == "painted-house" and look in ["hall", "study", "bedchamber"]:
		things = ["noses", "noses", "king"]
	var spots: Array[float] = Decor._free(box, taken, 0.92, 0.62)
	for i: int in mini(spots.size(), 3):
		_hang(
			to,
			str(things[(i + turn) % things.size()]),
			Vector2(spots[i], foot),
			top,
			turn + i,
			parts
		)
	if look in ["bedchamber", "hall", "study"]:
		for h: Rect2 in holes:
			if h.position.y > foot + 0.3:
				_curtains(to, h, parts)
	if not r.has("torch") and not r.has("hearth") and not to.unlit:
		for x: float in Lodge._lit(box):
			_lamp(to, Vector2(x, top + 0.12), 0.42 if box.size.y > 2.2 else 0.2, parts)


static func _hang(
	to: Backing, what: String, at: Vector2, top: float, n: int, parts: Dictionary
) -> void:
	match what:
		"king":
			_late_king(to, Vector2(at.x, minf(at.y + 1.72, top - 0.42)), parts)
		"china":
			_china(to, Vector2(at.x, at.y + 1.5), parts)
		"clock":
			_clock(to, at, parts)
		"mirror":
			_mirror(to, Vector2(at.x, at.y + 1.6), parts)
		"noses":
			_noses(to, Vector2(at.x, at.y + 1.6), n, parts)
		"eels":
			_eels(to, Vector2(at.x, top), parts)
		"pans":
			_pans(to, Vector2(at.x, at.y + 1.75), parts)
		"net":
			_net(to, Vector2(at.x, top), parts)
		"oars":
			_oars(to, at, parts)
		"pipes":
			_pipes(to, at, top, parts)
		"towels":
			_towels(to, Vector2(at.x, at.y + 1.85), parts)


# ----------------------------------------------------------------- light ---
static func _lamp(to: Backing, top: Vector2, drop: float, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = hash(str(top))
	b.on("iron").tube(PackedVector3Array([Vector3.ZERO, Vector3(0, -drop, 0)]), 0.009, 5)
	Fenland.lamp(b, Transform3D(Basis.IDENTITY, Vector3(0, -drop, 0)), 0.8)
	b.move(Transform3D.IDENTITY)
	var p: Backing.Patch = to._patch(b, Vector3(top.x, top.y, Backing.Z + 0.5), parts)
	var l := OmniLight3D.new()
	l.position = Vector3(0, -drop - 0.25, 0.42)
	l.light_color = Color(1.0, 0.83, 0.62)
	l.light_energy = 0.46 * float(Data.look.get("lamps", 1.0))
	l.omni_range = 3.5
	l.omni_attenuation = 1.15
	p.node.add_child(l)


# ----------------------------------------------------------------- china ---
static func _delft(
	to: Backing, box: Rect2, holes: Array[Rect2], tall: float, parts: Dictionary
) -> void:
	var cols: int = maxi(1, int(box.size.x / TILE))
	var rows: int = int(tall / TILE)
	const PER: int = 5
	for block: int in range(0, cols, PER):
		var b := Bundle.new()
		b.rng.seed = hash(str(box) + str(block))
		var at := Vector2(box.position.x + (block + PER * 0.5) * TILE, box.position.y + 0.1)
		for i: int in range(block, mini(cols, block + PER)):
			for j: int in rows:
				var p := Vector2((i + 0.5) * TILE + box.position.x, at.y + (j + 0.5) * TILE)
				var clear: bool = b.rng.randf() > 0.035
				for h: Rect2 in holes:
					clear = clear and not h.grow(0.2).has_point(p)
				if clear:
					_tile(b, p - at)
		if not b.kits.is_empty():
			to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## A ship, a windmill, a dog or a relative. At this distance, a blue smudge,
## which is what they are close to as well.
static func _tile(b: Bundle, p: Vector2) -> void:
	var h: float = TILE * 0.5 - 0.004
	b.on("glaze", WHITE, 0.06).box(
		Vector3(p.x - h, p.y - h, 0.0), Vector3(p.x + h, p.y + h, 0.04), 0.006
	)
	for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		b.on("glaze", BLUE, 0.2).box(
			Vector3(p.x + q.x * h * 0.8 - 0.009, p.y + q.y * h * 0.8 - 0.009, 0.036),
			Vector3(p.x + q.x * h * 0.8 + 0.009, p.y + q.y * h * 0.8 + 0.009, 0.0425),
			0.0
		)
	var kind: int = b.rng.randi() % 5
	if kind == 4:
		return
	var ink: MeshKit = b.on("glaze", BLUE, 0.25)
	ink.slab(
		(
			[
				PackedVector2Array(
					[p + Vector2(-0.03, -0.02), p + Vector2(0.03, -0.02), p + Vector2(0.0, 0.035)]
				),
				PackedVector2Array(
					[
						p + Vector2(-0.035, -0.015),
						p + Vector2(0.03, -0.015),
						p + Vector2(0.036, 0.004),
						p + Vector2(-0.03, 0.004)
					]
				),
				PackedVector2Array(
					[
						p + Vector2(-0.012, -0.03),
						p + Vector2(0.012, -0.03),
						p + Vector2(0.008, 0.03),
						p + Vector2(-0.008, 0.03)
					]
				),
				PackedVector2Array(
					[
						p + Vector2(-0.02, -0.02),
						p + Vector2(0.022, -0.02),
						p + Vector2(0.024, 0.02),
						p + Vector2(-0.018, 0.024)
					]
				)
			]
			as Array[PackedVector2Array]
		)[kind],
		0.036,
		0.0425,
		0.0
	)


static func _plate(b: Bundle, at: Vector3, r: float) -> void:
	var stand := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5 - 0.14), at)
	b.place("glaze", stand, WHITE).lathe(
		PackedVector2Array(
			[Vector2(0.0, 0.0), Vector2(r * 0.6, 0.004), Vector2(r, 0.026), Vector2(r, 0.034)]
		),
		Vector3.ZERO,
		16
	)
	for e: Array in [[0.84, 0.026, 0.035], [0.5, 0.012, 0.03]]:
		b.place("glaze", stand, BLUE).lathe(
			Props.ring(r * float(e[0]), float(e[1]), 0.012, r * float(e[2]) * 4.0), Vector3.ZERO, 16
		)
	b.place("glaze", stand, BLUE).lump(Vector3(0, 0.012, 0), Vector3(r * 0.25, 0.008, r * 0.2), 9)
	b.move(Transform3D.IDENTITY)


static func _china(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(at.x * 13.0)
	for y: float in [0.0, 0.42]:
		b.on("oak", EBONY * 2.0).box(Vector3(-0.42, y - 0.03, 0.0), Vector3(0.42, y, 0.17), 0.01)
		b.on("oak", EBONY * 2.0).box(
			Vector3(-0.42, y + 0.05, 0.13), Vector3(0.42, y + 0.07, 0.15), 0.005
		)
		for k: int in 3:
			if y > 0.1 and k == 1 and b.rng.randf() < 0.5:
				# The good jug.
				b.on("glaze", WHITE, 0.0).lathe(
					PackedVector2Array(
						[
							Vector2(0.05, 0),
							Vector2(0.09, 0.09),
							Vector2(0.045, 0.19),
							Vector2(0.06, 0.25)
						]
					),
					Vector3(0, y, 0.09),
					12
				)
				b.on("glaze", BLUE, 0.0).lathe(
					Props.ring(0.088, y + 0.07, 0.04), Vector3(0, 0, 0.09), 12
				)
				continue
			_plate(b, Vector3((k - 1) * 0.27, y + 0.13, 0.06), 0.125)
	for x: float in [-0.42, 0.42]:
		b.on("oak", EBONY * 2.0).box(
			Vector3(x - 0.02, -0.1, 0.0), Vector3(x + 0.02, 0.72, 0.17), 0.01
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


# -------------------------------------------------------------- mourning ---
static func _late_king(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var tall: float = 0.72
	var frame: Rect2 = Lodge.sitter(
		to,
		{"x": at.x, "of": "king_smug", "tall": tall},
		Rect2(at.x - 1.0, at.y - 1.7, 2.0, 9.0),
		parts
	)
	var b := Bundle.new()
	var w: float = frame.size.x * 0.5 + 0.02
	var y: float = frame.end.y - at.y + 0.08
	Fenwork._swag(b, Vector3(-w, y, 0.1), Vector3(0.0, y + 0.09, 0.12), 0.16, NIGHT)
	Fenwork._swag(b, Vector3(0.0, y + 0.09, 0.12), Vector3(w, y, 0.1), 0.16, NIGHT)
	for sx: float in [-1.0, 1.0]:
		b.on("linen", NIGHT, 0.1).tube(
			PackedVector3Array(
				[
					Vector3(sx * w, y + 0.02, 0.12),
					Vector3(sx * (w + 0.03), y - 0.3, 0.13),
					Vector3(sx * (w - 0.01), y - tall * 0.86, 0.12)
				]
			),
			0.045,
			6,
			0.7
		)
	b.on("linen", NIGHT * 2.0, 0.0).lump(Vector3(0, y + 0.1, 0.14), Vector3(0.08, 0.055, 0.04), 8)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Covered, so that he cannot be seen in it. He never has been.
static func _mirror(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 4
	b.on("gold", Color(0.7, 0.64, 0.55)).box(
		Vector3(-0.32, -0.5, 0.0), Vector3(0.32, 0.5, 0.05), 0.02
	)
	b.on("glaze", Color(0.4, 0.46, 0.5), 0.0).box(
		Vector3(-0.26, -0.44, 0.04), Vector3(0.26, 0.44, 0.056), 0.004
	)
	for i: int in 9:
		var x: float = lerpf(-0.36, 0.3, i / 8.0)
		b.on("linen", NIGHT * 1.3, 0.25).tube(
			PackedVector3Array(
				[
					Vector3(x * 0.9, 0.56, 0.06),
					Vector3(x, 0.2, 0.1),
					Vector3(x * 1.06, -0.42 + 0.3 * absf(x - 0.12), 0.1)
				]
			),
			0.052,
			6
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


## Stopped at the moment he died. It has been wrong for eleven years.
static func _clock(to: Backing, foot: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	var wood := Color(0.52, 0.34, 0.24)
	b.on("wood", wood, 0.0).box(Vector3(-0.27, 0.0, 0.0), Vector3(0.27, 0.42, 0.3), 0.025)
	b.on("wood", wood, 0.0).box(Vector3(-0.19, 0.42, 0.0), Vector3(0.19, 1.4, 0.24), 0.02)
	b.on("wood", wood * 1.3, 0.0).box(Vector3(-0.12, 0.52, 0.23), Vector3(0.12, 1.28, 0.255), 0.015)
	b.on("wood", wood, 0.0).box(Vector3(-0.27, 1.4, 0.0), Vector3(0.27, 1.94, 0.31), 0.02)
	b.on("wood", wood, 0.0).slab(
		PackedVector2Array([Vector2(-0.32, 1.94), Vector2(0.32, 1.94), Vector2(0.0, 2.12)]),
		0.0,
		0.34,
		0.02
	)
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 1.67, 0.31))
	b.place("wax", face, Color(0.98, 0.95, 0.86)).lathe(
		PackedVector2Array([Vector2(0.2, 0.0), Vector2(0.2, 0.012), Vector2(0.0, 0.013)]),
		Vector3.ZERO,
		22
	)
	b.place("bronze", face, Color(1.3, 1.2, 1.0)).lathe(
		Props.ring(0.2, 0.0, 0.022), Vector3.ZERO, 22
	)
	b.move(Transform3D.IDENTITY)
	for hand: Array in [[1.05, 0.11, 0.014], [-2.6, 0.16, 0.009]]:
		var d := Vector3(sin(hand[0]), cos(hand[0]), 0) * float(hand[1])
		b.on("cinder").tube(
			PackedVector3Array([Vector3(0, 1.67, 0.333), Vector3(0, 1.67, 0.333) + d]), hand[2], 4
		)
	to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)


static func _curtains(to: Backing, h: Rect2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 6
	var w: float = h.size.x * 0.5 + 0.18
	var y: float = h.size.y * 0.5 + 0.16
	b.on("oak", EBONY).tube(
		PackedVector3Array([Vector3(-w - 0.08, y, 0.15), Vector3(w + 0.08, y, 0.15)]), 0.018, 6
	)
	for sx: float in [-1.0, 1.0]:
		for i: int in 3:
			var x: float = sx * (w - i * 0.075)
			b.on("linen", NIGHT * 1.6, 0.2).tube(
				PackedVector3Array(
					[
						Vector3(x, y, 0.15),
						Vector3(sx * (w - i * 0.03), -0.1, 0.17),
						Vector3(sx * (w - i * 0.06), -y - 0.12, 0.16)
					]
				),
				0.05,
				6
			)
	to._patch(b, Vector3(h.get_center().x, h.get_center().y, Backing.Z), parts)


# ----------------------------------------------------------------- trades ---
## Cousin Maarten's studies. He is only sure of noses.
static func _noses(to: Backing, at: Vector2, n: int, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = n + 3
	for q: Rect2 in [
		Rect2(-0.4, -0.1, 0.36, 0.46),
		Rect2(0.04, 0.02, 0.32, 0.36),
		Rect2(0.02, -0.44, 0.38, 0.38),
		Rect2(-0.36, -0.5, 0.3, 0.32)
	]:
		var c: Vector2 = q.get_center()
		b.on("oak", EBONY).box(
			Vector3(q.position.x, q.position.y, 0.0), Vector3(q.end.x, q.end.y, 0.045), 0.012
		)
		b.on("linen", Color(0.3, 0.25, 0.19), 0.2).box(
			Vector3(q.position.x + 0.03, q.position.y + 0.03, 0.04),
			Vector3(q.end.x - 0.03, q.end.y - 0.03, 0.05),
			0.0
		)
		var flesh := Color(0.86, 0.58, 0.46) * b.rng.randf_range(0.75, 1.1)
		var way: float = 1.0 if b.rng.randf() < 0.5 else -1.0
		var bulb: float = b.rng.randf_range(0.035, 0.07)
		b.on("wax", flesh, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(c.x - way * 0.03, c.y + q.size.y * 0.28, 0.05),
					Vector3(c.x + way * 0.03, c.y - 0.02, 0.055)
				]
			),
			bulb * 0.55,
			7,
			1.5
		)
		b.on("wax", flesh * Color(1.1, 0.85, 0.85), 0.0).lump(
			Vector3(c.x + way * 0.03, c.y - 0.04, 0.055), Vector3(bulb, bulb * 0.8, 0.02), 9
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _eels(to: Backing, top: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = roundi(top.x * 9.0)
	b.on("oak").tube(
		PackedVector3Array([Vector3(-0.42, 0, 0.18), Vector3(0.42, 0, 0.18)]), 0.022, 6
	)
	for k: int in 6:
		var x: float = -0.36 + k * 0.145
		var l: float = b.rng.randf_range(0.5, 0.95)
		var bend: float = b.rng.randf_range(-0.05, 0.05)
		b.on("leather", Color(0.35, 0.38, 0.3), 0.2).tube(
			PackedVector3Array(
				[
					Vector3(x, 0.03, 0.19),
					Vector3(x + bend, -l * 0.35, 0.2),
					Vector3(x - bend, -l * 0.7, 0.19),
					Vector3(x + bend * 1.6, -l, 0.2)
				]
			),
			0.032,
			7,
			0.45
		)
	to._patch(b, Vector3(top.x, top.y, Backing.Z), parts)


static func _pans(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("oak", EBONY * 2.0).box(Vector3(-0.45, -0.03, 0.0), Vector3(0.45, 0.04, 0.03), 0.01)
	for k: int in 3:
		var x: float = -0.3 + k * 0.3
		var r: float = [0.15, 0.12, 0.09][k]
		b.on("iron").tube(
			PackedVector3Array([Vector3(x, 0.0, 0.05), Vector3(x, -0.24, 0.05)]), 0.013, 5
		)
		(
			b
			. place(
				"bronze",
				Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(x, -0.24 - r, 0.03)),
				Color(1.5, 1.0, 0.75)
			)
			. lathe(
				PackedVector2Array(
					[
						Vector2(r, 0.0),
						Vector2(r, 0.05),
						Vector2(r * 0.95, 0.055),
						Vector2(0.0, 0.05)
					]
				),
				Vector3.ZERO,
				18
			)
		)
		b.move(Transform3D.IDENTITY)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)


static func _net(to: Backing, top: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.rng.seed = 12
	const N: int = 7
	var at := func(i: int, j: int) -> Vector3:
		var u: float = i / float(N) * 2.0 - 1.0
		var v: float = j / float(N)
		return Vector3(
			u * 0.46 * (1.0 - v * 0.35),
			-v * 1.05 - 0.16 * (1.0 - u * u) * (1.0 - v),
			0.12 + 0.05 * sin(u * 4.0 + v * 3.0)
		)
	for i: int in N + 1:
		var down := PackedVector3Array()
		var across := PackedVector3Array()
		for j: int in N + 1:
			down.append(at.call(i, j))
			across.append(at.call(j, i))
		b.on("rope", Color(0.7, 0.64, 0.55), 0.1).tube(down, 0.009, 4)
		b.on("rope", Color(0.7, 0.64, 0.55), 0.1).tube(across, 0.009, 4)
	for i: int in 4:
		b.on("bark", Color(1.3, 1.1, 0.9), 0.1).lump(
			at.call(i * 2, 0), Vector3(0.05, 0.035, 0.035), 7
		)
	to._patch(b, Vector3(top.x, top.y, Backing.Z), parts)


static func _oars(to: Backing, foot: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(sx * 0.3, 0.03, 0.22)
		var c := Vector3(-sx * 0.16, 1.9, 0.08)
		b.on("wood", Color(0.9, 0.84, 0.74), 0.05).tube(PackedVector3Array([a, c]), 0.025, 6)
		var turn := Basis(Vector3(0, 0, 1), sx * 0.24)
		b.place("wood", Transform3D(turn, c), Color(0.9, 0.84, 0.74)).box(
			Vector3(-0.075, -0.42, -0.012), Vector3(0.075, 0.05, 0.012), 0.008, true
		)
		b.move(Transform3D.IDENTITY)
	to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)


## Brass, warm to the touch, and humming in B flat.
static func _pipes(to: Backing, foot: Vector2, top: float, parts: Dictionary) -> void:
	var b := Bundle.new()
	var tall: float = top - foot.y
	var brass := Color(1.35, 1.15, 0.8)
	for x: float in [-0.18, 0.0]:
		b.on("bronze", brass, 0.05).tube(
			PackedVector3Array([Vector3(x, 0, 0.12), Vector3(x, tall, 0.12)]), 0.05, 9
		)
		for y: float in [0.3, tall * 0.55, tall - 0.2]:
			b.on("bronze", brass * 0.85, 0.0).lathe(
				Props.ring(0.062, y, 0.06), Vector3(x, 0, 0.12), 10
			)
	b.on("bronze", brass, 0.0).tube(
		PackedVector3Array(
			[
				Vector3(0.0, 1.25, 0.14),
				Vector3(0.28, 1.25, 0.16),
				Vector3(0.3, 1.16, 0.26),
				Vector3(0.3, 1.04, 0.28)
			]
		),
		0.035,
		8
	)
	(
		b
		. place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(-0.09, 1.55, 0.2)))
		. lathe(Props.ring(0.13, 0.0, 0.025, 0.02), Vector3.ZERO, 16)
	)
	b.move(Transform3D.IDENTITY)
	for k: int in 3:
		var d := Vector3(cos(k * PI / 3.0), sin(k * PI / 3.0), 0) * 0.13
		var c := Vector3(-0.09, 1.55, 0.21)
		b.on("iron").tube(PackedVector3Array([c - d, c + d]), 0.011, 5)
	to._patch(b, Vector3(foot.x, foot.y, Backing.Z), parts)


static func _towels(to: Backing, at: Vector2, parts: Dictionary) -> void:
	var b := Bundle.new()
	b.on("oak").tube(
		PackedVector3Array([Vector3(-0.44, 0, 0.12), Vector3(0.44, 0, 0.12)]), 0.022, 6
	)
	for k: int in 3:
		var x: float = -0.28 + k * 0.28
		b.on("linen", [WHITE, Color(0.62, 0.2, 0.2), WHITE][k], 0.04).box(
			Vector3(x - 0.11, -0.62 - 0.06 * (k % 2), 0.09), Vector3(x + 0.11, 0.03, 0.155), 0.02
		)
		b.on("linen", BLUE, 0.0).box(
			Vector3(x - 0.112, -0.52, 0.1), Vector3(x + 0.112, -0.48, 0.159), 0.004
		)
	to._patch(b, Vector3(at.x, at.y, Backing.Z), parts)
