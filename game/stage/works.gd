# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Works
extends RefCounted
## The larger works of carpenters, millwrights and masons: parts with a
## shape of their own that hold a castle up, or fail to.

const KNOWN: Array[String] = [
	"timber",
	"planking",
	"gable",
	"nave_roof",
	"cap",
	"sails",
	"staddle",
	"voussoir",
	"keystone",
	"flyer",
	"pinnacle",
	"pole",
	"prop",
	"chock",
	"crane",
	"counterweight",
	"scale_beam",
	"scale_pan",
]
## Things that stand out in front of the castle, by how much.
const FORWARD: Dictionary = {"sails": 1.62}


static func build(b: Bundle, spec: Dictionary, z: Vector2) -> void:
	var s: Vector2 = spec["size"]
	var o: PackedVector2Array = Forge._outline(spec)
	match str(spec["style"]):
		"timber":
			_timber(b, s, z)
		"planking":
			_planking(b, s, z)
		"gable":
			_roof(b, o, z, true)
		"nave_roof":
			_roof(b, o, z, false)
		"cap":
			_cap(b, o, s)
		"sails":
			_sails(b, s, float(spec.get("blade", 1.0)))
		"staddle":
			_staddle(b, s)
		"voussoir":
			_wedge(b, o, z)
		"keystone":
			_keystone(b, o, s, z)
		"flyer":
			_flyer(b, o, z)
		"pinnacle":
			_pinnacle(b, s)
		"pole":
			_pole(b, s)
		"prop":
			_prop(b, s)
		"chock":
			_chock(b, s)
		"crane":
			_crane(b, s)
		"counterweight":
			_counterweight(b, s)
		"scale_beam":
			_scale_beam(b, s)
		"scale_pan":
			_scale_pan(b, s)


# ----------------------------------------------------------------- tools ---
static func boards(
	b: Bundle, surface: String, o: PackedVector2Array, z0: float, z1: float, wide: float, up: bool
) -> void:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector2 in o:
		lo = lo.min(p)
		hi = hi.max(p)
	var from: float = lo.x if up else lo.y
	var to: float = hi.x if up else hi.y
	var n: int = maxi(1, roundi((to - from) / wide))
	for k: int in n:
		var a: float = lerpf(from, to, k / float(n)) + 0.004
		var c: float = lerpf(from, to, (k + 1) / float(n)) - 0.004
		var strip: PackedVector2Array = MeshKit.clip(
			o, MeshKit.rect(a, -99, c, 99) if up else MeshKit.rect(-99, a, 99, c)
		)
		if strip.size() < 3 or MeshKit.area(strip) < 0.002:
			continue
		var w: MeshKit = b.on(surface, Color.WHITE, 0.15)
		w.turn_uv = up
		w.slab(strip, z0, z1 + b.rng.randf_range(-0.012, 0.012), 0.012, true)


## A bar from `a` to `c`, `thick` deep on the inner side.
static func bar(
	b: Bundle, surface: String, a: Vector2, c: Vector2, thick: float, z0: float, z1: float
) -> void:
	var d: Vector2 = (c - a).normalized()
	var n := Vector2(-d.y, d.x) * thick
	var poly := PackedVector2Array([a, c, c + n, a + n])
	if MeshKit.area(poly) < 0.0:
		poly.reverse()
	b.on(surface, Color.WHITE, 0.1).slab(poly, z0, z1, 0.02, true)


