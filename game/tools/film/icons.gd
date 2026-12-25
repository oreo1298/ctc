# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Takes the pictures the interface uses (ammo, portraits, wax seals) from
## the game's own models: `make icons`.

const SIZE: int = 512
const KEEP: int = 256

var _view: SubViewport
var _cam: Camera3D
var _out: String = "."
var _only: String = ""


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		match a.get_slice("=", 0):
			"--out":
				_out = a.get_slice("=", 1)
			"--only":
				_only = a.get_slice("=", 1)
	Data.set_look("gloom")
	_set_up()
	_shoot.call_deferred()


func _set_up() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(SIZE, SIZE)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.66, 0.74)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.12
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.12
	env.adjustment_saturation = 1.0
	world.environment = env
	_view.add_child(world)
	for l: Array in [
		[Vector3(-38, 35, 0), Color(1.0, 0.93, 0.84), 2.8],
		[Vector3(-10, -150, 0), Color(0.75, 0.86, 1.0), 1.8]
	]:
		var d := DirectionalLight3D.new()
		d.rotation_degrees = l[0]
		d.light_color = l[1]
		d.light_energy = l[2]
		d.shadow_enabled = l[2] > 2.0
		d.shadow_blur = 1.5
		_view.add_child(d)
	_cam = Camera3D.new()
	_cam.fov = 20.0
	_view.add_child(_cam)


func _look(at: Vector3, tall: float, yaw: float, pitch: float) -> void:
	_cam.rotation_degrees = Vector3(pitch, yaw, 0.0)
	_cam.position = at + _cam.basis.z * tall * 0.5 / tan(deg_to_rad(10.0))


func _wanted(file: String) -> bool:
	return (
		_only == ""
		or Array(_only.split(",")).any(func(o: String) -> bool: return file.begins_with(o))
	)


func _snap(n: Node3D, file: String) -> void:
	if not _wanted(file):
		n.free()
		return
	_view.add_child(n)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var img: Image = _view.get_texture().get_image()
	img.resize(KEEP, KEEP, Image.INTERPOLATE_LANCZOS)
	img.save_webp(_out.path_join(file + ".webp"), true, 0.92)
	n.free()


func _shoot() -> void:
	for id: String in ["boulder", "scatter", "iron", "keg", "firepot", "chain", "frost", "void"]:
		var n := Node3D.new()
		n.add_child(ShotView.model(id, 1.0 if id != "chain" else 0.3))
		n.rotation_degrees = Vector3(8.0, 24.0, -8.0 if id != "chain" else 32.0)
		var tall: float = {"chain": 1.75, "keg": 2.6, "frost": 2.6, "void": 2.6}.get(id, 2.3)
		_look(Vector3(0.0, 0.14 if id in ["frost", "void"] else 0.0, 0.0), tall, -12.0, -14.0)
		await _snap(n, "ammo_" + id)
	var stone := Bundle.new()
	stone.rng.seed = 41
	stone.on("stone", Color(0.8, 0.77, 0.72)).rock(Vector3.ZERO, 0.98, stone.rng)
	_look(Vector3.ZERO, 2.5, -12.0, -14.0)
	await _snap(stone.instance(), "stone")
	for m: String in ["angry", "joy", "alert", "smug", "beaten"]:
		await _portrait("grumbold", m, "king_" + m)
	var people: PackedStringArray = ["knight", "mason_a", "mason_b"]
	people.append_array(PackedStringArray(ActorView.STATURE.keys()))
	for who: String in people:
		await _portrait(who, "poised", who)
		await _portrait(who, "beaten", who + "_out")
	for who: String in Likeness.SAT:
		await _sitting(who)
	var goat := GoatView.new()
	goat.setup(Vector2(1.25, 1.3))
	goat.free_from_cage()
	goat.rotation_degrees.y = 62.0
	_look(Vector3(-0.15, 0.93, 0.3), 0.62, 0.0, -3.0)
	await _snap(goat, "goat")
	for tone: Array in [
		["gold", Color(0.5, 0.29, 0.012)],
		["silver", Color(0.34, 0.39, 0.47)],
		["bronze", Color(0.24, 0.07, 0.025)],
		["red", Color(0.4, 0.012, 0.016)]
	]:
		_look(Vector3.ZERO, 2.5, 0.0, 0.0)
		await _snap(Carving.seal(tone[1]), "seal_" + str(tone[0]))
	await _building_things()
	OS.kill(OS.get_process_id())


