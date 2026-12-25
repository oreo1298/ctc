# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Board
extends Node3D
## A plan, standing in the landscape as the real thing: the same stones,
## rooms, people, weather and light as in a siege (docs/DESIGN.md §5.4). Only
## what changed is built again, so things can be dragged about.
##
## While somebody finds out whether it will stand, the same pieces are moved
## by a simulation instead, and put back afterwards.

signal tried(moved: Array[String])

## Seconds of simulation after which a castle has made up its mind.
const TRIAL: float = 3.4
const TICKS: float = 60.0
## This far from where it was drawn counts as having moved.
const MOVED: float = 0.2
const LENS: float = 17.0
const PITCH: float = -4.0
## What one points at: the front of the walls, more or less.
const FRONT: float = 0.45

var stage: Stage
var camera: StageCamera
var castle: CastleData
var tier: StageLight.Tier = StageLight.Tier.HIGH
## Middle of the view and how many metres of it there are, up and down.
var middle := Vector2(33.0, 5.0)
var tall: float = 17.0
var people: Dictionary[String, ActorView] = {}

var _parts: Array[PartView] = []
var _rooms: Array[Backing] = []
var _actors: Array[ActorView] = []
var _links: Array[RopeView] = []
var _root: Node3D
var _lit: String = ""
var _lay: String = ""
var _next: int = 1
var _sim: Simulation
var _sim_at: float = 0.0
var _seen: int = 0


func open(plan: Dictionary) -> void:
	show_plan(plan)
	overview(true)


func _exit_tree() -> void:
	Forge.clear()


# ----------------------------------------------------------------- showing ---
func show_plan(plan: Dictionary, land_too: bool = true) -> void:
	stop_trial()
	castle = CastleData.parse(PlanBuilder.build(plan))
	var look: String = "%s %s" % [castle.look, tier]
	var lay: String = str([castle.ground, castle.water, castle.look])
	if look != _lit:
		_lit = look
		_lay = lay
		_open_stage()
	elif lay != _lay and land_too:
		_lay = lay
		_new_land()
	_show_parts()
	_show_rooms()
	_show_people()
	_show_links()


## Another sky: everything is lit and tinted anew.
func _open_stage() -> void:
	if stage != null:
		remove_child(stage)
		stage.queue_free()
	_parts.clear()
	_rooms.clear()
	_actors.clear()
	_links.clear()
	stage = Stage.new()
	add_child(stage)
	stage.setup(castle, Timeline.new(), tier)
	_root = Node3D.new()
	stage.add_child(_root)
	if camera == null:
		camera = StageCamera.new()
		add_child(camera)
		camera.setup(stage)
		camera.make_current()
	else:
		camera.stage = stage


func _new_land() -> void:
	stage.castle = castle
	stage.remove_child(stage.land)
	stage.land.queue_free()
	stage.land = Diorama.new()
	stage.add_child(stage.land)
	stage.land.setup(castle, tier)


static func _take(pool: Dictionary, key: String) -> Node3D:
	if not pool.has(key):
		return null
	var all: Array = pool[key]
	var n: Node3D = all.pop_front()
	if all.is_empty():
		pool.erase(key)
	return n


static func _pool(all: Array) -> Dictionary:
	var out: Dictionary = {}
	for n: Node3D in all:
		out.get_or_add(str(n.get_meta(&"key")), []).append(n)
	return out


static func _clear(pool: Dictionary) -> void:
	for all: Array in pool.values():
		for n: Node3D in all:
			n.get_parent().remove_child(n)
			n.queue_free()


func _show_parts() -> void:
	var pool: Dictionary = _pool(_parts)
	_parts.clear()
	for p: Dictionary in castle.parts:
		var like: Dictionary = p.duplicate()
		for k: String in ["pos", "rot", "el", "id"]:
			like.erase(k)
		var key: String = str(like)
		var v := _take(pool, key) as PartView
		if v == null:
			v = PartView.new()
			v.setup(
				{
					"id": _next,
					"spec": p,
					"material": p["material"],
					"gen": 0,
					"p": p["pos"],
					"rot": deg_to_rad(float(p["rot"]))
				}
			)
			var off := Vector2(
				float(posmod(_next * 37, 101)) * 0.61, float(posmod(_next * 53, 89)) * 0.5
			)
			v.mesh = Forge.part_mesh(
				p, v.material_id, ShapeGeometry.default_uv_xform(p, off), _next
			)
			_next += 1
			v.set_meta(&"key", key)
			_root.add_child(v)
			if v.style == "lantern":
				v.add_child(stage._lamplight())
		v.set_meta(&"el", str(p["el"]))
		_stand(v, p)
		_parts.append(v)
	_clear(pool)


