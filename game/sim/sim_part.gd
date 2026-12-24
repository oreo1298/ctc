# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimPart
extends SimBody
## A piece of castle: stone, timber, furniture, a bell. Breaks into pieces.
##
## Damage: every contact reports its impulse, but only contacts where the two
## bodies were closing faster than the material's `impact_speed` count, so
## resting weight never cracks anything.

const MAX_GENERATION: int = 2
## Pieces smaller than this (m²) become effects instead of bodies.
## How much harder than its bare momentum a thrown thing bites, and how much
## harder parts hurt each other (and the ground hurts them) in a collapse.
const SHOT_FORCE: float = 3.2
const CRASH_FORCE: float = 3.0
const MIN_PIECE_M2: float = 0.018
## Powder: ticks from 0 HP to the bang, so that chains ripple outwards; and
## from catching fire.
const CHAIN_FUSE: int = 7
const BURN_FUSE: int = 48

var spec: Dictionary = {}
var material_id: String = ""
var mat: Dictionary = {}
var tag: StringName = &""
var area_m2: float = 1.0
var max_hp: float = 1.0
var hp: float = 1.0
var generation: int = 0
var burning: bool = false
var frozen: bool = false
var wet: bool = false
var fuse: int = -1
## Local px -> pattern metres; pieces continue their parent's pattern.
var uv: Transform2D = Transform2D.IDENTITY
## Half-diagonal in px, for cheap neighbour tests.
var reach: float = 0.0
## Where it started (px), to tell what still stands.
var home: Vector2 = Vector2.ZERO
var calm_ticks: int = 0
## In front of the castle rather than in it: only shots and the ground touch
## it. Once nothing holds it any more it joins the others as soon as there is
## room.
var aloof: bool = false
var let_loose: bool = false

var _pending: float = 0.0
var _pending_impulse: float = 0.0
var _pending_point: Vector2 = Vector2.ZERO
var _striker: SimShot = null
var _hit_local: Vector2 = Vector2.ZERO
var _burn_ticks: int = 0
var _rng := RandomNumberGenerator.new()


func setup(p_spec: Dictionary, material_def: Dictionary, id: int, p_uv: Variant = null) -> void:
	spec = p_spec
	eid = id
	mat = material_def
	material_id = str(spec.get("material", "stone"))
	tag = StringName(str(spec.get("tag", "")))
	area_m2 = ShapeGeometry.area_m2(spec)
	max_hp = float(mat.get("hp_per_m2", 100.0)) * area_m2 * float(spec.get("tough", 1.0))
	hp = max_hp * float(spec.get("hp", 1.0))
	_rng.seed = hash("%d:%s" % [id, material_id])
	position = Units.to_px(spec.get("pos", Vector2.ZERO))
	rotation = Units.rot_to_godot(float(spec.get("rot", 0.0)))
	home = position
	mass = maxf(0.5, area_m2 * float(mat.get("density", 600.0)) * float(spec.get("heavy", 1.0)))
	physics_material_override = smooth_material(
		float(mat.get("friction", 0.6)), float(mat.get("bounce", 0.05))
	)
	collision_layer = Layer.PARTS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.ACTORS | Layer.SHOTS | Layer.LOOSE
	if bool(spec.get("aloof", false)):
		aloof = true
		collision_layer = Layer.ALOOF
		collision_mask = Layer.WORLD | Layer.SHOTS
	contact_monitor = true
	max_contacts_reported = 6
	can_sleep = true
	linear_damp = float(spec.get("damp", 0.0))
	angular_damp = float(spec.get("stiff", 0.0))
	if bool(spec.get("static", false)):
		freeze = true
		freeze_mode = RigidBody2D.FREEZE_MODE_STATIC
	for s: Shape2D in ShapeGeometry.collision_shapes_for(spec):
		var cs := CollisionShape2D.new()
		cs.shape = s
		add_child(cs)
	var poly: PackedVector2Array = ShapeGeometry.polygon_for(spec)
	for q: Vector2 in poly:
		reach = maxf(reach, q.length())
	uv = p_uv if p_uv is Transform2D else ShapeGeometry.default_uv_xform(spec, _uv_offset())