## Courses of slate up a slope, from its eaves at `a` to its ridge at `c`.
static func slates(b: Bundle, a: Vector2, c: Vector2, z0: float, z1: float) -> void:
	var d: Vector2 = c - a
	var long: float = d.length()
	d /= long
	var n := Vector2(-d.y, d.x)
	if n.y < 0.0:
		n = -n
	var rows: int = maxi(2, roundi(long / 0.27))
	var cols: int = maxi(3, roundi((z1 - z0) / 0.32))
	for r: int in rows:
		var t0: float = long * r / rows - (0.07 if r == 0 else 0.0)
		var t1: float = minf(long + 0.03, long * (r + 1.45) / rows)
		for k: int in cols + r % 2:
			var off: float = 0.5 * (r % 2)
			var za: float = clampf(lerpf(z0, z1, (k - off) / cols), z0, z1) + 0.006
			var zb: float = clampf(lerpf(z0, z1, (k - off + 1.0) / cols), z0, z1) - 0.006
			if zb - za < 0.03 or b.rng.randf() < 0.012:
				continue
			var w: MeshKit = b.on("slate", Color.WHITE, 0.2)
			var slip: float = b.rng.randf() * 0.035
			var lift: float = 0.034 + b.rng.randf() * 0.016
			var p0: Vector2 = a + d * (t0 - slip)
			var p1: Vector2 = a + d * t1
			var q0: Vector2 = p0 + n * lift
			var q1: Vector2 = p1 + n * 0.012
			var top: Array[Vector3] = [
				Vector3(q0.x, q0.y, zb),
				Vector3(q0.x, q0.y, za),
				Vector3(q1.x, q1.y, za),
				Vector3(q1.x, q1.y, zb)
			]
			var under := Vector3(p0.x, p0.y, 0.0)
			if d.x > 0.0:
				w.quad(top[1], top[0], top[3], top[2], 1.0, 0.0)
				w.quad(
					under + Vector3(0, 0, za), under + Vector3(0, 0, zb), top[0], top[1], 0.4, 1.0
				)
			else:
				w.quad(top[0], top[1], top[2], top[3], 1.0, 0.0)
				w.quad(
					under + Vector3(0, 0, zb), under + Vector3(0, 0, za), top[1], top[0], 0.4, 1.0
				)
			# The edge the audience sees.
			if zb > z1 - 0.05:
				var poly := PackedVector2Array([p0, p1, q1, q0])
				if MeshKit.area(poly) < 0.0:
					poly.reverse()
				w.slab(poly, zb - 0.02, zb, 0.004)


