# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimShot
extends SimBody
## Something the trebuchet threw. Ballistic without air drag, so a release
## always produces the same arc. Special ammo acts on first impact or on a
## mid-air tap; both happen inside the tick, so replays are exact.

## Sideways m/s² per m/s of wind, before the ammo's `wind_factor`.
const WIND_ACCEL: float = 0.35
const PUNCH: float = 0.8
## What a balloon leaves of its speed.
const SILK: float = 0.3
## The same for iron and chains, which mind it less.
const SILK_IRON: float = 0.52
## Snow that has been rolled on, kg/m².
const SNOW: float = 700.0
const STILL_TICKS: int = 24
const AFTER_IMPACT_TICKS: int = 170
const MAX_TICKS: int = 720
## What a red-hot stone sets alight round where it lands, m.
const HOT_REACH: float = 1.3
const HOT_BITE: float = 14.0

var ammo: Dictionary = {}
var shape: String = "circle"
var radius_m: float = 0.4
var impacted: bool = false
var done: bool = false
var trick_used: bool = false
var age: int = 0
var wind_accel: float = 0.0
## The one the camera follows (scatter-stones have a lead stone).
var lead: bool = true
## Which shot of the siege it belongs to. Old stones may still be rolling.
var volley: int = 0
var prev_pos: Vector2 = Vector2.ZERO
## Awnings it has come off so far.
var bounces: int = 0
## It has been through a dragon.
var hot: bool = false
## On its way through the post.
var in_pipe: bool = false

var _fx: Dictionary = {}
var _since_impact: int = 0
var _still: int = 0
var _hit_now: bool = false
var _impact_tag: StringName = &"ground"
var _impact_mat: StringName = &"ground"
var _trick_now: bool = false
var _spent: bool = false
var _fuse: int = -1
var _void: int = -1
var _sprung_by: SimPart = null
var _sprung_n: Vector2 = Vector2.UP


func setup(def: Dictionary, id: int, pos_px: Vector2, vel_px: Vector2) -> void:
	eid = id
	ammo = def
	shape = str(def.get("shape", "circle"))
	var fx: Variant = def.get("effect", {})
	_fx = fx if fx is Dictionary else {}
	radius_m = float(def.get("radius", 0.4))
	position = pos_px
	prev_pos = pos_px
	linear_velocity = vel_px
	pre_velocity = vel_px
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	angular_damp = 0.0 if shape == "chain" else 0.4
	continuous_cd = RigidBody2D.CCD_MODE_CAST_SHAPE
	contact_monitor = true
	max_contacts_reported = 4
	can_sleep = false
	collision_layer = Layer.SHOTS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.ACTORS | Layer.LOOSE | Layer.ALOOF
	physics_material_override = smooth_material(0.7, 0.12)
	var density: float = float(def.get("density", 2400.0))
	if shape == "chain":
		var half: float = float(_fx.get("length", 1.3)) * 0.5 * Units.PX_PER_M
		for sx: float in [-1.0, 1.0]:
			_add_ball(radius_m, Vector2(sx * half, 0.0))
		mass = 2.0 * PI * radius_m * radius_m * density
		angular_velocity = float(_fx.get("spin", 12.0))
	else:
		_add_ball(radius_m, Vector2.ZERO)
		mass = PI * radius_m * radius_m * density
		angular_velocity = -5.0


func _add_ball(r: float, at: Vector2) -> void:
	var cs := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = r * Units.PX_PER_M
	cs.shape = c
	cs.position = at
	add_child(cs)


func ball_radius() -> float:
	return radius_m if shape == "circle" else 0.0


## Snow sticks to it: bigger, and heavier by as much snow.
func swell(dr: float) -> void:
	var was: float = radius_m
	radius_m += dr
	mass += PI * (radius_m * radius_m - was * was) * SNOW
	for c: Node in get_children():
		var cs := c as CollisionShape2D
		if cs != null:
			(cs.shape as CircleShape2D).radius = radius_m * Units.PX_PER_M
	sim.emit(&"grow", {"id": eid, "r": radius_m})


func blame() -> StringName:
	return StringName(str(ammo.get("id", "boulder")).trim_suffix("_part"))


func damage_multiplier(material_id: String) -> float:
	var dv: Variant = ammo.get("damage_vs", {})
	return float((dv as Dictionary).get(material_id, 1.0)) if dv is Dictionary else 1.0


