# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SkyView
extends Node3D
## Skyreach at work: lightning, the post, a clock, a stork and Mother. Reads
## the timeline; decides nothing (see Heights).

const BLUE := Color(0.5, 0.66, 1.0)
const CLOUD_PUFF := Color(0.62, 0.72, 0.95, 0.75)
## One for each funnel. The number of dots says the same for anybody who does
## not see much of a difference.
const TAGS: Array[Color] = [
	Color(1.0, 0.24, 0.12), Color(1.0, 0.76, 0.2), Color(0.25, 0.75, 1.0), Color(0.5, 1.0, 0.4)
]
const LAMP := Color(1.0, 0.7, 0.4)
## The clock starts when the castle has settled, as it does in there.
const SETTLED: float = 90.0
const DOOR: float = 1.05

var castle: CastleData
var fx: StageFx
var weather: Weather
var stork: StorkView
## Set by the stage every frame: the tick the audience is at.
var cursor: float = 0.0
## Whether what lightning strikes next would hurt anybody.
var safe: bool = true
## How much of what the roof bears she has put on it. 1 = it has gone.
var nest_load: float = 0.0

var _rng := RandomNumberGenerator.new()
var _bolts: Array[Bolt] = []
## What it will strike next, and how high above the middle of it that is.
var _mark: int = -1
var _mark_up := Vector3.ZERO
var _fire: MeshInstance3D
var _fire_light: OmniLight3D
var _brewing: float = 0.0
var _crawl: float = 0.0
var _posted: Dictionary[int, float] = {}
var _turned: int = 0
var _drum: Node3D
var _spun: float = 0.0
var _plates: Array[Node3D] = []
## Seconds since it last struck, and the tick at which it did (or would have).
var _clock_at: float = 0.0
var _struck: float = 0.0
var _stopped: bool = false
var _big_hand: Node3D
var _little_hand: Node3D
var _gears: Array[Node3D] = []
var _gear_pace: Array[float] = []
var _bob: Node3D
var _arm: Node3D
## Door id -> {side, open, want, x}
var _doors: Dictionary[int, Dictionary] = {}
var _furnished: bool = false
var _burners: Array[OmniLight3D] = []
var _t: float = 0.0


func setup(data: CastleData, effects: StageFx, sky: Weather) -> void:
	castle = data
	fx = effects
	weather = sky
	_rng.seed = 47
	if castle.heights.has("roost"):
		stork = StorkView.new()
		add_child(stork)
		stork.setup(castle.heights["roost"])
	if castle.heights.has("lightning"):
		weather.wait_for_it()
		_saint_elmo()
	if castle.heights.has("clock"):
		var rule: Dictionary = castle.heights["clock"]
		_clock_at = float(rule["every"]) - float(rule.get("first", 6.0))
		_struck = SETTLED - _clock_at * Units.TICKS_PER_SECOND


# ----------------------------------------------------------- what is where ---
## Hang on the castle what moves by itself. Once, when all of it is there.
func _furnish(things: Dictionary[int, Node3D]) -> void:
	_furnished = true
	for id: int in things:
		var v := things[id] as PartView
		if v == null or v.generation > 0:
			continue
		var s: Vector2 = v.spec.get("size", Vector2.ONE)
		match v.style:
			"balloon":
				_burner(v, s.x * 0.5)
			"thatch":
				if castle.heights.has("pruning"):
					_lantern(v, Vector3(0.0, -s.y * 0.5 - 0.1, 0.5))
			"drum":
				_drum = Skywork.drum_face(s.x * 0.5, Forge.depth_of(v.spec).y + 0.25).instance()
				v.add_child(_drum)
			"roof" when castle.heights.has("clock"):
				_dial(v, s)
			"clockwork":
				_wheels(v, s)
			"pendulum":
				_bob = v
				var up: float = v.position.distance_to(_pivot())
				_arm = Skywork.pendulum_arm(up, s.x * 0.5).instance()
				v.add_child(_arm)
			"tray":
				_tongue(v, s)
	if castle.heights.has("post"):
		_addresses()
	if castle.id == "house-of-cards":
		_floor_lanterns(things)


