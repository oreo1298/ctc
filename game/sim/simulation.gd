# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Simulation
extends SubViewport
## The whole siege as rigid bodies and rules. Draws nothing, plays nothing,
## and never looks at the clock: one physics tick in, one timeline tick out
## (docs/DESIGN.md §6.1). Runs headless for tests and the bot.
##
## Everything that can change the outcome happens inside `_physics_process`,
## in id order, and every random number comes from a seeded generator.
##
## It is a viewport only because that is how a node gets a physics world of its
## own. Every siege needs a brand-new one: a used world hands out its internal
## slots in another order, which changes the order contacts are solved in, and
## a replay code would then end differently the second time.
##
## Timeline events ("k"):
##   laid                                               masons at work
##   part, broken, gone, hit, worn, fuse, fire, frost   parts
##   link, cut, link_fire                               ropes and chains
##   cast, actor, ouch, stuck, cornered                 actors
##   shot, impact, trick, shot_done, shot_over          projectiles
##   blast, burst, void, splash                         area effects
##   boing, rocket, beam, scorch                        awnings, fireworks, mirrors
##   magnet, bent, spoiled, stroke, hoist, pour,
##   cooled, dough, baking, baked, pump, ablaze,
##   breath, sneeze, out_of_puff, hot                   people who work
##   style, won                                         score

const MAX_BODIES: int = 330
const MAX_FRACTURES_PER_TICK: int = 3
const SMALL_PIECE_M2: float = 0.15
const DEBRIS_TICKS: int = 330
const DEPTH_M: float = -14.0
## Stacks take a moment to bear down on each other. Until then nobody gets
## hurt and nothing may be thrown; what stands at the end is "undamaged".
const WARMUP_TICKS: int = 90
## Launch velocities are rounded to this so that a replay code never depends
## on the last bit of a sine.
const BLAST_SHOVE: float = 2.8
const BLAST_BITE: float = 3.4
const BLAST_REACH: float = 1.2
## When a block goes, the mortar round it goes too: the share of their strength
## that its neighbours lose, by what they are made of.
const SHOCK: Dictionary = {"stone": 0.38, "wood": 0.18, "thatch": 0.2, "glacier": 0.24}
const SHOCK_REACH_PX: float = 14.0
## A mason needs this long for a stone, and the mortar never quite sets.
const MASON_TICKS: int = 34
const WET_MORTAR: float = 0.55
## A mirror is looked at this often (ticks) and needs this long to light a fire.
const BEAM_EVERY: int = 6
const BEAM_LIGHTS: int = 42
const BEAM_REACH_PX: float = 9000.0
## What is left of a balloon's hurry when nobody holds on to it any more.
const DAWDLE: float = 0.4
## Metres into the cloud at which something is no longer there.
const CLOUD_DEEP: float = 1.6
const LAUNCH_SNAP: float = 1.0 / 1024.0

var castle: CastleData
var timeline: Timeline = Timeline.new()
var tick: int = 0
var model: TrebuchetModel
var score: Scorekeeper
## id -> SimBody, in id order (dictionaries keep insertion order).
var bodies: Dictionary[int, SimBody] = {}
var links: Array[SimLink] = []
var actors: Array[SimActor] = []
var royals_left: int = 0
var shots_fired: int = 0
var supply: Dictionary = {}
var won: bool = false
var won_tick: int = -1
## Every order that was carried out: replay codes are made of these.
var journal: Array[Dictionary] = []
## Only where it is cold.
var winter: Winter = null
## Only where it is wet.
var marsh: Marsh = null
## Only where somebody has a trade.
var cinder: Cinder = null
## Only where it is a long way down.
var heights: Heights = null
## Pools as they are now: the castle's own, and a flood moves one of them.
var waters: Array[Dictionary] = []

var _names: Dictionary[String, int] = {}
var _next_id: int = 1
var _orders: Array[Dictionary] = []
var _live: Array[SimShot] = []
## Where this shot has struck, broken and burst things, in metres.
var _scares: PackedVector2Array = []
## Part id -> share of its strength it is about to lose.
var _shaken: Dictionary[int, float] = {}
var _shot_open: bool = false
var _since_done: int = 0
var _since_impact: int = -1
var _jobs: Array[Dictionary] = []
var _in_water: Dictionary[int, bool] = {}
var _first_parts: Array[int] = []
var _rng := RandomNumberGenerator.new()
## What the masons know by heart, bottom stone first: {spec, eid}.
var _plan: Array[Dictionary] = []
var _beams: Array[SimPart] = []
## What each mirror is shining at: {on, ticks, p, q}.
var _shine: Dictionary[int, Dictionary] = {}
var _to_lay: int = 0
var _lay_at: int = 0


# ----------------------------------------------------------------- build ---
func _init() -> void:
	world_2d = World2D.new()
	size = Vector2i(2, 2)
	disable_3d = true
	gui_disable_input = true
	physics_object_picking = false
	render_target_update_mode = SubViewport.UPDATE_DISABLED


