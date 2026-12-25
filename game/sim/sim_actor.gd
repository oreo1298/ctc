# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimActor
extends SimBody
## A royal, knight, or goat. Fragile: any proper knock puts them out.
##
## An actor with `hideouts` will not stay put: when a shot came close it shouts,
## leaves through the door behind it, and comes out of the next door in the
## list that still has a floor and nobody's masonry in front of it. It never
## goes back to a room it was chased out of, so it runs out of rooms. A shot
## that lands somewhere else moves nobody: you may correct your aim.

enum State { CALM, FALLING, DOWN, SHOUT, DASH, HIDDEN, OUT }

const SHOUT_TICKS: int = 42
const DASH_TICKS: int = 22
const HIDDEN_TICKS: int = 36
const DOOR_REACH_PX: float = 130.0
## How fast (px/s) somebody comes down who has brought an umbrella.
const PARASOL: float = 190.0
## How near is too near, across and up (metres).
const NERVES_M := Vector2(3.1, 6.5)
## What a goat minds. Anything else only opens the cage.
const ROUGH: Array[StringName] = [
	&"boulder",
	&"iron",
	&"scatter",
	&"chain",
	&"keg",
	&"powder",
	&"firepot",
	&"frost",
	&"void",
	&"fire",
]
## Nobody is besieged for ever: from this shot on, a royal who is badly
## rattled gives up.
const PATIENCE_SHOTS: int = 10
const STATE_NAMES: Array[StringName] = [
	&"calm", &"fall", &"down", &"shout", &"dash", &"hidden", &"out"
]

var def: Dictionary = {}
var kind: String = "royal"
var actor_name: String = ""
var is_target: bool = true
var is_friend: bool = false
var hp: float = 8.0
var max_hp: float = 8.0
var state: State = State.CALM
var frozen: bool = false
var hideouts: Array[Dictionary] = []
var hideout: int = -1
## What put them out, once something has.
var out_by: StringName = &""
## Out, but none the worse for it: a goat whose cage came open.
var freed: bool = false

var _pending: float = 0.0
var _worst: float = 0.0
var _blame: StringName = &"fall"
var _timer: int = 0
var _air: int = 0
var _next: int = -1
var _fled: Dictionary[int, bool] = {}
var _height_px: float = 160.0
var _foot_probe: RectangleShape2D
var _sprung_by: SimPart = null
var _sprung_n: Vector2 = Vector2.UP
## Nothing that happens to other people happens to her.
var _untouchable: bool = false


func setup(p_def: Dictionary, id: int) -> void:
	def = p_def
	eid = id
	kind = str(def.get("kind", "royal"))
	actor_name = str(def.get("name", ""))
	is_target = kind == "royal"
	is_friend = kind == "goat"
	_untouchable = kind == "mother"
	lock_rotation = _untouchable
	max_hp = float(def.get("hp", 20.0 if kind == "knight" else 8.0))
	hp = max_hp
	mass = float(def.get("mass", 90.0))
	physics_material_override = smooth_material(0.85, 0.05)
	collision_layer = Layer.ACTORS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.ACTORS | Layer.SHOTS
	contact_monitor = true
	max_contacts_reported = 6
	angular_damp = 1.5
	_height_px = float(def.get("height", 1.6)) * Units.PX_PER_M
	var hw: float = float(def.get("width", 0.62)) * 0.5 * Units.PX_PER_M
	var hh: float = _height_px * 0.5
	# A flat base to stand on and rounded shoulders to roll with.
	var poly := ConvexPolygonShape2D.new()
	poly.points = PackedVector2Array(
		[
			Vector2(-hw * 0.9, hh),
			Vector2(-hw, hh * 0.7),
			Vector2(-hw, -hh * 0.6),
			Vector2(-hw * 0.55, -hh),
			Vector2(hw * 0.55, -hh),
			Vector2(hw, -hh * 0.6),
			Vector2(hw, hh * 0.7),
			Vector2(hw * 0.9, hh),
		]
	)
	var cs := CollisionShape2D.new()
	cs.shape = poly
	add_child(cs)
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector2(0.0, hh * 0.35)
	_foot_probe = RectangleShape2D.new()
	_foot_probe.size = Vector2(hw * 2.0, _height_px * 0.86)
	for h: Dictionary in def.get("hideouts", []):
		# Its own copy: some houses take their rooms with them.
		hideouts.append(h.duplicate())
	if hideouts.is_empty():
		stand_at(def.get("pos", Vector2.ZERO))
	else:
		hideout = 0
		stand_at(hideouts[0]["pos"])


