# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name EngineView
extends Node3D
## The trebuchet. Its pose is a pure function of the swing phase (see
## TrebuchetModel), plus a little shake and sway that means nothing.

var model: TrebuchetModel
var phase: float = 0.0
var stones: int = 3
## 0-1: how hard the timbers are working.
var strain: float = 0.0
var loaded: bool = true

var _arm: Node3D
var _weight: Node3D
var _weight_stones: Array[Node3D] = []
var _pouch: Node3D
var _cords: Array[MeshInstance3D] = []
var _wheel: Node3D
var _frame: Node3D
var _payload: Node3D
var _sway: float = 0.0
var _sway_v: float = 0.0
var _last_hinge: Vector2 = Vector2.ZERO
var _after: float = 0.0


func setup(m: TrebuchetModel) -> void:
	model = m
	_frame = Node3D.new()
	add_child(_frame)
	_frame.add_child(_build_frame().instance())
	_arm = Node3D.new()
	_frame.add_child(_arm)
	_arm.position = Vector3(0, m.pivot_height, 0)
	_arm.add_child(_build_arm().instance())
	_weight = Node3D.new()
	_frame.add_child(_weight)
	_weight.add_child(_build_basket().instance())
	for k: int in 5:
		var b := Bundle.new()
		b.rng.seed = 40 + k
		var rings := PackedVector2Array()
		for i: int in 8:
			var a: float = PI * i / 7.0
			rings.append(Vector2(sin(a) * 0.27 * b.rng.randf_range(0.9, 1.08), -cos(a) * 0.23))
		b.on("rubble", Color(1.25, 1.2, 1.12)).lathe(rings, Vector3.ZERO, 10)
		var s: MeshInstance3D = b.instance()
		s.position = [
			Vector3(-0.3, -0.66, 0.2),
			Vector3(0.28, -0.68, -0.15),
			Vector3(0.0, -0.36, 0.12),
			Vector3(-0.32, -0.24, -0.16),
			Vector3(0.3, -0.18, 0.2)
		][k]
		s.rotation = Vector3(k, k * 2.0, k * 0.7)
		_weight.add_child(s)
		_weight_stones.append(s)
	_wheel = Node3D.new()
	_wheel.position = Vector3(-1.35, 0.95, 0.0)
	_frame.add_child(_wheel)
	_wheel.add_child(_build_windlass().instance())
	_pouch = Node3D.new()
	_frame.add_child(_pouch)
	var pb := Bundle.new()
	pb.on("leather").lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.36),
				Vector2(0.24, -0.3),
				Vector2(0.4, -0.1),
				Vector2(0.43, 0.02),
				Vector2(0.38, 0.0),
				Vector2(0.0, -0.3)
			]
		),
		Vector3.ZERO,
		12,
		0.8
	)
	_pouch.add_child(pb.instance())
	for k: int in 2:
		var c := MeshInstance3D.new()
		var kit := MeshKit.new()
		kit.tube(
			PackedVector3Array([Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(1.0, 0, 0)]), 0.022, 6
		)
		c.mesh = kit.commit(Forge.material("rope"))
		_frame.add_child(c)
		_cords.append(c)
	pose(0.0)


