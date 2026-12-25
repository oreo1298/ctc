# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name GoatView
extends Node3D
## Bernard. He has no skeleton and no opinions, only a jaw. The model is made
## by tools/people/goat.py.

const MODEL: String = "res://art/people/goat.glb"

## The top of its head, as the head sees it.
const CROWN_AT := Vector3(0.0, 0.16, 0.0)

var mood: StringName = &"calm"
var gaze: Vector3 = Vector3.INF
var caged: bool = true

var _head: Node3D
var _jaw: Node3D
var _tail: Node3D
var _legs: Array[Node3D] = []
var _body: Node3D
var _figure: Node3D
var _rest: Vector3
var _cage: MeshInstance3D
var _t: float = 0.0
var _hop: float = 0.0


func setup(cage_size: Vector2) -> void:
	_body = (load(MODEL) as PackedScene).instantiate()
	add_child(_body)
	_figure = _body.find_child("Body")
	for mi: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		for k: int in mi.mesh.get_surface_count():
			var id: String = mi.mesh.surface_get_material(k).resource_name
			mi.set_surface_override_material(k, Person.stuff(id, ""))
	_head = _figure.get_node("Head")
	_jaw = _head.get_node("Jaw")
	_tail = _figure.get_node("Tail")
	for k: int in 4:
		_legs.append(_figure.get_node("Leg%d" % k))
	_rest = _jaw.position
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


func free_from_cage() -> void:
	caged = false
	_cage.visible = false


## Somebody else's. It fits.
func crown(worn: MeshInstance3D) -> void:
	var hat := MeshInstance3D.new()
	hat.mesh = worn.mesh
	for s: int in worn.mesh.get_surface_count():
		hat.set_surface_override_material(s, worn.get_surface_override_material(s))
	var box: AABB = worn.mesh.get_aabb()
	var size: float = worn.global_basis.get_scale().x / _head.global_basis.get_scale().x * 0.95
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	var tip := Basis(Vector3(0, 0, 1), 0.12)
	hat.transform = Transform3D(tip.scaled(Vector3.ONE * size), CROWN_AT - tip * (foot * size))
	_head.add_child(hat)


func bleat() -> void:
	_hop = 0.5


func show_frame(dt: float) -> void:
	_t += dt
	var fear: float = 1.0 if mood == &"panic" else 0.0
	_hop = maxf(0.0, _hop - dt)
	_jaw.rotation.z = (
		0.1 + 0.13 * sin(_t * 7.0) * (1.0 - fear) + (0.35 if fear > 0.0 or _hop > 0.0 else 0.0)
	)
	_jaw.position.z = _rest.z + 0.012 * sin(_t * 3.5) * (1.0 - fear)
	_head.rotation.z = 0.06 * sin(_t * 0.9) - fear * 0.25
	_head.rotation.y = 0.25 + 0.2 * sin(_t * 0.37) + fear * 0.2 * sin(_t * 19.0)
	_tail.rotation.z = 0.5 + 0.3 * sin(_t * (5.0 + fear * 18.0))
	_body.position.y = (
		(0.08 if caged else 0.0)
		+ absf(sin(_hop * 12.0)) * 0.08 * signf(_hop)
		+ fear * 0.02 * sin(_t * 31.0)
	)
	for i: int in 4:
		_legs[i].rotation.z = fear * 0.35 * sin(_t * 21.0 + i * 1.7)