## Nobody has walls to hang one on. It stands beside whoever lives there.
func _floor_lanterns(things: Dictionary[int, Node3D]) -> void:
	for id: int in things:
		var a := things[id] as ActorView
		if a == null or a.kind != "royal":
			continue
		var foot: float = a.position.y - a.height * 0.5
		var on: Node3D = self
		for k: int in things:
			var v := things[k] as PartView
			if v == null or v.style != "card" or absf(v.rotation.z) > 0.2:
				continue
			var s: Vector2 = v.spec["size"]
			if (
				absf(v.position.x - a.position.x) < s.x * 0.5
				and absf(v.position.y + s.y * 0.5 - foot) < 0.4
			):
				on = v
		var at := Vector3(a.position.x + 0.55, foot + 0.27, 0.45)
		_lantern(on, at - on.position)


func _lantern(on: Node3D, at: Vector3) -> void:
	var b := Bundle.new()
	b.on("iron").tube(PackedVector3Array([Vector3(0, 0.12, 0), Vector3.ZERO]), 0.01, 5)
	Fenland.lamp(b, Transform3D.IDENTITY, 0.75)
	var n: MeshInstance3D = b.instance()
	n.position = at
	on.add_child(n)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.72, 0.44)
	l.light_energy = 0.75 * float(Data.look.get("lamps", 1.0))
	l.omni_range = 4.6
	l.position = at + Vector3(0.0, -0.35, 0.55)
	on.add_child(l)


## The lamp he says is perfectly safe.
func _burner(on: Node3D, r: float) -> void:
	var b := Bundle.new()
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.0, -0.08), Vector2(0.12, -0.06), Vector2(0.14, 0.05)]),
		Vector3.ZERO,
		12
	)
	Props.flame(b, Vector3(0.0, 0.05, 0.0), 2.2)
	var n: MeshInstance3D = b.instance()
	n.position = Vector3(0.0, -r - 0.62, 0.0)
	on.add_child(n)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.28)
	l.light_energy = 2.2
	l.omni_range = r * 2.6
	l.position = Vector3(0.0, -r - 0.2, 0.55)
	on.add_child(l)
	_burners.append(l)


# ------------------------------------------------------------------- clock ---
func _pivot() -> Vector3:
	var p: Vector2 = Units.vec2(castle.heights["clock"]["pivot"])
	return Vector3(p.x, p.y, 0.0)


func _dial(on: PartView, s: Vector2) -> void:
	var z: float = Forge.depth_of(on.spec).y
	var r: float = s.y * 0.29
	var at := Vector3(0.0, -s.y * 0.19, z + 0.12)
	var face: MeshInstance3D = Skywork.dial(r).instance()
	face.position = at
	on.add_child(face)
	_big_hand = Skywork.hand(r * 0.86, 0.045).instance()
	_little_hand = Skywork.hand(r * 0.56, 0.06).instance()
	for h: Node3D in [_little_hand, _big_hand]:
		h.position = at + Vector3(0.0, 0.0, 0.03 if h == _big_hand else 0.0)
		on.add_child(h)
	var l := OmniLight3D.new()
	l.light_color = LAMP
	l.light_energy = 2.6
	l.omni_range = r * 4.0
	l.position = at + Vector3(0.0, -r * 1.15, 0.9)
	on.add_child(l)


func _wheels(on: PartView, s: Vector2) -> void:
	for w: Array in [
		[Vector2(-0.16, 0.05), 0.31, 22, 0.5],
		[Vector2(0.27, 0.29), 0.17, 12, -0.917],
		[Vector2(0.24, -0.26), 0.13, 9, -1.222]
	]:
		var k: float = minf(s.x, s.y)
		var g: MeshInstance3D = Skywork.gear(float(w[1]) * k, int(w[2])).instance()
		var p: Vector2 = w[0]
		g.position = Vector3(p.x * k, p.y * k, 0.5)
		on.add_child(g)
		_gears.append(g)
		_gear_pace.append(float(w[3]))