# ----------------------------------------------------------------- walls ---
## The end of a half-timbered wall: two posts with daub between them.
static func _timber(b: Bundle, s: Vector2, z: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var post: float = 0.3
	for zz: float in [z.y - post, (z.x + z.y - post) * 0.5, z.x]:
		var w: MeshKit = b.on("oak", Color.WHITE, 0.12)
		w.turn_uv = true
		w.box(Vector3(-hw, -hh, zz), Vector3(hw, hh, zz + post), 0.03, true)
	b.on("plaster", Color(1.02, 0.98, 0.9), 0.04).box(
		Vector3(-hw * 0.7, -hh, z.x + post * 0.5), Vector3(hw * 0.7, hh, z.y - post * 0.5), 0.01
	)
	for sx: float in [-1.0, 1.0]:
		b.on("oak").box(
			Vector3(sx * hw * 0.84 - hw * 0.14, hh - 0.16, z.x + 0.05),
			Vector3(sx * hw * 0.84 + hw * 0.14, hh - 0.01, z.y - 0.05),
			0.015
		)
	# Pegs.
	for y: float in [-hh + 0.12, hh - 0.12]:
		b.on("wood").lump(Vector3(0.05, y, z.y), Vector3(0.022, 0.022, 0.018), 7)


static func _planking(b: Bundle, s: Vector2, z: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var n: int = 8
	for k: int in n:
		var w: MeshKit = b.on("oak", Color(0.95, 0.93, 0.9), 0.16)
		w.turn_uv = true
		var gap: float = 0.0 if k < n - 1 else 0.02
		w.box(
			Vector3(-hw * 0.4, -hh, lerpf(z.x, z.y - 0.14, k / float(n)) + 0.006),
			Vector3(
				hw * 0.4, hh - b.rng.randf() * 0.03, lerpf(z.x, z.y - 0.14, (k + 1.0) / n) - gap
			),
			0.01,
			true
		)
	var w: MeshKit = b.on("wood", Color(0.9, 0.9, 0.9))
	w.turn_uv = true
	w.box(Vector3(-hw, -hh, z.y - 0.15), Vector3(hw, hh, z.y), 0.025, true)
	for y: float in [-hh * 0.6, hh * 0.6]:
		b.on("wood").box(
			Vector3(-hw * 0.9, y - 0.06, z.x + 0.04), Vector3(hw * 0.9, y + 0.06, z.y - 0.12), 0.012
		)


# ----------------------------------------------------------------- roofs ---
static func _roof(b: Bundle, o: PackedVector2Array, z: Vector2, gable: bool) -> void:
	var out := Vector2(z.x - 0.16, z.y + 0.16)
	var core: PackedVector2Array = MeshKit.inset(o, 0.03)
	if gable:
		b.on("plaster", Color(1.0, 0.96, 0.88), 0.03).slab(core, z.x, z.y - 0.1, 0.02, true)
	else:
		boards(b, "oak", core, z.x, z.y - 0.06, 0.42, true)
	for k: int in o.size():
		var a: Vector2 = o[k]
		var c: Vector2 = o[(k + 1) % o.size()]
		# Counter-clockwise: an edge that runs left has the sky above it.
		if c.x > a.x - 0.05:
			continue
		var steep: float = absf((c.y - a.y) / (c.x - a.x))
		if steep > 6.0:
			continue
		var lo: Vector2 = a if a.y <= c.y else c
		var hi: Vector2 = c if a.y <= c.y else a
		slates(b, lo, hi, out.x, out.y)
		var d: Vector2 = (hi - lo).normalized()
		var down: Vector2 = Vector2(d.y, -d.x) if d.x > 0.0 else Vector2(-d.y, d.x)
		var poly := PackedVector2Array([lo, hi, hi + down * 0.16, lo + down * 0.16])
		if MeshKit.area(poly) < 0.0:
			poly.reverse()
		b.on("oak").slab(poly, out.y - 0.1, out.y - 0.02, 0.02, true)
	if gable:
		# Studs and a collar, as in the storey below.
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for p: Vector2 in o:
			lo = lo.min(p)
			hi = hi.max(p)
		b.on("oak").box(
			Vector3(lo.x + 0.1, lo.y, z.y - 0.12), Vector3(hi.x - 0.1, lo.y + 0.15, z.y), 0.02
		)
		for t: float in [0.3, 0.5, 0.7]:
			var x: float = lerpf(lo.x, hi.x, t)
			var stud: PackedVector2Array = MeshKit.clip(
				core, MeshKit.rect(x - 0.06, lo.y, x + 0.06, hi.y)
			)
			if stud.size() >= 3:
				b.on("oak").slab(stud, z.y - 0.12, z.y - 0.02, 0.015)
	else:
		# Rafter ends and purlins, seen from inside the church.
		for k: int in o.size():
			var a: Vector2 = o[k]
			var c: Vector2 = o[(k + 1) % o.size()]
			if c.x > a.x + 0.4 and absf(c.y - a.y) > 0.5:
				var n: int = 6
				for i: int in n:
					var p: Vector2 = a.lerp(c, (i + 0.5) / n)
					b.on("wood").box(
						Vector3(p.x - 0.1, p.y - 0.13, z.x),
						Vector3(p.x + 0.1, p.y + 0.07, z.y + 0.05),
						0.02
					)


## A mill's cap: a boat upside down, turned to face the weather once a year.
static func _cap(b: Bundle, o: PackedVector2Array, s: Vector2) -> void:
	boards(b, "oak", o, -1.45, 1.3, 0.24, true)
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("wood").box(Vector3(-hw - 0.08, -hh, -1.5), Vector3(hw + 0.08, -hh + 0.2, 1.4), 0.03, true)
	b.on("wood").box(
		Vector3(-hw * 0.87, hh - 0.14, -1.5), Vector3(hw * 0.87, hh + 0.02, 1.4), 0.03, true
	)
	# The windshaft comes out through here.
	b.place("wood", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0.05, 0))).lathe(
		PackedVector2Array([Vector2(0.23, 1.2), Vector2(0.2, 1.72), Vector2(0.0, 1.72)]),
		Vector3.ZERO,
		14
	)
	for q: float in [1.34, 1.52]:
		b.place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0.05, 0))).lathe(
			Props.ring(0.225, q, 0.06), Vector3.ZERO, 16
		)
	b.move(Transform3D.IDENTITY)
	for sx: float in [-1.0, 1.0]:
		b.on("cinder").box(
			Vector3(sx * 1.15 - 0.2, -0.16, 1.3), Vector3(sx * 1.15 + 0.2, 0.3, 1.32), 0.004
		)
		b.on("wood").box(
			Vector3(sx * 1.15 - 0.25, -0.22, 1.3), Vector3(sx * 1.15 + 0.25, -0.16, 1.38), 0.01
		)


