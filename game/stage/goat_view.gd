# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name GoatView
extends Node3D
## Bernard. He has no skeleton and no opinions, only a jaw.

var mood: StringName = &"calm"
var gaze: Vector3 = Vector3.INF
var caged: bool = true

var _head: Node3D
var _jaw: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _body: Node3D
var _cage: MeshInstance3D
var _t: float = 0.0
var _hop: float = 0.0


func setup(cage_size: Vector2) -> void:
	var white := Color(0.97, 0.95, 0.9)
	var grey := Color(0.72, 0.68, 0.64)
	_body = Node3D.new()
	add_child(_body)
	var b := Bundle.new()
	b.on("hair", white, 0.0).lump(Vector3(0, 0.52, 0), Vector3(0.36, 0.2, 0.18), 16)
	b.on("hair", white, 0.0).lump(Vector3(-0.24, 0.6, 0), Vector3(0.15, 0.2, 0.13), 12)
	for k: int in 9:
		b.on("hair", white, 0.06).tube(
			PackedVector3Array(
				[
					Vector3(-0.28 + k * 0.07, 0.42, 0.15),
					Vector3(-0.28 + k * 0.07, 0.3, 0.17),
					Vector3(-0.27 + k * 0.07, 0.24, 0.15)
				]
			),
			0.045,
			6,
			0.2
		)
	_blanket(b)
	_body.add_child(b.instance())
	for k: int in 4:
		var l := Node3D.new()
		l.position = Vector3(-0.22 if k < 2 else 0.24, 0.42, 0.1 if k % 2 == 0 else -0.1)
		var lb := Bundle.new()
		lb.on("hair", white, 0.0).lathe(
			PackedVector2Array(
				[
					Vector2(0.032, -0.34),
					Vector2(0.045, -0.2),
					Vector2(0.075, 0.02),
					Vector2(0.0, 0.06)
				]
			),
			Vector3.ZERO,
			9
		)
		lb.on("hair", Color(0.16, 0.13, 0.12), 0.0).lathe(
			PackedVector2Array([Vector2(0.0, -0.42), Vector2(0.048, -0.42), Vector2(0.035, -0.33)]),
			Vector3.ZERO,
			9
		)
		l.add_child(lb.instance())
		_body.add_child(l)
		_legs.append(l)
	_head = Node3D.new()
	_head.position = Vector3(-0.34, 0.76, 0)
	_body.add_child(_head)
	var h := Bundle.new()
	h.on("hair", white, 0.0).tube(
		PackedVector3Array(
			[Vector3(0.12, -0.16, 0), Vector3(0.05, -0.02, 0), Vector3(-0.02, 0.08, 0)]
		),
		0.1,
		10,
		0.8
	)
	h.on("hair", white, 0.0).lump(Vector3(-0.04, 0.12, 0), Vector3(0.13, 0.12, 0.1), 13)
	h.on("hair", white, 0.0).lump(Vector3(-0.17, 0.07, 0), Vector3(0.12, 0.07, 0.07), 12)
	h.on("skin", Color(0.85, 0.55, 0.52), 0.0).lump(
		Vector3(-0.285, 0.085, 0), Vector3(0.022, 0.035, 0.05), 9
	)
	for s: float in [-1.0, 1.0]:
		h.on("hair", grey, 0.0).tube(
			PackedVector3Array(
				[
					Vector3(0.0, 0.16, s * 0.08),
					Vector3(0.03, 0.12, s * 0.2),
					Vector3(0.05, 0.05, s * 0.24)
				]
			),
			0.035,
			7,
			0.4
		)
		h.on("bone", Color(0.8, 0.7, 0.55), 0.0).tube(
			PackedVector3Array(
				[
					Vector3(-0.02, 0.21, s * 0.045),
					Vector3(0.0, 0.34, s * 0.07),
					Vector3(0.09, 0.42, s * 0.1),
					Vector3(0.18, 0.41, s * 0.13)
				]
			),
			0.036,
			8,
			0.25
		)
		h.on("glaze", Color(0.98, 0.82, 0.35), 0.0).lump(
			Vector3(-0.085, 0.15, s * 0.082), Vector3(0.036, 0.036, 0.022), 10
		)
		h.on("glaze", Color(0.05, 0.04, 0.04), 0.0).lump(
			Vector3(-0.088, 0.15, s * 0.1), Vector3(0.024, 0.009, 0.008), 7
		)
	h.on("bronze").lump(Vector3(0.06, -0.17, 0.09), Vector3(0.05, 0.055, 0.05), 10)
	h.on("linen", Color(0.37, 0.15, 0.36), 0.0).tube(
		PackedVector3Array(
			[Vector3(0.17, -0.06, 0.06), Vector3(0.06, -0.12, 0.11), Vector3(-0.03, -0.09, 0.06)]
		),
		0.02,
		6
	)
	_head.add_child(h.instance())
	_jaw = Node3D.new()
	_jaw.position = Vector3(-0.08, 0.04, 0)
	_head.add_child(_jaw)
	var j := Bundle.new()
	j.on("hair", white * 0.96, 0.0).lump(Vector3(-0.1, -0.015, 0), Vector3(0.095, 0.035, 0.05), 10)
	j.on("hair", grey, 0.0).tube(
		PackedVector3Array(
			[Vector3(-0.11, -0.03, 0), Vector3(-0.12, -0.13, 0), Vector3(-0.09, -0.21, 0)]
		),
		0.034,
		7,
		0.15
	)
	# Somebody's daisy.
	j.on("glaze", Color(0.4, 0.6, 0.25), 0.0).tube(
		PackedVector3Array([Vector3(-0.17, 0.015, 0.03), Vector3(-0.27, 0.0, 0.06)]), 0.007, 5
	)
	j.on("linen", Color(1, 1, 1), 0.0).lump(
		Vector3(-0.285, 0.0, 0.065), Vector3(0.012, 0.032, 0.032), 8
	)
	_jaw.add_child(j.instance())
	_tail = Node3D.new()
	_tail.position = Vector3(0.34, 0.62, 0)
	var t := Bundle.new()
	t.on("hair", white, 0.0).lump(Vector3(0.05, 0.05, 0), Vector3(0.09, 0.05, 0.04), 9)
	_tail.add_child(t.instance())
	_body.add_child(_tail)
	_cage = _build_cage(cage_size)
	add_child(_cage)


