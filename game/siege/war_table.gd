# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name WarTable
extends Node3D
## The map of the campaign. Every castle stands on it as a carved model, and
## a beaten one lies there exactly as the player left it (docs/DESIGN.md §5.1).

## Metres of table to a metre of castle.
const SMALL: float = 0.0104
const LENS: float = 35.0
const TAP_PX: float = 120.0

var realm: Dictionary = {}
var selected: String = ""

var _tent: Tent
var _camera: Camera3D
var _ui: Control
var _card: OrdersCard
var _bubble: SpeechBubble
var _curtain: Curtain
var _foley: Foley
var _band: Band
var _voice: Voicebox
var _engine: EngineView
var _ring: MeshInstance3D
var _castles: Dictionary[String, CastleData] = {}
var _models: Dictionary[String, Node3D] = {}
var _threads: Array[Node3D] = []
var _busy: bool = true
var _hurry: bool = false
var _hush: float = 14.0
var _speaker: Person = null
var _view := {"at": Vector3(0, 0.98, -0.45), "dist": 3.0, "yaw": 0.0, "pitch": -19.0, "side": 0.0}
var _goal: Dictionary = {}
var _ease: float = 2.2


func _ready() -> void:
	var fresh: String = Game.first_win
	Game.first_win = ""
	selected = str(Game.cli.get("castle", Game.castle_id))
	if Campaign.realm_of(selected).is_empty() or fresh != "":
		selected = Campaign.next_up(Game.save)
	realm = Campaign.realm_of(selected)
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Data.set_look("tent")
	Forge.clear()
	Quality.apply(get_viewport())
	_tent = Tent.new()
	add_child(_tent)
	_tent.setup(load("res://art/ui/map_%s.webp" % realm["id"]) as Texture2D, Quality.tier())
	_tent.crowned(Campaign.finished(Game.save))
	_camera = Camera3D.new()
	_camera.near = 0.05
	_camera.far = 30.0
	_camera.fov = LENS
	add_child(_camera)
	_camera.make_current()
	for c: Dictionary in realm["castles"]:
		var id: String = str(c["id"])
		_castles[id] = CastleData.load_file("res://data/castles/%s.json" % id)
		_put(id, Game.save.castles.has(id) and id != fresh)
	_lay_threads(fresh)
	_engine = EngineView.new()
	_engine.setup(TrebuchetModel.from_dict(Data.engine), Workshop.fitted(Game.save))
	_engine.set_payload(ShotView.model("boulder", 0.42))
	_engine.scale = Vector3.ONE * SMALL * 1.5
	add_child(_engine)
	var here: bool = Campaign.is_open(selected, Game.save)
	_engine.position = _camp_at(selected if here else Campaign.next_up(Game.save))
	_engine.pose(0.0)
	_interface()
	_sounds()
	_goal = _view.duplicate()
	_look_from()
	_open.call_deferred(fresh)


func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = Paper.theme(Settings.text_scale)
	layer.add_child(_ui)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/vignette.gdshader")
	m.set_shader_parameter("dark", 0.6)
	shade.material = m
	_ui.add_child(shade)
	UiTheme.fit_safe_area(_ui)
	_bubble = SpeechBubble.new()
	_bubble.beside = true
	_bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_bubble)
	_card = OrdersCard.new()
	_card.visible = false
	_ui.add_child(_card)
	_card.besiege.connect(besiege)
	_card.leave.connect(leave.bind(Game.goto_menu))
	_card.yard.connect(leave.bind(Game.goto_yard))
	_card.turned.connect(step)
	_card.add_child(ButtonScan.new())
	_curtain = Curtain.new()
	layer.add_child(_curtain)
	_curtain.set_shut(true, true)


func _sounds() -> void:
	_foley = Foley.new()
	add_child(_foley)
	_band = Band.new()
	add_child(_band)
	_band.setup(str(realm.get("tunes", "greenmantle")))
	_voice = Voicebox.new()
	add_child(_voice)
	_foley.bed("blaze").volume_db = -27.0
	_foley.bed("wind").volume_db = -30.0


# ---------------------------------------------------------------- the map ---
func _spot(id: String) -> Dictionary:
	for c: Dictionary in realm["castles"]:
		if str(c["id"]) == id:
			return c
	return {}


func _place(id: String) -> Vector3:
	return Tent.on_map(Units.vec2(_spot(id)["at"]))