static func _sails(b: Bundle, s: Vector2, blade: float) -> void:
	var far: float = s.x * 0.5
	var half: float = blade * 0.5
	var z: float = float(FORWARD["sails"])
	for k: int in 4:
		var turn := Transform3D(Basis(Vector3(0, 0, 1), k * PI * 0.5), Vector3(0, 0, z))
		# The stock, and the lattice it carries.
		b.place("wood", turn).box(
			Vector3(0.0, -0.09, -0.08 + 0.02 * (k % 2)), Vector3(far, 0.09, 0.08), 0.02, true
		)
		for y: float in [-half + 0.02, -half * 0.45, half * 0.45, half - 0.02]:
			b.place("oak", turn).box(
				Vector3(0.95, y - 0.022, -0.03), Vector3(far - 0.04, y + 0.022, 0.02), 0.006, true
			)
		var n: int = 11
		for i: int in n:
			var x: float = lerpf(0.97, far - 0.06, i / float(n - 1))
			b.place("oak", turn).box(
				Vector3(x - 0.02, -half, -0.02), Vector3(x + 0.02, half, 0.035), 0.006, true
			)
		# Canvas on three of them. The fourth is being discussed.
		if k == 2:
			continue
		var end: float = far - 0.1 - 0.55 * (k % 3)
		var rows: Array[PackedVector3Array] = []
		for i: int in 9:
			var x: float = lerpf(1.02, end, i / 8.0)
			var belly: float = 0.05 + 0.035 * sin(i * 2.1 + k)
			var row := PackedVector3Array()
			for j: int in 5:
				var t: float = j / 4.0
				var y: float = lerpf(-half + 0.03, half - 0.03, t)
				row.append(Vector3(x, y, 0.075 + belly * sin(PI * t)))
			row.reverse()
			rows.append(row)
		b.place("linen", turn, Color(1.08, 0.96, 0.76)).skin(rows, false)
		b.place("linen", turn, Color(0.98, 0.87, 0.68)).tube(
			PackedVector3Array(
				[
					Vector3(end, -half, 0.05),
					Vector3(end + 0.03, 0.0, 0.08),
					Vector3(end, half, 0.05)
				]
			),
			0.045,
			7
		)
	b.move(Transform3D.IDENTITY)
	b.on("wood").box(Vector3(-0.24, -0.24, z - 0.2), Vector3(0.24, 0.24, z + 0.16), 0.05, true)
	b.on("iron").box(Vector3(-0.27, -0.06, z - 0.05), Vector3(0.27, 0.06, z + 0.18), 0.02)
	b.on("iron").box(Vector3(-0.06, -0.27, z - 0.05), Vector3(0.06, 0.27, z + 0.175), 0.02)
	b.on("iron").lump(Vector3(0, 0, z + 0.2), Vector3(0.11, 0.11, 0.08), 12)


