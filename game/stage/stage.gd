# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Stage
extends Node3D
## Shows a timeline. Everything here is for the eye: it reads events and
## positions and can never change them (docs/DESIGN.md §6.1). A live siege
## and a replay take exactly the same path through this code.

## Something in the timeline has just been shown.
signal shown(event: Dictionary)
## Somebody has something to say: who (a look, or "king"), which line, and
## the node to hang the words on.
signal said(who: StringName, line: StringName, from: Node3D)

var castle: CastleData
var timeline: Timeline
var tier: StageLight.Tier = StageLight.Tier.HIGH
var light: StageLight
var land: Diorama
var weather: Weather
var backing: Backing
var engine: EngineView
var camp: Camp
var effects: StageFx
var actors: Dictionary[int, ActorView] = {}

## Where the show is, in ticks (fractions between two ticks).
var cursor: float = 0.0
var things: Dictionary[int, Node3D] = {}
var ropes: Dictionary[int, RopeView] = {}
var bear: BearView
var turtle: TurtleView

var _next_event: int = 0
var _frame: int = -1
var _pos: Dictionary[int, Vector3] = {}
var _to: Dictionary[int, Vector3] = {}
var _holding: Dictionary[int, int] = {}
var _castle_root: Node3D
var _cast: Dictionary[int, Dictionary] = {}
var _lead: int = -1
var _hits: int = 0
## Catching up silently after a rewind.
var _quiet: bool = false
var _meshes: Dictionary[int, Mesh] = {}
var _sand: SandHeap
var _snow: SandHeap
## The arm of the engine on the other side.
var _arm: ArmView
var _beams: Dictionary[int, BeamView] = {}
var _fen: FenView
var _works: CinderView
var _sky: SkyView


func setup(data: CastleData, line: Timeline, quality: StageLight.Tier) -> void:
	castle = data
	timeline = line
	tier = quality
	# The stage blends between ticks itself.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Data.set_look(data.look)
	Forge.clear()
	light = StageLight.new()
	add_child(light)
	light.setup(tier)
	light.set_cloud_seed(float(hash(data.id) % 1000) * 0.37)
	land = Diorama.new()
	add_child(land)
	land.setup(data, tier)
	RenderingServer.global_shader_parameter_set(&"breeze", Vector2(data.wind * 0.3, 0.0))
	weather = Weather.new()
	add_child(weather)
	weather.setup(light, tier, data.bounds)
	_castle_root = Node3D.new()
	_castle_root.name = "Castle"
	add_child(_castle_root)
	engine = EngineView.new()
	engine.position = Vector3(data.trebuchet.x, data.trebuchet.y, 0.0)
	add_child(engine)
	engine.setup(TrebuchetModel.from_dict(Data.engine))
	effects = StageFx.new()
	add_child(effects)
	effects.setup(data, light, tier)
	camp = Camp.new()
	camp.position = engine.position
	add_child(camp)
	camp.setup()
	camp.says.connect(
		func(who: StringName, what: StringName) -> void:
			_speak(who, what, camp.king if who == &"king" else camp.squire)
	)


## Parts with something of the castle above them keep dry: snow only settles
## where it can fall.
func _find_shelter() -> void:
	for v: Node3D in things.values():
		if not v is PartView:
			continue
		for o: Node3D in things.values():
			if (
				o is PartView
				and o.position.y > v.position.y + 0.6
				and absf(o.position.x - v.position.x) < (o as PartView).reach() * 0.9
			):
				(v as PartView).set_instance_shader_parameter(&"sheltered", 1.0)
				break


func _speak(who: StringName, what: StringName, from: Node3D) -> void:
	if not _quiet:
		said.emit(who, what, from)


## Where to hang a speech bubble for `from`.
static func mouth_of(from: Node3D) -> Vector3:
	var a := from as ActorView
	if a != null:
		return a.global_position + Vector3(0.0, 1.25 if a.out else a.height * 0.5 + 0.45, 0.3)
	var p := from as Person
	if p != null:
		return p.mouth() + Vector3(0.0, 0.25, 0.0)
	return from.global_position + Vector3(0.0, 2.1, 0.0)


