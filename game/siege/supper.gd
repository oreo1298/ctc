# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Supper
extends Node3D
## The end of the campaign: he has won, it is raining, and Mother has made
## soup (docs/DESIGN.md §5.3). A tap moves things along.

const HOUSE: String = "home"
## Where the table stands on that rock.
const HERE := Vector3(38.0, 1.5, -0.6)
## Everybody at table, from left to right, and where. The middle is Mother's.
const PARTY: Array = [
	["adelbert", -3.95],
	["thyra", -2.98],
	["wendel", -2.02],
	["grumbold", -0.98],
	["mother", 0.0],
	["leberecht", 1.02],
	["bronwen", 1.98],
	["zenobia", 2.94],
	["wilhelmina", 3.92]
]
## These have started.
const HUNGRY: Array[String] = ["adelbert", "leberecht", "wilhelmina"]
## Where, how tall, yaw, pitch, lens, and seconds to get half way there.
const SHOTS: Dictionary = {
	"far": [Vector3(0.6, 3.1, 0.0), 9.6, 0.0, -7.0, 26.0, 0.8],
	"wide": [Vector3(0.0, 1.62, 0.0), 4.7, 0.0, -5.0, 24.0, 1.6],
	"left": [Vector3(-2.5, 1.32, -0.6), 1.75, 7.0, -3.0, 24.0, 0.0],
	"right": [Vector3(2.45, 1.32, -0.6), 1.75, -7.0, -3.0, 24.0, 0.0],
	"king": [Vector3(-0.98, 1.42, -0.8), 1.1, 5.0, -2.0, 22.0, 0.0],
	"mother": [Vector3(0.02, 1.34, -0.8), 1.05, -6.0, -2.0, 22.0, 0.0],
	"pair": [Vector3(-0.5, 1.42, -0.8), 1.65, 0.0, -3.0, 24.0, 0.0],
	"hats": [Vector3(6.75, 0.72, -0.3), 1.5, -9.0, -9.0, 26.0, 0.0],
	"goat": [Vector3(7.95, 1.02, -0.2), 1.12, -3.0, -3.0, 24.0, 0.0],
	"away": [Vector3(1.0, 4.3, 0.0), 12.5, 0.0, -9.0, 26.0, 2.6]
}
## Who says which of their supper lines, and what is done about it.
const PLAY: Array[Dictionary] = [
	{"shot": "wide", "hold": 5.4},
	{"who": "zenobia", "n": 0, "shot": "right", "mood": &"smug"},
	{"who": "bronwen", "n": 0, "mood": &"calm"},
	{"hold": 0.9},
	{"who": "wendel", "n": 0, "shot": "left", "mood": &"alert"},
	{"who": "thyra", "n": 0, "mood": &"calm"},
	{"stare": "grumbold", "hold": 1.3},
	{"shot": "king", "hold": 1.4, "face": &"alert"},
	{"who": "king", "n": 0, "mood": &"angry", "clip": "sitting-talking"},
	{"who": "mother", "n": 0, "shot": "pair", "mood": &"poised"},
	{"do": &"sit_up", "hold": 0.9, "face": &"beaten"},
	{"who": "mother", "n": 1, "shot": "mother", "mood": &"calm"},
	{"who": "king", "n": 1, "shot": "king", "mood": &"angry", "clip": "sitting-talking"},
	{"stare": "bronwen", "shot": "right", "hold": 1.5},
	{"who": "mother", "n": 2, "shot": "mother", "mood": &"poised"},
	{"who": "king", "n": 2, "shot": "king", "mood": &"alert"},
	{"who": "mother", "n": 3, "shot": "mother", "mood": &"poised"},
	{"who": "mother", "n": 4, "mood": &"calm"},
	{"shot": "king", "hold": 1.7, "face": &"beaten"},
	{"do": &"hat_off", "shot": "hats", "hold": 2.4},
	{"stare": "", "who": "leberecht", "n": 0, "shot": "right", "mood": &"joy"},
	{"do": &"thunder", "shot": "wide", "hold": 3.6},
	{"who": "squire", "n": 0, "shot": "pair", "mood": &"alert"},
	{"do": &"goat_has_it", "shot": "goat", "hold": 2.6},
	{"who": "king", "n": 3, "shot": "pair", "mood": &"calm"},
	{"who": "squire", "n": 1, "mood": &"joy"},
	{"who": "king", "n": 4, "shot": "king", "mood": &"calm"},
	{"hold": 1.8, "face": &"calm"},
	{"who": "king", "n": 5, "mood": &"calm"},
	{"who": "mother", "n": 5, "shot": "pair", "mood": &"joy"},
	{"do": &"content", "shot": "away", "hold": 5.0}
]