func build(data: CastleData) -> void:
	castle = data
	supply = data.supply.duplicate()
	for w: Dictionary in data.water:
		waters.append(w.duplicate())
	model = TrebuchetModel.from_dict(Data.engine)
	score = Scorekeeper.new(self)
	_rng.seed = hash(data.id)
	# Built during a physics frame, the world would take a step before the first
	# tick; built between two, it would not. One step is enough to change how a
	# close shot ends, so the world holds still until tick 1.
	PhysicsServer2D.space_set_active(world_2d.space, false)
	_build_ground()
	for p: Dictionary in data.parts:
		if bool(p.get("planned", false)):
			continue
		var part: SimPart = _add_part(p, Data.material(str(p["material"])))
		_first_parts.append(part.eid)
		if p.has("id"):
			_names[str(p["id"])] = part.eid
		if bool(p.get("mend", false)):
			_plan.append({"spec": p, "eid": part.eid})
	# Repairs come first, then whatever is only on paper so far.
	for p: Dictionary in data.parts:
		if bool(p.get("planned", false)):
			_plan.append({"spec": p, "eid": -1})
	if not data.winter.is_empty():
		winter = Winter.new(self)
		winter.built()
		if data.winter.has("bear"):
			_let_in_a_bear(data.winter["bear"])
	for id: int in _first_parts:
		var p := bodies[id] as SimPart
		for n: String in p.spec.get("held", []):
			p.held.append(part_named(n))
		if p.spec.has("beam"):
			_beams.append(p)
	if not data.marsh.is_empty():
		marsh = Marsh.new(self)
		marsh.built()
	if not data.cinder.is_empty():
		cinder = Cinder.new(self)
		cinder.built()
	if not data.heights.is_empty():
		heights = Heights.new(self)
		heights.built()
	for a: Dictionary in data.actors:
		var actor := SimActor.new()
		actor.sim = self
		actor.setup(a, _take_id())
		_enter(actor)
		actors.append(actor)
		if a.has("id"):
			_names[str(a["id"])] = actor.eid
		if actor.is_target:
			royals_left += 1
		emit(
			&"cast",
			{
				"id": actor.eid,
				"kind": actor.kind,
				"name": actor.actor_name,
				"look": a.get("look", actor.kind),
				"role": a.get("role", "stand"),
				"p": a["pos"],
				"flip": a.get("flip", false),
				"height": float(a.get("height", 1.6)),
				"doors": actor.hideouts.size(),
			}
		)
	for l: Dictionary in data.links:
		_add_link(l)
	_write_frame()


func _let_in_a_bear(def: Dictionary) -> void:
	var b := SimBeast.new()
	b.sim = self
	b.setup(def, _take_id())
	_enter(b)
	winter.beast = b
	emit(&"bear", {"id": b.eid, "p": Units.vec2(def.get("pos")), "size": b.half * 2.0})


func _take_id() -> int:
	_next_id += 1
	return _next_id - 1


func _enter(b: SimBody) -> void:
	b.sim = self
	bodies[b.eid] = b
	add_child(b)
	if castle.firm > 0:
		RapierPhysicsServer2D.body_set_extra_param(
			b.get_rid(), RapierPhysicsServer2D.BODY_PARAM_ADDITIONAL_SOLVER_ITERATIONS, castle.firm
		)


func _build_ground() -> void:
	var g: StaticBody2D = _ground_body("Ground", 0.85)
	var ice: StaticBody2D = null
	var slick: Array = castle.winter.get("slick", [])
	for i: int in castle.ground.size() - 1:
		var p: Vector2 = castle.ground[i]
		var q: Vector2 = castle.ground[i + 1]
		if q.x - p.x < 0.001:
			continue
		var on: StaticBody2D = g
		if not slick.is_empty() and p.x > float(slick[0]) - 0.01 and q.x < float(slick[1]) + 0.01:
			if ice == null:
				ice = _ground_body("Ice", Winter.SLICK)
			on = ice
		var poly := ConvexPolygonShape2D.new()
		poly.points = PackedVector2Array(
			[
				Units.to_px(p),
				Units.to_px(q),
				Units.to_px(Vector2(q.x, DEPTH_M)),
				Units.to_px(Vector2(p.x, DEPTH_M)),
			]
		)
		var cs := CollisionShape2D.new()
		cs.shape = poly
		on.add_child(cs)
	add_child(g)
	if ice != null:
		add_child(ice)


func _ground_body(called: String, grip: float) -> StaticBody2D:
	var g := StaticBody2D.new()
	g.name = called
	g.collision_layer = SimBody.Layer.WORLD
	g.physics_material_override = SimBody.smooth_material(grip, 0.04)
	return g


func _add_part(
	spec: Dictionary, mat: Dictionary, uv: Variant = null, gen: int = 0, from: int = -1
) -> SimPart:
	var p := SimPart.new()
	p.sim = self
	p.setup(spec, mat, _take_id(), uv)
	p.generation = gen
	_enter(p)
	emit(
		&"part",
		{
			"id": p.eid,
			"spec": spec,
			"material": p.material_id,
			"uv": p.uv,
			"gen": gen,
			"from": from,
			"p": Units.to_m(p.position),
			"rot": -p.rotation,
			"worn": clampf(1.0 - p.hp / p.max_hp, 0.0, 1.0),
		}
	)
	return p


## Something new, made on the spot.
func add_piece(spec: Dictionary) -> SimPart:
	return _add_part(spec, Data.material(str(spec["material"])), null, 1)


func _add_link(l: Dictionary) -> void:
	var k := SimLink.new()
	k.id = links.size()
	k.type = str(l["type"])
	k.chain = bool(l.get("chain", false))
	k.toughness = float(l.get("tough", 3.0 if k.chain else 1.0))
	k.spin = -float(l.get("spin", 0.0))
	k.b = bodies.get(_names.get(str(l["b"]), -1))
	var wa: Vector2 = Units.to_px(l["at_a"])
	var wb: Vector2 = Units.to_px(l["at_b"])
	if l.has("a") and not str(l["a"]).is_empty():
		k.a = part_named(str(l["a"]))
		k.local_a = k.a.transform.affine_inverse() * wa
	else:
		k.local_a = wa
	k.local_b = k.b.transform.affine_inverse() * wb
	k.length_px = maxf(1.0, wa.distance_to(wb))
	links.append(k)
	k.attach(self)
	if k.visible_line():
		emit(
			&"link",
			{
				"id": k.id,
				"a": k.a.eid if k.a != null else -1,
				"b": k.b.eid,
				"la": Units.to_m(k.local_a),
				"lb": Units.to_m(k.local_b),
				"chain": k.chain,
				"n": k.length_px / Units.PX_PER_M,
			}
		)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for a: SimActor in actors:
			if a.gone:
				a.free()


