# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Yard
extends Node3D
## Where the trebuchet stands between sieges, and where it is dressed up
## (docs/DESIGN.md §5.2). Tap the engine to see it swing.

var _sim: Simulation
var _stage: Stage
var _camera: StageCamera
var _card: YardCard
var _curtain: Curtain
var _sound: SiegeSound
var _curve: SwingCurve
var _bubble: SpeechBubble
var _voice: Voicebox
var _hush: float = 1.6
var _wear: Dictionary = {}
var _swing: float = -1.0
var _t: float = 0.0
var _leaving: bool = false


func _ready() -> void:
	Quality.apply(get_viewport())
	var realm: Dictionary = Campaign.realm_of(Campaign.next_up(Game.save))
	var first: String = str((realm["castles"] as Array)[0]["id"])
	var data: CastleData = CastleData.load_file("res://data/castles/%s.json" % first)
	_sim = Simulation.new()
	add_child(_sim)
	_sim.build(data)
	_stage = Stage.new()
	add_child(_stage)
	_stage.setup(data, _sim.timeline, Quality.tier())
	_wear = Workshop.fitted(Game.save)
	# For pictures: --wear=top:golden-goat,arm:tin-pots
	for w: String in str(Game.cli.get("wear", "")).split(",", false):
		_wear[w.get_slice(":", 0)] = w.get_slice(":", 1)
	_stage.engine.dress(_wear)
	var here := Vector3(_stage.castle.trebuchet.x, 0.0, 0.0)
	_stage.camp.gather(
		here + Vector3(3.3, 0.0, 1.35),
		here + Vector3(-2.75, 0.0, 1.35),
		here + Vector3(0, 2.6, 1.0)
	)
	_voice = Voicebox.new()
	add_child(_voice)
	_curve = SwingCurve.make(_stage.engine.model, _stage.engine.model.load_scale(3))
	_camera = StageCamera.new()
	add_child(_camera)
	_camera.setup(_stage)
	_camera.make_current()
	_sound = SiegeSound.new()
	add_child(_sound)
	_sound.setup(_stage, _camera)
	_interface()
	_frame()
	_camera.cut()
	_open.call_deferred()


func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = Paper.theme(Settings.text_scale)
	layer.add_child(ui)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://ui/vignette.gdshader")
	m.set_shader_parameter("dark", 0.5)
	shade.material = m
	Handheld.behind(shade, ui)
	UiTheme.fit_safe_area(ui)
	_bubble = SpeechBubble.new()
	_bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(_bubble)
	_card = YardCard.new()
	_card.setup(Game.save, str(Game.cli.get("slot", "top")))
	ui.add_child(_card)
	_card.tried.connect(_on_tried)
	_card.changed.connect(_on_changed)
	_card.leave.connect(leave)
	_card.add_child(ButtonScan.new())
	_curtain = Curtain.new()
	layer.add_child(_curtain)
	_curtain.set_shut(true, true)


func _open() -> void:
	while _sim.warming_up():
		if not is_inside_tree():
			return
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	_curtain.set_shut(false)
	_sound.overture()


func _on_tried(slot: String, id: String) -> void:
	_wear[slot] = id
	_stage.engine.dress(_wear)


func _on_changed() -> void:
	Game.write_save()
	_stage.camp.admire(true)
	_say(&"yard")


func _say(line: StringName) -> void:
	var choices: Array = Data.lines["lines"]["king"][str(line)]
	var words: String = str(choices[randi() % choices.size()])
	var king: Person = _stage.camp.king
	var secs: float = _voice.say(&"king", words, king.global_position)
	king.talk(secs)
	_bubble.speak(tr(str(Data.lines["speakers"]["king"]["name"])), tr(words), secs)
	_hush = secs + 18.0


## The engine to the left of the list, slowly walked around.
func _frame() -> void:
	var at := Vector3(_stage.castle.trebuchet.x, 0.0, 0.0)
	_camera.shoot(at + Vector3(3.6, 3.2, 0.0), 8.6, -13.0 + 9.0 * sin(_t * 0.17), -3.0, 26.0, 0.6)


## Nothing in the sling, so nothing gets broken.
func swing() -> void:
	if _swing >= 0.0:
		return
	_swing = 0.0
	_stage.engine.take_payload()
	_sound.swing_start()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	_sound.foley._tap("curtain", 0.0)
	_curtain.set_shut(true)
	await _curtain.closed
	Game.goto_table()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		leave()
	elif event is InputEventMouseButton and event.is_pressed():
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			swing()


func _process(delta: float) -> void:
	if _sim.timeline.tick < 1:
		return
	_t += delta
	_frame()
	if _swing >= 0.0:
		_swing += delta
		var long: float = _curve.time_at(1.0)
		if _swing < long:
			_stage.engine.pose(_curve.phase_at(_swing))
		elif _swing < long + 1.6:
			_stage.engine.pose(1.0)
		else:
			# Wound down again, tooth by tooth.
			var k: float = (_swing - long - 1.6) / 1.4
			_stage.engine.pose(1.0 - smoothstep(0.0, 1.0, k))
			_sound.winding(clampf(k, 0.0, 1.0) if k < 1.0 else -1.0)
			if k >= 1.0:
				_swing = -1.0
	_stage.advance(
		float(_sim.timeline.tick - 1) + Engine.get_physics_interpolation_fraction(), delta
	)
	_camera.show_frame(delta)
	_bubble.margin = _bubble.size.x - _card.position.x + 12.0
	_bubble.target = _camera.unproject_position(_stage.camp.king.mouth())
	_bubble.step(delta)
	_hush -= delta
	if _hush < 0.0:
		_say(&"yard")
	_sound.show_frame(delta)