func _tongue(on: PartView, s: Vector2) -> void:
	for t: Dictionary in castle.heights["clock"]["trays"]:
		if str(t["part"]) == str(on.spec.get("id", "")):
			var by: float = float(t["by"])
			var n: MeshInstance3D = Skywork.tongue(-by).instance()
			n.position = Vector3(-signf(by) * s.x * 0.3, 0.0, 0.0)
			on.add_child(n)


## Where the hand is, 0 to 1, from one striking to the next.
func clock_share() -> float:
	return fposmod(_clock_at / float(castle.heights["clock"]["every"]), 1.0)


## For how much of that everybody is out.
func clock_share_open() -> float:
	return float(castle.heights["clock"]["open"]) / float(castle.heights["clock"]["every"])


func clock_open() -> bool:
	return clock_share() < clock_share_open()


func clock_stopped() -> bool:
	return _stopped


func _tell_the_time(dt: float) -> void:
	if not castle.heights.has("clock"):
		return
	var every: float = float(castle.heights["clock"]["every"])
	if not _stopped and cursor > SETTLED:
		_clock_at = (cursor - _struck) / Units.TICKS_PER_SECOND
		for i: int in _gears.size():
			if is_instance_valid(_gears[i]):
				_gears[i].rotation.z += _gear_pace[i] * dt * 1.6
	# Once round from one striking to the next: it is a quick sort of hour.
	if is_instance_valid(_big_hand):
		_big_hand.rotation.z = -TAU * _clock_at / every
		_little_hand.rotation.z = -TAU * _clock_at / every / 12.0 - 2.2
	if is_instance_valid(_bob) and is_instance_valid(_arm):
		var way: Vector3 = _pivot() - _bob.position
		_arm.global_rotation = Vector3(0.0, 0.0, Vector2(way.x, way.y).angle() - PI * 0.5)
		if _stopped:
			# It has come off, and takes the rod with it.
			_arm.rotation.z = 0.0
	for id: int in _doors:
		var d: Dictionary = _doors[id]
		d["open"] = move_toward(float(d["open"]), float(d["want"]), dt * 2.8)


func _swing_doors(things: Dictionary[int, Node3D]) -> void:
	for id: int in _doors:
		var v := things.get(id) as PartView
		if v == null:
			continue
		var d: Dictionary = _doors[id]
		var a: float = smoothstep(0.0, 1.0, float(d["open"])) * 1.75 * float(d["side"])
		# Hinged at the back.
		v.rotation.y = a
		v.position.x += DOOR * sin(a)
		v.position.z = -DOOR + DOOR * cos(a)


# -------------------------------------------------------------------- post ---
## A lamp at the end of every pipe, in the colour of the funnel that delivers
## there next, and a band in the same colour on the funnel.
func _addresses() -> void:
	var rule: Dictionary = castle.heights["post"]
	for i: int in (rule["in"] as Array).size():
		var way: Array = rule["in"][i]["pipe"]
		var p: Vector2 = Units.vec2(way[0])
		var tag: Node3D = _plate(i, 0.3)
		tag.position = Vector3(p.x, p.y - 1.62, 1.62)
		add_child(tag)
	for i: int in (rule["out"] as Array).size():
		var way: Array = rule["out"][i]["pipe"]
		var a: Vector2 = Units.vec2(way[way.size() - 2])
		var p: Vector2 = Units.vec2(way[way.size() - 1])
		var back: Vector2 = (a - p).normalized() * 0.5
		var here := Node3D.new()
		here.position = Vector3(p.x + back.x, p.y + back.y, 1.65)
		add_child(here)
		_plates.append(here)
	_readdress()