static func _staddle(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var y0: float = -s.y * 0.5
	for z: float in [0.72, -0.78]:
		b.on("stone", Color(0.98, 0.98, 0.95)).lathe(
			PackedVector2Array(
				[
					Vector2(r, y0 - 0.1),
					Vector2(r * 0.95, y0 + 0.1),
					Vector2(r * 0.6, s.y * 0.5 - 0.2)
				]
			),
			Vector3(0, 0, z),
			12
		)
		b.on("stone", Color(1.02, 1.0, 0.96)).lathe(
			PackedVector2Array(
				[
					Vector2(0.0, s.y * 0.5 - 0.22),
					Vector2(r * 1.55, s.y * 0.5 - 0.2),
					Vector2(r * 1.75, s.y * 0.5 - 0.13),
					Vector2(r * 1.3, s.y * 0.5 - 0.03),
					Vector2(r * 0.6, s.y * 0.5),
					Vector2(0.0, s.y * 0.5)
				]
			),
			Vector3(0, 0, z),
			14
		)


# ----------------------------------------------------------------- stone ---
static func _wedge(b: Bundle, o: PackedVector2Array, z: Vector2) -> void:
	# Three stones deep, so that the vault has joints underneath as well.
	var n: int = 3
	for k: int in n:
		var a: float = lerpf(z.x - 0.06, z.y + 0.06, k / float(n))
		var c: float = lerpf(z.x - 0.06, z.y + 0.06, (k + 1) / float(n))
		b.on("stone", Color(1.03, 1.01, 0.98), 0.1).slab(
			MeshKit.inset(o, 0.012), a + 0.01, c - 0.01, 0.05, true, 0.012
		)


## The stone everything rests on. It has been cracked since the old king.
static func _keystone(b: Bundle, o: PackedVector2Array, s: Vector2, z: Vector2) -> void:
	_wedge(b, o, z)
	var zz: float = z.y + 0.055
	var line: PackedVector2Array = [
		Vector2(-0.3, 0.5),
		Vector2(-0.2, 0.24),
		Vector2(-0.26, 0.08),
		Vector2(-0.12, -0.1),
		Vector2(-0.16, -0.26),
		Vector2(0.02, -0.5)
	]
	for k: int in line.size() - 1:
		var a := Vector2(line[k].x, line[k].y * s.y)
		var c := Vector2(line[k + 1].x, line[k + 1].y * s.y)
		var wide: float = lerpf(0.05, 0.02, k / 4.0)
		bar(b, "cinder", a, c, wide, zz - 0.01, zz + 0.012)
	bar(b, "cinder", Vector2(-0.12, -0.1 * s.y), Vector2(0.24, -0.02), 0.018, zz - 0.01, zz + 0.01)
	# An iron cramp somebody put across it, and thought that was that.
	b.on("iron", Color(1.5, 1.2, 1.0)).box(
		Vector3(-0.42, 0.12, zz), Vector3(0.04, 0.17, zz + 0.03), 0.01
	)
	for x: float in [-0.4, 0.02]:
		b.on("iron", Color(1.5, 1.2, 1.0)).lump(
			Vector3(x, 0.145, zz + 0.02), Vector3(0.045, 0.045, 0.025), 8
		)


static func _flyer(b: Bundle, o: PackedVector2Array, z: Vector2) -> void:
	# Two thin ribs, with daylight between them.
	for sz: Vector2 in [Vector2(z.y - 0.62, z.y - 0.08), Vector2(z.x + 0.08, z.x + 0.62)]:
		boards(b, "stone", o, sz.x, sz.y, 0.52, true)
		for k: int in o.size():
			var a: Vector2 = o[k]
			var c: Vector2 = o[(k + 1) % o.size()]
			if c.x < a.x - 0.3 and absf(c.y - a.y) > 0.4:
				var n: Vector2 = Vector2(a.y - c.y, c.x - a.x).normalized() * -0.09
				if n.y < 0.0:
					n = -n
				var poly := PackedVector2Array([a, c, c + n, a + n])
				if MeshKit.area(poly) < 0.0:
					poly.reverse()
				b.on("stone", Color(1.08, 1.06, 1.02)).slab(
					poly, sz.x - 0.06, sz.y + 0.07, 0.02, true
				)


static func _pinnacle(b: Bundle, s: Vector2) -> void:
	var y0: float = -s.y * 0.5
	for z: float in [0.72, -0.72]:
		b.on("stone").lathe(
			PackedVector2Array(
				[
					Vector2(s.x * 0.52, y0),
					Vector2(s.x * 0.52, y0 + s.y * 0.13),
					Vector2(s.x * 0.4, y0 + s.y * 0.17),
					Vector2(0.05, s.y * 0.5 - 0.06)
				]
			),
			Vector3(0, 0, z),
			4
		)
		for row: int in 4:
			var t: float = (row + 0.7) / 4.6
			var r: float = lerpf(s.x * 0.4, 0.05, t)
			for k: int in 4:
				var a: float = TAU * k / 4.0
				b.on("stone", Color(1.06, 1.04, 1.0)).lump(
					Vector3(sin(a) * r, lerpf(y0 + s.y * 0.17, s.y * 0.5, t), z + cos(a) * r),
					Vector3.ONE * 0.05,
					6
				)
		b.on("stone").lump(Vector3(0, s.y * 0.5, z), Vector3(0.09, 0.08, 0.09), 8)


# ---------------------------------------------------------------- timber ---
static func _pole(b: Bundle, s: Vector2) -> void:
	var hh: float = s.y * 0.5
	for z: float in [0.92, -0.92]:
		b.on("bark", Color(1.3, 1.2, 1.05)).tube(
			PackedVector3Array(
				[
					Vector3(b.rng.randf_range(-0.02, 0.02), -hh, z),
					Vector3(b.rng.randf_range(-0.03, 0.03), 0.0, z),
					Vector3(0, hh + 0.16, z)
				]
			),
			s.x * 0.42,
			9,
			0.84
		)
		for k: int in 5:
			b.on("rope").lathe(
				Props.ring(s.x * 0.42, hh - 0.22 + k * 0.032, 0.03, 0.012), Vector3(0, 0, z), 10
			)
	b.on("bark", Color(1.2, 1.1, 1.0)).tube(
		PackedVector3Array([Vector3(0.02, hh - 0.14, -1.1), Vector3(0.02, hh - 0.14, 1.12)]),
		0.05,
		8
	)


## One of the baulks that has been holding the tower up since the wedding.
static func _prop(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for z: float in [0.55, -0.7]:
		var w: MeshKit = b.on("oak", Color.WHITE, 0.1)
		w.turn_uv = true
		w.box(Vector3(-hw, -hh, z - 0.18), Vector3(hw, hh, z + 0.18), 0.045, true)
		for y: float in [-hh * 0.7, hh * 0.72]:
			b.on("iron").box(
				Vector3(-hw - 0.012, y - 0.045, z - 0.195),
				Vector3(hw + 0.012, y + 0.045, z + 0.195),
				0.01,
				true
			)
		# Wedges, driven in further every spring.
		b.on("wood").box(
			Vector3(-hw - 0.1, hh - 0.07, z - 0.12), Vector3(hw + 0.1, hh, z + 0.21), 0.02, true
		)
	bar(b, "wood", Vector2(-0.05, -hh * 0.4), Vector2(0.05, -hh * 0.4), 0.1, -0.7, 0.55)


## All that stands between Uncle Barnaby and nine tuns of the '98.
static func _chock(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for k: int in 3:
		var z: float = lerpf(-0.86, 0.62, k / 2.0)
		var w: MeshKit = b.on("oak", Color.WHITE, 0.12)
		w.turn_uv = true
		w.box(Vector3(-hw, -hh, z), Vector3(hw, hh, z + 0.3), 0.03, true)
	for y: float in [hh * 0.12, hh * 0.72]:
		b.on("iron", Color(1.3, 1.1, 1.0)).box(
			Vector3(-hw - 0.02, y - 0.05, -0.9), Vector3(hw + 0.02, y + 0.05, 0.95), 0.012, true
		)
	# Painted red, and a hand held up: for those who cannot read, or will not.
	b.on("linen", Color(1.5, 0.3, 0.26)).box(
		Vector3(-hw - 0.004, hh * 0.24, 0.9), Vector3(hw + 0.004, hh * 0.62, 0.932), 0.004
	)


static func _crane(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for z: float in [0.26, -0.26]:
		b.on("oak").box(Vector3(-hw, -hh, z - 0.14), Vector3(hw, hh, z + 0.14), 0.035, true)
	var n: int = 9
	for k: int in n:
		var x: float = lerpf(-hw + 0.5, hw - 0.5, k / float(n - 1))
		b.on("iron").box(
			Vector3(x - 0.05, -hh - 0.015, -0.42), Vector3(x + 0.05, hh + 0.015, 0.42), 0.012, true
		)
	# The wheel the rope runs over, and the pin it runs on.
	var wheel := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(-hw + 0.24, -0.02, 0.0))
	b.place("wood", wheel).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.09),
				Vector2(0.3, -0.09),
				Vector2(0.24, 0.0),
				Vector2(0.3, 0.09),
				Vector2(0.0, 0.09)
			]
		),
		Vector3.ZERO,
		20
	)
	b.place("iron", wheel).lathe(
		PackedVector2Array(
			[Vector2(0.0, -0.46), Vector2(0.045, -0.46), Vector2(0.045, 0.46), Vector2(0.0, 0.46)]
		),
		Vector3.ZERO,
		10
	)
	b.move(Transform3D.IDENTITY)
	b.on("rope").tube(
		PackedVector3Array(
			[
				Vector3(-hw + 0.3, 0.26, 0.0),
				Vector3(-hw * 0.4, hh + 0.12, 0.0),
				Vector3(hw * 0.35, hh + 0.1, 0.0),
				Vector3(hw * 0.7, hh + 0.06, 0.0)
			]
		),
		0.028,
		7
	)