## How far through the play it is.
var beat: int = -1

var _stage: Stage
var _hall: SupperHall
var _camera: StageCamera
var _guests: Dictionary[String, Person] = {}
var _pip: Person
var _goat: GoatView
var _hat: MeshInstance3D
var _foley: Foley
var _band: Band
var _voice: Voicebox
var _bubble: SpeechBubble
var _curtain: Curtain
var _ui: Control
var _bars: Array[ColorRect] = []
var _bar: float = 1.0
var _speaker: Person
var _speaking: float = 0.0
var _next: bool = false
var _over: bool = false
var _leaving: bool = false
var _drift: float = 0.0
var _shot: String = "far"


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Quality.apply(get_viewport())
	var c: CastleData = CastleData.load_file("res://data/castles/%s.json" % HOUSE)
	_stage = Stage.new()
	add_child(_stage)
	_stage.setup(c, Timeline.new(), Quality.tier())
	_stage.camp.visible = false
	_stage.effects.gentle = Settings.reduce_flashing
	# There is no roof to keep it out of the soup.
	_stage.light.sun.light_energy *= 0.55
	_stage.weather.queue_free()
	_stage.weather = Weather.new()
	_stage.add_child(_stage.weather)
	_stage.weather.setup(_stage.light, _stage.tier, Rect2(-900, 0, 1, 1))
	_stage.weather.wait_for_it()
	_stage.weather.shower(Rect2(HERE.x - 8.0, HERE.z - 3.4, 18.0, 8.0), 900, HERE.y + 9.0)
	_hall = SupperHall.new()
	_hall.position = HERE
	add_child(_hall)
	var places := PackedFloat32Array()
	for p: Array in PARTY:
		places.append(float(p[1]))
	_hall.setup(places)
	_seat_everybody()
	_camera = StageCamera.new()
	add_child(_camera)
	_camera.setup(_stage)
	_camera.make_current()
	_foley = Foley.new()
	add_child(_foley)
	_band = Band.new()
	add_child(_band)
	_band.setup(str(Campaign.realm_of(HOUSE).get("tunes", "greenmantle")))
	_voice = Voicebox.new()
	add_child(_voice)
	_foley.bed("tempest", &"Air").volume_db = -9.0
	_interface()
	_frame("far")
	_camera.cut()
	_perform.call_deferred()


# ----------------------------------------------------------------- people ---
func _seat_everybody() -> void:
	for i: int in PARTY.size():
		var who: String = PARTY[i][0]
		var p := Person.new()
		_hall.add_child(p)
		p.setup(who, i + 1)
		p.scale = Vector3.ONE * _stature(who) / p.tall
		p.position = Vector3(float(PARTY[i][1]), 0.03, SupperHall.SEAT)
		if who == "mother":
			p.position.y = 0.12
		p.play("sitting-writing" if who in HUNGRY else "sitting-idle", 0.7 + 0.05 * (i % 4), 0.0)
		p.snap(fmod(i * 0.37, 1.0))
		p.set_mood(&"calm")
		p.wear("Hat", false)
		_guests[who] = p
		if who == "grumbold":
			p.wear("Crown", true)
			p.set_mood(&"smug")
		else:
			_hang_up(p, i if i < 3 else i - 1)
			p.wear("Crown", false)
		_spoon(p)
	_pip = Person.new()
	_hall.add_child(_pip)
	_pip.setup("squire", 2)
	_pip.scale = Vector3.ONE * _stature("squire") / _pip.tall
	_pip.position = Vector3(-1.62, 0.0, SupperHall.SEAT - 0.75)
	_pip.rotation.y = 0.25
	_pip.play("idle-a", 0.8, 0.0)
	_goat = GoatView.new()
	_hall.add_child(_goat)
	_goat.setup(Vector2.ONE)
	_goat.free_from_cage()
	_goat.position = SupperHall.BENCH + Vector3(1.95, 0.0, 0.15)
	_goat.rotation.y = -0.4


func _stature(who: String) -> float:
	match who:
		"grumbold":
			return 1.95
		"squire":
			return 1.58
	return float(ActorView.STATURE.get(who, 1.74)) * 1.06


## Bare-headed at table: whatever they came in is on the bench with the others.
func _hang_up(p: Person, i: int) -> MeshInstance3D:
	var worn: MeshInstance3D = p.part("Crown")
	if worn == null:
		return null
	var hat := MeshInstance3D.new()
	hat.mesh = worn.mesh
	for s: int in worn.mesh.get_surface_count():
		hat.set_surface_override_material(s, worn.get_surface_override_material(s))
	var box: AABB = worn.mesh.get_aabb()
	var size: float = worn.global_basis.get_scale().x
	var turn := Basis(Vector3.UP, i * 1.9)
	var foot := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	hat.transform = Transform3D(
		turn.scaled(Vector3.ONE * size), SupperHall.hat_place(i) - turn * (foot * size)
	)
	_hall.add_child(hat)
	return hat