## Back to an earlier tick, as if nothing after it had happened yet: for
## replays. The land, the engine and the camp stay as they are.
func rewind(to_tick: int) -> void:
	_quiet = true
	if backing != null:
		backing.landed.disconnect(effects.on_landed)
	_castle_root.queue_free()
	_castle_root = Node3D.new()
	add_child(_castle_root)
	backing = null
	_sand = null
	_snow = null
	_arm = null
	bear = null
	turtle = null
	_fen = null
	_works = null
	_sky = null
	camp.dig_out()
	for d: Dictionary in [things, ropes, actors, _pos, _to, _holding, _cast, _beams]:
		d.clear()
	effects.clear()
	_lead = -1
	_hits = 0
	_next_event = 0
	_frame = -1
	cursor = 0.0
	advance(float(to_tick), 0.0)
	# Let whatever had already come down finish coming down.
	for i: int in 60:
		backing.show_frame(0.1)
		for id: int in actors:
			if actors[id].out:
				actors[id].show_frame(0.1)
	effects.clear()
	_quiet = false


## Move the show to `to_cursor` (never backwards; see `restart`). `dt` is the
## time the audience experienced.
func advance(to_cursor: float, dt: float) -> void:
	var limit: float = minf(to_cursor, float(timeline.tick))
	cursor = maxf(cursor, limit)
	var whole: int = floori(cursor)
	while _frame < whole:
		_frame += 1
		_play_events(_frame)
		_read_frame(_frame, _pos)
		if _frame == 0:
			if not castle.marsh.is_empty():
				_open_fen()
			_open_works()
			_open_sky()
			backing = Backing.new()
			_castle_root.add_child(backing)
			backing.setup(castle, things, tier)
			backing.landed.connect(effects.on_landed)
			_sand = SandHeap.over(castle, things)
			if _sand != null:
				_castle_root.add_child(_sand)
			_snow = SandHeap.over(castle, things, "snow")
			if _snow != null:
				_castle_root.add_child(_snow)
				_snow.stirred_up.connect(
					func(at: Vector3, fast: float) -> void:
						if not _quiet:
							effects.powder(at, fast)
				)
			if float(Data.look.get("snow", 0.0)) > 0.0:
				_find_shelter()
			for id: int in actors:
				actors[id].setup(_cast[id], backing)
	_to.clear()
	if whole + 1 <= timeline.tick:
		_read_frame(whole + 1, _to)
	_place(cursor - whole)
	for id: int in things:
		var v: PartView = things[id] as PartView
		if v != null:
			if v.burning or v.melting():
				v.age(dt)
			v.show_twang(dt)
			if v.generation == 0 and not v.let_go and backing.strayed(v):
				v.let_go = true
				backing.let_go(id, (v.position - v.home) * 3.0)
	for id: int in ropes:
		ropes[id].show_frame(dt)
	if _sand != null:
		_sand.show_frame()
	if _snow != null:
		_snow.show_frame()
	if _arm != null and is_instance_valid(_arm):
		_arm.show_frame(dt)
	if bear != null:
		bear.show_frame(dt)
	if turtle != null and is_instance_valid(turtle):
		turtle.show_frame(dt)
	if _fen != null:
		_fen.cursor = cursor
		_fen.show_frame(dt)
	if _works != null:
		_works.cursor = cursor
		_works.show_frame(dt, things)
	if _sky != null:
		_sky.cursor = cursor
		_sky.show_frame(dt, things, threat_point(), ropes)
	for id: int in _beams:
		effects.scorch(_beams[id].show_frame(dt), dt)
	var threat: Vector3 = threat_point()
	for id: int in actors:
		actors[id].threat = threat
		actors[id].show_frame(dt)
	camp.threat = threat
	camp.show_frame(dt)
	backing.show_frame(dt)
	effects.show_frame(dt, things, castle.wind_at(whole) * 0.3)
	engine.show_frame(dt, true)
	if weather != null:
		weather.show_frame(dt, effects.gentle)
		weather.blow(dt, castle.gust_heading(), _gust(whole))
	if castle.has_gusts():
		var now := Vector2(castle.wind_at(whole) * 0.3, 0.0)
		RenderingServer.global_shader_parameter_set(&"breeze", now)


func _play_events(t: int) -> void:
	while _next_event < timeline.events.size():
		var e: Dictionary = timeline.events[_next_event]
		if int(e["t"]) > t:
			break
		_next_event += 1
		_apply(e)
		if not _quiet:
			shown.emit(e)
	for id: int in _holding.keys():
		if t > _holding[id]:
			_holding.erase(id)
			_drop(id)


func _read_frame(t: int, into: Dictionary[int, Vector3]) -> void:
	var f: PackedFloat32Array = timeline.frames[t]
	for i: int in range(0, f.size(), Timeline.STRIDE):
		into[int(f[i])] = Vector3(f[i + 1], f[i + 2], f[i + 3])