# --------------------------------------------------------------- queries ---
func emit(kind: StringName, data: Dictionary = {}) -> void:
	timeline.add_event(tick, kind, data)


## Where a part is, or where it was built if it is no more.
func part_place(n: String) -> Vector2:
	var p: SimPart = part_named(n)
	if p != null:
		return p.pos_m()
	for s: Dictionary in castle.parts:
		if str(s.get("id", "")) == n:
			return s["pos"]
	return Vector2.ZERO


func part_named(n: String) -> SimPart:
	return bodies.get(_names.get(n, -1)) as SimPart


func is_outside(px: Vector2) -> bool:
	var right: float = castle.bounds.end.x + 60.0
	var m: Vector2 = Units.to_m(px)
	return m.x < castle.trebuchet.x - 40.0 or m.x > right or m.y < DEPTH_M + 1.0 or m.y > 90.0


func shot_in_play() -> bool:
	return _shot_open


func lead_shot() -> SimShot:
	for s: SimShot in _live:
		if s.lead and s.volley == shots_fired:
			return s
	return null


func can_trick() -> bool:
	for s: SimShot in _live:
		if s.volley == shots_fired and s.can_trick():
			return true
	return false


func has_supply(ammo_id: String) -> bool:
	return int(supply.get(ammo_id, 0)) != 0


## Nothing moves faster than a slow walk.
func calm() -> bool:
	for id: int in bodies:
		var b: SimBody = bodies[id]
		if not b.freeze and not b.sleeping and (b.linear_velocity - b.carry).length() > 18.0:
			return false
	return true


## Share of the castle that is broken or no longer where it was built.
func wrecked() -> float:
	var n: int = 0
	var bad: int = 0
	for id: int in _first_parts:
		var p := bodies.get(id) as SimPart
		if p != null and p.freeze:
			continue
		n += 1
		if p == null or p.position.distance_to(p.home) > 60.0:
			bad += 1
	return float(bad) / maxf(1.0, n)


## Equal hashes mean two runs ended identically.
func state_hash() -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	for id: int in bodies:
		var p: Vector2 = bodies[id].position
		ctx.update(("%d:%d,%d;" % [id, roundi(p.x * 100.0), roundi(p.y * 100.0)]).to_utf8_buffer())
	return ctx.finish().hex_encode().left(16)


# ---------------------------------------------------------------- orders ---
## Release a shot on the next tick. `stones` is the counterweight load, 1-5.
func order_fire(ammo_id: String, stones: int, phase: float) -> bool:
	if won or tick < WARMUP_TICKS or not has_supply(ammo_id) or Data.ammo_def(ammo_id).is_empty():
		return false
	_orders.append({"what": "fire", "ammo": ammo_id, "load": stones, "phase": phase})
	return true


func order_trick() -> void:
	_orders.append({"what": "trick"})


func launch_position(phase: float) -> Vector2:
	return castle.trebuchet + model.projectile_pos(phase)


func launch_velocity(ammo_id: String, stones: int, phase: float) -> Vector2:
	var s: float = float(Data.ammo_def(ammo_id).get("speed_scale", 1.0))
	return model.launch_velocity(phase, s * model.load_scale(stones)).snapped(
		Vector2(LAUNCH_SNAP, LAUNCH_SNAP)
	)


func _carry_out(o: Dictionary) -> void:
	if o["what"] == "trick":
		for s: SimShot in _live:
			if s.volley == shots_fired and s.can_trick():
				s.use_trick()
				journal.append({"t": tick, "what": "trick"})
				return
		return
	var ammo_id: String = o["ammo"]
	var stones: int = o["load"]
	var phase: float = o["phase"]
	if int(supply.get(ammo_id, 0)) > 0:
		supply[ammo_id] = int(supply[ammo_id]) - 1
	if _shot_open:
		_close_shot()
	shots_fired += 1
	score.new_shot()
	if winter != null:
		winter.new_shot()
	if marsh != null:
		marsh.new_shot()
	if cinder != null:
		cinder.new_shot()
	if heights != null:
		heights.new_shot()
	_shot_open = true
	_since_done = 0
	_since_impact = -1
	journal.append({"t": tick, "what": "fire", "ammo": ammo_id, "load": stones, "phase": phase})
	emit(&"fired", {"n": shots_fired, "ammo": ammo_id, "load": stones, "phase": phase})
	var def: Dictionary = Data.ammo_def(ammo_id)
	spawn_shot(
		def,
		Units.to_px(launch_position(phase)),
		Units.to_px(launch_velocity(ammo_id, stones, phase)),
		SimShot.wind_accel_for(castle.wind_at(tick), def),
		true
	)


func spawn_shot(def: Dictionary, pos: Vector2, vel: Vector2, wind_accel: float, lead: bool) -> void:
	var s := SimShot.new()
	s.sim = self
	s.setup(def, _take_id(), pos, vel)
	s.lead = lead
	s.volley = shots_fired
	_enter(s)
	s.set_wind_accel(wind_accel)
	_live.append(s)
	var v: Vector2 = Units.to_m(vel)
	emit(
		&"shot",
		{
			"id": s.eid,
			"ammo": def.get("id", ""),
			"r": s.radius_m,
			"p": Units.to_m(pos),
			"v": v,
			"lead": lead,
		}
	)