func _plate(which: int, r: float) -> Node3D:
	var b := Bundle.new()
	var face := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)
	b.place("bronze", face).lathe(
		PackedVector2Array([Vector2(r, 0.0), Vector2(r, 0.05), Vector2(r * 0.8, 0.07)]),
		Vector3.ZERO,
		20
	)
	b.place("cinder", face).lathe(
		PackedVector2Array([Vector2(r * 0.82, 0.05), Vector2(0.0, 0.05)]), Vector3.ZERO, 20
	)
	b.move(Transform3D.IDENTITY)
	if which < 0:
		return b.instance()
	for k: int in which + 1:
		var a: float = PI * 0.5 + TAU * k / (which + 1)
		var out: float = 0.0 if which == 0 else r * 0.4
		b.on("lamplight", TAGS[which] * 0.42, 0.0).lump(
			Vector3(cos(a) * out, sin(a) * out, 0.07), Vector3(r * 0.27, r * 0.27, 0.05), 10
		)
	var n := Node3D.new()
	n.add_child(b.instance())
	var l := OmniLight3D.new()
	l.light_color = TAGS[which]
	l.light_energy = 1.5
	l.omni_range = 2.6
	l.position.z = 0.6
	n.add_child(l)
	return n


## The drum has turned by one, and everybody gets somebody else's.
func _readdress() -> void:
	var funnels: int = (castle.heights["post"]["in"] as Array).size()
	for i: int in _plates.size():
		for old: Node in _plates[i].get_children():
			old.queue_free()
		var from: int = posmod(i - _turned, _plates.size())
		_plates[i].add_child(_plate(from if from < funnels else -1, 0.26))


# --------------------------------------------------------------- lightning ---
## St Elmo's fire: a blue brush on top of whatever it will be next.
func _saint_elmo() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 5:
		var a: float = (i - 2) * 0.26
		var tip := Vector3(sin(a), cos(a), 0.0) * (0.9 - 0.16 * absf(i - 2.0))
		var side := Vector3(cos(a), -sin(a), 0.0) * 0.17
		for q: Array in [
			[-side, 0.0, 1.0],
			[tip, 0.5, 0.0],
			[side, 1.0, 1.0],
		]:
			st.set_color(Color(1, 1, 1, q[2]))
			st.set_uv(Vector2(q[1], 0.0))
			st.add_vertex(q[0])
	_fire = MeshInstance3D.new()
	_fire.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/bolt.gdshader")
	m.set_shader_parameter("thread", 0.02)
	m.set_shader_parameter("core", Color(0.45, 0.6, 1.0))
	_fire.material_override = m
	_fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire.visible = false
	add_child(_fire)
	_fire_light = OmniLight3D.new()
	_fire_light.light_color = BLUE
	_fire_light.omni_range = 5.0
	_fire_light.light_energy = 0.0
	add_child(_fire_light)


func _show_the_mark(dt: float, things: Dictionary[int, Node3D]) -> void:
	if _fire == null:
		return
	var n: Node3D = things.get(_mark)
	_fire.visible = n != null
	_brewing = maxf(0.0, _brewing - dt)
	if n == null:
		_fire_light.light_energy = 0.0
		return
	var at: Vector3 = n.position + _mark_up.rotated(Vector3(0, 0, 1), n.rotation.z)
	var up: float = 1.0 if _brewing > 0.0 else 0.0
	var k: float = 0.55 + 0.12 * sin(_t * 7.0) + 0.08 * sin(_t * 17.0) + up * 0.75
	if not safe:
		k += 0.3 + 0.15 * sin(_t * 3.4)
	_fire.position = at + Vector3(0.0, -0.06, 0.5)
	_fire.scale = Vector3(0.8 + 0.3 * k, k + 0.25, 1.0)
	(_fire.material_override as ShaderMaterial).set_shader_parameter("power", 0.3 + 0.5 * k)
	_fire_light.position = at + Vector3(0.0, 0.3, 1.0)
	_fire_light.light_energy = 1.2 * k
	_crawl += dt * (26.0 if up > 0.0 else 3.0)
	while _crawl > 1.0:
		_crawl -= 1.0
		fx.sparks(at + Vector3(0, 0.15, 0.5), 1, Vector3(0, 1.6, 0.3), 1.1)