func _spoon(p: Person) -> void:
	var b := Bundle.new()
	b.on("tin").tube(PackedVector3Array([Vector3(0, -0.05, 0), Vector3(0, 0.13, 0)]), 0.006, 6)
	b.on("tin").lump(Vector3(0, 0.155, 0), Vector3(0.02, 0.032, 0.008), 10)
	p.hold("r", b)


func guest(who: String) -> Person:
	return _guests.get(who)


func is_over() -> bool:
	return _over


func _who(speaker: String) -> Person:
	match speaker:
		"king":
			return _guests["grumbold"]
		"squire":
			return _pip
	return _guests[speaker]


# -------------------------------------------------------------- interface ---
func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	for i: int in 2:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bar)
		_bars.append(bar)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = Paper.theme(Settings.text_scale)
	layer.add_child(_ui)
	UiTheme.fit_safe_area(_ui)
	_bubble = SpeechBubble.new()
	_bubble.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.add_child(_bubble)
	_curtain = Curtain.new()
	layer.add_child(_curtain)
	_curtain.set_shut(true, true)


func _bar_up(dt: float) -> void:
	_bar = move_toward(_bar, 0.0 if _over else 1.0, dt * 0.8)
	var area: Vector2 = get_viewport().get_visible_rect().size
	var h: float = area.y * 0.085 * smoothstep(0.0, 1.0, _bar)
	_bars[0].size = Vector2(area.x, h)
	_bars[1].position = Vector2(0, area.y - h)
	_bars[1].size = Vector2(area.x, h)


# --------------------------------------------------------------- the play ---
func _perform() -> void:
	await get_tree().process_frame
	if not is_inside_tree():
		return
	_curtain.set_shut(false)
	_foley._tap("curtain", 0.0)
	_band.start()
	_band.mood = Band.Mood.HUSH
	# For pictures: --beat=12 starts there.
	var from: int = int(str(Game.cli.get("beat", "0")))
	if from > 19:
		_hat_off()
	for i: int in range(from, PLAY.size()):
		if _over:
			return
		beat = i
		_next = false
		await _do(PLAY[i])
		if not is_inside_tree() or _leaving:
			return
	_the_end()


func _do(b: Dictionary) -> void:
	if b.has("shot"):
		_frame(str(b["shot"]))
	if b.has("stare"):
		_stare(str(b["stare"]))
	if b.has("face"):
		_guests["grumbold"].set_mood(b["face"])
	if b.has("do"):
		call("_" + str(b["do"]))
	if b.has("who"):
		await _say(b)
	await _wait(float(b.get("hold", 0.35)))


func _wait(s: float) -> void:
	while s > 0.0 and not _next and not _over and is_inside_tree():
		await get_tree().process_frame
		s -= get_process_delta_time()


func _say(b: Dictionary) -> void:
	var who: String = b["who"]
	var words: String = str(Data.lines["lines"][who]["supper"][int(b["n"])])
	var p: Person = _who(who)
	p.set_mood(b.get("mood", &"calm"))
	if b.has("clip"):
		p.play(str(b["clip"]), 1.0, 0.25, true)
	if b.get("stare", null) == null:
		_turn_to(p)
	_speaking = _voice.say(StringName(who), words, p.global_position)
	p.talk(_speaking)
	_speaker = p
	_aim_bubble()
	_bubble.speak(tr(str(Data.lines["speakers"][who]["name"])), tr(words), _speaking)
	while _bubble.speaking and not _next and not _over and is_inside_tree():
		await get_tree().process_frame
	if not is_inside_tree():
		return
	if _next:
		_bubble.hush()
		_voice.stop()
	if b.has("clip"):
		p.play("sitting-idle", 0.8, 0.5)


## Whoever sits near looks up. The rest have soup.
func _turn_to(p: Person) -> void:
	for who: String in _guests:
		var g: Person = _guests[who]
		if g != p:
			var near: bool = absf(g.position.x - p.position.x) < 1.6
			g.gaze = p.mouth() if near else Vector3.INF


## Everybody at `who`; at their soup, if at nobody.
func _stare(who: String) -> void:
	for g: Person in _guests.values():
		g.gaze = Vector3.INF
		if who != "" and g != _guests[who]:
			g.gaze = _guests[who].mouth()
	_pip.gaze = _guests[who].mouth() if who != "" else Vector3.INF


func _sit_up() -> void:
	_guests["grumbold"].play("sitting-idle", 0.8, 0.2)