# ------------------------------------------------------------------ tick ---
func _physics_process(_delta: float) -> void:
	tick += 1
	if tick == 1:
		PhysicsServer2D.space_set_active(world_2d.space, true)
	if tick == WARMUP_TICKS:
		_settle_in()
	for o: Dictionary in _orders:
		_carry_out(o)
	_orders.clear()
	_spawn_pieces()
	for id: int in bodies.keys():
		var b: SimBody = bodies.get(id)
		if b != null and not b.gone:
			b.tick_rules()
	_settle_shocks()
	_tick_links()
	_tick_masons()
	_tick_beams()
	if winter != null:
		winter.tick()
		score.watch()
	if marsh != null:
		marsh.tick()
	if cinder != null:
		cinder.tick()
	if heights != null:
		heights.tick()
	_tick_water()
	_tick_debris()
	_tick_flow()
	_write_frame()


func warming_up() -> bool:
	return tick < WARMUP_TICKS


func _settle_in() -> void:
	for id: int in bodies:
		var p := bodies[id] as SimPart
		if p != null:
			p.home = p.position
	if marsh != null:
		marsh.trim()
	if cinder != null:
		cinder.trim()
	if heights != null:
		heights.trim()
	emit(&"ready")


func _write_frame() -> void:
	for id: int in bodies:
		bodies[id].write_move(timeline)
	timeline.close_tick()


func _tick_flow() -> void:
	if not _shot_open:
		return
	var all_done: bool = true
	for s: SimShot in _live:
		if s.volley != shots_fired:
			continue
		if s.impacted and _since_impact < 0:
			_since_impact = 0
		if not s.done:
			all_done = false
	if _since_impact >= 0:
		_since_impact += 1
	_since_done = _since_done + 1 if all_done else 0
	if _since_done == 0 and _since_impact < 80:
		return
	if _since_impact >= 0 and _since_impact < 45:
		return
	if heights != null and heights.busy():
		return
	_close_shot()


## The shot has had its say: whoever is left may move about.
func _close_shot() -> void:
	_shot_open = false
	_call_masons()
	_live = _live.filter(func(s: SimShot) -> bool: return not s.done)
	emit(&"shot_over", {"n": shots_fired, "left": royals_left})
	if winter != null:
		winter.shot_over()
	if marsh != null:
		marsh.shot_over()
	if cinder != null:
		cinder.shot_over()
	if heights != null:
		heights.shot_over()
	for a: SimActor in actors:
		if not a.is_out():
			a.consider_leaving(_scares)
	_scares.clear()


func scare(at_m: Vector2) -> void:
	_scares.append(at_m)


## A stone has struck something: `momentum` in kg m/s, `on` what it rang on.
func struck(at_m: Vector2, momentum: float, on: StringName, tag: StringName) -> void:
	if winter != null:
		winter.struck(at_m, momentum, on, tag)
	if marsh != null:
		marsh.struck(at_m, momentum)
	if cinder != null:
		cinder.struck(at_m, momentum, tag)


func live_shots() -> Array[SimShot]:
	return _live


func add_thrown(b: SimThrown, n: int, what: StringName = &"snow", by: int = -1) -> void:
	b.sim = self
	b.eid = _take_id()
	bodies[b.eid] = b
	add_child(b)
	emit(
		&"reply",
		{
			"id": b.eid,
			"n": n,
			"what": what,
			"by": by,
			"r": b.radius_m,
			"p": b.pos_m(),
			"v": b.start_speed(),
			"secs": b.seconds()
		}
	)


## Height of the water at `x`, or far below everything.
func level_at(x: float) -> float:
	for w: Dictionary in waters:
		if x > float(w["x0"]) and x < float(w["x1"]):
			return w["y"]
	return -INF


func _tick_water() -> void:
	if waters.is_empty():
		return
	for id: int in bodies.keys():
		var b: SimBody = bodies[id]
		if b.freeze or b.gone:
			continue
		var m: Vector2 = b.pos_m()
		var depth: float = 0.0
		var bog: bool = false
		var cloud: bool = false
		for w: Dictionary in waters:
			if m.x > float(w["x0"]) and m.x < float(w["x1"]):
				depth = float(w["y"]) - m.y
				bog = w["kind"] == "bog"
				cloud = w["kind"] == "cloud"
		if depth <= 0.0:
			_in_water.erase(id)
			continue
		if cloud:
			_into_the_cloud(b, depth)
			continue
		if not _in_water.has(id):
			_in_water[id] = true
			var speed: float = (b.linear_velocity - b.carry).length() / Units.PX_PER_M
			emit(&"splash", {"id": id, "p": m, "v": speed, "mass": b.mass, "bog": bog})
			if b is SimPart:
				(b as SimPart).douse()
			elif b is SimActor:
				(b as SimActor).go_out(&"bog" if bog else &"water")
				continue
		if bog:
			_wade(b)
			continue
		b.linear_velocity *= 0.95
		b.angular_velocity *= 0.95
		if b is SimPart:
			var density: float = float((b as SimPart).mat.get("density", 600.0))
			var lift: float = clampf(1000.0 / density, 0.0, 1.6) * clampf(depth * 2.0, 0.0, 1.0)
			b.apply_central_impulse(Vector2(0.0, -lift * b.mass * 980.0 / Units.TICKS_PER_SECOND))