static func _stand(v: PartView, p: Dictionary) -> void:
	v.spec = p
	v.position = Vector3(p["pos"].x, p["pos"].y, 0.0)
	v.rotation = Vector3(0.0, 0.0, deg_to_rad(float(p["rot"])))
	v.home = v.position
	v.home_turn = v.rotation.z
	v.visible = true


## Rooms are built where they first stood; moved, they are only moved.
func _show_rooms() -> void:
	var pool: Dictionary = _pool(_rooms)
	_rooms.clear()
	for r: Dictionary in castle.rooms:
		var q: Array = r["rect"]
		var at := Vector2(float(q[0]), float(q[1]))
		var like: Dictionary = r.duplicate()
		like["rect"] = [_cm(q[2] - at.x), _cm(q[3] - at.y)]
		for k: String in ["on", "el"]:
			like.erase(k)
		for k: String in ["windows", "torch"]:
			like[k] = (r.get(k, []) as Array).map(func(x: Variant) -> int: return _cm(x - at.x))
		var key: String = str(like)
		var b := _take(pool, key) as Backing
		if b == null:
			var one := CastleData.new()
			one.id = castle.id
			one.look = castle.look
			one.ground = castle.ground
			var alone: Dictionary = r.duplicate()
			alone.erase("on")
			one.rooms.append(alone)
			b = Backing.new()
			_root.add_child(b)
			b.setup(one, {} as Dictionary[int, Node3D], tier)
			b.set_meta(&"key", key)
			b.set_meta(&"from", at)
		var from: Vector2 = b.get_meta(&"from")
		b.position = Vector3(at.x - from.x, at.y - from.y, 0.0)
		_rooms.append(b)
	_clear(pool)


static func _cm(v: float) -> int:
	return roundi(v * 50.0)


func _show_people() -> void:
	var pool: Dictionary = _pool(_actors)
	_actors.clear()
	people.clear()
	for a: Dictionary in castle.actors:
		var key: String = str(
			[
				a["kind"],
				a.get("look", ""),
				a.get("role", ""),
				a.get("flip", false),
				a.get("height", 0.0)
			]
		)
		var v := _take(pool, key) as ActorView
		var at: Vector2 = a["pos"]
		if v == null:
			v = ActorView.new()
			_root.add_child(v)
			var e: Dictionary = {"look": a["kind"], "role": "stand", "flip": false, "height": 1.6}
			e.merge(a, true)
			e["id"] = hash(e["look"]) % 97 + 1
			e["p"] = at
			v.setup(e, null)
			v.set_meta(&"key", key)
			v.set_meta(&"up", v.position.y - at.y)
		v.position.x = at.x
		v.position.y = at.y + float(v.get_meta(&"up"))
		v.rotation = Vector3.ZERO
		v.visible = true
		_actors.append(v)
		people[str(a["el"])] = v
	_clear(pool)


func _show_links() -> void:
	for l: RopeView in _links:
		l.queue_free()
	_links.clear()
	var named: Dictionary = {}
	for v: PartView in _parts:
		named[str(v.spec.get("id", ""))] = v
	for l: Dictionary in castle.links:
		var a: PartView = named.get(str(l["a"]))
		var b: PartView = named.get(str(l["b"]))
		if a == null or b == null:
			continue
		var to_a: Vector2 = l["at_a"]
		var to_b: Vector2 = l["at_b"]
		var r := RopeView.new()
		_root.add_child(r)
		r.setup(
			{
				"la": _from(a, to_a),
				"lb": _from(b, to_b),
				"chain": bool(l.get("chain", false)),
				"n": to_a.distance_to(to_b)
			},
			a,
			b
		)
		_links.append(r)


static func _from(v: PartView, at: Vector2) -> Vector2:
	return (at - Vector2(v.position.x, v.position.y)).rotated(-v.rotation.z)


# --------------------------------------------------------------- will it stand ---
func trying() -> bool:
	return _sim != null


## Everything is let go of. `tried` says what did not stay where it was.
func try_it(plan: Dictionary) -> void:
	show_plan(plan)
	_sim = Simulation.new()
	add_child(_sim)
	_sim.build(castle)
	_sim_at = 0.0
	_seen = 0


func stop_trial() -> void:
	if _sim == null:
		return
	_sim.queue_free()
	_sim = null
	for i: int in _parts.size():
		_stand(_parts[i], castle.parts[i])


