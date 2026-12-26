# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SiegeHud
extends CanvasLayer
## Everything flat in a siege: the ammo rack, the counterweight, who is still
## in the castle, speech bubbles, the ribbon that shouts, and the cards.

signal ammo_picked(id: String)
signal load_picked(n: int)
signal look_pressed
signal pause_pressed
signal restart_pressed
signal leave_pressed
signal menu_pressed
signal replay_pressed

# translated
const STYLE_NAMES: Dictionary = {
	&"special_delivery": "Special delivery",
	&"dropped_on": "Heads up!",
	&"saved_by_the_bell": "Saved by the bell",
	&"let_there_be_light": "Let there be light",
	&"swimming_lesson": "Swimming lesson",
	&"boom": "Boom!",
	&"chain_reaction": "Chain reaction",
	&"two_birds": "Two birds, one stone",
	&"full_house": "Full house",
	&"clean_cut": "Clean cut",
	&"open_plan": "Open-plan living",
	&"goat_unharmed": "Goat unharmed",
	&"free_range": "Free-range goat",
	&"rubble": "Nothing but rubble",
	&"one_shot": "One and done",
	&"load_bearing": "That was load-bearing",
	&"bottoms_up": "Bottoms up",
	&"self_raising": "Self-raising",
	&"found_wanting": "Found wanting",
	&"topping_out": "Topping out",
	&"grist": "Grist to the mill",
	&"downed_tools": "Tools down",
	&"no_returns": "No returns",
	&"wind_assisted": "Wind-assisted",
	&"family_tree": "Family tree",
	&"fireworks": "Fireworks",
	&"sunburn": "Sunburn",
	&"down_to_earth": "Down to earth",
	&"defrosted": "Defrosted",
	&"pointed_remark": "A pointed remark",
	&"broke_the_ice": "Broke the ice",
	&"all_downhill": "All downhill from here",
	&"spoke_up": "Spoke up",
	&"woke_the_lodger": "Woke the lodger",
	&"off_with_my_head": "Off with my head",
	&"last_word": "The last word",
	&"slight_list": "A slight list",
	&"not_fooled": "Not fooled",
	&"high_water": "High water",
	&"excuse_me": "Excuse me",
	&"sinking_feeling": "A sinking feeling",
	&"on_the_hour": "On the hour",
	&"burial_at_sea": "Burial at sea",
	&"shaken_off": "Shaken off",
	&"one_for_the_glazier": "One for the glazier",
	&"let_him_who": "Let him who is without glass",
	&"sunk_in_the_middle": "Sunk in the middle",
	&"well_risen": "Well risen",
	&"magnetic_personality": "Magnetic personality",
	&"nobody_on_the_pump": "Nobody on the pump",
	&"under_the_hammer": "Under the hammer",
	&"cast_in_bronze": "Cast in bronze",
	&"wrong_way_round": "Wrong way round",
	&"own_medicine": "Own medicine",
	&"out_of_puff": "Out of puff",
	&"thunderstruck": "Thunderstruck",
	&"fifty_two_pickup": "Fifty-two pick-up",
	&"up_in_the_world": "Going up in the world",
	&"down_in_the_world": "Down in the world",
	&"first_class_post": "First-class post",
	&"return_to_sender": "Return to sender",
	&"last_straw": "The last straw",
	&"time_stood_still": "Time stood still",
	&"pruned": "Pruned",
	&"standing_room_only": "Standing room only",
}

var bubble: SpeechBubble

var _root: Control
var _safe: Control
var _bottom: HBoxContainer
var _bottom_box: PanelContainer
var _cards: Array[AmmoCard] = []
var _load: LoadPicker
var _hint: Label
var _shots: Label
var _seals: Array[TextureRect] = []
var _par: Dictionary = {}
var _faces: Dictionary[int, TextureRect] = {}
var _face_row: HBoxContainer
var _top: Control
var _curtain: Curtain
var _bars: Array[ColorRect] = []
var _bar_goal: float = 0.0
var _bar: float = 0.0
var _replay_tag: Label
var _vignette: ColorRect
var _dark: float = 0.0
var _dark_goal: float = 0.0
var _calls: Array[Dictionary] = []
var _call: Control = null
var _call_t: float = 0.0
var _card: Control = null
var _title: Control = null
var _shown: float = 0.0
var _shown_goal: float = 0.0
## The rack ducks out of sight while a shot is in the air.
var _rack: float = 0.0
var _rack_goal: float = 0.0
var _supply_sim: Simulation
var _sock: Windsock
var _hush: HushGauge
var _heights: SkyGauge