## Nobody has ever seen the bottom of it.
func _into_the_cloud(b: SimBody, depth: float) -> void:
	if not _in_water.has(b.eid):
		_in_water[b.eid] = true
		var speed: float = b.linear_velocity.length() / Units.PX_PER_M
		var at: Vector2 = b.pos_m()
		emit(&"splash", {"id": b.eid, "p": at, "v": speed, "mass": b.mass, "cloud": true})
	if depth < CLOUD_DEEP:
		return
	if b is SimActor:
		(b as SimActor).go_out(&"clouds")
	elif b is SimPart:
		remove_body(b, &"cloud")


## A bog holds nothing up and lets nothing go. What is still where it was
## built goes down with the house, in good order.
func _wade(b: SimBody) -> void:
	var p := b as SimPart
	if p != null and p.generation == 0 and p.position.distance_to(p.home) < 40.0:
		return
	b.linear_velocity = b.linear_velocity.limit_length(110.0)
	b.angular_velocity *= 0.9


# ----------------------------------------------------------------- links ---
func _tick_links() -> void:
	for k: SimLink in links:
		if k.cut:
			continue
		if k.type == "axle":
			k.turn(lerpf(0.15, 1.0, castle.gust_at(tick)) if castle.has_gusts() else 1.0)
		if k.b.gone or (k.a != null and k.a.gone):
			_cut(k, &"broke", k.anchor_a() if k.b.gone else k.anchor_b())
			continue
		if k.burning >= 0:
			k.burning += 1
			if k.burning > SimLink.BURN_TICKS:
				_cut(k, &"fire", k.anchor_a().lerp(k.anchor_b(), 0.5))
			continue
		if not k.visible_line():
			continue
		var p: Vector2 = k.anchor_a()
		var q: Vector2 = k.anchor_b()
		for s: SimShot in _live:
			if s.done or s.linear_velocity.length() < 400.0:
				continue
			var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(
				p, q, s.prev_pos, s.position
			)
			var reach: float = (s.radius_m + 0.05) * Units.PX_PER_M
			if s.shape == "chain":
				reach += 50.0
			if near[0].distance_to(near[1]) < reach:
				k.toughness -= s.cutting()
				if k.toughness <= 0.0:
					_cut(k, &"shot", near[0])
				else:
					emit(&"link_hit", {"id": k.id, "p": Units.to_m(near[0])})
				break


func _cut(k: SimLink, how: StringName, at_px: Vector2) -> void:
	k.detach()
	if k.b is SimPart:
		(k.b as SimPart).let_loose = true
		_up_and_away(k.b as SimPart)
	if not k.visible_line():
		return
	var at: Vector2 = Units.to_m(at_px)
	emit(&"cut", {"id": k.id, "how": how, "p": at})
	score.link_cut(how, at)


## A balloon with nothing left to hold up is in no hurry.
func _up_and_away(p: SimPart) -> void:
	if not p.spec.has("lift"):
		return
	for k: SimLink in links:
		if not k.cut and (k.a == p or k.b == p):
			return
	p.gravity_scale = -DAWDLE


func _light_link(k: SimLink) -> void:
	if k.cut or k.chain or k.burning >= 0 or not k.visible_line():
		return
	k.burning = 0
	emit(&"link_fire", {"id": k.id})


# ------------------------------------------------------- breaking things ---
func remove_body(b: SimBody, how: StringName) -> void:
	if b.gone:
		return
	b.gone = true
	bodies.erase(b.eid)
	# By the next tick there is nothing left to untie them from.
	for k: SimLink in links:
		if not k.cut and (k.a == b or k.b == b):
			_cut(k, &"broke", k.anchor_a() if k.b == b else k.anchor_b())
	if b is SimShot:
		_live.erase(b)
	remove_child(b)
	b.queue_free()
	emit(&"gone", {"id": b.eid, "how": how})


func part_broken(
	p: SimPart, cells: Array[PackedVector2Array], impact_local: Vector2, style: String
) -> void:
	emit(
		&"broken",
		{
			"id": p.eid,
			"p": p.pos_m(),
			"style": style,
			"m": p.material_id,
			"area": p.area_m2,
			"gen": p.generation,
			"tag": p.tag,
			"v": Units.to_m(p.linear_velocity),
		}
	)
	score.part_broken(p)
	if p.generation == 0:
		scare(p.pos_m())
		if winter != null:
			winter.broke(p)
		if marsh != null:
			marsh.broke(p)
		if cinder != null:
			cinder.broke(p)
		if heights != null:
			heights.broke(p)
	if not cells.is_empty():
		_jobs.append(_piece_job(p, cells, impact_local))
	_shake_neighbours(p)
	# What rested on it must notice.
	for other: Node2D in p.get_colliding_bodies():
		if other is SimBody:
			(other as SimBody).sleeping = false
	remove_body(p, &"broken")


func _shake_neighbours(p: SimPart) -> void:
	if p.generation > 0:
		return
	var mine: Rect2 = _box(p).grow(SHOCK_REACH_PX)
	for id: int in bodies:
		var o := bodies[id] as SimPart
		if o == null or o == p or o.gone or o.freeze or o.generation > 0:
			continue
		if not mine.intersects(_box(o)):
			continue
		var share: float = float(SHOCK.get(o.material_id, 0.0))
		if share > 0.0:
			share *= clampf(p.area_m2 / o.area_m2, 0.5, 1.4)
			_shaken[id] = float(_shaken.get(id, 0.0)) + share


## A tick later, so that a wall fails as a ripple and not all at once.
func _settle_shocks() -> void:
	if _shaken.is_empty():
		return
	var now: Dictionary[int, float] = _shaken
	_shaken = {}
	var ids: Array = now.keys()
	ids.sort()
	for id: int in ids:
		var o := bodies.get(id) as SimPart
		if o != null and not o.gone:
			o.damage(o.max_hp * now[id])


