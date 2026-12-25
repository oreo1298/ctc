# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Siege
extends Node3D
## One castle, being besieged: turns taps into shots, and decides when the
## camera leaves, when time slows and when the King may speak. The
## simulation knows none of this; the stage only shows it.

enum Phase { ARRIVE, READY, SWING, FLIGHT, WON, REPLAY, RESULT }

const DRAG_PX: float = 14.0
## The engine is wound down again this long after a release.
const FOLLOW_THROUGH: float = 0.75
const REWIND: float = 1.05
## How fast he winds with a mirror shining in his eyes.
const DAZZLED: float = 0.4
## Seconds it takes to dig the engine out from under Grandmother's snowball,
## and what every tap takes off it.
const DIG: float = 7.0
const SHOVELFUL: float = 0.55
## Longest the camera stays with the wreckage before going home by itself.
const LINGER: float = 2.6
const LINGER_MAX: float = 5.5
## How long a win is enjoyed before the replay starts.
const REVEL: float = 2.6

var castle: CastleData
var sim: Simulation
var stage: Stage
var camera: StageCamera
var guide: AimGuide
var hud: SiegeHud
var talk: SiegeTalk
var sound: SiegeSound
var pace: Pace = Pace.new()
var phase: Phase = Phase.ARRIVE
var ammo: String = "boulder"
var stones: int = 3
## 0-1 while the engine is being wound down; 1 = ready.
var wound: float = 1.0
var _rewind: float = REWIND
## Seconds of shovelling left.
var _dig: float = 0.0
var _squinting: bool = false

var _curves: Array[SwingCurve] = []
var _swing_t: float = 0.0
var _curve: SwingCurve
var _release_phase: float = -1.0
var _since_release: float = 0.0
var _since_impact: float = -1.0
var _hits: int = 0
var _won_for: float = 0.0
var _press_at: Vector2 = Vector2.INF
var _dragging: bool = false
var _pressed_button: int = 0
var _touches: Dictionary[int, Vector2] = {}
var _breath: bool = false
var _director: ReplayDirector = null
var _tier: StageLight.Tier = StageLight.Tier.HIGH
var _hint_wait: float = 0.0
var _result: Dictionary = {}
## Orders from a replay code (or the demo option) instead of a player.
var _ghost: Array[Dictionary] = []
var _haunted: bool = false
var _pause_soon: bool = false


func _ready() -> void:
	var id: String = Game.castle_id if Game.castle_id != "" else "greenmantle-keep"
	if Game.plan.is_empty():
		castle = CastleData.load_file("res://data/castles/%s.json" % id)
	else:
		castle = _own_castle()
	if not castle.is_valid():
		push_error("castle %s: %s" % [id, castle.errors])
		Game.goto_menu()
		return
	_tier = Quality.tier()
	Quality.apply(get_viewport())
	pace.allowed = Settings.slow_motion
	hud = SiegeHud.new()
	add_child(hud)
	hud.curtain(true)
	sim = Simulation.new()
	add_child(sim)
	sim.build(castle)
	for k: int in sim.model.load_scales.size():
		_curves.append(SwingCurve.make(sim.model, sim.model.load_scale(k + 1)))
	stage = Stage.new()
	add_child(stage)
	stage.setup(castle, sim.timeline, _tier)
	stage.engine.dress(Workshop.fitted(Game.save))
	_rewind = REWIND * Workshop.effect(Game.save, "rewind", 1.0)
	stage.effects.gentle = Settings.reduce_flashing
	stage.shown.connect(_on_shown)
	camera = StageCamera.new()
	add_child(camera)
	camera.setup(stage)
	camera.shaky = Settings.screen_shake
	camera.make_current()
	guide = AimGuide.new()
	add_child(guide)
	guide.reach = {"short": 0.6, "long": 1.0, "off": 0.0}.get(Settings.aim_guide, 0.6)
	if guide.reach > 0.0:
		guide.reach = minf(1.0, guide.reach + Workshop.effect(Game.save, "chalk", 0.0))
	sound = SiegeSound.new()
	add_child(sound)
	sound.setup(stage, camera)
	talk = SiegeTalk.new()
	add_child(talk)
	talk.setup(castle, stage, camera, hud, sound)
	hud.setup(castle, sim)
	hud.ammo_picked.connect(pick_ammo)
	hud.load_picked.connect(pick_load)
	hud.look_pressed.connect(func() -> void: camera.toggle_look())
	hud.pause_pressed.connect(pause)
	hud.restart_pressed.connect(restart)
	hud.leave_pressed.connect(_leave)
	hud.menu_pressed.connect(Game.goto_menu)
	hud.replay_pressed.connect(_watch_again)
	pick_ammo("boulder")
	pick_load(3)
	if not Game.replay.is_empty():
		_ghost.assign(Game.replay["journal"])
	elif Game.cli.has("demo"):
		for t: String in str(Game.cli["demo"]).split(",", false):
			_ghost.append(ShotText.parse(t).merged({"what": "fire", "t": -1}))
	_haunted = not _ghost.is_empty()
	if Game.cli.has("pause-at"):
		get_tree().create_timer(str(Game.cli["pause-at"]).to_float(), true).timeout.connect(
			func() -> void:
				pause()
				if Game.cli.has("show-settings"):
					hud.open_settings()
		)
	_arrive.call_deferred()