## Where the engine waits: in front of the castle's gate, on the near side.
func _camp_at(id: String) -> Vector3:
	var span: Vector2 = Carving.width(_castles[id])
	return _place(id) + Vector3(-(span.y - span.x) * 0.5 * SMALL - 0.055, 0.0, 0.04)


## Stand (or drop) a castle on the map.
func _put(id: String, beaten: bool) -> void:
	if _models.has(id):
		_models[id].queue_free()
	var c: CastleData = _castles[id]
	var open: bool = beaten or Campaign.is_open(id, Game.save)
	var root := Node3D.new()
	root.position = _place(id)
	root.rotation_degrees.y = float(_spot(id).get("turn", 0.0))
	root.scale = Vector3.ONE * SMALL
	add_child(root)
	_models[id] = root
	root.add_child(Carving.board(c, open))
	var pieces: Array[Dictionary] = Ruin.standing(c)
	if beaten:
		pieces = Ruin.recall(id)
		if pieces.is_empty():
			pieces = Ruin.guess(c)
	var body: MeshInstance3D = Carving.castle(c, pieces, open, not beaten)
	body.name = "Castle"
	root.add_child(body)
	if beaten:
		_flag(root)
		_stamp(root, id)
	else:
		var b := Bundle.new()
		var from: Vector2 = Carving.origin(c)
		for a: Dictionary in c.actors:
			if a["kind"] == "royal":
				var at: Vector2 = a["pos"]
				var tint := Color(1.0, 0.86, 0.66) if open else Color(0.55, 0.5, 0.46)
				Carving.pawn(b, Vector3(at.x - from.x, at.y - from.y - 0.8, 0.9), tint)
		var pawns: MeshInstance3D = b.instance()
		pawns.name = "Pawns"
		root.add_child(pawns)


## The King's flag, stuck in what is left.
func _flag(root: Node3D) -> void:
	var b := Bundle.new()
	b.rng.seed = 4
	var foot := Vector3(0.0, 0.6, 0.4)
	var up := foot + Vector3(0.5, 11.5, 0.0)
	b.on("wood").tube(PackedVector3Array([foot, up]), 0.12, 6)
	b.on("linen", Color(0.42, 0.17, 0.44), 0.0).slab(
		PackedVector2Array(
			[Vector2(up.x, 11.8), Vector2(up.x - 0.15, 8.6), Vector2(up.x + 4.6, 10.1)]
		),
		0.36,
		0.46,
		0.03,
		true
	)
	b.on("gold").lump(up, Vector3.ONE * 0.26, 8)
	var flag: MeshInstance3D = b.instance()
	flag.name = "Flag"
	root.add_child(flag)


## The medal, in wax, on the map in front of it.
func _stamp(root: Node3D, id: String) -> void:
	var medal: String = str((Game.save.castles.get(id, {}) as Dictionary).get("medal", "none"))
	var tone: Color = (
		{
			"gold": Color(0.5, 0.29, 0.012),
			"silver": Color(0.34, 0.39, 0.47),
			"bronze": Color(0.24, 0.07, 0.025),
		}
		. get(medal, Color(0.4, 0.012, 0.016))
	)
	var s: Node3D = Carving.seal(tone)
	s.name = "Seal"
	s.scale = Vector3.ONE * 2.3
	s.rotation_degrees = Vector3(-90.0, 0.0, 9.0)
	s.position = Vector3(5.0, 0.35, 6.2)
	root.add_child(s)


## Red thread from pin to pin, as far as the war has got.
func _lay_threads(fresh: String) -> void:
	for t: Node3D in _threads:
		t.queue_free()
	_threads.clear()
	var ids: Array = (realm["castles"] as Array).map(
		func(c: Dictionary) -> String: return str(c["id"])
	)
	for i: int in ids.size() - 1:
		if Game.save.castles.has(ids[i]) and ids[i] != fresh:
			_threads.append(_thread(ids[i], ids[i + 1]))


func _pin(id: String) -> Vector3:
	return _place(id) + Vector3(-0.02, 0.0, 0.052)