## What the castle editor has in its drawers.
func _building_things() -> void:
	DirAccess.make_dir_recursive_absolute(_out.path_join("build"))
	for e: Dictionary in Catalogue.list("pieces"):
		var file: String = "build/piece-" + str(e["id"])
		if not _wanted(file):
			continue
		var n := Node3D.new()
		var s: Vector2 = Catalogue.piece_size(e)
		n.add_child(_piece(e, s))
		var deep: Vector2 = Forge.depth_of({"style": e["style"], "size": s})
		var far: float = deep.y - deep.x
		var wide: float = s.x * 0.92 + far * 0.41
		var tall: float = maxf(s.y * 0.98 + far * 0.21, wide) * 1.12 + 0.12
		_look(Vector3.ZERO, tall, -24.0, -13.0)
		await _snap(n, file)
	for e: Dictionary in Catalogue.list("walls"):
		await _corner("wall", str(e["id"]), "flat")
	for e: Dictionary in Catalogue.list("tops"):
		await _corner("top", "stone", str(e["id"]))
	for e: Dictionary in Catalogue.list("rooms"):
		await _room(str(e["id"]))
	for e: Dictionary in Catalogue.list("sites"):
		await _outdoors("site-" + str(e["id"]), "gloom", str(e["id"]))
	for e: Dictionary in Catalogue.list("skies"):
		await _outdoors("sky-" + str(e["id"]), str(e["id"]), "flat")


func _piece(e: Dictionary, s: Vector2) -> PartView:
	var spec: Dictionary = {
		"shape": e.get("shape", "rect"),
		"size": s,
		"radius": s.x * 0.5,
		"style": e["style"],
		"material": e["material"]
	}
	return _made(spec, 7)


func _made(spec: Dictionary, n: int) -> PartView:
	var v := PartView.new()
	v.setup(
		{
			"id": n,
			"spec": spec,
			"material": spec["material"],
			"gen": 0,
			"p": spec.get("pos", Vector2.ZERO),
			"rot": 0.0
		}
	)
	v.mesh = Forge.part_mesh(
		spec, v.material_id, ShapeGeometry.default_uv_xform(spec, Vector2(3.1, 1.5) * n), n
	)
	return v


func _plan(wall: String, look: String, top: String) -> CastleData:
	var p: Dictionary = CastlePlan.fresh("icon")
	p["rooms"] = [
		{"box": [30.0, 0.0, 3.4, 2.7], "thick": 0.8, "wall": wall, "look": look, "top": top}
	]
	return CastleData.parse(PlanBuilder.build(p))


## A wall, or what goes on top of it.
func _corner(what: String, wall: String, top: String) -> void:
	var file: String = "build/%s-%s" % [what, wall if what == "wall" else top]
	if not _wanted(file):
		return
	var c: CastleData = _plan(wall, "rough", top)
	var n := Node3D.new()
	var k: int = 0
	for p: Dictionary in c.parts:
		k += 1
		if what == "top" or p["pos"].x < 31.0 and p["pos"].y < 2.7:
			n.add_child(_made(p, k))
	if what == "wall":
		_look(Vector3(30.0, 1.35, 0.0), 3.3, -28.0, -8.0)
	else:
		var y: float = {"spire": 4.6, "flat": 2.7, "battlements": 2.9}.get(top, 3.7)
		_look(Vector3(31.7, y, 0.0), 5.6, -20.0, -9.0)
	await _snap(n, file)