func _piece_job(p: SimPart, cells: Array[PackedVector2Array], impact_local: Vector2) -> Dictionary:
	var specs: Array[Dictionary] = []
	for cell: PackedVector2Array in cells:
		var c: Vector2 = Fracture.centroid(cell)
		var pts := PackedVector2Array()
		for q: Vector2 in cell:
			pts.append(Units.to_m(q - c))
		var s: Dictionary = {
			"shape": "poly",
			"material": p.material_id,
			"pos": Units.to_m(p.to_global(c)),
			"rot": -rad_to_deg(p.rotation),
			"points": pts,
			"_c": c,
		}
		for keep: String in ["style", "depth", "z", "tone", "tag"]:
			if p.spec.has(keep):
				s[keep] = p.spec[keep]
		# So that the stage can cut the piece out of what it was part of.
		s["whole"] = p.spec.get("whole", p.spec)
		s["whole_uv"] = p.spec.get("whole_uv", p.uv)
		s["seed"] = p.spec.get("seed", p.eid)
		specs.append(s)
	return {
		"from": p.eid,
		"specs": specs,
		"mat": p.mat,
		"uv": p.uv,
		"gen": p.generation + 1,
		"at": p.position,
		"lin": p.linear_velocity,
		"ang": p.angular_velocity,
		"impact": p.to_global(impact_local),
		"frozen": p.frozen,
		"torn": str(p.mat.get("fracture", "")) == "tear",
		"aloof": p.aloof,
	}


func _spawn_pieces() -> void:
	var n: int = 0
	while not _jobs.is_empty() and n < MAX_FRACTURES_PER_TICK:
		n += 1
		var job: Dictionary = _jobs.pop_front()
		for s: Dictionary in job["specs"]:
			_spawn_piece(job, s)


func _spawn_piece(job: Dictionary, s: Dictionary) -> void:
	var area: float = ShapeGeometry.area_m2(s)
	if bool(job["aloof"]):
		s["aloof"] = true
	if area < SimPart.MIN_PIECE_M2 or (bodies.size() >= MAX_BODIES and not _make_room()):
		return
	var uv: Transform2D = (job["uv"] as Transform2D) * Transform2D(0.0, s["_c"])
	var p: SimPart = _add_part(s, job["mat"], uv, int(job["gen"]), int(job["from"]))
	p.let_loose = true
	p.max_hp *= 0.7
	p.hp = p.max_hp
	var r: Vector2 = p.position - (job["at"] as Vector2)
	var away: Vector2 = (p.position - (job["impact"] as Vector2)).normalized()
	var torn: bool = job["torn"]
	p.linear_velocity = (
		(job["lin"] as Vector2)
		+ Vector2(-r.y, r.x) * float(job["ang"])
		+ away * (220.0 if torn else 90.0)
	)
	p.angular_velocity = float(job["ang"]) + (signf(away.x) * 2.5 if torn else 0.0)
	p.pre_velocity = p.linear_velocity
	if bool(job["frozen"]):
		p.freeze_solid()


# --------------------------------------------------------------- masons ---
## Nothing here that `shape` would run into. Slightly forgiving.
func is_clear(shape: Shape2D, at: Transform2D, mask: int) -> bool:
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = mask
	q.transform = at.scaled_local(Vector2(0.94, 0.94))
	return world_2d.direct_space_state.intersect_shape(q, 1).is_empty()


## Between two shots every mason still on their feet lays a few stones.
func _call_masons() -> void:
	_to_lay = 0
	for a: SimActor in actors:
		if a.kind == "mason" and a.state == SimActor.State.CALM and not a.frozen:
			_to_lay += castle.masons_lay
	_lay_at = tick + MASON_TICKS


## One stone at a time, the lowest first, and only on something solid.
## Nobody lays stones while others are being thrown.
func _tick_masons() -> void:
	if _to_lay <= 0 or won:
		return
	if _shot_open:
		_to_lay = 0
		return
	if tick < _lay_at:
		return
	_lay_at = tick + MASON_TICKS
	_to_lay -= 1
	for s: Dictionary in _plan:
		if not bodies.has(int(s["eid"])) and _may_lay(s["spec"]):
			_lay(s)
			return
	_to_lay = 0


func _may_lay(spec: Dictionary) -> bool:
	var half: Vector2 = (spec["size"] as Vector2) * 0.5
	var at: Vector2 = spec["pos"]
	var foot := RectangleShape2D.new()
	foot.size = Vector2(half.x * 0.5, 0.1) * Units.PX_PER_M
	for side: float in [-0.7, 0.7]:
		var below := Transform2D(0.0, Units.to_px(at + Vector2(half.x * side, -half.y - 0.06)))
		if is_clear(foot, below, SimBody.Layer.WORLD | SimBody.Layer.PARTS):
			return false
	var shape: Shape2D = ShapeGeometry.collision_shape_for(spec)
	var here := Transform2D(0.0, Units.to_px(at))
	# Rubble goes back into the wall it came from.
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.collision_mask = SimBody.Layer.PARTS
	q.transform = here.scaled_local(Vector2(0.94, 0.94))
	var ids: Array[int] = []
	for hit: Dictionary in world_2d.direct_space_state.intersect_shape(q, 24):
		var p := hit["collider"] as SimPart
		if p == null or p.generation == 0:
			return false
		ids.append(p.eid)
	if not is_clear(shape, here, SimBody.Layer.ACTORS | SimBody.Layer.SHOTS):
		return false
	ids.sort()
	for id: int in ids:
		remove_body(bodies[id], &"crumble")
	return true