func _exit_tree() -> void:
	pace.reset()


## Somebody drew this one. If they gave the King nothing to say, he will
## think of something.
func _own_castle() -> CastleData:
	var c := CastleData.parse(PlanBuilder.build(Game.plan))
	var lines: Dictionary = Data.lines["lines"]["king"]
	var n: int = absi(hash(c.name))
	if c.grievance.is_empty():
		c.grievance.append(str(lines["own"][n % (lines["own"] as Array).size()]))
	if c.verdict == "":
		c.verdict = str(lines["own_won"][n % (lines["own_won"] as Array).size()])
	return c


# ---------------------------------------------------------------- arrival ---
## The curtain goes up once the castle has settled.
func _arrive() -> void:
	while sim.warming_up():
		# Left again before the castle had settled.
		if not is_inside_tree():
			return
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	hud.curtain(false)
	if _pause_soon:
		pause()
	if Game.seen_intro == castle.id or _haunted and not Game.cli.has("intro"):
		_get_ready()
		return
	Game.seen_intro = castle.id
	_frame_king()
	camera.cut()
	hud.title_card(castle.name, castle.subtitle)
	await talk.grievance(castle.grievance)
	if phase == Phase.ARRIVE:
		_get_ready()


func _frame_king() -> void:
	var k: Vector3 = stage.camp.king.global_position
	camera.face(k + Vector3(0.7, 1.05, 0.0), 5.3, 14.0, -1.0, 0.5)


func _get_ready() -> void:
	phase = Phase.READY
	camera.go_home(0.42)
	hud.show_controls(true)
	hud.hint("swing")


# ----------------------------------------------------------------- choices ---
func pick_ammo(id: String) -> void:
	if not sim.has_supply(id) or phase == Phase.SWING:
		return
	ammo = id
	hud.show_ammo(id)
	if wound >= 1.0:
		_put_payload()
	sound.ui("pick")


func pick_load(n: int) -> void:
	n = clampi(n, 1, _curves.size())
	if phase == Phase.SWING:
		return
	var changed: bool = n != stones
	stones = n
	stage.engine.stones = n
	hud.show_load(n)
	if changed:
		sound.ui("stone")
		_preview_reach()


func _cycle_ammo(step: int) -> void:
	var ids: Array = castle.supply.keys()
	var i: int = ids.find(ammo)
	for k: int in ids.size():
		i = posmod(i + step, ids.size())
		if sim.has_supply(str(ids[i])):
			pick_ammo(str(ids[i]))
			return


## A passing glimpse of how far this load throws.
func _preview_reach() -> void:
	if phase != Phase.READY or guide.reach <= 0.0:
		return
	var best: float = 0.0
	var best_r: float = -INF
	for i: int in range(40, 90):
		var r: float = sim.model.ideal_range(i / 100.0, sim.model.load_scale(stones))
		if r > best_r:
			best_r = r
			best = i / 100.0
	_draw_arc(best, 1.1)


func _draw_arc(p: float, hold: float) -> void:
	if guide.reach <= 0.0:
		return
	guide.aim(
		sim.launch_position(p),
		sim.launch_velocity(ammo, stones, p),
		SimShot.wind_accel_for(castle.wind_at(sim.tick + 1), Data.ammo_def(ammo)),
		-3.0,
		hold
	)


func _put_payload() -> void:
	stage.engine.set_payload(ShotView.model(ammo, float(Data.ammo_def(ammo).get("radius", 0.4))))