# ----------------------------------------------------------------- parts ---
func _build_frame() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 77
	var h: float = model.pivot_height
	for z: float in [-0.95, 0.95]:
		# Sill, two legs, a brace each way, and pegs.
		b.on("oak").box(Vector3(-2.3, 0.02, z - 0.16), Vector3(2.3, 0.3, z + 0.16), 0.04, true)
		for sx: float in [-1.0, 1.0]:
			_strut(b, Vector2(sx * 1.55, 0.28), Vector2(sx * 0.13, h + 0.12), z, 0.13, 0.13)
			_strut(b, Vector2(sx * 0.95, 0.28), Vector2(sx * 0.55, h * 0.56), z, 0.075, 0.1)
		_strut(b, Vector2(-1.0, h * 0.45), Vector2(1.0, h * 0.45), z, 0.085, 0.09)
		b.on("iron").box(
			Vector3(-0.24, h - 0.16, z - 0.17), Vector3(0.24, h + 0.2, z + 0.17), 0.04, true
		)
		(
			b
			. place(
				"bronze",
				Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, h, z + signf(z) * 0.17))
			)
			. lathe(
				PackedVector2Array([Vector2(0.17, -0.06), Vector2(0.17, 0.06), Vector2(0.0, 0.08)]),
				Vector3.ZERO,
				14
			)
		)
		b.move(Transform3D.IDENTITY)
		for x: float in [-1.55, 1.55, 0.0]:
			b.on("iron").box(
				Vector3(x - 0.05, 0.02, z - 0.175), Vector3(x + 0.05, 0.32, z + 0.175), 0.012, true
			)
	for x: float in [-2.05, -0.72, 0.72, 2.05]:
		b.on("oak").box(Vector3(x - 0.12, 0.06, -1.25), Vector3(x + 0.12, 0.25, 1.25), 0.035, true)
	b.place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, h, 0))).lathe(
		PackedVector2Array([Vector2(0.075, -1.1), Vector2(0.075, 1.1)]), Vector3.ZERO, 12
	)
	b.move(Transform3D.IDENTITY)
	# The trough the stone slides along.
	b.on("wood").box(Vector3(-2.6, 0.0, -0.38), Vector3(1.6, 0.07, 0.38), 0.02, true)
	for z: float in [-0.4, 0.4]:
		b.on("wood").box(Vector3(-2.6, 0.0, z - 0.05), Vector3(1.6, 0.16, z + 0.05), 0.02, true)
	# The King's colours.
	for z: float in [0.96]:
		b.on("linen", Color(0.36, 0.16, 0.36)).slab(
			PackedVector2Array(
				[
					Vector2(-0.52, h * 0.43),
					Vector2(-0.4, 0.55),
					Vector2(0.0, 0.34),
					Vector2(0.4, 0.55),
					Vector2(0.52, h * 0.43)
				]
			),
			z + 0.09,
			z + 0.115,
			0.01
		)
		b.on("gold").slab(
			PackedVector2Array(
				[
					Vector2(-0.24, 0.72),
					Vector2(0.24, 0.72),
					Vector2(0.3, 1.08),
					Vector2(0.13, 0.92),
					Vector2(0.0, 1.14),
					Vector2(-0.13, 0.92),
					Vector2(-0.3, 1.08)
				]
			),
			z + 0.115,
			z + 0.14,
			0.012
		)
	return b


static func _strut(b: Bundle, p: Vector2, q: Vector2, z: float, r: float, d: float) -> void:
	var e: Vector2 = q - p
	var k: MeshKit = b.place(
		"oak", Transform3D(Basis(Vector3(0, 0, 1), e.angle()), Vector3(p.x, p.y, z))
	)
	k.box(Vector3(0, -r, -d), Vector3(e.length(), r, d), 0.035, true)
	b.move(Transform3D.IDENTITY)


func _build_arm() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 5
	var l: float = model.arm_long
	var s: float = model.arm_short
	b.on("wood").slab(
		PackedVector2Array(
			[
				Vector2(-s - 0.22, -0.17),
				Vector2(0.3, -0.19),
				Vector2(l + 0.05, -0.075),
				Vector2(l + 0.05, 0.075),
				Vector2(0.3, 0.19),
				Vector2(-s - 0.22, 0.17)
			]
		),
		-0.14,
		0.14,
		0.04,
		true
	)
	for x: float in [-s + 0.25, -0.35, 0.35, 0.9, 1.5, 2.1, 2.7]:
		var r: float = lerpf(0.2, 0.1, clampf(x / l, 0.0, 1.0)) + 0.012
		b.on("rope" if x > 0.5 else "iron").box(
			Vector3(x - 0.06, -r, -0.16), Vector3(x + 0.06, r, 0.16), 0.03, true
		)
	b.on("iron").tube(
		PackedVector3Array(
			[Vector3(l, 0, 0), Vector3(l + 0.16, 0.03, 0), Vector3(l + 0.24, 0.1, 0)]
		),
		0.03,
		6,
		0.4
	)
	b.place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(-s, 0, 0))).lathe(
		PackedVector2Array([Vector2(0.06, -0.62), Vector2(0.06, 0.62)]), Vector3.ZERO, 10
	)
	b.move(Transform3D.IDENTITY)
	return b