## It took forty-eight castles to get it back.
func _hat_off() -> void:
	var king: Person = _guests["grumbold"]
	_hat = _hang_up(king, 8)
	king.wear("Crown", false)
	var at: Vector3 = _hat.position
	_hat.position = at + Vector3(0, 0.34, 0)
	var tw: Tween = create_tween()
	tw.tween_interval(0.55)
	tw.tween_property(_hat, "position", at, 0.17).set_ease(Tween.EASE_IN)
	tw.tween_callback(func() -> void: _foley._tap("metal_small", -3.0))


func _thunder() -> void:
	_stage.weather.strike()
	_foley.play("thunder", HERE + Vector3(-20, 20, -40), -4.0)


## Nobody saw it happen.
func _goat_has_it() -> void:
	if _hat != null:
		_hat.queue_free()
	_goat.crown(_guests["grumbold"].part("Crown"))
	_goat.bleat()
	_voice.say(&"goat", str(Data.lines["lines"]["goat"]["baa"][0]), _goat.global_position)


func _content() -> void:
	for g: Person in _guests.values():
		g.gaze = Vector3.INF
		g.set_mood(&"poised")
	_guests["grumbold"].set_mood(&"calm")


# ----------------------------------------------------------------- camera ---
func _frame(shot: String) -> void:
	_shot = shot
	_drift = 0.0
	_point()
	if float(SHOTS[shot][5]) == 0.0:
		_camera.cut()


## Every shot creeps in a little, as if it had heard something.
func _point() -> void:
	var s: Array = SHOTS[_shot]
	var half: float = float(s[5])
	var tall: float = float(s[1]) * (1.0 - 0.012 * minf(_drift, 8.0))
	_camera.shoot(HERE + (s[0] as Vector3), tall, s[2], s[3], s[4], half if half > 0.0 else 0.3)


func _aim_bubble() -> void:
	if _speaker != null:
		var p: Vector3 = _speaker.mouth() + Vector3(0.0, 0.2, 0.0)
		if not _camera.is_position_behind(p):
			_bubble.target = _camera.unproject_position(p)


# ---------------------------------------------------------------- the end ---
func _the_end() -> void:
	if _over:
		return
	_over = true
	_bubble.hush()
	_voice.stop()
	_frame("away")
	_band.mood = Band.Mood.PARADE
	_foley._tap("curtain", -8.0)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	v.offset_top = 46.0
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(v)
	var stones: int = 0
	for id: String in Game.save.castles:
		stones += int(Game.save.castles[id].get("best_shots", 0))
	var houses: int = Campaign.order().size()
	for l: Array in [
		[tr("The End"), 84, true],
		[tr("Supper is at six. Do not be late."), 26, false],
		[
			tr("%d houses, %d stones, and nobody hurt who will admit to it.") % [houses, stones],
			21,
			false
		]
	]:
		var text: Label = Paper.on_picture(Paper.label(l[0], l[1], Paper.BONE, l[2]))
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(text)
	var home := Button.new()
	home.text = tr("Back to the tent")
	home.theme_type_variation = "RedButton"
	home.pressed.connect(Foley.tap.bind("ui_press"))
	home.pressed.connect(leave)
	home.set_anchors_and_offsets_preset(
		Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 40
	)
	home.grow_horizontal = Control.GROW_DIRECTION_BOTH
	home.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_ui.add_child(home)
	_ui.add_child(ButtonScan.new())
	v.modulate.a = 0.0
	home.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 1.4)
	tw.tween_property(home, "modulate:a", 1.0, 0.5)
	home.grab_focus.call_deferred()


func leave() -> void:
	if _leaving:
		return
	_leaving = true
	_foley._tap("curtain", 0.0)
	_curtain.set_shut(true)
	await _curtain.closed
	Game.goto_table()


## The first tap finishes the sentence, the second goes on to the next.
func tap() -> void:
	if not _over and not _bubble.finish_typing():
		_next = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _over:
			leave()
		else:
			_the_end()
	elif event.is_action_pressed("ui_accept") and not event.is_echo():
		tap()
	elif event is InputEventMouseButton and event.is_pressed():
		if (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			tap()


func _process(delta: float) -> void:
	_drift += delta
	_point()
	_hall.show_frame(delta)
	for p: Person in _guests.values():
		p.show_frame(delta)
	_pip.show_frame(delta)
	_goat.show_frame(delta)
	_stage.weather.show_frame(delta, _stage.effects.gentle)
	_camera.show_frame(delta)
	_aim_bubble()
	_bubble.step(delta)
	_bar_up(delta)
	_speaking = maxf(0.0, _speaking - delta)
	_band.duck = -5.0 if _speaking > 0.0 else 0.0
	_band.show_frame(delta)
	_foley.show_frame(delta)