func _init() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Paper.theme(Settings.text_scale)
	add_child(_root)
	_vignette = ColorRect.new()
	_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://ui/vignette.gdshader")
	_vignette.material = vm
	_root.add_child(_vignette)
	for i: int in 2:
		var b := ColorRect.new()
		b.color = Color(0.06, 0.03, 0.03)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(b)
		_bars.append(b)
	_safe = Control.new()
	_safe.set_anchors_preset(Control.PRESET_FULL_RECT)
	_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_safe)
	UiTheme.fit_safe_area(_safe)
	_build_top()
	_build_bottom()
	bubble = SpeechBubble.new()
	_root.add_child(bubble)
	_replay_tag = Paper.on_picture(
		Paper.label(tr("Once more, for the King  ·  tap to skip"), 20, Paper.CREAM, true), 0
	)
	_replay_tag.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_replay_tag.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_replay_tag.offset_top = -46
	_replay_tag.offset_bottom = -14
	_replay_tag.modulate.a = 0.0
	_root.add_child(_replay_tag)
	var top_layer := CanvasLayer.new()
	top_layer.layer = 30
	add_child(top_layer)
	_curtain = Curtain.new()
	top_layer.add_child(_curtain)


# ------------------------------------------------------------------- build ---
func _build_top() -> void:
	_top = Control.new()
	_top.set_anchors_preset(Control.PRESET_FULL_RECT)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe.add_child(_top)
	_face_row = HBoxContainer.new()
	_face_row.position = Vector2(22, 14)
	_face_row.add_theme_constant_override("separation", 8)
	_face_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(_face_row)
	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_right = -20
	right.offset_top = 14
	right.add_theme_constant_override("separation", 6)
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top.add_child(right)
	_shots = Paper.on_picture(Paper.label("", 24, Paper.CREAM, true), 8)
	_shots.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right.add_child(_shots)
	for tone: String in ["gold", "silver", "bronze"]:
		var s := TextureRect.new()
		s.texture = Paper.icon("seal_" + tone)
		s.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		s.custom_minimum_size = Vector2(52, 52)
		s.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var n: Label = Paper.on_picture(Paper.label("", 19, Paper.CREAM, true), 7)
		n.name = "N"
		n.set_anchors_preset(Control.PRESET_FULL_RECT)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		s.add_child(n)
		right.add_child(s)
		_seals.append(s)
	var gap := Control.new()
	gap.custom_minimum_size.x = 8
	right.add_child(gap)
	right.add_child(_round_button("look", tr("Look closer"), look_pressed))
	right.add_child(_round_button("pause", tr("Pause"), pause_pressed))


func _round_button(kind: String, tip: String, sig: Signal) -> Button:
	var b := GlyphButton.new()
	b.glyph = kind
	b.tooltip_text = tip
	b.custom_minimum_size = Vector2(52, 52)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(Foley.tap.bind("ui_press"))
	b.pressed.connect(func() -> void: sig.emit())
	return b


func _build_bottom() -> void:
	_bottom_box = PanelContainer.new()
	_bottom_box.add_theme_stylebox_override(
		"panel", Paper.box(Paper.PLANK, 60.0, Vector2(26, 9), 14.0)
	)
	_bottom_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_bottom_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_bottom_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_bottom_box.offset_bottom = 6
	_bottom_box.mouse_filter = Control.MOUSE_FILTER_STOP
	_safe.add_child(_bottom_box)
	_bottom = HBoxContainer.new()
	_bottom.add_theme_constant_override("separation", 9)
	_bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bottom_box.add_child(_bottom)
	Handheld.keep(_bottom_box, Vector2(0.5, 1.0))
	_load = LoadPicker.new()
	_load.picked.connect(func(n: int) -> void: load_picked.emit(n))
	_bottom.add_child(_load)
	var gap := Control.new()
	gap.custom_minimum_size.x = 14
	_bottom.add_child(gap)
	_hint = Paper.on_picture(Paper.label("", 28, Paper.CREAM, true), 11)
	_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint.offset_top = -166
	_hint.offset_bottom = -132
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_safe.add_child(_hint)