func _place(blend: float) -> void:
	for id: int in _pos:
		var n: Node3D = things.get(id)
		if n == null:
			continue
		var p: Vector3 = _pos[id]
		if _to.has(id):
			var q: Vector3 = _to[id]
			p = Vector3(lerpf(p.x, q.x, blend), lerpf(p.y, q.y, blend), lerp_angle(p.z, q.z, blend))
		n.position.x = p.x
		n.position.y = p.y
		n.rotation.z = p.z


## A castle without gusts of its own still gets a breath of air now and then.
func _gust(t: float) -> float:
	if castle.has_gusts():
		return castle.gust_at(t)
	return 0.12 + 0.1 * sin(t * 0.011) + 0.06 * sin(t * 0.029)


## What the works are doing just now (see CinderView.state).
func works_state() -> Dictionary:
	_open_works()
	return _works.state(things)


## Whether any mirror is throwing the sun about.
func shining() -> bool:
	for id: int in _beams:
		if _beams[id].shining():
			return true
	return false


## Where the lead shot is while it is a danger to anybody.
func threat_point() -> Vector3:
	var n: Node3D = things.get(_lead)
	return n.position if n != null else Vector3.INF


func _apply(e: Dictionary) -> void:
	if not _quiet:
		camp.on_event(e)
		effects.on_event(e, things)
	match e["k"]:
		&"cast":
			var a := ActorView.new()
			_castle_root.add_child(a)
			actors[int(e["id"])] = a
			things[int(e["id"])] = a
			_cast[int(e["id"])] = e
			a.says.connect(
				func(who: ActorView, what: StringName) -> void:
					_speak(StringName(who.look), what, who)
			)
			a.seat = actors.size()
		&"actor":
			actors[int(e["id"])].on_state(e)
			if e["s"] == &"out":
				if _arm != null and is_instance_valid(_arm) and _engineer(int(e["id"])):
					_arm.stop()
				things.erase(int(e["id"]))
				_pos.erase(int(e["id"]))
		&"ouch":
			actors[int(e["id"])].on_hurt()
		&"fired":
			_hits = 0
			engine.take_payload()
			for id: int in actors:
				actors[id].on_fired()
		&"shot":
			var v := ShotView.new()
			_castle_root.add_child(v)
			v.setup(e)
			things[int(e["id"])] = v
			_pos[int(e["id"])] = Vector3(v.position.x, v.position.y, 0.0)
			if bool(e["lead"]):
				_lead = int(e["id"])
		&"shot_done":
			if int(e["id"]) == _lead:
				_lead = -1
		&"shot_over":
			_lead = -1
			for id: int in actors:
				actors[id].on_shot_over(_hits > 0)
			if not _quiet:
				camp.on_result(_hits > 0)
		&"part":
			_add_part(e)
		&"broken":
			_hits += 1
			# Stay until the pieces take over.
			_holding[int(e["id"])] = int(e["t"]) + 14
			var board: PartView = things.get(int(e["id"])) as PartView
			if board != null and board.style == "decoy" and not _quiet:
				_speak(&"king", &"painted", camp.king)
		&"gone":
			if not _holding.has(int(e["id"])):
				_drop(int(e["id"]))
		&"worn":
			var v: PartView = things.get(int(e["id"])) as PartView
			if v != null:
				v.set_worn(float(e["d"]))
		&"boing":
			var v: PartView = things.get(int(e["id"])) as PartView
			if v != null:
				v.twang(float(e["n"]))
		&"beam":
			if not _beams.has(int(e["id"])):
				var bv := BeamView.new()
				bv.engine_x = castle.trebuchet.x
				_castle_root.add_child(bv)
				_beams[int(e["id"])] = bv
			_beams[int(e["id"])].on_event(e)
		&"fire":
			var v: PartView = things.get(int(e["id"])) as PartView
			if v != null:
				v.set_burning(bool(e["on"]))
		&"frost":
			var v: PartView = things.get(int(e["id"])) as PartView
			if v != null:
				v.set_frozen()
		&"melt":
			var v: PartView = things.get(int(e["id"])) as PartView
			if v != null:
				v.set_melting(float(e["secs"]) if bool(e["on"]) else 0.0)
		&"grow":
			var n: Node3D = things.get(int(e["id"]))
			if n is PartView:
				(n as PartView).grow(float(e["r"]))
			elif n is ShotView:
				(n as ShotView).grow(float(e["r"]))
		&"bear":
			bear = BearView.new()
			_castle_root.add_child(bear)
			bear.setup(e)
			things[int(e["id"])] = bear
			_pos[int(e["id"])] = Vector3(bear.position.x, bear.position.y, 0.0)
		&"beast":
			if bear != null:
				bear.on_event(e)
			if e["s"] == &"up":
				_remark(&"woken", e["p"])
		&"duck":
			if turtle != null and is_instance_valid(turtle):
				turtle.duck()
			for id: int in actors:
				actors[id].on_jolt()
		&"step":
			if e["what"] == "walk" and turtle != null and is_instance_valid(turtle):
				turtle.walk(float(e["ticks"]) / Units.TICKS_PER_SECOND)
			if e["what"] != "done":
				_remark(&"moving", middle())
		&"flinch":
			actors[int(e["id"])].on_flinch()
		&"flood", &"gas", &"vent":
			if _fen == null:
				_open_fen()
			_fen.on_event(e, _quiet)
			if e["k"] == &"flood":
				_remark(&"flooded", e["p"])
			elif e["k"] == &"vent" and e["s"] == &"open":
				_remark(&"unplugged", e["p"])
		&"magnet", &"spoiled", &"bent", &"stroke", &"pour", &"cooled", &"dough", &"baking":
			_open_works()
			_works.on_event(e, things, _quiet)
			_trade(e)
		&"baked", &"pump", &"ablaze", &"breath", &"sneeze", &"out_of_puff", &"hot":
			_open_works()
			_works.on_event(e, things, _quiet)
			_trade(e)
		&"splash" when bool(e.get("cloud", false)):
			_open_sky()
			_sky.on_event(e, things, ropes, _quiet)
		&"crackle", &"brewing", &"strike", &"post", &"clock", &"door":
			_open_sky()
			_sky.on_event(e, things, ropes, _quiet)
			_gossip(e)
		&"snatch", &"laid", &"creak", &"gave", &"flown":
			if castle.heights.has("roost"):
				_open_sky()
				_sky.on_event(e, things, ropes, _quiet)
				_gossip(e)
		&"up":
			_get_up(e)
		&"no_room":
			_hers(&"no_room")
		&"thud":
			_hers(&"replied" if bool(e["hit"]) else &"shied")
			if bool(e["hit"]) and not _quiet:
				if castle.cinder.has("throws"):
					camp.bean()
				else:
					camp.bury()
		&"winding":
			if _arm != null and is_instance_valid(_arm):
				_arm.wind(float(e["ticks"]) / Units.TICKS_PER_SECOND)
			_hers(&"wind_up")
		&"reply":
			if _arm != null and is_instance_valid(_arm):
				_arm.let_go()
			var hers := Node3D.new()
			var ball: MeshInstance3D
			if e["what"] == &"pebble":
				ball = PartView.pebble(int(e["id"]))
				if actors.has(int(e["by"])):
					actors[int(e["by"])].on_throw()
			else:
				ball = PartView.snowball(int(e["id"]))
			ball.scale = Vector3.ONE * float(e["r"])
			hers.add_child(ball)
			hers.position = Vector3(e["p"].x, e["p"].y, 0.6)
			_castle_root.add_child(hers)
			things[int(e["id"])] = hers
			_pos[int(e["id"])] = Vector3(e["p"].x, e["p"].y, 0.0)
		&"link":
			var r := RopeView.new()
			_castle_root.add_child(r)
			r.setup(e, things.get(int(e["a"])), things.get(int(e["b"])))
			ropes[int(e["id"])] = r
		&"cut":
			var r: RopeView = ropes.get(int(e["id"]))
			if r != null:
				r.cut_at(e["p"])