func _lay(s: Dictionary) -> void:
	var spec: Dictionary = (s["spec"] as Dictionary).duplicate()
	# The mortar is still wet.
	spec["hp"] = WET_MORTAR
	var p: SimPart = _add_part(spec, Data.material(str(spec["material"])))
	var was: int = _first_parts.find(int(s["eid"]))
	if was >= 0:
		_first_parts[was] = p.eid
	s["eid"] = p.eid
	if spec.has("id"):
		_names[str(spec["id"])] = p.eid
	emit(&"laid", {"id": p.eid, "p": p.pos_m()})


# --------------------------------------------------------------- mirrors ---
## A mirror throws the sun along its axle. Whatever it rests on for a moment
## catches fire, whoever it is.
func _tick_beams() -> void:
	if tick % BEAM_EVERY != 0 or tick < WARMUP_TICKS:
		return
	for m: SimPart in _beams:
		if m.gone or m.burning:
			if _shine.has(m.eid):
				_shine.erase(m.eid)
				emit(&"beam", {"id": m.eid, "on": false})
			_beams.erase(m)
			return
		var ray: Vector2 = -m.transform.x
		var from: Vector2 = m.position + ray * 25.0
		var q := PhysicsRayQueryParameters2D.create(from, from + ray * BEAM_REACH_PX)
		q.exclude = [m.get_rid()]
		q.collision_mask = SimBody.Layer.WORLD | SimBody.Layer.PARTS | SimBody.Layer.ACTORS
		var hit: Dictionary = world_2d.direct_space_state.intersect_ray(q)
		var to: Vector2 = hit.get("position", q.to)
		var on: SimBody = hit.get("collider") as SimBody
		var was: Dictionary = _shine.get(m.eid, {"on": null, "n": 0, "q": Vector2.INF})
		var same: bool = is_instance_valid(was["on"]) and was["on"] == on
		var n: int = int(was["n"]) + BEAM_EVERY if same else 0
		# It does not get this far if it is still pointing at the camp.
		var camp: bool = (
			on == null and Units.to_m(to).x < castle.trebuchet.x + 5.0 and ray.y > -0.02
		)
		_shine[m.eid] = {"on": on, "n": n, "q": to, "camp": camp}
		if to.distance_to(was["q"]) > 6.0 or camp != bool(was.get("camp", false)):
			emit(
				&"beam",
				{"id": m.eid, "on": true, "p": Units.to_m(from), "q": Units.to_m(to), "camp": camp}
			)
		if on is SimActor:
			(on as SimActor).hurt(1.6, &"mirror")
		elif on is SimPart and n >= BEAM_LIGHTS:
			(on as SimPart).ignite()
		for k: SimLink in links:
			if k.cut or k.chain or k.burning >= 0 or not k.visible_line():
				continue
			var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(
				k.anchor_a(), k.anchor_b(), from, to
			)
			if near[0].distance_to(near[1]) < 12.0:
				_light_link(k)


## Somebody is shining the sun at our engine.
func dazzled() -> bool:
	for id: int in _shine:
		if bool(_shine[id].get("camp", false)):
			return true
	return false


func _make_room() -> bool:
	for id: int in bodies:
		var p := bodies[id] as SimPart
		if p != null and p.generation > 0 and p.sleeping and p.area_m2 < SMALL_PIECE_M2:
			remove_body(p, &"crumble")
			return true
	return false


func _tick_debris() -> void:
	for id: int in bodies.keys():
		var p := bodies[id] as SimPart
		if p == null or p.generation == 0 or p.area_m2 >= SMALL_PIECE_M2:
			if p != null and Units.to_m(p.position).y < DEPTH_M + 1.0:
				remove_body(p, &"gone")
			continue
		p.calm_ticks = p.calm_ticks + 1 if p.linear_velocity.length() < 8.0 else 0
		if p.calm_ticks > DEBRIS_TICKS:
			remove_body(p, &"crumble")


func actor_out(a: SimActor, by: StringName) -> void:
	if a.is_target:
		royals_left -= 1
	score.actor_out(a, by)
	bodies.erase(a.eid)
	a.gone = true
	# Off the field but not freed: the cast list still refers to it.
	remove_child(a)
	if heights != null:
		heights.actor_out(a)
	if a.is_target and royals_left <= 0 and not won:
		won = true
		won_tick = tick
		var friends: bool = false
		var ok: bool = true
		for f: SimActor in actors:
			if f.is_friend:
				friends = true
				ok = ok and (f.freed or not f.is_out())
		emit(&"won", {"shots": shots_fired, "id": a.eid, "p": a.pos_m()})
		score.finish(shots_fired, ok, friends, wrecked())


# ---------------------------------------------------------- area effects ---
func _near(center: Vector2, radius_px: float, skip: SimBody = null) -> Array[SimBody]:
	var out: Array[SimBody] = []
	for id: int in bodies:
		var b: SimBody = bodies[id]
		if b == skip or b is SimShot or b.gone:
			continue
		if b.position.distance_to(center) <= radius_px:
			out.append(b)
	return out