func _show_trial(dt: float) -> void:
	_sim_at = minf(_sim_at + dt * TICKS, float(_sim.timeline.tick))
	var t: int = int(_sim_at)
	if t < 0:
		return
	var ids: Dictionary = {}
	for i: int in mini(_parts.size(), _sim._first_parts.size()):
		ids[_sim._first_parts[i]] = _parts[i]
	for i: int in mini(_actors.size(), _sim.actors.size()):
		ids[_sim.actors[i].eid] = _actors[i]
	var there: Dictionary = {}
	var f: PackedFloat32Array = _sim.timeline.frames[t]
	for i: int in range(0, f.size(), Timeline.STRIDE):
		there[int(f[i])] = Vector3(f[i + 1], f[i + 2], f[i + 3])
	while _seen < _sim.timeline.events.size():
		var e: Dictionary = _sim.timeline.events[_seen]
		if int(e["t"]) > t:
			break
		_seen += 1
		if e["k"] in [&"gone", &"break", &"out"] and ids.has(int(e.get("id", -1))):
			(ids[int(e["id"])] as Node3D).visible = false
	for id: int in ids:
		if there.has(id):
			var n: Node3D = ids[id]
			var p: Vector3 = there[id]
			n.position.x = p.x
			n.position.y = p.y
			n.rotation.z = p.z
	if _sim_at >= TRIAL * TICKS:
		_verdict()


func _verdict() -> void:
	var out: Array[String] = []
	for i: int in _parts.size():
		var v: PartView = _parts[i]
		var was: Dictionary = castle.parts[i]
		var off: float = Vector2(v.position.x, v.position.y).distance_to(was["pos"])
		var turned: float = absf(angle_difference(v.rotation.z, deg_to_rad(float(was["rot"]))))
		if v.style in ["cask", "ball"]:
			turned = 0.0
		if not v.visible or off > MOVED or turned > 0.2:
			if not str(was["el"]) in out:
				out.append(str(was["el"]))
	for i: int in _actors.size():
		var a: Dictionary = castle.actors[i]
		var off: float = absf(_actors[i].position.x - a["pos"].x)
		if not _actors[i].visible or off > 0.5:
			out.append(str(a["el"]))
	tried.emit(out)


# -------------------------------------------------------------------- the view ---
## All of the castle, or (`whole`) the engine as well, and all of `pins`.
func overview(at_once: bool = false, whole: bool = false, pins: Array = []) -> void:
	var r := Rect2(24.0, 0.0, 18.0, 8.0)
	if not castle.parts.is_empty():
		r = castle.bounds
	for a: Dictionary in castle.actors:
		r = r.expand(a["pos"]).expand(a["pos"] + Vector2(0.0, 1.8))
	r = r.expand(Vector2(r.get_center().x, castle.ground_y(r.get_center().x) - 1.0))
	for p: Array in pins:
		r = r.expand(Units.vec2(p).clamp(Vector2(CastlePlan.FREE_FROM, -9.0), Vector2(60.0, 20.0)))
	if whole:
		r = r.merge(Rect2(-4.0, -1.0, 6.0, 12.0))
	var ratio: float = _aspect()
	# The drawers and buttons take their share of the view.
	tall = clampf(maxf(r.size.y * 1.65, r.size.x * 1.75 / ratio), 9.0, 70.0)
	middle = r.get_center() + Vector2(-tall * ratio * 0.1, -tall * 0.02)
	look(at_once)


func _aspect() -> float:
	var s: Vector2 = get_viewport().get_visible_rect().size
	return s.x / maxf(1.0, s.y)


func look(at_once: bool = false) -> void:
	tall = clampf(tall, 5.0, 70.0)
	middle = middle.clamp(Vector2(-4.0, -4.0), Vector2(CastlePlan.FAR + 6.0, 34.0))
	camera.shoot(Vector3(middle.x, middle.y, 0.0), tall, 0.0, PITCH, LENS, 0.1)
	if at_once:
		camera.cut()


func zoom(by: float, px: Vector2) -> void:
	var was: Vector2 = to_m(px)
	var before: float = tall
	tall = clampf(tall * by, 5.0, 70.0)
	middle += (was - middle) * (1.0 - tall / before)
	look()


func pan(px: Vector2) -> void:
	middle += Vector2(-px.x, px.y) * per_px()
	look(true)


## Metres in one pixel.
func per_px() -> float:
	return tall / maxf(1.0, get_viewport().get_visible_rect().size.y)


## Where on the drawing a pixel is.
func to_m(px: Vector2) -> Vector2:
	var from: Vector3 = camera.project_ray_origin(px)
	var way: Vector3 = camera.project_ray_normal(px)
	var at: Vector3 = from + way * (FRONT - from.z) / way.z
	return Vector2(at.x, at.y)


func to_px(m: Vector2) -> Vector2:
	return camera.unproject_position(Vector3(m.x, m.y, FRONT))


func _process(dt: float) -> void:
	if stage == null:
		return
	if _sim != null:
		_show_trial(dt)
	stage.weather.show_frame(dt, stage.effects.gentle)
	for b: Backing in _rooms:
		b.show_frame(dt)
	for a: ActorView in _actors:
		a.show_frame(dt)
	for r: RopeView in _links:
		r.show_frame(dt)
	camera.show_frame(dt)