func _thread(from: String, to: String, k: float = 1.0) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = hash(from)
	var p: Vector3 = _pin(from)
	var q: Vector3 = p.lerp(_pin(to), k)
	for at: Vector3 in [p, q]:
		b.on("bronze").tube(PackedVector3Array([at, at + Vector3(0.001, 0.02, 0)]), 0.0011, 6)
		b.on("bronze").lump(at + Vector3(0.001, 0.021, 0), Vector3(0.0036, 0.0022, 0.0036), 8)
	var path := PackedVector3Array()
	for i: int in 17:
		var u: float = i / 16.0
		var sag: float = 0.013 * 4.0 * u * (1.0 - u)
		path.append(p.lerp(q, u) + Vector3(0, 0.0165 - minf(sag, 0.0145), 0))
	b.on("cloth", Color(0.75, 0.07, 0.07), 0.0).tube(path, 0.0013, 6)
	var mi: MeshInstance3D = b.instance()
	add_child(mi)
	return mi


# ------------------------------------------------------------- what happens ---
func _open(fresh: String) -> void:
	await get_tree().process_frame
	_curtain.set_shut(false)
	_foley._tap("curtain", 0.0)
	_band.start()
	if fresh != "":
		await _fall(fresh)
	elif Game.save.castles.is_empty():
		await _wait(0.9)
		_say(&"king", &"map_new")
		await _wait(2.6)
	else:
		await _wait(0.5)
	if is_inside_tree():
		_busy = false
		_hurry = false
		select(selected)


## A castle comes off the list: it falls, is sealed, and the engine moves on.
func _fall(id: String) -> void:
	_look_at(id, 0.95, -25.0, 0.0)
	_ease = 2.6
	await _wait(1.0)
	var was: Node3D = _models[id]
	_foley._tap("rubble", 0.0)
	_foley._tap("wood_break", -4.0)
	_tent.act("overhandthrow", &"angry", 1.1)
	var at: Vector3 = _place(id)
	var wide: float = (Carving.width(_castles[id]).y - Carving.width(_castles[id]).x) * 0.5 * SMALL
	_tent.dust(at + Vector3(0, 0.05, 0.02), 46, wide)
	for n: String in ["Castle", "Pawns"]:
		var tw: Tween = create_tween()
		tw.tween_property(was.get_node(n), "scale:y", 0.12, 0.22).set_ease(Tween.EASE_IN)
	await _wait(0.2)
	if not is_inside_tree():
		return
	_tent.dust(at + Vector3(0, 0.03, 0.03), 40, wide)
	_put(id, true)
	var flag: Node3D = _models[id].get_node("Flag")
	var seal: Node3D = _models[id].get_node("Seal")
	flag.visible = false
	seal.visible = false
	await _wait(0.75)
	_say(&"king", &"map_done" if Campaign.finished(Game.save) else &"map_won")
	_tent.act("sitting-talking", &"joy", 3.0)
	_oversee(id, 0.0)
	_ease = 1.6
	if Campaign.finished(Game.save):
		_tent.crowned(true)
	flag.visible = true
	flag.position.y = 14.0
	create_tween().tween_property(flag, "position:y", 0.0, 0.16).set_ease(Tween.EASE_IN)
	await _wait(0.16)
	_foley._tap("wood_small", -2.0)
	await _wait(0.4)
	seal.visible = true
	seal.position.y = 7.0
	create_tween().tween_property(seal, "position:y", 0.35, 0.12).set_ease(Tween.EASE_IN)
	await _wait(0.12)
	_foley._tap("stamp", 0.0)
	await _wait(1.6)
	if is_inside_tree() and not Workshop.trophy_of(id).is_empty():
		await _spoils(Workshop.trophy_of(id))
	var next: String = Campaign.after(id)
	if next == "" or not _castles.has(next) or not is_inside_tree():
		return
	await _march(id, next)
	selected = next


## What the loser hands over, on a slip of paper.
func _spoils(t: Dictionary) -> void:
	var slip := PanelContainer.new()
	slip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slip.add_theme_stylebox_override("panel", Paper.sheet(Vector2(34, 20)))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	slip.add_child(v)
	v.add_child(Paper.label(tr("Spoils of war"), 18, Paper.CRIMSON, true))
	v.add_child(Paper.label(tr(str(t["name"])), 34, Paper.INK, true))
	v.add_child(Paper.label(tr(str(t["blurb"])), 19, Paper.INK_SOFT))
	var on: bool = str(Workshop.fitted(Game.save).get(str(t["slot"]), "")) == str(t["id"])
	var where: String = (
		tr("Pip has already nailed it on.") if on else tr("It is waiting in the yard.")
	)
	v.add_child(Paper.label(where, 17, Paper.INK_SOFT))
	_ui.add_child(slip)
	slip.reset_size()
	var at := Vector2((_ui.size.x - slip.size.x) * 0.5, _ui.size.y - slip.size.y - 44.0)
	slip.position = at + Vector2(0, 260)
	var tw: Tween = create_tween()
	tw.tween_property(slip, "position", at, 0.45).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	_foley._tap("ui_open", 0.0)
	await _wait(0.5)
	_say(&"king", &"spoils")
	_tent.act("sitting-talking", &"smug", 2.0)
	await _wait(3.4)
	if not is_inside_tree():
		return
	tw = create_tween()
	tw.tween_property(slip, "position", at + Vector2(0, 300), 0.3).set_ease(Tween.EASE_IN)
	tw.tween_callback(slip.queue_free)