func _room(look: String) -> void:
	var file: String = "build/room-" + look
	if not _wanted(file):
		return
	var c: CastleData = _plan("stone", look, "flat")
	(c.rooms[0] as Dictionary).erase("on")
	var b := Backing.new()
	_view.add_child(b)
	b.setup(c, {} as Dictionary[int, Node3D], StageLight.Tier.HIGH)
	_view.remove_child(b)
	_look(Vector3(31.7, 1.3, 0.0), 2.75, 0.0, -2.0)
	await _snap(b, file)


func _portrait(look: String, mood: String, file: String) -> void:
	if not _wanted(file):
		return
	var p := Person.new()
	_view.add_child(p)
	p.setup(look, 3)
	p.play("idle-a", 1.0, 0.0)
	p.set_mood(StringName(mood))
	if mood == "beaten":
		p.wear("Crown", false)
	elif mood == "joy":
		p.wear("Hat", false)
		p.wear("Crown", true)
	p.rotation_degrees.y = 14.0
	p.gaze = Vector3(0.4, p.tall, 6.0)
	for k: int in 40:
		p.show_frame(1.0 / 60.0)
	var at: Vector3 = p.mouth()
	_view.remove_child(p)
	var tall: float = 0.54 if look == "theobald" else 0.46
	_look(Vector3(at.x, at.y + tall * 0.157, at.z), tall, 0.0, -2.0)
	await _snap(p, file)


## Head to foot, for Cousin Maarten to work from (Likeness).
func _sitting(look: String) -> void:
	if not _wanted("board_" + look):
		return
	var p := Person.new()
	_view.add_child(p)
	p.setup(look, 3)
	p.play("polearm-idle" if look == "knight" else "idle-foldarms", 1.0, 0.0)
	p.set_mood(&"poised")
	# As they stand when they mean it (ActorView, "pose").
	p.rotation.y = -1.35 if look != "knight" else -0.7
	p.gaze = Vector3(-3.0, p.tall, 6.0)
	for k: int in 40:
		p.show_frame(1.0 / 60.0)
	_view.remove_child(p)
	p.scale = Vector3.ONE / p.tall
	_view.size = Vector2i(1024, 1024)
	_look(Vector3(0.0, 0.54, 0.0), 1.14, 0.0, 0.0)
	_view.add_child(p)
	for i: int in 3:
		await RenderingServer.frame_post_draw
	var img: Image = _view.get_texture().get_image()
	img = img.get_region(Rect2i(256, 0, 512, 1024))
	img.resize(320, 640, Image.INTERPOLATE_LANCZOS)
	img.save_webp(_out.path_join("board_" + look + ".webp"), true, 0.92)
	_view.size = Vector2i(SIZE, SIZE)
	p.free()


## A piece of country, with its weather.
func _outdoors(what: String, look: String, site: String) -> void:
	if not _wanted("build/" + what):
		return
	var plan: Dictionary = CastlePlan.fresh("icon")
	plan["look"] = look
	plan["ground"] = CastlePlan.site(site, 30.0, 34.0)
	plan["water"] = site == "moat"
	var data := CastleData.parse(PlanBuilder.build(plan))
	var view := SubViewport.new()
	view.size = Vector2i(SIZE, SIZE)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(view)
	var stage := Stage.new()
	view.add_child(stage)
	stage.setup(data, Timeline.new(), StageLight.Tier.HIGH)
	var cam := StageCamera.new()
	view.add_child(cam)
	cam.setup(stage)
	cam.make_current()
	var tall: float = 15.0 if what.begins_with("site") else 19.0
	cam.shoot(Vector3(31.0, 2.0 if tall < 16.0 else 5.5, 0.0), tall, 0.0, -5.0, 26.0, 0.1)
	cam.cut()
	for i: int in 40:
		stage.weather.show_frame(0.05, false)
	for i: int in 6:
		await RenderingServer.frame_post_draw
	var img: Image = view.get_texture().get_image()
	img.resize(KEEP, KEEP, Image.INTERPOLATE_LANCZOS)
	img.save_webp(_out.path_join("build/" + what + ".webp"), true, 0.9)
	view.queue_free()
	Data.set_look("gloom")
