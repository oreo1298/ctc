# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Crucible
extends RefCounted
## A cauldron of molten bronze on two chains. Tip it, or drop it, and what was
## to be a bell goes looking for the cellar. It takes a wooden floor for a
## suggestion, runs down a stone one, and is a lump of bronze a while later.

const SIZE: float = 0.17
## Degrees it can swing before it slops over.
const LEVEL: float = 24.0
## Ticks between two drops, and how long one stays hot.
const POUR: int = 2
const HOT: int = 420
## Share of its strength whatever it lies on loses each tick, by material.
const BITE: Dictionary = {
	"wood": 0.022,
	"thatch": 0.08,
	"cloth": 0.1,
	"glass": 0.06,
	"slate": 0.004,
	"glacier": 0.2,
	"ice": 0.2,
}
const SCALD: float = 3.0

var part: SimPart = null
var left: int = 0

var _sim: Simulation
## Drop id -> tick at which it is only bronze.
var _hot: Dictionary[int, int] = {}
var _poured: bool = false
var _last: Transform2D = Transform2D.IDENTITY


func _init(sim: Simulation, rule: Dictionary) -> void:
	_sim = sim
	part = sim.part_named(str(rule["part"]))
	left = int(rule["drops"])
	_last = part.transform


func upset() -> bool:
	return (
		not is_instance_valid(part)
		or part.gone
		or absf(wrapf(part.rotation, -PI, PI)) > deg_to_rad(LEVEL)
		or part.position.distance_to(part.home) > 150.0
	)


func tick() -> void:
	if _sim.warming_up():
		return
	if is_instance_valid(part) and not part.gone:
		_last = part.transform
	if left > 0 and _sim.tick % POUR == 0 and (_poured or upset()):
		if not _poured:
			_poured = true
			_sim.emit(&"pour", {"id": part.eid if is_instance_valid(part) else -1})
		_drop()
	for id: int in _hot.keys():
		var d := _sim.bodies.get(id) as SimPart
		if d == null:
			_hot.erase(id)
		elif _sim.tick >= _hot[id]:
			_hot.erase(id)
			d.physics_material_override = SimBody.smooth_material(0.8, 0.0)
			d.linear_damp = 4.0
			_sim.emit(&"cooled", {"id": id})
		else:
			_lick(d)


func _drop() -> void:
	left -= 1
	var half: Vector2 = part.spec["size"] as Vector2 if is_instance_valid(part) else Vector2.ONE
	half *= 0.5 * Units.PX_PER_M
	# Over whichever lip is lower. The same drops every time: no dice.
	var side: float = 1.0 if _last.x.y > 0.0 else -1.0
	var jitter: float = float(left % 5 - 2) * 9.0
	var at: Vector2 = _last * Vector2(side * (half.x + 14.0), -half.y - 10.0)
	at += Vector2(jitter, -float(left % 3) * 8.0)
	var spec: Dictionary = {
		"shape": "circle",
		"material": "molten",
		"radius": SIZE,
		"size": Vector2(SIZE, SIZE) * 2.0,
		"pos": Units.to_m(at),
		"style": "molten",
		"tag": "bronze",
	}
	var d: SimPart = _sim.add_piece(spec)
	d.linear_velocity = Vector2(side * 90.0 + jitter * 4.0, 60.0)
	d.pre_velocity = d.linear_velocity
	_hot[d.eid] = _sim.tick + HOT + (left * 37) % 60


func _lick(d: SimPart) -> void:
	d.sleeping = false
	for n: Node2D in d.get_colliding_bodies():
		if n is SimActor:
			(n as SimActor).hurt(SCALD, &"bronze")
		elif n is SimPart:
			var p := n as SimPart
			var bite: float = float(BITE.get(p.material_id, 0.0))
			if bite <= 0.0 or p.gone:
				continue
			p.ignite()
			p.damage(p.max_hp * bite)


func hot_drops() -> int:
	return _hot.size()