static func _counterweight(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	var top: float = hh - 0.24
	for k: int in 4:
		b.on("oak", Color.WHITE, 0.12).box(
			Vector3(-hw + 0.04, lerpf(-hh, top, k / 4.0) + 0.006, -0.7),
			Vector3(hw - 0.04, lerpf(-hh, top, (k + 1) / 4.0) - 0.006, 0.68),
			0.015,
			true
		)
	for sx: float in [-1.0, 0.0, 1.0]:
		var x: float = sx * (hw - 0.1)
		b.on("wood").box(
			Vector3(x - 0.1, -hh, 0.62), Vector3(x + 0.1, top + 0.06, 0.78), 0.025, true
		)
	for y: float in [-hh * 0.6, top - 0.2]:
		b.on("iron").box(Vector3(-hw, y - 0.04, 0.72), Vector3(hw, y + 0.04, 0.8), 0.01)
	for k: int in 15:
		var x: float = lerpf(-hw + 0.24, hw - 0.24, (k % 5) / 4.0)
		var z: float = lerpf(-0.45, 0.45, (k / 5) / 2.0)
		b.on("stone", Color.WHITE, 0.14).rock(
			Vector3(x, top + 0.02, z), b.rng.randf_range(0.2, 0.27), b.rng, 12
		)


# ---------------------------------------------------------------- scales ---
static func _scale_beam(b: Bundle, s: Vector2) -> void:
	var hw: float = s.x * 0.5
	var hh: float = s.y * 0.5
	for side: float in [-1.0, 1.0]:
		var arm := PackedVector2Array(
			[
				Vector2(0.0, -hh * 1.15),
				Vector2(side * hw, -hh * 0.42),
				Vector2(side * hw, hh * 0.42),
				Vector2(0.0, hh * 1.15)
			]
		)
		if side < 0.0:
			arm.reverse()
		b.on("oak").slab(arm, -0.2, 0.2, 0.04, true)
		for k: int in 5:
			var x: float = side * lerpf(0.9, hw - 0.3, k / 4.0)
			var t: float = lerpf(1.1, 0.5, absf(x) / hw) * hh + 0.02
			b.on("bronze").box(
				Vector3(x - 0.06, -t, -0.23), Vector3(x + 0.06, t, 0.23), 0.015, true
			)
		# Where the pan hangs.
		(
			b
			. place(
				"bronze",
				Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(side * (hw - 0.05), 0, 0))
			)
			. lathe(
				PackedVector2Array(
					[
						Vector2(0.0, -0.3),
						Vector2(0.17, -0.26),
						Vector2(0.17, 0.26),
						Vector2(0.0, 0.3)
					]
				),
				Vector3.ZERO,
				18
			)
		)
		b.move(Transform3D.IDENTITY)
	# The tongue: which way it points is a matter for the courts.
	b.on("gold").slab(
		PackedVector2Array(
			[
				Vector2(-0.09, hh),
				Vector2(0.09, hh),
				Vector2(0.018, hh + 1.15),
				Vector2(-0.018, hh + 1.15)
			]
		),
		0.02,
		0.08,
		0.012,
		true
	)
	b.place("gold", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.3),
				Vector2(0.33, -0.27),
				Vector2(0.33, 0.27),
				Vector2(0.12, 0.31),
				Vector2(0.0, 0.31)
			]
		),
		Vector3.ZERO,
		26
	)
	b.move(Transform3D.IDENTITY)
	b.on("gold").lump(Vector3(0, hh + 1.2, 0.05), Vector3(0.06, 0.06, 0.04), 10)


static func _scale_pan(b: Bundle, s: Vector2) -> void:
	var r: float = s.x * 0.5
	var hh: float = s.y * 0.5
	b.on("bronze", Color(1.5, 1.35, 1.05), 0.0).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -hh - 0.12),
				Vector2(r * 0.5, -hh - 0.08),
				Vector2(r * 0.86, -hh * 0.3),
				Vector2(r, hh * 0.8),
				Vector2(r + 0.03, hh),
				Vector2(r - 0.03, hh + 0.01),
				Vector2(r * 0.93, hh * 0.9),
				Vector2(0.0, hh * 0.9)
			]
		),
		Vector3.ZERO,
		36,
		0.66
	)
	b.on("gold").lathe(Props.ring(r + 0.02, hh - 0.045, 0.05, 0.012), Vector3.ZERO, 36, 0.66)
	for k: int in 14:
		var a: float = TAU * k / 14.0
		b.on("gold").lump(
			Vector3(sin(a) * r * 0.99, hh * 0.35, cos(a) * r * 0.99 * 0.66), Vector3.ONE * 0.04, 8
		)