func setup(castle: CastleData, sim: Simulation) -> void:
	_supply_sim = sim
	if castle.has_gusts() or absf(castle.wind) >= 0.5:
		_sock = Windsock.new()
		_top.add_child(_sock)
		_sock.setup(castle)
		_sock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_sock.offset_left = -196
		_sock.offset_top = 80
	if castle.winter.has("quiet") or castle.winter.has("bear"):
		_hush = HushGauge.new()
		_top.add_child(_hush)
		if castle.winter.has("bear"):
			_hush.setup(HushGauge.Kind.BEAR, int(castle.winter["bear"].get("patience", 2)))
		else:
			_hush.setup(HushGauge.Kind.SNOW)
		_hush.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_hush.offset_left = -196
		_hush.offset_top = 80
	var watch: String = SkyGauge.wanted(castle)
	if not watch.is_empty():
		_heights = SkyGauge.new()
		_top.add_child(_heights)
		_heights.setup(watch)
		_heights.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_heights.offset_left = -196
		_heights.offset_top = 80
	_par = castle.par
	var i: int = 0
	for id: String in castle.supply:
		i += 1
		var c := AmmoCard.new()
		c.setup(id, int(castle.supply[id]), i)
		c.pressed.connect(func() -> void: ammo_picked.emit(id))
		_bottom.add_child(c)
		_cards.append(c)
	for k: int in 3:
		(_seals[k].get_node("N") as Label).text = str(int(_par[["gold", "silver", "bronze"][k]]))
	_count_shots()


func _count_shots() -> void:
	var n: int = _supply_sim.shots_fired if _supply_sim != null else 0
	_shots.text = tr_n("%d shot", "%d shots", n) % n
	for k: int in 3:
		var alive: bool = n <= int(_par[["gold", "silver", "bronze"][k]])
		_seals[k].modulate = Color.WHITE if alive else Color(0.42, 0.4, 0.42, 0.5)


# ------------------------------------------------------------------- state ---
func show_controls(on: bool) -> void:
	_shown_goal = 1.0 if on else 0.0
	_rack_goal = _shown_goal


func show_rack(on: bool) -> void:
	_rack_goal = 1.0 if on else 0.0


func show_ammo(id: String) -> void:
	for c: AmmoCard in _cards:
		c.chosen = c.ammo == id
		if _supply_sim != null:
			c.set_count(int(_supply_sim.supply.get(c.ammo, 0)))


func show_load(n: int) -> void:
	_load.show_load(n)


func hint(what: String) -> void:
	var touch: bool = Handheld.touch()
	match what:
		"swing":
			_hint.text = tr("Tap to swing") if touch else tr("Click or press Space to swing")
		"release":
			_hint.text = tr("…and again to let go")
		"whiff":
			_hint.text = tr("Let go before the arm comes over")
		"dazzled":
			_hint.text = tr("The sun is in his eyes")
		"buried":
			_hint.text = tr("Snowed in. Tap to dig") if touch else tr("Snowed in. Click to dig")
		_:
			_hint.text = ""


func aiming(on: bool) -> void:
	_dark_goal = 1.0 if on else 0.0


func is_blocking() -> bool:
	return _card != null


func curtain(shut: bool) -> void:
	_curtain.set_shut(shut, shut)


## Close the curtain; whoever waits may change the scene, then it opens.
func wipe() -> void:
	Foley.tap("curtain")
	_curtain.set_shut(true)
	await _curtain.closed
	_open_soon()


## Nothing of the siege can be seen.
func is_shut() -> bool:
	return _curtain.amount == 1.0


func _open_soon() -> void:
	await get_tree().create_timer(0.18, true, false, true).timeout
	_curtain.set_shut(false)