## Is this the one who works the engine over there?
func _engineer(id: int) -> bool:
	var who: Dictionary = castle.winter.get("reply", castle.cinder.get("throws", {}))
	who = castle.heights.get("mother", who)
	return str(_cast.get(id, {}).get("name", "")) == str(who.get("by", "?"))


## Whoever works that engine has something to say about it.
func _hers(what: StringName) -> void:
	for id: int in actors:
		if _engineer(id) and not actors[id].out:
			_speak(StringName(actors[id].look), what, actors[id])


## The nearest person with an opinion.
func _remark(what: StringName, at: Vector2) -> void:
	var near: ActorView = null
	for id: int in actors:
		var a: ActorView = actors[id]
		if a.out or not (Data.lines["lines"].get(a.look, {}) as Dictionary).has(str(what)):
			continue
		if near == null or _far(a, at) < _far(near, at):
			near = a
	if near != null:
		_speak(StringName(near.look), what, near)


func _open_fen() -> void:
	if _fen != null:
		return
	_fen = FenView.new()
	_castle_root.add_child(_fen)
	_fen.setup(castle, land, effects)


func _open_works() -> void:
	if _works != null or castle.cinder.is_empty():
		return
	_works = CinderView.new()
	_castle_root.add_child(_works)
	_works.setup(castle, effects)


