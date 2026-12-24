# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimBeast
extends SimBody
## The bear. It sleeps through two loud knocks. After the third it goes round
## the ground floor to find out who that was, and everybody it asks leaves in
## a hurry. Nothing hurts it: it is only woken.

enum State { ASLEEP, STIRRING, UP, SITTING }

const NAMES: Dictionary = {
	State.ASLEEP: &"asleep",
	State.STIRRING: &"stirring",
	State.UP: &"up",
	State.SITTING: &"sitting",
}
const STIR_TICKS: int = 80
## It has forgotten what it was about after this long.
const TEMPER_TICKS: int = 780
const RUN: float = 560.0
const PUSH: float = 26.0
## How near (m) and how loud a knock has to be.
const EARS: float = 16.0
const TOO_LOUD: float = 0.12
## What it does to a wall in one go, as a share of a stone block.
const SHOULDER: float = 260.0

var state: State = State.ASLEEP
## Knocks it will still sleep through.
var patience: int = 2
var half: Vector2 = Vector2(1.25, 0.7)

var _timer: int = 0
var _after: SimActor = null
var _way: float = -1.0
var _stuck: int = 0
var _last_x: float = 0.0
var _last_heard: int = -1000


func setup(def: Dictionary, id: int) -> void:
	eid = id
	patience = int(def.get("patience", 2))
	half = Units.vec2(def.get("size"), Vector2(2.5, 1.4)) * 0.5
	var cs := CollisionShape2D.new()
	var c := CapsuleShape2D.new()
	c.radius = half.y * Units.PX_PER_M
	c.height = half.x * 2.0 * Units.PX_PER_M
	cs.shape = c
	cs.rotation = PI * 0.5
	add_child(cs)
	mass = 1900.0
	lock_rotation = true
	can_sleep = true
	contact_monitor = true
	max_contacts_reported = 8
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.2
	collision_layer = Layer.PARTS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.SHOTS | Layer.LOOSE
	physics_material_override = smooth_material(0.3, 0.0)
	position = Units.to_px(Units.vec2(def.get("pos"))) - Vector2(0.0, half.y * Units.PX_PER_M)


func blame() -> StringName:
	return &"bear"


func hear(at_m: Vector2, loud: float) -> void:
	if state != State.ASLEEP or sim.tick - _last_heard < 30:
		return
	if loud < TOO_LOUD or pos_m().distance_to(at_m) > EARS:
		return
	_last_heard = sim.tick
	patience -= 1
	if patience < 0:
		_become(State.STIRRING)
	else:
		sim.emit(&"beast", {"id": eid, "s": &"grumble", "left": patience, "p": pos_m()})


func _become(s: State) -> void:
	state = s
	_timer = 0
	sim.emit(&"beast", {"id": eid, "s": NAMES[s], "left": 0, "p": pos_m()})


func tick_rules() -> void:
	_timer += 1
	match state:
		State.STIRRING:
			if _timer >= STIR_TICKS:
				sim.score.award(&"woke_the_lodger", pos_m())
				sleeping = false
				_become(State.UP)
		State.UP:
			_run()
	pre_velocity = linear_velocity


func _run() -> void:
	sleeping = false
	_after = _nearest()
	var spent: bool = _timer > TEMPER_TICKS
	if _after != null and not spent:
		_way = signf(_after.position.x - position.x)
	elif _timer % 60 == 0 or spent:
		# Nobody left to ask. It goes out and sits in the snow.
		_way = -1.0
		if spent or pos_m().x < sim.castle.bounds.position.x - 1.5:
			linear_velocity = Vector2.ZERO
			_become(State.SITTING)
			return
	var want: float = _way * RUN
	linear_velocity.x = move_toward(linear_velocity.x, want, PUSH)
	for b: Node2D in get_colliding_bodies():
		var p := b as SimPart
		if (
			p != null
			and (p.position.x - position.x) * _way > -20.0
			and p.position.y < position.y + 60
		):
			p.damage(SHOULDER / Units.TICKS_PER_SECOND * 3.0, 60.0, p.position)
	for a: SimActor in sim.actors:
		if a.is_out() or a.is_friend:
			continue
		var off: Vector2 = a.position - position
		if absf(off.x) < half.x * 100.0 + 45.0 and absf(off.y) < half.y * 100.0 + 90.0:
			a.linear_velocity = Vector2(_way * 700.0, -620.0)
			a.go_out(&"bear")
	# Something it cannot shift: it leans on it, and then climbs.
	_stuck = _stuck + 1 if absf(position.x - _last_x) < 0.6 else 0
	_last_x = position.x
	if _stuck > 40:
		_stuck = 0
		linear_velocity = Vector2(_way * 380.0, -430.0)


## Whoever is nearest on the floor it is on.
func _nearest() -> SimActor:
	var best: SimActor = null
	for a: SimActor in sim.actors:
		if a.is_out() or a.is_friend or absf(a.position.y - position.y) > 190.0:
			continue
		var d: float = absf(a.position.x - position.x)
		if best == null or d < absf(best.position.x - position.x):
			best = a
	return best