# ------------------------------------------------------------------- input ---
func _unhandled_input(event: InputEvent) -> void:
	if hud.is_blocking():
		return
	if _haunted and phase in [Phase.READY, Phase.SWING, Phase.FLIGHT]:
		if event.is_action_pressed("pause"):
			pause()
		return
	if event is InputEventMouseButton:
		_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_mouse_motion(event as InputEventMouseMotion)
	elif event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		if t.pressed:
			_touches[t.index] = t.position
		else:
			_touches.erase(t.index)
	elif event is InputEventScreenDrag:
		_pinch(event as InputEventScreenDrag)
	elif event is InputEventMagnifyGesture:
		var g := event as InputEventMagnifyGesture
		camera.zoom(g.factor, g.position)
	elif event is InputEventPanGesture:
		camera.pan(-(event as InputEventPanGesture).delta * 12.0)
	elif event.is_echo():
		return
	elif event.is_action_pressed("fire"):
		tap()
	elif event.is_action_pressed("pause"):
		pause()
	elif event.is_action_pressed("restart"):
		restart()
	elif event.is_action_pressed("look"):
		camera.toggle_look()
	elif event.is_action_pressed("ammo_next"):
		_cycle_ammo(1)
	elif event.is_action_pressed("ammo_prev"):
		_cycle_ammo(-1)
	elif event.is_action_pressed("load_more"):
		pick_load(stones + 1)
	elif event.is_action_pressed("load_less"):
		pick_load(stones - 1)
	elif event is InputEventKey and event.is_pressed():
		var n: int = (event as InputEventKey).physical_keycode - KEY_1
		if n >= 0 and n < castle.supply.size():
			pick_ammo(str(castle.supply.keys()[n]))