func _open_sky() -> void:
	if _sky != null or castle.heights.is_empty():
		return
	_sky = SkyView.new()
	_castle_root.add_child(_sky)
	_sky.setup(castle, effects, weather)


## What the storm and everything in it are doing just now.
func sky() -> SkyView:
	_open_sky()
	return _sky


## Mother has spoken. Up he gets.
func _get_up(e: Dictionary) -> void:
	var a: ActorView = actors[int(e["id"])]
	things[int(e["id"])] = a
	var p: Vector2 = e["p"]
	_pos[int(e["id"])] = Vector3(p.x, p.y, 0.0)
	a.get_up()
	if not _quiet:
		effects.dust(
			Vector3(p.x, p.y, 0.6), 9, StageFx.STONE_DUST, Vector3(0, 0.7, 0.6), 0.8, 0.4, 1.3
		)
	_hers(&"up")


## What the family has to say about the weather, the post and the time.
func _gossip(e: Dictionary) -> void:
	var at: Vector2 = e.get("p", middle())
	match e["k"]:
		&"strike":
			_remark(&"earthed" if bool(e["safe"]) else &"struck", at)
		&"post":
			if e["s"] == &"out":
				_remark(&"posted", at)
			elif e["s"] == &"lost":
				_remark(&"leaking", at)
		&"clock":
			if e["s"] == &"strike" or e["s"] == &"stopped":
				_remark(&"cuckoo" if e["s"] == &"strike" else &"stopped", at)
		&"snatch", &"creak", &"gave":
			_remark(StringName({&"snatch": "caught", &"creak": "heavy"}.get(e["k"], "gone")), at)


## What the family has to say about its own machinery.
func _trade(e: Dictionary) -> void:
	var at: Vector2 = e.get("p", middle())
	match e["k"]:
		&"magnet":
			if not bool(e["on"]):
				_remark(&"let_go", at)
		&"stroke":
			if int(e["n"]) % 3 == 0:
				_remark(&"banging", at)
		&"pour":
			_remark(&"poured", at)
		&"baked":
			_remark(&"baked", at)
		&"pump":
			_remark(&"dry", at)
		&"breath":
			_remark(&"roaring", at)
		&"sneeze":
			_remark(&"sneezed", at)
		&"out_of_puff":
			_remark(&"puffed", at)


func middle() -> Vector2:
	return castle.bounds.get_center()


static func _far(a: ActorView, at: Vector2) -> float:
	return Vector2(a.position.x, a.position.y).distance_to(at)


func _add_part(e: Dictionary) -> void:
	var v := PartView.new()
	v.setup(e)
	if not _meshes.has(v.eid):
		_meshes[v.eid] = Forge.part_mesh(v.spec, v.material_id, e["uv"], v.eid)
	v.mesh = _meshes[v.eid]
	_castle_root.add_child(v)
	things[v.eid] = v
	if v.material_id == "molten" and _works != null:
		_works.add_drop(v.eid)
	_pos[v.eid] = Vector3(v.position.x, v.position.y, v.rotation.z)
	if v.style == "her_engine" and v.generation == 0 and castle.winter.has("reply"):
		_arm = ArmView.new()
		v.add_child(_arm)
		_arm.setup(v.spec["size"])
	if v.generation == 0 and v.style == "shell":
		turtle = TurtleView.new()
		v.add_child(turtle)
		turtle.setup(v.spec["size"])
	elif v.generation == 0 and v.style == "lantern":
		v.add_child(_lamplight())
	if v.from >= 0 and _holding.has(v.from):
		_holding.erase(v.from)
		_drop(v.from)


## A lantern that is part of the castle, and lit.
func _lamplight() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.74, 0.42)
	l.light_energy = 1.1 * float(Data.look.get("lamps", 1.0))
	l.omni_range = 6.5
	l.position = Vector3(0.0, 0.0, 0.7)
	return l


func _drop(id: int) -> void:
	var n: Node3D = things.get(id)
	if n == null:
		return
	things.erase(id)
	_pos.erase(id)
	if backing != null:
		backing.let_go(id)
	n.queue_free()