## Course-aligned: vertical joints vary per part, horizontal ones do not.
func _uv_offset() -> Vector2:
	return Vector2(float(posmod(eid * 37, 101)) * 0.61, float(posmod(eid * 53, 89)) * 0.5)


func blame() -> StringName:
	return tag if tag != &"" else StringName(material_id)


func is_explosive() -> bool:
	return mat.get("explosive") is Dictionary


## Flour minds nothing but a flame.
func goes_off() -> bool:
	return is_explosive() and (burning or not bool(mat["explosive"].get("lit_only", false)))


func can_burn() -> bool:
	return bool(mat.get("flammable", false)) and not burning and not frozen and not wet


func tick_rules() -> void:
	if fuse >= 0:
		fuse -= 1
		if fuse < 0:
			_explode()
			return
	if _pending > 0.0:
		var dmg: float = _pending
		var imp: float = _pending_impulse
		var had: float = hp
		_pending = 0.0
		_pending_impulse = 0.0
		damage(dmg, imp, _pending_point)
		if gone:
			if _striker != null and not _striker.gone:
				_striker.punch_through(clampf(1.0 - had / dmg, 0.0, 1.0))
			_striker = null
			return
		_striker = null
	if burning:
		_burn()
	if let_loose and aloof:
		_join()
	pre_velocity = linear_velocity


func _join() -> void:
	for c: Node in get_children():
		var cs := c as CollisionShape2D
		if cs != null and not sim.is_clear(cs.shape, transform, Layer.PARTS | Layer.ACTORS):
			return
	aloof = false
	collision_layer = Layer.PARTS
	collision_mask = Layer.WORLD | Layer.PARTS | Layer.ACTORS | Layer.SHOTS | Layer.LOOSE


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if gone:
		return
	var threshold: float = float(mat.get("impact_speed", 1.5)) * Units.PX_PER_M
	if frozen:
		threshold *= 0.3
	for i: int in state.get_contact_count():
		var imp: float = state.get_contact_impulse(i).length()
		if imp <= 0.0:
			continue
		var other := state.get_contact_collider_object(i) as SimBody
		var other_v := Vector2.ZERO
		var mult: float = CRASH_FORCE
		if other != null:
			other_v = other.pre_velocity
			if other is SimShot:
				mult = (other as SimShot).damage_multiplier(material_id) * SHOT_FORCE
				(other as SimShot).touched(self)
				_striker = other
		var approach: float = absf((other_v - pre_velocity).dot(state.get_contact_local_normal(i)))
		if approach < threshold:
			continue
		var ns: float = imp / Units.PX_PER_M
		if ns > _pending_impulse:
			_pending_impulse = ns
			_pending_point = state.get_contact_local_position(i)
		_pending += (
			ns / 100.0 * float(mat.get("damage_scale", 1.0)) * mult * (2.5 if frozen else 1.0)
		)


## `point` is global px.
func damage(amount: float, impulse_ns: float = 0.0, point: Vector2 = Vector2.INF) -> void:
	if gone or freeze or sim.warming_up():
		return
	hp -= amount
	if point != Vector2.INF:
		_hit_local = to_local(point)
	var at: Vector2 = Units.to_m(position if point == Vector2.INF else point)
	if impulse_ns >= 50.0:
		sim.emit(&"hit", {"id": eid, "n": impulse_ns, "p": at, "m": material_id, "tag": tag})
	if hp <= 0.0:
		break_apart()
		return
	sim.emit(&"worn", {"id": eid, "d": clampf(1.0 - hp / max_hp, 0.0, 1.0)})