func blast(center: Vector2, fx: Dictionary, skip: SimBody, show: float, by: StringName) -> void:
	var radius: float = float(fx.get("radius", 3.5)) * Units.PX_PER_M * BLAST_REACH
	var impulse: float = float(fx.get("impulse", 5000.0)) * Units.PX_PER_M * BLAST_SHOVE
	var dmg: float = float(fx.get("damage", 120.0)) * BLAST_BITE
	emit(&"blast", {"p": Units.to_m(center), "r": radius / Units.PX_PER_M, "show": show, "by": by})
	score.bang(Units.to_m(center))
	if winter != null:
		winter.hear(Units.to_m(center), show)
	if marsh != null:
		marsh.startle(Units.to_m(center))
		marsh.flame(center, radius / Units.PX_PER_M * 0.5)
	if cinder != null:
		cinder.bang(Units.to_m(center), radius / Units.PX_PER_M)
	scare(Units.to_m(center))
	for b: SimBody in _near(center, radius, skip):
		var off: Vector2 = b.position - center
		# A big block is as near as its nearest corner.
		var far: float = off.length()
		if b is SimPart:
			far = minf(far, _box_distance(b as SimPart, center) + 0.25 * far)
		var f: float = 1.0 - far / radius
		if cinder != null:
			f *= cinder.shelter(center, b)
		var dir: Vector2 = off.normalized() if off.length() > 1.0 else Vector2.UP
		b.sleeping = false
		b.apply_central_impulse(dir * impulse * f)
		if b is SimPart:
			var p: SimPart = b
			var factor: float = float(p.mat.get("damage_scale", 1.0))
			if f > 0.55 and str(p.mat.get("fracture", "")) != "splinter":
				p.ignite()
			p.damage(dmg * f * f * factor, impulse * f / 100.0, center)
		elif b is SimActor:
			(b as SimActor).hurt(
				dmg * f * f * 0.6, by if by in [&"flour", &"rocket", &"gas"] else &"powder"
			)
	for k: SimLink in links:
		if k.cut or not k.visible_line():
			continue
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(center, k.anchor_a(), k.anchor_b())
		if c.distance_to(center) < radius * 0.5:
			_cut(k, &"blast", c)


func ignite_area(center: Vector2, radius_m: float, dmg: float) -> void:
	emit(&"burst", {"p": Units.to_m(center), "r": radius_m, "what": "fire"})
	if marsh != null:
		marsh.flame(center, radius_m)
	if cinder != null:
		cinder.flame(center, radius_m)
	var r: float = radius_m * Units.PX_PER_M
	for b: SimBody in _near(center, r * 2.5):
		if b is SimPart:
			if _box_distance(b as SimPart, center) < r:
				(b as SimPart).ignite()
		elif b is SimActor and b.position.distance_to(center) < r:
			(b as SimActor).hurt(dmg * 0.3, &"firepot")
	for k: SimLink in links:
		if k.cut:
			continue
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(center, k.anchor_a(), k.anchor_b())
		if c.distance_to(center) < r:
			_light_link(k)


func freeze_area(center: Vector2, radius_m: float) -> void:
	emit(&"burst", {"p": Units.to_m(center), "r": radius_m, "what": "frost"})
	var r: float = radius_m * Units.PX_PER_M
	for b: SimBody in _near(center, r * 2.5):
		if b is SimPart:
			if _box_distance(b as SimPart, center) < r:
				(b as SimPart).freeze_solid()
		elif b is SimActor and b.position.distance_to(center) < r:
			(b as SimActor).freeze_solid()


func void_pull(center: Vector2, fx: Dictionary) -> void:
	var radius: float = float(fx.get("radius", 4.0)) * Units.PX_PER_M
	var core: float = float(fx.get("core", 1.0)) * Units.PX_PER_M
	var pull: float = float(fx.get("pull", 30.0)) * Units.PX_PER_M
	var dmg: float = float(fx.get("core_damage", 90.0)) / Units.TICKS_PER_SECOND
	for b: SimBody in _near(center, radius):
		var off: Vector2 = center - b.position
		var d: float = off.length()
		b.sleeping = false
		b.apply_central_impulse(
			off.normalized() * pull * (1.0 - d / radius) * b.mass / Units.TICKS_PER_SECOND
		)
		if d >= core:
			continue
		if b is SimPart:
			var p: SimPart = b
			if p.generation > 0 and p.area_m2 < SMALL_PIECE_M2:
				p.break_apart()
			else:
				p.damage(dmg, 0.0, center)
		elif b is SimActor:
			(b as SimActor).hurt(dmg * 0.5, &"void")


## Distance (px) from a point to a part's axis-aligned box.
static func _box_distance(p: SimPart, at: Vector2) -> float:
	var r: Rect2 = _box(p)
	var c: Vector2 = at.clamp(r.position, r.end)
	return c.distance_to(at)


static func _box(p: SimPart) -> Rect2:
	var poly: PackedVector2Array = p.transform * ShapeGeometry.polygon_for(p.spec)
	var r := Rect2(poly[0], Vector2.ZERO)
	for q: Vector2 in poly:
		r = r.expand(q)
	return r


## Fire climbs, and leans with the wind.
func spread_fire(from: SimPart, rng: RandomNumberGenerator) -> void:
	var box: Rect2 = _box(from)
	var hot: Rect2 = box.grow_individual(22.0, 85.0, 22.0, 12.0)
	var lean: float = castle.wind_at(tick) * 9.0
	hot = hot.merge(Rect2(hot.position + Vector2(lean, 0.0), hot.size))
	for id: int in bodies.keys():
		var b: SimBody = bodies[id]
		if b == from or b.gone:
			continue
		if b is SimPart:
			var p: SimPart = b
			if (p.can_burn() or p.can_melt()) and hot.intersects(_box(p)) and rng.randf() < 0.5:
				p.ignite()
		elif b is SimActor and hot.has_point(b.position):
			(b as SimActor).hurt(2.5, &"fire")
	for k: SimLink in links:
		if k.cut or k.chain or k.burning >= 0 or not k.visible_line():
			continue
		var mid: Vector2 = hot.get_center()
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(mid, k.anchor_a(), k.anchor_b())
		if hot.has_point(c) and rng.randf() < 0.7:
			_light_link(k)