func _mouse_button(b: InputEventMouseButton) -> void:
	match b.button_index:
		MOUSE_BUTTON_WHEEL_UP:
			if b.pressed and _may_look():
				camera.zoom(1.12, b.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if b.pressed and _may_look():
				camera.zoom(1.0 / 1.12, b.position)
		MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
			if b.pressed:
				_press_at = b.position
				_pressed_button = b.button_index
				_dragging = false
				# Mid-swing the press itself is the release: no waiting to see
				# whether it turns into a drag.
				if b.button_index == MOUSE_BUTTON_LEFT and not _may_look():
					_press_at = Vector2.INF
					tap()
			else:
				if (
					_press_at != Vector2.INF
					and not _dragging
					and _pressed_button == MOUSE_BUTTON_LEFT
					and _touches.size() <= 1
				):
					tap()
				_press_at = Vector2.INF


func _mouse_motion(m: InputEventMouseMotion) -> void:
	if _press_at == Vector2.INF or not _may_look() or _touches.size() > 1:
		return
	if not _dragging and m.position.distance_to(_press_at) > DRAG_PX:
		_dragging = true
	if _dragging:
		camera.pan(m.relative)


func _pinch(d: InputEventScreenDrag) -> void:
	if _touches.size() == 2 and _may_look():
		var other := Vector2.ZERO
		for i: int in _touches:
			if i != d.index:
				other = _touches[i]
		var was: float = other.distance_to(_touches[d.index])
		var now: float = other.distance_to(d.position)
		if was > 10.0:
			camera.zoom(now / was, (other + d.position) * 0.5)
			camera.pan(d.relative * 0.5)
		_dragging = true
	_touches[d.index] = d.position


func _may_look() -> bool:
	return phase == Phase.READY


## The one button.
func tap() -> void:
	match phase:
		Phase.ARRIVE:
			talk.skip()
		Phase.READY:
			if _dig > 0.0:
				_dig -= SHOVELFUL
				sound.dig()
				stage.effects.powder(Vector3(randf_range(-1.6, 1.8), 0.7, 0.9), 9.0)
			elif wound >= 1.0:
				_start_swing()
			elif camera.is_away():
				camera.go_home(0.16)
		Phase.SWING:
			_release()
		Phase.FLIGHT:
			if sim.can_trick():
				sim.order_trick()
			else:
				_come_home()
		Phase.WON:
			# Seen enough? On with the replay; the next tap skips that too.
			if _won_for > 0.5:
				_won_for = maxf(_won_for, REVEL)
		Phase.REPLAY:
			_end_replay()


# ------------------------------------------------------------------- ghost ---
## Plays the recorded shots at exactly the ticks they were fired.
func _physics_process(_delta: float) -> void:
	if _ghost.is_empty() or stage == null or sim.warming_up():
		return
	var j: Dictionary = _ghost[0]
	var due: int = int(j["t"])
	if j["what"] == "trick":
		if sim.tick >= due - 1:
			sim.order_trick()
			_ghost.pop_front()
		return
	if due >= 0 and sim.tick >= due - 1:
		# To the tick, whatever else is going on.
		if phase != Phase.SWING:
			phase = Phase.READY
			pick_ammo(str(j["ammo"]))
			pick_load(int(j["load"]))
			_start_swing()
		_ghost.pop_front()
		_let_go(float(j["phase"]))
		return
	if phase == Phase.FLIGHT and due >= 0 and due - sim.tick < 200:
		_come_home()
	if phase != Phase.READY:
		return
	if ammo != str(j["ammo"]) and wound >= 1.0:
		pick_ammo(str(j["ammo"]))
	if stones != int(j["load"]):
		pick_load(int(j["load"]))
	var curve: SwingCurve = _curves[int(j["load"]) - 1]
	var need: int = roundi(curve.time_at(float(j["phase"])) * 60.0)
	if due < 0:
		# A demo: fire when ready.
		if wound < 1.0 or sim.shot_in_play():
			return
		due = sim.tick + need + 45
		j["t"] = due
	var wait: int = due - need - sim.tick
	if wait > 90 and not sim.shot_in_play():
		pace.hurry(6.0)
	if wait <= 0:
		wound = 1.0
		pick_ammo(str(j["ammo"]))
		_start_swing()


func _haunt() -> void:
	if _ghost.is_empty():
		return
	var j: Dictionary = _ghost[0]
	var secs: float = _curve.time_at(float(j["phase"]))
	var left: float = float(int(j["t"]) - 1 - sim.tick) / 60.0
	_swing_t = clampf(secs - left, 0.0, secs)


# -------------------------------------------------------------------- shot ---
func _start_swing() -> void:
	phase = Phase.SWING
	_swing_t = 0.0
	_curve = _curves[stones - 1]
	camera.go_home(0.12)
	guide.hide_track()
	hud.hint("release")
	hud.aiming(true)
	stage.camp.on_event({"k": &"wind"})
	sound.swing_start()


func _swing(dt: float) -> void:
	if _haunted:
		_haunt()
		if phase != Phase.SWING:
			return
	else:
		_swing_t += dt * Settings.swing_speed
	var p: float = _curve.phase_at(_swing_t)
	stage.engine.pose(p)
	stage.engine.strain = clampf(p * 1.4, 0.0, 1.0) * (0.4 + 0.6 * _curve.stretch(p))
	sound.swing(p, _curve.stretch(p))
	if p >= _curve.band_start - 0.03:
		_draw_arc(p, 0.05)
	if p >= 0.995:
		_whiff()


func _release() -> void:
	var p: float = snappedf(_curve.phase_at(_swing_t), 0.0001)
	if p >= _curve.band_start * 0.5:
		_let_go(p)


func _let_go(p: float) -> void:
	if not sim.order_fire(ammo, stones, p):
		if Game.cli.has("verbose"):
			print(
				(
					"[siege] refused %s at %d, supply %s, won %s"
					% [ammo, sim.tick, sim.supply, sim.won]
				)
			)
		_whiff()
		return
	_release_phase = p
	phase = Phase.FLIGHT
	_since_release = 0.0
	_since_impact = -1.0
	_hits = 0
	_breath = false
	wound = 0.0
	stage.engine.strain = 0.0
	hud.hint("")
	hud.show_rack(false)
	hud.aiming(false)
	guide.begin_track()
	sound.release()
	Haptics.thump(0.7)


## Nobody let go. The stone stays where it is and nothing is used up.
func _whiff() -> void:
	phase = Phase.READY
	_release_phase = 1.0
	_since_release = 0.0
	wound = 0.0
	stage.engine.strain = 0.0
	hud.aiming(false)
	hud.hint("whiff")
	talk.say(&"king", &"whiff", stage.camp.king)
	sound.whiff()


## One over, one short, and then she has it. Nothing else happens until the snow is off.
func _on_thud(e: Dictionary) -> void:
	if not bool(e["hit"]) or phase == Phase.WON:
		return
	if stage.castle.cinder.has("throws"):
		# Only a pebble. It costs him his dignity, and a moment.
		camera.shake(0.3)
		return
	camera.shake(0.9)
	if _haunted:
		return
	_dig = DIG
	hud.hint("buried")


func _dig_on(dt: float) -> void:
	if _dig <= 0.0 or phase == Phase.SWING:
		return
	if _dig > DIG * 0.6 and _dig - dt <= DIG * 0.6:
		talk.say(&"king", &"buried", stage.camp.king)
	_dig -= dt
	stage.camp.dig(maxf(0.0, _dig / DIG))
	if _dig <= 0.0:
		hud.hint("")


## The arm follows through, then the squire winds it back down.
func _wind_down(dt: float) -> void:
	if wound >= 1.0 or phase == Phase.SWING:
		return
	var dazzled: bool = sim.dazzled() and _since_release > FOLLOW_THROUGH
	_since_release += dt * (DAZZLED if dazzled else 1.0)
	if dazzled and not _squinting and phase == Phase.READY:
		_squinting = true
		hud.hint("dazzled")
	var e: EngineView = stage.engine
	if _release_phase < 0.0:
		return
	if _since_release < FOLLOW_THROUGH:
		var c: SwingCurve = _curves[stones - 1]
		e.pose(maxf(e.phase, c.phase_at(c.time_at(_release_phase) + _since_release * 1.35)))
		return
	var k: float = clampf((_since_release - FOLLOW_THROUGH) / _rewind, 0.0, 1.0)
	e.pose(lerpf(1.0, 0.0, k * k * (3.0 - 2.0 * k)))
	sound.winding(k)
	if k >= 1.0:
		wound = 1.0
		sound.winding(-1.0)
		if _squinting:
			_squinting = false
			hud.hint("")
		if not sim.has_supply(ammo):
			pick_ammo("boulder")
		else:
			_put_payload()
		hud.show_ammo(ammo)


func _come_home() -> void:
	if phase != Phase.FLIGHT:
		return
	phase = Phase.READY
	hud.show_rack(true)
	camera.go_home(0.17)
	hud.hint("swing" if sim.shots_fired < 2 else "")


## Everything the camera and the clock do while a shot is in the air.
func _fly(dt: float) -> void:
	var p: Vector3 = stage.threat_point()
	if _since_impact < 0.0:
		guide.track(p)
		_hold_breath(p)
	else:
		_since_impact += dt
		var busy: bool = not sim.calm() and _since_impact < LINGER_MAX
		if _since_impact > LINGER and not busy:
			_come_home()
	if not sim.shot_in_play() and _since_impact < 0.0 and _since_release > 1.0:
		_come_home()


## Time catches just before the shot reaches somebody.
func _hold_breath(p: Vector3) -> void:
	if _breath or p == Vector3.INF:
		return
	for id: int in stage.actors:
		var a: ActorView = stage.actors[id]
		if a.kind != "royal" or a.out or not a.visible:
			continue
		if a.position.distance_to(p) < 5.5 and p.x < a.position.x + 1.0:
			_breath = true
			pace.slow(0.3, 0.22, 2.5)
			sound.breath()
			return


# ------------------------------------------------------------------ events ---
func _on_shown(e: Dictionary) -> void:
	if Game.cli.has("verbose") and e["k"] in [&"fired", &"impact", &"blast", &"won"]:
		print(
			(
				"[siege] %.2f %s%s"
				% [Game.dev_time(), e["k"], " (replay)" if phase == Phase.REPLAY else ""]
			)
		)
	if phase == Phase.REPLAY:
		hud.on_event(e, true)
		return
	hud.on_event(e, false)
	match e["k"]:
		&"thud":
			_on_thud(e)
		&"fired":
			camera.follow()
			camera.punch(4.5)
			camera.shake(0.42)
		&"impact":
			if _since_impact < 0.0:
				_since_impact = 0.0
				var at: Vector2 = e["p"]
				camera.watch(Vector3(at.x, at.y, 0.0))
				guide.show_track(
					Vector3(at.x, at.y, 0.0) if Settings.show_ghost_trail else Vector3.INF
				)
			camera.shake(clampf(float(e.get("n", 800.0)) / 5200.0, 0.12, 0.5))
		&"blast":
			camera.shake(0.95)
			camera.punch(-5.0)
			pace.slow(0.34, 0.3)
			Haptics.thump(1.0)
		&"stroke":
			camera.shake(0.3)
		&"breath":
			camera.shake(0.35)
		&"broken":
			if float(e.get("area", 0.0)) > 0.6:
				_hits += 1
				camera.shake(0.1)
		&"actor":
			if e["s"] == &"out":
				_someone_out(e)
		&"won":
			_win()


func _someone_out(e: Dictionary) -> void:
	var a: ActorView = stage.actors.get(int(e["id"]))
	if a == null:
		return
	if a.kind == "royal":
		pace.slow(0.22 if sim.won else 0.32, 1.1 if sim.won else 0.55, 1.6)
		camera.shake(0.35)
		Haptics.thump(0.9)


# --------------------------------------------------------------------- win ---
func _win() -> void:
	phase = Phase.WON
	_won_for = 0.0
	hud.show_controls(false)
	hud.hint("")
	sound.won()
	_result = Verdict.sum_up(castle, sim)
	if Game.cli.has("verbose"):
		print("[siege] won: ", JSON.stringify(_result))
	if not Game.plan.is_empty():
		# No replay code: whoever got it would not have the castle.
		_result.erase("code")
		Game.record_plan(int(_result["shots"]))
	# Watching somebody else win is not winning.
	elif Game.replay.is_empty():
		Game.record_castle(castle.id, _result)
		_keep_ruin()


## The war table shows what is left, exactly as it lies.
func _keep_ruin() -> void:
	if Game.replay.is_empty() and not Game.cli.has("no-save"):
		Ruin.keep(castle.id, Ruin.of(sim))


func _leave() -> void:
	if not Game.plan.is_empty():
		if Game.plan_from == "board":
			Game.goto_drawing()
		else:
			Game.goto_menu()
	elif Game.replay.is_empty():
		# The last of them, for the first time: nobody goes back to the tent hungry.
		if Game.first_win == castle.id and Campaign.finished(Game.save):
			Game.goto_supper()
		else:
			Game.goto_table()
	else:
		Game.goto_menu()


func _after_win(dt: float) -> void:
	_won_for += dt
	if _won_for >= REVEL and _director == null:
		sim.process_mode = Node.PROCESS_MODE_DISABLED
		_keep_ruin()
		_start_replay()


func _start_replay() -> void:
	phase = Phase.REPLAY
	await hud.wipe()
	pace.reset()
	guide.hide_track()
	_director = ReplayDirector.new()
	_director.setup(stage, camera, _curves, sim.journal)
	hud.letterbox(true)
	sound.replay(true)


func _run_replay(dt: float) -> void:
	if _director == null:
		return
	if _director.play(dt):
		_end_replay()


func _end_replay() -> void:
	if phase != Phase.REPLAY or _director == null:
		return
	phase = Phase.RESULT
	hud.letterbox(false)
	sound.replay(false)
	await hud.wipe()
	_director.finish()
	_director = null
	stage.camp.celebrate()
	_frame_victory()
	camera.cut()
	hud.show_result(castle, _result)
	if Game.cli.has("verbose"):
		print("[siege] %.2f result" % Game.dev_time())
	if Game.cli.get("quit-on", "") == "result":
		get_tree().quit()


## The King, his crown, and what is left of the place behind him.
func _frame_victory() -> void:
	var k: Vector3 = stage.camp.king.global_position
	camera.shoot(k + Vector3(2.2, 1.7, -1.0), 5.4, -38.0, -1.5, 34.0, 0.6)


func _watch_again() -> void:
	hud.hide_result()
	_start_replay()


# ------------------------------------------------------------------- pause ---
func pause() -> void:
	if phase in [Phase.RESULT, Phase.WON]:
		return
	# Behind the shut curtain the castle is still settling. If that stood
	# still, the curtain would never open.
	_pause_soon = sim.warming_up()
	if not _pause_soon:
		hud.show_pause()


func restart() -> void:
	pace.reset()
	Game.restart_siege()


# ------------------------------------------------------------------- frame ---
func _process(delta: float) -> void:
	if stage == null or sim.timeline.tick < 1:
		return
	var real: float = minf(delta / maxf(Engine.time_scale, 0.01), 0.1)
	pace.step(real)
	match phase:
		Phase.SWING:
			_swing(real)
		Phase.FLIGHT:
			_fly(delta)
		Phase.WON:
			_after_win(real)
		Phase.REPLAY:
			_run_replay(real)
	if phase not in [Phase.REPLAY, Phase.RESULT]:
		_dig_on(delta)
		_wind_down(delta)
		stage.advance(
			float(sim.timeline.tick - 1) + Engine.get_physics_interpolation_fraction(), delta
		)
	elif phase == Phase.RESULT:
		stage.advance(stage.cursor + real * 60.0, real)
	camera.show_frame(real)
	guide.show_frame(real, phase == Phase.READY and camera.mode <= StageCamera.Mode.FREE)
	talk.show_frame(real)
	sound.show_frame(real)
	hud.look_up(real, stage)
	hud.show_frame(real)