func _build_basket() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 6
	var w: float = model.counterweight_size.x * 0.5
	var h: float = model.counterweight_size.y
	for z: float in [-0.52, 0.52]:
		for x: float in [-w * 0.7, w * 0.7]:
			var e := Vector2(x, -0.25)
			var k: MeshKit = b.place(
				"iron", Transform3D(Basis(Vector3(0, 0, 1), e.angle()), Vector3(0, 0, z))
			)
			k.box(Vector3(0, -0.03, -0.02), Vector3(e.length(), 0.03, 0.02), 0.01, true)
		b.move(Transform3D.IDENTITY)
	for k: int in 4:
		var y0: float = -0.12 - h * 0.86 + k * 0.24
		for z: float in [-0.5, 0.5]:
			b.on("oak", Color.WHITE, 0.12).box(
				Vector3(-w, y0, z - 0.04), Vector3(w, y0 + 0.13, z + 0.04), 0.02, true
			)
		for x: float in [-w, w]:
			b.on("oak", Color.WHITE, 0.12).box(
				Vector3(x - 0.04, y0, -0.5), Vector3(x + 0.04, y0 + 0.13, 0.5), 0.02, true
			)
	b.on("oak").box(
		Vector3(-w, -0.2 - h * 0.86, -0.5), Vector3(w, -0.12 - h * 0.86, 0.5), 0.02, true
	)
	for x: float in [-w + 0.05, w - 0.05]:
		for z: float in [-0.5, 0.5]:
			b.on("oak").box(
				Vector3(x - 0.06, -0.24 - h * 0.86, z - 0.06),
				Vector3(x + 0.06, -0.12, z + 0.06),
				0.02,
				true
			)
	return b


func _build_windlass() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 8
	var lie := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	b.place("wood", lie).lathe(
		PackedVector2Array(
			[Vector2(0.0, -1.0), Vector2(0.11, -1.0), Vector2(0.11, 1.0), Vector2(0.0, 1.0)]
		),
		Vector3.ZERO,
		12
	)
	b.place("rope", lie).lathe(
		PackedVector2Array(
			[Vector2(0.11, -0.3), Vector2(0.16, -0.24), Vector2(0.16, 0.24), Vector2(0.11, 0.3)]
		),
		Vector3.ZERO,
		14
	)
	for k: int in 4:
		(
			b
			. place("wood", Transform3D(Basis(Vector3(0, 0, 1), PI * 0.5 * k), Vector3(0, 0, 1.12)))
			. box(Vector3(-0.035, 0.0, -0.035), Vector3(0.035, 0.62, 0.035), 0.012, true)
		)
	b.move(Transform3D.IDENTITY)
	return b


# ------------------------------------------------------------------ pose ---
func set_payload(n: Node3D) -> void:
	if _payload != null:
		_payload.queue_free()
	_payload = n
	if n != null:
		_pouch.add_child(n)
	loaded = n != null


func take_payload() -> void:
	loaded = false
	if _payload != null:
		_payload.queue_free()
		_payload = null


func pose(p: float) -> void:
	phase = p
	var a: float = model.arm_angle(p)
	_arm.rotation.z = a
	var hinge: Vector2 = model.counterweight_hinge(p)
	_weight.position = Vector3(hinge.x, hinge.y, 0.0)
	var tip: Vector2 = model.arm_tip(p)
	var hold: Vector2 = model.projectile_pos(p)
	if not loaded:
		# The empty sling trails and settles.
		var l: float = model.sling_length
		var hang := Vector2.from_angle(-PI * 0.5 + 0.9 * exp(-_after * 1.3) * cos(_after * 4.0))
		hold = tip + hang * l * lerpf(1.0, 0.92, clampf(_after, 0.0, 1.0))
		hold.y = maxf(hold.y, 0.1)
	_pouch.position = Vector3(hold.x, hold.y, 0.0)
	var dir: Vector2 = tip - hold
	_pouch.rotation.z = dir.angle() - PI * 0.5
	for k: int in 2:
		var z: float = 0.3 * (k * 2 - 1)
		var from := Vector3(tip.x, tip.y, 0.0)
		var to: Vector3 = _pouch.transform * Vector3(0.0, 0.02, z)
		var e: Vector3 = to - from
		var x: Vector3 = e
		var side: Vector3 = x.cross(Vector3(0.1, 0.2, 1.0)).normalized()
		var up: Vector3 = side.cross(x.normalized())
		_cords[k].transform = Transform3D(Basis(x, up, side), from)
	for k: int in _weight_stones.size():
		_weight_stones[k].visible = k < stones


func show_frame(dt: float, rest: bool) -> void:
	_after = _after + dt if not loaded else 0.0
	var h: Vector2 = model.counterweight_hinge(phase)
	if dt > 0.0:
		var v: float = (h.x - _last_hinge.x) / dt
		_sway_v += (-_sway * 26.0 - _sway_v * 2.2 - v * 0.8) * dt
		_sway = clampf(_sway + _sway_v * dt, -0.7, 0.7)
	_last_hinge = h
	_weight.rotation.z = _sway
	_wheel.rotation.z = -phase * 9.0 if not rest else _wheel.rotation.z
	var t: float = Time.get_ticks_msec() * 0.001
	var shake: float = strain * 0.012
	_frame.position = Vector3(sin(t * 61.0) * shake, absf(sin(t * 47.0)) * shake, 0.0)
	_frame.rotation.z = sin(t * 31.0) * strain * 0.003