func letterbox(on: bool) -> void:
	_bar_goal = 1.0 if on else 0.0


# ------------------------------------------------------------------ events ---
func on_event(e: Dictionary, replay: bool) -> void:
	match e["k"]:
		&"cast":
			if not replay and str(e["kind"]) in ["royal", "goat"]:
				_add_face(e)
		&"fired":
			if not replay:
				_count_shots()
				show_ammo(str(e["ammo"]))
		&"actor":
			if e["s"] == &"out" and not replay:
				if bool(e.get("freed", false)):
					_faces[int(e["id"])].get_meta(&"frame").set_free()
				else:
					_strike(int(e["id"]))
		&"hush":
			if not replay and _hush != null:
				_hush.heard(float(e["n"]))
		&"beast":
			if not replay and _hush != null:
				if e["s"] == &"grumble":
					_hush.stirred(int(e["left"]))
				elif e["s"] != &"sitting":
					_hush.woke()
		&"style":
			if not replay and STYLE_NAMES.has(e["what"]):
				_calls.append({"text": tr(str(STYLE_NAMES[e["what"]])), "points": int(e["points"])})


func _add_face(e: Dictionary) -> void:
	var f := TextureRect.new()
	f.texture = Paper.icon(str(e["look"]))
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.custom_minimum_size = Vector2(64, 64)
	f.tooltip_text = tr(str(e["name"]))
	f.set_meta(&"friend", str(e["kind"]) == "goat")
	var frame := FaceFrame.new()
	frame.friend = str(e["kind"]) == "goat"
	frame.custom_minimum_size = Vector2(70, 70)
	frame.tooltip_text = f.tooltip_text
	frame.picture = f.texture
	if str(e["look"]) != "goat":
		frame.beaten = Paper.icon(str(e["look"]) + "_out")
	_face_row.add_child(frame)
	_faces[int(e["id"])] = f
	f.set_meta(&"frame", frame)


func _strike(id: int) -> void:
	if _faces.has(id):
		(_faces[id].get_meta(&"frame") as FaceFrame).strike()


## Big letters on a ribbon.
func call_out(text: String, points: int) -> void:
	if _call != null:
		_call.queue_free()
	var r := PanelContainer.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := StyleBoxTexture.new()
	s.texture = Paper.RIBBON
	s.texture_margin_left = 130
	s.texture_margin_right = 130
	s.texture_margin_top = 10
	s.texture_margin_bottom = 10
	s.content_margin_left = 130
	s.content_margin_right = 130
	s.content_margin_top = 34
	s.content_margin_bottom = 44
	r.add_theme_stylebox_override("panel", s)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_child(h)
	h.add_child(Paper.label(text, 34, Paper.CREAM, true))
	if points > 0:
		h.add_child(Paper.label("+%d" % points, 26, Paper.GOLD, true))
	_safe.add_child(r)
	r.reset_size()
	r.pivot_offset = r.size * 0.5
	r.position = Vector2((_safe.size.x - r.size.x) * 0.5, 78)
	r.scale = Vector2.ZERO
	_call = r
	_call_t = 0.0


func title_card(given: String, hook: String) -> void:
	_title = VBoxContainer.new()
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_title.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_title.offset_left = 60
	_title.offset_bottom = -34
	_title.add_child(Paper.on_picture(Paper.label(tr(given), 58, Paper.CREAM, true), 16))
	var h: Label = Paper.on_picture(Paper.label(tr(hook), 22, Paper.CREAM), 9)
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h.custom_minimum_size.x = 640
	_title.add_child(h)
	_title.modulate.a = 0.0
	_safe.add_child(_title)
	var tw: Tween = create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(_title, "modulate:a", 1.0, 0.5)


func _drop_title() -> void:
	if _title == null:
		return
	var t: Control = _title
	_title = null
	var tw: Tween = create_tween()
	tw.tween_property(t, "modulate:a", 0.0, 0.35)
	tw.tween_callback(t.queue_free)