func break_apart() -> void:
	if gone:
		return
	if goes_off():
		if fuse < 0:
			fuse = CHAIN_FUSE
			sim.emit(&"fuse", {"id": eid, "n": fuse})
		return
	var style: String = "shards" if frozen else str(mat.get("fracture", "chunks"))
	var cells: Array[PackedVector2Array] = []
	if generation < MAX_GENERATION and not burning:
		cells = _cells(style)
	if bool(spec.get("brittle", false)):
		# Goes to pieces too small to wedge themselves back in.
		for i: int in cells.size():
			var c: Vector2 = Fracture.centroid(cells[i])
			cells[i] = Transform2D(0.0, Vector2(0.62, 0.62), 0.0, c * 0.38) * cells[i]
	sim.part_broken(self, cells, _hit_local, style)


func _explode() -> void:
	sim.part_broken(self, [] as Array[PackedVector2Array], _hit_local, "powder")
	sim.blast(position, mat["explosive"], self, 0.75, blame())


## Convex cells in local px.
func _cells(style: String) -> Array[PackedVector2Array]:
	var poly: PackedVector2Array = ShapeGeometry.polygon_for(spec)
	var size_px: float = sqrt(area_m2) * Units.PX_PER_M
	var impact: Vector2 = _hit_local
	if not Geometry2D.is_point_in_polygon(impact, poly):
		impact = Vector2.ZERO
	var n: int = 4
	var bias: float = 0.4
	var aniso := Vector2.ONE
	if str(spec.get("shape", "")) == "sails":
		return _blades()
	match style:
		"splinter":
			n = clampi(roundi(area_m2 * 6.0) + 3, 3, 8)
			var b: Rect2 = Fracture._bounds(poly)
			aniso = Vector2(0.3, 1.0) if b.size.x >= b.size.y else Vector2(1.0, 0.3)
		"chunks":
			n = clampi(roundi(area_m2 * 4.0) + 3, 3, 8)
			bias = 0.5
		"shards":
			n = clampi(roundi(area_m2 * 8.0) + 5, 5, 12)
			bias = 0.6
		"dent":
			n = clampi(roundi(area_m2 * 2.0) + 2, 2, 3)
			bias = 0.0
		"tufts":
			n = 3
		"tear":
			return Fracture.tear(poly, impact, _rng)
	return Fracture.voronoi_cells(
		poly, Fracture.make_seeds(poly, n, impact, bias, size_px * 0.35, _rng), aniso
	)


## Sails come apart as four arms, each in two, and the cross in the middle.
func _blades() -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var t: float = float(spec.get("blade", 0.8)) * 0.5 * Units.PX_PER_M
	var far: float = (spec["size"] as Vector2).x * 0.5 * Units.PX_PER_M
	out.append(PackedVector2Array([Vector2(-t, -t), Vector2(t, -t), Vector2(t, t), Vector2(-t, t)]))
	for i: int in 4:
		var mid: float = lerpf(t, far, _rng.randf_range(0.35, 0.6))
		for span: Vector2 in [Vector2(t, mid), Vector2(mid, far)]:
			var arm := PackedVector2Array(
				[
					Vector2(span.x, -t),
					Vector2(span.y, -t),
					Vector2(span.y, t),
					Vector2(span.x, t),
				]
			)
			out.append(Transform2D(PI * 0.5 * i, Vector2.ZERO) * arm)
	return out


# --------------------------------------------------------- fire and frost ---
func ignite() -> void:
	if not can_burn() or gone:
		return
	burning = true
	if is_explosive() and fuse < 0:
		fuse = BURN_FUSE
	sim.emit(&"fire", {"id": eid, "on": true})


func douse() -> void:
	wet = true
	if burning:
		burning = false
		sim.emit(&"fire", {"id": eid, "on": false})


func freeze_solid() -> void:
	if frozen or gone:
		return
	if burning:
		burning = false
		sim.emit(&"fire", {"id": eid, "on": false})
	frozen = true
	physics_material_override = smooth_material(0.05, 0.05)
	sim.emit(&"frost", {"id": eid})


func _burn() -> void:
	hp -= max_hp * float(mat.get("burn_rate", 0.12)) / Units.TICKS_PER_SECOND
	_burn_ticks += 1
	if _burn_ticks % 24 == 0:
		sim.spread_fire(self, _rng)
	if hp <= 0.0:
		break_apart()