## Chains and iron cut better than a lump of rock.
func cutting() -> float:
	if shape == "chain":
		return 4.0
	return 2.0 if str(ammo.get("material", "")) == "iron" else 1.0


static func wind_accel_for(wind_mps: float, def: Dictionary) -> float:
	return wind_mps * WIND_ACCEL * float(def.get("wind_factor", 1.0))


func set_wind_accel(mps2: float) -> void:
	wind_accel = mps2
	constant_force = Vector2(wind_accel * Units.PX_PER_M * mass, 0.0)


func can_trick() -> bool:
	return (
		not (trick_used or done or _spent or in_pipe)
		and str(ammo.get("tap_action", "none")) != "none"
	)


func use_trick() -> void:
	trick_used = true
	_trick_now = true


## Called by a part this touches, during the step.
func touched(part: SimPart) -> void:
	if not impacted:
		_impact_tag = part.blame()
		_impact_mat = StringName(part.material_id)


## Broke clean through something: keep part of the speed. `easing` is how
## little the thing resisted, 0-1.
func punch_through(easing: float) -> void:
	if not done:
		linear_velocity = linear_velocity.lerp(pre_velocity, easing * PUNCH)


## Twelve square metres of silk round it.
func smothered() -> void:
	if not done:
		linear_velocity = pre_velocity * (SILK_IRON if cutting() >= 2.0 else SILK)


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	for i: int in state.get_contact_count():
		var p := state.get_contact_collider_object(i) as SimPart
		if p != null and p.springy() and shape != "flask":
			_sprung_by = p
			_sprung_n = state.get_contact_local_normal(i)
			continue
		if not impacted:
			impacted = true
			_hit_now = true
			if p != null:
				_impact_tag = p.blame()
				_impact_mat = StringName(p.material_id)
		if p != null and p.stoic():
			var ns: float = state.get_contact_impulse(i).length() / Units.PX_PER_M
			p.feel(self, ns, state.get_contact_local_position(i))


## An awning. Iron and chains go straight through; the rest comes back up, and
## it does not count as having landed.
func _bounce() -> void:
	var p: SimPart = _sprung_by
	_sprung_by = null
	if p.gone:
		return
	if cutting() >= 2.0:
		linear_velocity = pre_velocity * 0.94
		p.break_apart()
		return
	if -pre_velocity.dot(_sprung_n) > SimPart.LANDING_PX:
		linear_velocity = p.fling(self, _sprung_n)
		bounces += 1


func tick_rules() -> void:
	age += 1
	if _void >= 0:
		_void_tick()
		return
	if in_pipe:
		prev_pos = position
		return
	if _sprung_by != null:
		_bounce()
	if _trick_now:
		_trick_now = false
		_do_trick()
	if gone:
		return
	if _hit_now:
		_hit_now = false
		_first_impact()
	if gone:
		return
	if _fuse >= 0:
		_fuse -= 1
		if _fuse < 0:
			_explode()
			return
	pre_velocity = linear_velocity
	prev_pos = position
	if done:
		return
	if impacted:
		_since_impact += 1
	_still = _still + 1 if linear_velocity.length() < 25.0 else 0
	var out: bool = sim.is_outside(position)
	if out or _still > STILL_TICKS or _since_impact > AFTER_IMPACT_TICKS or age > MAX_TICKS:
		_finish(out)


func _finish(remove: bool) -> void:
	if not done:
		done = true
		can_sleep = true
		sim.emit(&"shot_done", {"id": eid})
	if remove:
		sim.remove_body(self, &"gone")


## Into a funnel. Somebody else moves it from here (TubePost).
func go_in_pipe() -> void:
	in_pipe = true
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0


func out_of_pipe(v: Vector2) -> void:
	in_pipe = false
	freeze = false
	collision_layer = Layer.SHOTS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.ACTORS | Layer.LOOSE | Layer.ALOOF
	constant_force = Vector2.ZERO
	linear_velocity = v
	pre_velocity = v
	prev_pos = position


## Somebody has it now.
func taken() -> void:
	_spent = true
	_finish(true)


## Breathed on by something that means it.
func heat() -> void:
	hot = true
	if shape == "keg":
		_explode()
	elif shape == "flask":
		sim.emit(&"trick", {"id": eid, "what": "pop", "p": pos_m()})
		_spill()
	else:
		sim.emit(&"hot", {"id": eid, "p": pos_m()})