# ------------------------------------------------------------------- cards ---
func show_pause() -> void:
	if _card != null:
		return
	get_tree().paused = true
	var p := PauseCard.new()
	_open_card(p)
	p.resume.connect(close_pause)
	p.restart.connect(func() -> void: restart_pressed.emit())
	p.leave.connect(func() -> void: leave_pressed.emit())
	p.menu.connect(func() -> void: menu_pressed.emit())


func open_settings() -> void:
	if _card is PauseCard:
		(_card as PauseCard).open_settings()


func close_pause() -> void:
	if _card is PauseCard:
		_card.queue_free()
		_card = null
		get_tree().paused = false


func show_result(castle: CastleData, result: Dictionary) -> void:
	var c := ResultCard.new()
	c.setup(castle, result)
	_open_card(c)
	c.again.connect(func() -> void: restart_pressed.emit())
	c.leave.connect(func() -> void: leave_pressed.emit())
	c.replay.connect(func() -> void: replay_pressed.emit())


func hide_result() -> void:
	if _card != null:
		_card.queue_free()
		_card = null


func _open_card(c: Control) -> void:
	_card = c
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(c)
	c.add_child(ButtonScan.new())


func _unhandled_input(event: InputEvent) -> void:
	if _card is PauseCard and event.is_action_pressed("pause") and not event.is_echo():
		if not (_card as PauseCard).back():
			close_pause()
		get_viewport().set_input_as_handled()


# ------------------------------------------------------------------- frame ---
func look_up(dt: float, stage: Stage) -> void:
	if _heights != null:
		_heights.show_frame(dt, stage.sky())


func show_frame(dt: float) -> void:
	if _hush != null:
		_hush.show_frame(dt)
	if _sock != null:
		_sock.show_frame(dt, float(_supply_sim.timeline.tick))
	if _shown_goal > 0.0:
		_drop_title()
	_shown = move_toward(_shown, _shown_goal, dt * 3.2)
	var k: float = _shown * _shown * (3.0 - 2.0 * _shown)
	_rack = move_toward(_rack, _rack_goal, dt * 3.6)
	var q: float = _rack * _rack * (3.0 - 2.0 * _rack)
	_bottom_box.offset_bottom = lerpf(150.0, 6.0, q)
	_bottom_box.offset_top = _bottom_box.offset_bottom - _bottom_box.get_combined_minimum_size().y
	# The wind gauge hangs lower than the rest.
	_top.position.y = lerpf(
		-120.0 if _sock == null and _hush == null and _heights == null else -170.0, 0.0, k
	)
	_hint.modulate.a = k * (0.9 + 0.1 * sin(Time.get_ticks_msec() * 0.005))
	_dark = lerpf(_dark, _dark_goal, 1.0 - exp(-dt * 7.0))
	(_vignette.material as ShaderMaterial).set_shader_parameter("dark", 0.2 + 0.5 * _dark)
	_bar = move_toward(_bar, _bar_goal, dt * 3.0)
	var area: Vector2 = _root.size
	var h: float = area.y * 0.1 * _bar
	_bars[0].size = Vector2(area.x, h)
	_bars[1].position = Vector2(0, area.y - h)
	_bars[1].size = Vector2(area.x, h)
	_replay_tag.modulate.a = _bar
	bubble.ceiling = 74.0 if _call == null else 196.0
	bubble.step(dt)
	_run_calls(dt)


func _run_calls(dt: float) -> void:
	if _call == null:
		if not _calls.is_empty():
			var c: Dictionary = _calls.pop_front()
			call_out(c["text"], c["points"])
		return
	_call_t += dt
	var stay: float = 0.85 if not _calls.is_empty() else 1.7
	if _call_t < 0.28:
		var k: float = _call_t / 0.28
		_call.scale = Vector2.ONE * (1.0 + 2.2 * pow(k - 1.0, 3.0) + 1.2 * pow(k - 1.0, 2.0))
	else:
		_call.scale = Vector2.ONE
	if _call_t > stay:
		var f: float = (_call_t - stay) / 0.25
		_call.modulate.a = 1.0 - f
		_call.position.y = 78.0 - 26.0 * f
		if f >= 1.0:
			_call.queue_free()
			_call = null