## Feet on `floor_m` (metres, y up).
func stand_at(floor_m: Vector2) -> void:
	position = Units.to_px(floor_m) - Vector2(0.0, _height_px * 0.5 + 0.5)
	rotation = 0.0
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0


func blame() -> StringName:
	return &"courtier"


func is_out() -> bool:
	return state == State.OUT


func upright() -> bool:
	return absf(wrapf(rotation, -PI, PI)) < 0.6


func _set_state(s: State, extra: Dictionary = {}) -> void:
	if state == s:
		return
	state = s
	_timer = 0
	extra["id"] = eid
	extra["s"] = STATE_NAMES[s]
	sim.emit(&"actor", extra)


func tick_rules() -> void:
	if state == State.OUT:
		return
	_timer += 1
	if state == State.HIDDEN:
		if _timer >= HIDDEN_TICKS:
			_come_out()
		return
	if _sprung_by != null:
		# The only soft landing in the whole campaign.
		linear_velocity = _sprung_by.fling(self, _sprung_n) * 0.85
		_sprung_by = null
	if _pending > 0.0:
		var dmg: float = _pending
		_pending = 0.0
		hurt(dmg, _blame)
		_worst = 0.0
		if state == State.OUT:
			return
	pre_velocity = linear_velocity
	var moving: bool = (linear_velocity - carry).length() > 140.0
	_air = _air + 1 if moving else 0
	if _untouchable:
		_come_down()
	match state:
		State.CALM:
			if _air > 8:
				_set_state(State.FALLING)
			elif not upright():
				_set_state(State.DOWN)
		State.FALLING:
			if not moving and _timer > 10:
				_set_state(State.CALM if upright() else State.DOWN)
		State.DOWN:
			if _air > 8:
				_set_state(State.FALLING)
			elif upright() and not moving:
				_set_state(State.CALM)
		State.SHOUT:
			if _air > 8 or not upright():
				_set_state(State.FALLING)
			elif _timer >= SHOUT_TICKS:
				_set_state(State.DASH, {"to": _next})
		State.DASH:
			if _air > 8 or not upright():
				_set_state(State.FALLING)
			elif _timer >= DASH_TICKS:
				_hide()


## Under an umbrella, at a speed of her own choosing.
func _come_down() -> void:
	linear_velocity.y = minf(linear_velocity.y, PARASOL)
	linear_velocity.x = clampf(linear_velocity.x, -60.0, 60.0)


# ---------------------------------------------------------------- damage ---
func _integrate_forces(st: PhysicsDirectBodyState2D) -> void:
	if state == State.OUT or state == State.HIDDEN:
		return
	var threshold: float = float(def.get("impact_speed", 0.9)) * Units.PX_PER_M
	var taken: float = 0.6 if kind == "knight" else 1.0
	if frozen:
		threshold *= 0.5
		taken *= 2.0
	var load_n: float = 0.0
	var load_by: StringName = &"masonry"
	for i: int in st.get_contact_count():
		var imp: float = st.get_contact_impulse(i).length()
		if imp <= 0.0:
			continue
		var other := st.get_contact_collider_object(i) as SimBody
		var n: Vector2 = st.get_contact_local_normal(i)
		if other is SimPart and n.y > 0.5:
			load_n += imp / Units.PX_PER_M / st.step
			load_by = other.blame()
		if other is SimPart and (other as SimPart).springy():
			_sprung_by = other
			_sprung_n = n
			continue
		var other_v: Vector2 = other.pre_velocity if other != null else Vector2.ZERO
		if absf((other_v - pre_velocity).dot(n)) < threshold:
			continue
		var hit: float = imp / Units.PX_PER_M / 50.0 * taken
		_pending += hit
		if hit > _worst:
			_worst = hit
			# Whoever was moving did it; if that was mostly us, we fell.
			if other != null and other_v.length() > pre_velocity.length() * 0.6:
				_blame = other.blame()
			else:
				_blame = &"fall"
	var crush: float = 3500.0 if kind == "knight" else 2200.0
	if load_n > crush:
		_pending += (load_n - crush) / crush * 30.0 * st.step * taken
		if _worst <= 0.0:
			_blame = load_by


func hurt(amount: float, by: StringName) -> void:
	if state == State.OUT or state == State.HIDDEN or sim.warming_up() or _untouchable:
		return
	hp -= amount
	if hp <= 0.0:
		go_out(by)
	elif amount > 0.4:
		sim.emit(&"ouch", {"id": eid, "n": amount, "by": by})