## The thread runs out along the road and the engine hops after it.
func _march(from: String, to: String) -> void:
	_put(to, Game.save.castles.has(to))
	_oversee(to, 0.0)
	_ease = 1.7
	var a: Vector3 = _engine.position
	var b: Vector3 = _camp_at(to)
	var hops: int = clampi(roundi(a.distance_to(b) / 0.13), 2, 6)
	var line: Node3D = null
	var t: float = 0.0
	var landed: int = 0
	var takes: float = hops * 0.24
	while t < 1.0 and not _hurry:
		t = minf(1.0, t + get_process_delta_time() / takes)
		var h: float = t * hops
		_engine.position = a.lerp(b, t) + Vector3(0, absf(sin(h * PI)) * 0.045, 0)
		_engine.rotation.z = sin(h * PI * 2.0) * 0.07
		if int(h) > landed:
			landed = int(h)
			_foley._tap("wood_small", -5.0)
			_tent.dust(_engine.position, 4, 0.03)
		if line != null:
			line.queue_free()
		line = _thread(from, to, maxf(0.02, t))
		await get_tree().process_frame
		if not is_inside_tree():
			return
	if line != null:
		line.queue_free()
	_threads.append(_thread(from, to))
	_engine.position = b
	_engine.rotation.z = 0.0


func _wait(s: float) -> void:
	while s > 0.0 and not _hurry and is_inside_tree():
		await get_tree().process_frame
		s -= get_process_delta_time()


func select(id: String) -> void:
	var moved: bool = id != selected or not _card.visible
	selected = id
	var c: CastleData = _castles[id]
	var open: bool = Campaign.is_open(id, Game.save)
	var had: Dictionary = Game.save.castles.get(id, {})
	_oversee(id)
	_ease = 3.0
	if moved:
		_circle(id)
		_card.visible = true
		_card.show_castle(c, Campaign.order().find(id) + 1, open, had)
		_foley._tap("ui_open", -6.0)
	if open:
		_engine.position = _camp_at(id)


## Somebody has gone round it with the red ink. Twice.
func _circle(id: String) -> void:
	if _ring != null:
		_ring.queue_free()
	var b := Bundle.new()
	var span: Vector2 = Carving.width(_castles[id])
	var r := Vector2((span.y - span.x) * 0.5 * SMALL + 0.035, 0.066)
	var path := PackedVector3Array()
	for i: int in 75:
		var a: float = i * TAU / 36.0 - 0.7
		var off: float = 1.0 + 0.05 * sin(a * 1.7) + 0.0012 * i
		path.append(Vector3(cos(a) * r.x * off, 0.0, sin(a) * r.y * off))
	b.on("cloth", Color(1.5, 0.3, 0.25), 0.0).tube(path, 0.0021, 5)
	_ring = b.instance()
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_ring)
	_ring.position = _place(id) + Vector3(0, -0.0025, 0.004)
	_ring.rotation_degrees.y = float(_spot(id).get("turn", 0.0))
	_ring.scale = Vector3(1.25, 0.4, 1.25)
	create_tween().tween_property(_ring, "scale", Vector3(1.0, 0.4, 1.0), 0.22).set_trans(
		Tween.TRANS_QUAD
	)


func step(by: int) -> void:
	if _busy:
		_hurry = true
		return
	var ids: Array = _castles.keys()
	select(ids[posmod(ids.find(selected) + by, ids.size())])