func _strike(e: Dictionary, things: Dictionary[int, Node3D], ropes: Dictionary) -> void:
	var p := Vector3(e["p"].x, e["p"].y, 0.55)
	var q := Vector3(e["q"].x, e["q"].y, 0.55)
	_brewing = 0.0
	weather.strike()
	var side: float = _rng.randf_range(-7.0, 9.0)
	var down := PackedVector3Array([p + Vector3(side, 36.0, -2.0), p])
	_add(Bolt.along(down, 1.5, 1.0 if not fx.gentle else 0.4, int(e["n"]) * 71 + 5, 7))
	fx.flash(p, BLUE, 16.0, 17.0)
	fx.sparks(p, 60, Vector3(0, 3.0, 1.0), 4.2)
	if bool(e["safe"]):
		_to_earth(p, things, ropes)
		return
	_add(Bolt.along(PackedVector3Array([p, q]), 1.1, 0.9 if not fx.gentle else 0.3, 9, 0))
	for k: int in 4:
		var at: Vector3 = p.lerp(q, k / 3.0)
		fx.sparks(at, 26, Vector3(0, 1.0, 2.0), 3.6)
		fx.dust(at, 5, StageFx.SMOKE, Vector3(0, 1.2, 0.8), 1.0, 0.6, 1.9)
	fx.flash(q, BLUE, 9.0, 11.0)


## Down the rod, along the chain and into the rock, as advertised.
func _to_earth(p: Vector3, things: Dictionary[int, Node3D], ropes: Dictionary) -> void:
	var rod: Node3D = things.get(_mark)
	if rod == null:
		return
	var path := PackedVector3Array([p, rod.position + Vector3(0.0, 0.0, 0.5)])
	var earth: int = int(castle.heights["lightning"].get("earth", 0))
	var r: RopeView = ropes.get(earth)
	if r != null and not r.cut:
		var a: Vector2 = r.anchor_b()
		var b: Vector2 = r.anchor_a()
		if b.y > a.y:
			a = b
			b = r.anchor_b()
		for k: int in 6:
			var t: float = k / 5.0
			var sag: float = -4.0 * t * (1.0 - t) * 0.35
			var at: Vector2 = a.lerp(b, t)
			path.append(Vector3(at.x + sag, at.y, 0.6))
	_add(Bolt.along(path, 0.7, 0.8 if not fx.gentle else 0.3, 3, 0))
	fx.sparks(path[path.size() - 1], 30, Vector3(0, 2.0, 1.0), 2.4)
	fx.dust(path[path.size() - 1], 6, StageFx.STEAM, Vector3(0, 1.0, 0.4), 0.8, 0.5, 1.7)


func _add(b: Bolt) -> void:
	add_child(b)
	_bolts.append(b)


# ------------------------------------------------------------------ events ---
func on_event(
	e: Dictionary, things: Dictionary[int, Node3D], ropes: Dictionary, quiet: bool
) -> void:
	var id: int = int(e.get("id", -1))
	match e["k"]:
		&"crackle":
			_mark = id
			safe = bool(e["safe"])
			var n: Node3D = things.get(id)
			if n != null:
				var up := Vector3(e["p"].x, e["p"].y, 0.0) - n.position
				_mark_up = up.rotated(Vector3(0, 0, 1), -n.rotation.z)
		&"brewing":
			_brewing = float(e["ticks"]) / Units.TICKS_PER_SECOND
		&"strike":
			if quiet:
				_brewing = 0.0
			else:
				_strike(e, things, ropes)
		&"splash":
			if not quiet:
				var p := Vector3(e["p"].x, e["p"].y, 1.0)
				var k: float = clampf(sqrt(float(e.get("mass", 40.0))) / 9.0, 0.6, 1.8)
				fx.dust(p, int(22 * k), CLOUD_PUFF, Vector3(0, 4.2, 1.4), 1.5, 1.5 * k, 3.2)
		&"post":
			_deliver(e, id, quiet)
		&"clock":
			if e["s"] == &"strike":
				_clock_at = 0.0
				_struck = float(e["t"])
			elif e["s"] == &"stopped":
				_stopped = true
		&"door":
			if not _doors.has(id):
				var v: Node3D = things.get(id)
				var side: float = signf(v.position.x - castle.bounds.get_center().x) if v else 1.0
				_doors[id] = {"side": side, "open": 0.0, "want": 0.0}
			_doors[id]["want"] = float(e["open"])
			if quiet:
				_doors[id]["open"] = _doors[id]["want"]
		_:
			_bird(e, quiet)


