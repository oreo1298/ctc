# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node3D
## The title: the castle on its table, in the evening sun, and a sheet of
## paper with the choices on it.

const CASTLE: String = "greenmantle-keep"

var _sim: Simulation
var _stage: Stage
var _camera: StageCamera
var _ui: Control
var _menu: Control
var _curtain: Curtain
var _over: Control = null
var _t: float = 0.0
var _sound: SiegeSound


func _ready() -> void:
	Quality.apply(get_viewport())
	var layer := CanvasLayer.new()
	add_child(layer)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.theme = Paper.theme(Settings.text_scale)
	layer.add_child(_ui)
	_curtain = Curtain.new()
	layer.add_child(_curtain)
	_curtain.set_shut(true, true)
	var data: CastleData = CastleData.load_file("res://data/castles/%s.json" % CASTLE)
	_sim = Simulation.new()
	add_child(_sim)
	_sim.build(data)
	_stage = Stage.new()
	add_child(_stage)
	_stage.setup(data, _sim.timeline, Quality.tier())
	_stage.engine.dress(Workshop.fitted(Game.save))
	_stage.engine.set_payload(ShotView.model("boulder", 0.42))
	_camera = StageCamera.new()
	add_child(_camera)
	_camera.setup(_stage)
	_camera.make_current()
	_sound = SiegeSound.new()
	add_child(_sound)
	_sound.setup(_stage, _camera)
	_build()
	_frame()
	_camera.cut()
	_open.call_deferred()


func _open() -> void:
	while _sim.warming_up():
		# Left again before the castle had settled.
		if not is_inside_tree():
			return
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	_curtain.set_shut(false)
	_sound.overture()


func _frame() -> void:
	var a: float = sin(_t * 0.11)
	_camera.shoot(Vector3(24.5, 7.4, 0.0), 24.5, -17.0 + 5.0 * a, -4.0, 24.0, 0.8)


func _build() -> void:
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/vignette.gdshader")
	m.set_shader_parameter("dark", 0.55)
	shade.material = m
	_ui.add_child(shade)
	_menu = VBoxContainer.new()
	_menu.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	_menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	_menu.offset_left = 64
	_menu.add_theme_constant_override("separation", 12)
	_ui.add_child(_menu)
	UiTheme.fit_safe_area(_ui)
	var given: Label = Paper.on_picture(
		Paper.label(
			str(ProjectSettings.get_setting("application/config/name")), 92, Paper.CREAM, true
		),
		22
	)
	_menu.add_child(given)
	var sub: Label = Paper.on_picture(
		Paper.label(
			tr("A petty king, a large trebuchet, and a list of relatives."), 23, Paper.CREAM
		),
		9
	)
	_menu.add_child(sub)
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	_menu.add_child(gap)
	_button(
		tr("Go to war") if Game.save.castles.is_empty() else tr("Carry on with the war"),
		"RedButton",
		func() -> void: _go(Game.goto_table)
	)
	_button(tr("Draw a castle"), "", func() -> void: _go(Game.goto_drawing))
	_button(tr("Open a code"), "", _replay_sheet)
	_button(tr("The classic campaign"), "", func() -> void: _go(Game.goto_classic))
	_button(tr("Settings"), "", _settings)
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_button(tr("Quit"), "", func() -> void: get_tree().quit())
	_menu.add_child(ButtonScan.new())


func _button(text: String, type: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = type
	b.custom_minimum_size.x = 350
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.pressed.connect(func() -> void: _sound.ui("press"))
	b.pressed.connect(cb)
	_menu.add_child(b)


func _go(where: Callable) -> void:
	Foley.tap("curtain")
	_curtain.set_shut(true)
	await _curtain.closed
	where.call()


func _settings() -> void:
	var s := SettingsCard.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.done.connect(_close)
	_show_over(s)


func _replay_sheet() -> void:
	var box := PanelContainer.new()
	box.add_theme_stylebox_override("panel", Paper.sheet(Vector2(40, 28)))
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 560
	v.add_theme_constant_override("separation", 14)
	box.add_child(v)
	v.add_child(Paper.label(tr("Paste a code"), 34, Paper.INK, true))
	var edit := LineEdit.new()
	edit.placeholder_text = tr("A siege to watch, or a castle to besiege")
	edit.max_length = ShareCode.MAX_CODE_CHARS
	var clip: String = (
		DisplayServer.clipboard_get()
		if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD)
		else ""
	)
	if clip.strip_edges().left(3) in [ReplayCode.TAG, PlanCode.TAG, ShareCode.TAG]:
		edit.text = clip.strip_edges()
	v.add_child(edit)
	var err: Label = Paper.label("", 19, Paper.CRIMSON)
	v.add_child(err)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var go := Button.new()
	go.text = tr("Open it")
	go.theme_type_variation = "RedButton"
	var play := func() -> void:
		if not edit.text.strip_edges().begins_with(ReplayCode.TAG):
			var c: Dictionary = PlanCode.decode(edit.text)
			if str(c["error"]) != "":
				err.text = tr(str(c["error"]))
				return
			var p: Dictionary = Shelf.adopt(c["plan"])
			_go(func() -> void: Game.besiege_plan(p, "title"))
			return
		var d: Dictionary = ReplayCode.decode(edit.text)
		if str(d["error"]) != "":
			err.text = tr(str(d["error"]))
		elif not FileAccess.file_exists("res://data/castles/%s.json" % d["castle"]):
			err.text = tr("That castle is not in this version of the game.")
		else:
			_go(func() -> void: Game.watch_replay(d))
	go.pressed.connect(play)
	row.add_child(go)
	var back := Button.new()
	back.text = tr("Back")
	back.pressed.connect(_close)
	row.add_child(back)
	_show_over(box)


func _show_over(c: Control) -> void:
	_menu.visible = false
	_over = c
	_ui.add_child(c)


func _close() -> void:
	if _over != null:
		_over.queue_free()
		_over = null
	_menu.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and _over != null:
		_close()


func _process(delta: float) -> void:
	if _sim.timeline.tick < 1:
		return
	_t += delta
	_frame()
	_stage.advance(
		float(_sim.timeline.tick - 1) + Engine.get_physics_interpolation_fraction(), delta
	)
	_camera.show_frame(delta)
	_sound.show_frame(delta)