func go_out(by: StringName) -> void:
	if state == State.OUT or _untouchable:
		return
	hp = 0.0
	out_by = by
	# Only a goat in a cage is glad of a fall.
	freed = is_friend and str(def.get("role", "")) == "cage" and not by in ROUGH
	var v: Vector2 = linear_velocity / Units.PX_PER_M
	var p: Vector2 = pos_m()
	_set_state(State.OUT, {"by": by, "p": p, "v": Vector2(v.x, -v.y), "kind": kind, "freed": freed})
	sim.actor_out(self, by)


## Told to.
func get_up() -> void:
	out_by = &""
	frozen = false
	gone = false
	_pending = 0.0
	_worst = 0.0
	hp = max_hp
	sim.bodies[eid] = self
	sim.add_child(self)
	stand_at(def.get("pos", Vector2.ZERO))
	reset_physics_interpolation()
	_set_state(State.CALM, {"up": true})


## Nobody's masonry is standing where this one stood.
func has_room() -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _foot_probe
	q.collision_mask = Layer.PARTS
	var feet: Vector2 = Units.to_px(def.get("pos", Vector2.ZERO))
	q.transform = Transform2D(0.0, feet - Vector2(0.0, _height_px * 0.55))
	return sim.world_2d.direct_space_state.intersect_shape(q, 1).is_empty()


func freeze_solid() -> void:
	if frozen or state == State.OUT:
		return
	frozen = true
	sim.emit(&"frost", {"id": eid})


# ----------------------------------------------------------------- doors ---
## A shot has just ended. Anyone who prefers somewhere else goes there.
func consider_leaving(scares: PackedVector2Array) -> void:
	if is_target and sim.shots_fired >= PATIENCE_SHOTS and _rattled(scares):
		if state != State.OUT and state != State.HIDDEN:
			go_out(&"surrender")
		return
	if hideouts.size() < 2 or state != State.CALM or frozen or not _rattled(scares):
		return
	var here: Vector2 = Units.to_px(hideouts[hideout]["pos"])
	if absf(here.x - position.x) > DOOR_REACH_PX or absf(here.y - position.y) > 260.0:
		sim.emit(&"stuck", {"id": eid})
		return
	_next = _next_door()
	if _next < 0:
		sim.emit(&"cornered", {"id": eid})
		return
	_fled[hideout] = true
	_set_state(State.SHOUT, {"to": _next, "room": hideouts[_next].get("room", "")})


## The floor is going under. No time to be frightened first.
func go_up() -> void:
	if state in [State.OUT, State.HIDDEN, State.DASH, State.SHOUT] or frozen:
		return
	_next = _next_door()
	if _next < 0:
		sim.emit(&"cornered", {"id": eid})
		return
	_fled[hideout] = true
	_set_state(State.SHOUT, {"to": _next, "room": hideouts[_next].get("room", "")})


func _rattled(scares: PackedVector2Array) -> bool:
	var me: Vector2 = pos_m()
	for s: Vector2 in scares:
		if ((s - me) / NERVES_M).length_squared() < 1.0:
			return true
	return false


func _next_door() -> int:
	for step: int in range(1, hideouts.size()):
		var i: int = (hideout + step) % hideouts.size()
		if not _fled.has(i) and door_open(i):
			return i
	return -1


## Its floor is still there, still level, and nothing blocks the way.
func door_open(i: int) -> bool:
	var h: Dictionary = hideouts[i]
	var fid: String = str(h.get("floor", ""))
	if not fid.is_empty():
		var f: SimPart = sim.part_named(fid)
		if f == null or f.position.distance_to(f.home) > 35.0:
			return false
		if absf(wrapf(f.rotation, -PI, PI)) > 0.12:
			return false
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = _foot_probe
	q.collision_mask = Layer.PARTS
	q.transform = Transform2D(
		0.0, Units.to_px(h["pos"]) - Vector2(0.0, _height_px * 0.5 + _height_px * 0.05)
	)
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _hide() -> void:
	_set_state(State.HIDDEN)
	collision_layer = 0
	collision_mask = 0
	freeze = true
	_pending = 0.0


func _come_out() -> void:
	if not door_open(_next):
		var alt: int = _next_door()
		_next = alt if alt >= 0 else hideout
	hideout = _next
	freeze = false
	collision_layer = Layer.ACTORS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.ACTORS | Layer.SHOTS
	stand_at(hideouts[hideout]["pos"])
	reset_physics_interpolation()
	_set_state(State.CALM, {"door": hideout})