func _bird(e: Dictionary, quiet: bool) -> void:
	if stork == null:
		return
	var at: Vector3 = stork.home + Vector3(0.0, 0.3, 0.8)
	match e["k"]:
		&"snatch":
			if not quiet:
				stork.snatch(e)
				fx.feathers(Vector3(e["p"].x, e["p"].y, 0.6), 7, Color(1, 1, 1))
		&"laid":
			stork.laid()
		&"creak":
			stork.creak()
			nest_load = float(e["share"])
			if not quiet:
				fx.dust(
					at + Vector3(0, -1.6, 0),
					6,
					StageFx.STONE_DUST,
					Vector3(0, -0.5, 0.4),
					1.6,
					0.4,
					1.4
				)
		&"gave", &"flown":
			if e["k"] == &"gave":
				nest_load = 1.0
			stork.leave()
			if quiet:
				stork.gone = true
				stork.visible = false
			else:
				fx.feathers(at, 40, Color(1, 1, 1))


func _deliver(e: Dictionary, id: int, quiet: bool) -> void:
	var p := Vector3(e["p"].x, e["p"].y, 1.2)
	if e["s"] == &"in":
		_posted[id] = cursor
		if not quiet:
			fx.dust(p + Vector3(0, 0.6, 0), 9, StageFx.STEAM, Vector3(0, -2.6, 0), 0.7, 0.4, 0.6)
		return
	_posted.erase(id)
	_turned = int(e["turn"])
	_readdress()
	if quiet:
		_spun = _turned * PI * 0.5
		return
	fx.dust(p, 14, StageFx.STEAM, Vector3(0, -1.4, 1.2), 1.3, 0.55, 1.5)
	if e["s"] == &"lost":
		fx.sparks(p, 16, Vector3(0, 1.0, 1.0), 2.2)


# ------------------------------------------------------------------- frame ---
func show_frame(
	dt: float, things: Dictionary[int, Node3D], shot: Vector3, _ropes: Dictionary
) -> void:
	_t += dt
	if not _furnished:
		_furnish(things)
	for b: Bolt in _bolts.duplicate():
		if not b.fade(dt):
			_bolts.erase(b)
			b.queue_free()
	_show_the_mark(dt, things)
	if stork != null:
		stork.show_frame(dt, shot)
	_tell_the_time(dt)
	_swing_doors(things)
	for l: OmniLight3D in _burners:
		if is_instance_valid(l):
			l.light_energy = 2.0 + 0.35 * sin(_t * 5.0 + l.get_instance_id() % 7)
	if is_instance_valid(_drum):
		_spun = lerp_angle(_spun, _turned * PI * 0.5, 1.0 - exp(-dt * 5.0))
		_drum.rotation.z = -_spun
	_rattle(dt, things)


## A pipe with something in it knows about it.
func _rattle(dt: float, things: Dictionary[int, Node3D]) -> void:
	for id: int in _posted:
		var s: Node3D = things.get(id)
		if s == null:
			continue
		if _rng.randf() < dt * 20.0:
			fx.dust(
				s.position + Vector3(0, 0.3, 1.5),
				1,
				StageFx.STEAM,
				Vector3(0, 0.8, 0.5),
				0.4,
				0.24,
				0.8
			)
		for k: int in things:
			var v := things[k] as PartView
			if v != null and v.style in ["pipe", "drum", "funnel"]:
				var near: float = clampf(1.6 - v.position.distance_to(s.position) * 0.5, 0.0, 1.0)
				v.position.x += sin(_t * 71.0 + k) * 0.035 * near
				v.position.y += sin(_t * 83.0 + k * 2.0) * 0.035 * near