func besiege() -> void:
	if _busy:
		return
	if not Campaign.is_open(selected, Game.save):
		_say(&"king", &"map_shut")
		_foley._tap("ui_deny", 0.0)
		return
	_busy = true
	_say(&"king", &"map_go")
	_tent.act("sitting-talking", &"alert", 2.0)
	_look_at(selected, 0.55, -14.0, 0.0)
	_ease = 1.5
	_card.visible = false
	await _wait(0.75)
	_foley._tap("curtain", 0.0)
	_curtain.set_shut(true)
	await _curtain.closed
	Game.besiege(selected)


func leave(where: Callable = Game.goto_menu) -> void:
	if _busy:
		_hurry = true
		return
	_busy = true
	_foley._tap("curtain", 0.0)
	_curtain.set_shut(true)
	await _curtain.closed
	where.call()


func _say(who: StringName, line: StringName) -> void:
	var choices: Array = (Data.lines["lines"][str(who)] as Dictionary).get(str(line), [])
	if choices.is_empty():
		return
	var words: String = str(choices[randi() % choices.size()])
	_speaker = _tent.king if who == &"king" else _tent.pip
	var secs: float = _voice.say(who, words, _speaker.global_position)
	_speaker.talk(secs)
	_bubble.speak(tr(str(Data.lines["speakers"][str(who)]["name"])), tr(words), secs)
	_hush = secs + 16.0


# ------------------------------------------------------------------ camera ---
## `side` moves the castle left of centre, by this share of the picture.
func _look_at(id: String, dist: float, pitch: float, side: float) -> void:
	var c: CastleData = _castles[id]
	_goal = {
		"at": _place(id) + Vector3(0, Carving.height(c) * SMALL * 0.42, 0),
		"dist": dist,
		"yaw": float(_spot(id).get("turn", 0.0)) * 0.5,
		"pitch": pitch,
		"side": side,
	}


## The table with the King behind it, leaning towards one of the castles.
func _oversee(id: String, side: float = 0.22) -> void:
	var mid := Vector3(0.0, Tent.TOP + 0.2, -0.42)
	_goal = {
		"at": mid.lerp(_place(id), 0.4),
		"dist": 2.6,
		"yaw": -_place(id).x * 6.0,
		"pitch": -23.0,
		"side": side,
	}


func _look_from() -> void:
	var b := Basis.from_euler(
		Vector3(deg_to_rad(float(_view["pitch"])), deg_to_rad(float(_view["yaw"])), 0.0)
	)
	var d: float = float(_view["dist"])
	var size: Vector2 = get_viewport().get_visible_rect().size
	var half: float = d * tan(deg_to_rad(LENS * 0.5)) * size.x / maxf(1.0, size.y)
	_camera.basis = b
	_camera.position = (
		(_view["at"] as Vector3) + b * Vector3(half * 2.0 * float(_view["side"]) * 0.5, 0.0, d)
	)


# ------------------------------------------------------------------- input ---
func _input(event: InputEvent) -> void:
	for a: Array in [["ui_left", -1], ["ui_right", 1]]:
		if event.is_action_pressed(a[0]):
			step(int(a[1]))
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		leave()
		return
	var at := Vector2.INF
	if event is InputEventMouseButton and event.is_pressed():
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			at = (event as InputEventMouseButton).position
	if at == Vector2.INF:
		return
	if _busy:
		_hurry = true
		return
	var best: String = ""
	var near: float = TAP_PX
	for id: String in _models:
		var p: Vector3 = _models[id].global_position + Vector3(0, 0.05, 0)
		if _camera.is_position_behind(p):
			continue
		var d: float = _camera.unproject_position(p).distance_to(at)
		if d < near:
			near = d
			best = id
	if best != "" and best != selected:
		_foley._tap("ui_pick", 0.0)
		select(best)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	var k: float = 1.0 - exp(-dt * _ease)
	for key: String in ["dist", "yaw", "pitch", "side"]:
		_view[key] = lerpf(float(_view[key]), float(_goal[key]), k)
	_view["at"] = (_view["at"] as Vector3).lerp(_goal["at"], k)
	_look_from()
	_tent.gaze = _place(selected)
	_tent.show_frame(dt)
	_engine.show_frame(dt, true)
	_foley.show_frame(delta)
	_band.show_frame(delta)
	_bubble.step(delta)
	if _speaker != null:
		_bubble.target = _camera.unproject_position(_speaker.mouth())
	_hush -= dt
	if _hush < 0.0 and not _busy:
		_say(&"king", &"map_idle")
