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
		await _snap(_seal(tone[1]), "seal_" + str(tone[0]))
	OS.kill(OS.get_process_id())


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


## Pressed sealing wax with the King's crown on it.
func _seal(tone: Color) -> Node3D:
	var b := Bundle.new()
	var blob := PackedVector2Array()
	for i: int in 40:
		var a: float = TAU * i / 40.0
		blob.append(
			Vector2.from_angle(a) * (1.0 + 0.045 * sin(a * 3.0 + 0.6) + 0.035 * sin(a * 7.0))
		)
	b.on("wax", tone, 0.0).slab(blob, -0.12, 0.06, 0.09)
	(
		b
		. place(
			"wax", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3(0, 0, 0.05)), tone * 0.62
		)
		. lathe(
			PackedVector2Array(
				[
					Vector2(0.8, 0.0),
					Vector2(0.77, 0.07),
					Vector2(0.7, 0.07),
					Vector2(0.67, 0.0),
					Vector2(0.0, -0.01)
				]
			),
			Vector3.ZERO,
			40
		)
	)
	b.move(Transform3D.IDENTITY)
	(
		b
		. on("wax", tone * 1.35, 0.0)
		. slab(
			PackedVector2Array(
				[
					Vector2(-0.42, -0.34),
					Vector2(0.42, -0.34),
					Vector2(0.5, 0.28),
					Vector2(0.23, 0.02),
					Vector2(0.0, 0.42),
					Vector2(-0.23, 0.02),
					Vector2(-0.5, 0.28),
				]
			),
			0.05,
			0.14,
			0.035
		)
	)
	for p: Vector2 in [Vector2(-0.5, 0.33), Vector2(0.0, 0.47), Vector2(0.5, 0.33)]:
		b.on("wax", tone * 1.35, 0.0).lump(Vector3(p.x, p.y, 0.09), Vector3(0.075, 0.075, 0.06), 12)
	return b.instance()