static func _build_cage(s: Vector2) -> MeshInstance3D:
	var b := Bundle.new()
	var r: float = s.x * 0.5
	var h: float = s.y
	b.on("oak").lathe(
		PackedVector2Array(
			[Vector2(0.0, 0.0), Vector2(r, 0.0), Vector2(r, 0.07), Vector2(0.0, 0.08)]
		),
		Vector3.ZERO,
		18,
		0.9
	)
	b.on("iron").lathe(Props.ring(r, 0.0, 0.07, 0.015), Vector3.ZERO, 18, 0.9)
	b.on("iron").lathe(Props.ring(r - 0.01, h * 0.62, 0.04, 0.012), Vector3.ZERO, 18, 0.9)
	for k: int in 12:
		var a: float = TAU * k / 12.0
		var d := Vector3(sin(a), 0, cos(a) * 0.9)
		b.on("iron").tube(
			PackedVector3Array(
				[
					d * (r - 0.02) + Vector3(0, 0.05, 0),
					d * (r - 0.02) + Vector3(0, h * 0.64, 0),
					d * r * 0.72 + Vector3(0, h * 0.86, 0),
					d * 0.06 + Vector3(0, h - 0.03, 0)
				]
			),
			0.017,
			6
		)
	b.on("iron").lump(Vector3(0, h, 0), Vector3.ONE * 0.06, 9)
	return b.instance()


## The royal goat's caparison: cloth that lies over the back and hangs in
## soft folds, with a gold hem.
func _blanket(b: Bundle) -> void:
	var rings: Array[PackedVector3Array] = []
	for i: int in 11:
		var x: float = lerpf(-0.13, 0.18, i / 10.0)
		var girth: float = sqrt(1.0 - pow(x / 0.36, 2.0))
		var ring := PackedVector3Array()
		for k: int in 19:
			var a: float = lerpf(-2.05, 2.05, k / 18.0)
			var hang: float = smoothstep(1.1, 2.05, absf(a))
			var fold: float = 0.018 * hang * sin(i * 2.1 + signf(a))
			ring.append(
				Vector3(
					x,
					0.52 + cos(minf(absf(a), 1.75)) * (0.2 * girth + 0.02) - hang * 0.075,
					signf(a) * (sin(minf(absf(a), PI * 0.5)) * (0.18 * girth + 0.022) + fold)
				)
			)
		rings.append(ring)
	b.on("linen", Color(0.37, 0.15, 0.36), 0.0).skin(rings, false)
	for end: int in [0, 18]:
		var hem := PackedVector3Array()
		for ring: PackedVector3Array in rings:
			hem.append(ring[end])
		b.on("gold", Color.WHITE, 0.0).tube(hem, 0.013, 6)
	for ring: PackedVector3Array in [rings[0], rings[10]]:
		b.on("gold", Color.WHITE, 0.0).tube(ring, 0.009, 5)


func free_from_cage() -> void:
	caged = false
	_cage.visible = false


func bleat() -> void:
	_hop = 0.5


func show_frame(dt: float) -> void:
	_t += dt
	var fear: float = 1.0 if mood == &"panic" else 0.0
	_hop = maxf(0.0, _hop - dt)
	_jaw.rotation.z = (
		0.1 + 0.13 * sin(_t * 7.0) * (1.0 - fear) + (0.35 if fear > 0.0 or _hop > 0.0 else 0.0)
	)
	_jaw.position.z = 0.012 * sin(_t * 3.5) * (1.0 - fear)
	_head.rotation.z = 0.06 * sin(_t * 0.9) - fear * 0.25
	_head.rotation.y = 0.25 + 0.2 * sin(_t * 0.37) + fear * 0.2 * sin(_t * 19.0)
	_tail.rotation.z = 0.5 + 0.3 * sin(_t * (5.0 + fear * 18.0))
	_body.position.y = (
		0.08 + absf(sin(_hop * 12.0)) * 0.08 * signf(_hop) + fear * 0.02 * sin(_t * 31.0)
	)
	for i: int in 4:
		_legs[i].rotation.z = fear * 0.35 * sin(_t * 21.0 + i * 1.7)