func _do_trick() -> void:
	if _spent:
		return
	var what: String = str(ammo.get("tap_action", "none"))
	sim.emit(&"trick", {"id": eid, "what": what, "p": pos_m()})
	match what:
		"burst":
			_burst()
		"detonate":
			_explode()
		"snap":
			_snap()
		"open":
			_open_void()


func _first_impact() -> void:
	sim.scare(pos_m())
	sim.struck(pos_m(), mass * pre_velocity.length() / Units.PX_PER_M, _impact_mat, _impact_tag)
	constant_force = Vector2.ZERO
	(
		sim
		. emit(
			&"impact",
			{
				"id": eid,
				"p": pos_m(),
				"v": pre_velocity.length() / Units.PX_PER_M,
				"dir": Vector2(pre_velocity.x, -pre_velocity.y).normalized(),
				"on": _impact_tag,
				"ammo": blame(),
				"lead": lead,
				"r": radius_m,
			}
		)
	)
	if hot:
		sim.ignite_area(position, HOT_REACH, HOT_BITE)
	if _spent:
		return
	match shape:
		"cluster":
			_burst()
		"keg":
			_fuse = roundi(float(_fx.get("fuse", 0.25)) * Units.TICKS_PER_SECOND)
		"flask":
			_spill()


func _spill() -> void:
	if _fx.has("ignite_radius"):
		_spent = true
		sim.ignite_area(position, float(_fx["ignite_radius"]), float(_fx.get("damage", 25.0)))
		_finish(true)
	elif _fx.has("freeze_radius"):
		_spent = true
		sim.freeze_area(position, float(_fx["freeze_radius"]))
		_finish(true)
	elif _fx.has("pull"):
		_open_void()


func _child(r: float, density: float) -> Dictionary:
	var d: Dictionary = {
		"id": str(ammo.get("id", "")) + "_part",
		"shape": "circle",
		"radius": r,
		"density": density,
		"material": ammo.get("material", "stone"),
		"tap_action": "none",
		"damage_vs": ammo.get("damage_vs", {}),
	}
	return d


func _burst() -> void:
	_spent = true
	var count: int = int(_fx.get("count", 5))
	var spread: float = deg_to_rad(float(_fx.get("spread_deg", 7.0)))
	var child: Dictionary = _child(
		float(_fx.get("child_radius", 0.2)), float(_fx.get("child_density", 2400))
	)
	var v: Vector2 = pre_velocity
	var side: Vector2 = v.orthogonal().normalized() * float(child["radius"]) * 120.0
	for k: int in count:
		var t: float = k - (count - 1) * 0.5
		var vel: Vector2 = v.rotated(spread * t) * (1.0 - absf(t) * 0.02)
		sim.spawn_shot(child, position + side * t, vel, wind_accel, lead and k == count / 2)
	_finish(true)


func _snap() -> void:
	_spent = true
	var half: float = float(_fx.get("length", 1.3)) * 0.5 * Units.PX_PER_M
	var child: Dictionary = _child(radius_m, float(ammo.get("density", 7800)))
	for sx: float in [-1.0, 1.0]:
		var arm: Vector2 = Vector2(sx * half, 0.0).rotated(rotation)
		var tangential: Vector2 = Vector2(-arm.y, arm.x) * angular_velocity
		sim.spawn_shot(
			child, position + arm, linear_velocity + tangential, wind_accel, lead and sx > 0.0
		)
	_finish(true)


func _explode() -> void:
	if _spent:
		return
	_spent = true
	sim.blast(position, _fx, self, 1.0, blame())
	_finish(true)


func _open_void() -> void:
	if _spent:
		return
	_spent = true
	_void = roundi(float(_fx.get("duration", 1.6)) * Units.TICKS_PER_SECOND)
	freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	freeze = true
	collision_layer = 0
	collision_mask = 0
	sim.emit(
		&"void",
		{"id": eid, "p": pos_m(), "r": float(_fx.get("radius", 4.0)), "n": _void, "on": true}
	)


func _void_tick() -> void:
	_void -= 1
	sim.void_pull(position, _fx)
	if _void < 0:
		sim.emit(&"void", {"id": eid, "p": pos_m(), "on": false})
		_finish(true)
