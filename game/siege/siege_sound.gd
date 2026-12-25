# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SiegeSound
extends Node
## Decides what a siege sounds like. Listens to the same show the camera sees,
## so a replay is mixed exactly like the real thing.

var foley: Foley
var band: Band
var _stage: Stage
var _camera: StageCamera
var _air: AudioStreamPlayer
var _strain: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _blaze: AudioStreamPlayer
var _mouth: Voicebox
var _machines: MachineSound
var _sky: SkySound
var _low: AudioEffectLowPassFilter
var _burning: Dictionary[int, bool] = {}
var _tension: float = 0.0
## Rises with every hit and block broken, and cools down by itself.
var _heat: float = 0.0
var _debris: float = 0.0
var _timber: float = 0.0
var _debris_at: Vector3 = Vector3.ZERO
var _tail_wait: float = 0.0
var _held: float = 0.0
var _tooth: float = 0.0
var _fired_by_hand: bool = false
var _flying: bool = false
var _touched: bool = false
var _over: bool = false
var _replaying: bool = false
var _speaking: float = 0.0
var _creak_wait: float = 6.0
var _rng := RandomNumberGenerator.new()


func setup(stage: Stage, camera: StageCamera, tune_book: String = "") -> void:
	_stage = stage
	_camera = camera
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	foley = Foley.new()
	stage.add_child(foley)
	band = Band.new()
	add_child(band)
	var realm: Dictionary = Campaign.realm_of(stage.castle.id)
	if realm.is_empty():
		realm = Campaign.realm(stage.castle.realm)
	band.setup(tune_book if tune_book != "" else str(realm.get("tunes", "greenmantle")))
	_air = foley.bed(str(Data.look.get("air", "meadow")), &"Air")
	_strain = foley.bed("strain")
	_wind = foley.bed("wind")
	_blaze = foley.bed("blaze")
	_mouth = Voicebox.new()
	stage.add_child(_mouth)
	_machines = MachineSound.new(stage, foley)
	if not stage.castle.heights.is_empty():
		_sky = SkySound.new(stage, foley)
	_low = Mixer.low_pass()
	stage.shown.connect(_on_shown)


func _exit_tree() -> void:
	Mixer.clear()


# ------------------------------------------------------------- the engine ---
func overture() -> void:
	foley._tap("curtain", 0.0)
	band.overture()


func swing_start() -> void:
	_tension = 0.0
	band.mood = Band.Mood.SWING
	band.build = 0.0
	foley.play("creak", _engine(), 3.0, 1.0)


func swing(p: float, stretch: float) -> void:
	_tension = clampf(p * 1.3, 0.0, 1.0) * lerpf(0.75, 1.0, stretch)
	band.build = clampf(p * 1.6, 0.0, 1.0)


func release() -> void:
	_fired_by_hand = true
	_loose()


func _loose() -> void:
	_tension = 0.0
	_flying = true
	_touched = false
	_heat = 0.0
	band.mood = Band.Mood.HUSH
	foley.play("loose", _engine(), 1.0)
	foley.play("swing", _engine(), -3.0)
	foley.play("settle", _engine(), 0.0, 1.0, 0.95)


func whiff() -> void:
	_tension = 0.0
	band.mood = Band.Mood.STROLL
	foley.play("swing", _engine(), -4.0, 0.85)
	foley.play("settle", _engine(), 1.0, 1.0, 0.5)
	band.sting("whiff", 0.0, 1.6)


## The windlass, tooth by tooth. `k` runs 0..1, then -1 when it is done.
func winding(k: float) -> void:
	if k < 0.0:
		foley.play("ui_stone", _engine(), 0.0, 0.8)
		return
	var tooth: float = floorf(k * 13.0)
	if tooth != _tooth:
		_tooth = tooth
		foley.play("ratchet", _engine(), -9.0, 0.9 + k * 0.25)


## Another shovelful.
func dig() -> void:
	foley.play("dig", _engine())


## Everything stops, because something is about to happen to somebody.
func breath() -> void:
	_held = 1.0
	foley.hush(-16.0)


func won() -> void:
	_over = true
	band.mood = Band.Mood.SILENT
	band.sting("win", 2.0, 9.0)
	foley.play("cheer", _engine(), -4.0, 1.0, 0.7)


func replay(on: bool) -> void:
	_replaying = on
	_burning.clear()
	_heat = 0.0
	_flying = false
	band.mood = Band.Mood.HUSH if on else Band.Mood.PARADE
	if on:
		_over = false


func ui(what: String) -> void:
	foley._tap("ui_" + what, 0.0)


## Says `words` (the English line, which is how recordings are filed) and
## returns how long that takes.
func voice(who: StringName, words: String, from: Node3D) -> float:
	_speaking = _mouth.say(who, words, Stage.mouth_of(from))
	return _speaking


func shut_up() -> void:
	_mouth.stop()
	_speaking = 0.0


# ------------------------------------------------------------- what is shown -
func _engine() -> Vector3:
	return Vector3(_stage.castle.trebuchet.x, 3.0, 0.0)


func _on_shown(e: Dictionary) -> void:
	match e["k"]:
		&"fired":
			if not _fired_by_hand:
				_loose()
			_fired_by_hand = false
		&"impact":
			_impact(e)
		&"hit":
			_hit(e)
		&"broken":
			_broken(e)
		&"laid":
			foley.play("mason", _at(e), -1.0)
			foley.play("stone_small", _at(e), -4.0, 0.8)
		&"splash" when bool(e.get("bog", false)):
			var heavy: float = float(e["v"]) * sqrt(float(e["mass"]))
			foley.play("bog", _at(e), clampf(heavy / 12.0 - 10.0, -14.0, 1.0))
			_warm(0.12)
		&"splash" when bool(e.get("cloud", false)):
			# It goes in without a sound, more or less, and that is all one hears of it.
			foley.play("swing", _at(e), -9.0, 0.7)
		&"splash":
			var k: float = float(e["v"]) * sqrt(float(e["mass"]))
			foley.play(
				"splash_big" if k > 60.0 else "splash_small",
				_at(e),
				clampf(k / 14.0 - 9.0, -14.0, 1.0)
			)
			_warm(0.12)
		&"blast":
			_blast(e)
		&"burst":
			foley.play("flames" if str(e["what"]) == "fire" else "crockery", _at(e), 1.0)
			_warm(0.4)
			_land()
		&"fuse":
			foley.play("fuse", _thing(e), 0.0)
		&"void":
			if bool(e["on"]):
				foley.play("whirl", _at(e), 2.0)
				_warm(0.6)
				_land()
		&"trick":
			foley.play("boing", _at(e), -4.0, 1.2)
		&"boing":
			var bounce: float = clampf(linear_to_db(float(e["n"])) * 0.5, -12.0, 3.0)
			foley.play("awning", _at(e), bounce, _rng.randf_range(0.9, 1.1))
			_touched = true
			_warm(0.25)
			_land()
		&"rocket":
			foley.play("rocket", _at(e), 1.0, _rng.randf_range(0.88, 1.15))
			_warm(0.5)
		&"beam":
			if not bool(e["on"]):
				foley.play("crockery", _thing(e), -4.0, 0.7)
		&"cut", &"link_hit":
			foley.play(
				"chain" if _rng.randf() < 0.6 else "wood_break",
				_at(e),
				-2.0 if e["k"] == &"cut" else -8.0
			)
		&"fire":
			if bool(e["on"]):
				_burning[int(e["id"])] = true
			elif _burning.erase(int(e["id"])):
				foley.play("hiss", _thing(e), -3.0)
		&"gone":
			_burning.erase(int(e["id"]))
			if _sky != null:
				_sky.forget(int(e["id"]))
		&"frost":
			foley.play("ice_small", _thing(e), -4.0, 1.2)
		&"loose", &"adrift", &"hush", &"beast", &"winding", &"reply", &"thud":
			_winter(e)
		&"gas", &"whoomp", &"flood", &"vent", &"duck", &"step", &"foundered":
			_fen(e)
		&"magnet", &"spoiled", &"bent", &"stroke", &"hoist", &"pour", &"cooled", &"hot":
			_forge(e)
		&"dough", &"baking", &"baked":
			_bake(e)
		&"pump", &"ablaze", &"breath", &"sneeze", &"out_of_puff":
			_puff(e)
		&"ouch":
			var a: ActorView = _stage.actors.get(int(e["id"]))
			if a != null:
				foley.play("armour" if a.kind == "guard" else "body", a.position, -2.0)
		&"actor":
			_actor(e)
		&"style":
			if not _over:
				band.sting("trick", -3.0, 0.3)
		&"shot_over":
			_flying = false
			if not _touched and not _over and not _replaying:
				band.sting("miss", -2.0, 2.4)
		_ when _sky != null:
			_warm(_sky.hear(e))


## Whatever the north has to say for itself.
func _winter(e: Dictionary) -> void:
	match e["k"]:
		&"loose":
			foley.play("ice_small", _at(e), -3.0, 1.3)
		&"adrift":
			foley.play("lake", _at(e), 0.0)
			foley.play("splash_small", _at(e), -4.0, 0.8)
		&"hush":
			# It creaks before it goes, for those who are listening.
			if float(e["n"]) >= 1.0:
				foley.play("snow_crack", _at(e), 3.0)
				_warm(1.0)
			else:
				foley.play("snow_hit", _at(e), lerpf(-14.0, -3.0, float(e["n"])), 0.7)
		&"beast":
			match e["s"]:
				&"up":
					foley.play("bear_roar", _at(e), 3.0)
					_warm(0.8)
				&"stirring":
					foley.play("bear_grumble", _at(e), 1.0, 1.2)
				_:
					foley.play("bear_grumble", _at(e), -3.0)
		&"winding":
			_machines.wind_hers(float(e["ticks"]) / Units.TICKS_PER_SECOND)
		&"reply" when str(e.get("what", "")) == "pebble":
			foley.play("swing", _at(e), -9.0, 1.7)
			_warm(0.2)
		&"thud" when not _stage.castle.cinder.is_empty():
			foley.play("pebble", _at(e), 4.0)
			if bool(e["hit"]):
				foley.play("armour", _at(e), -9.0, 1.4)
		&"reply":
			foley.play("loose", _at(e), -2.0, 0.82)
			foley.play("swing", _at(e), -5.0, 0.85)
		&"thud":
			foley.play("snow_large", _at(e), 2.0)
			if bool(e["hit"]):
				foley.play("body", _at(e), 0.0, 0.8)
				foley.play("wood_large", _engine(), -8.0, 0.8)


## The heavy end of the business.
func _forge(e: Dictionary) -> void:
	match e["k"]:
		&"magnet":
			if bool(e["on"]):
				foley.play("metal_small", _thing(e), -2.0, 0.7)
			else:
				foley.play("unmagnet", _thing(e), 2.0)
				_warm(0.6)
		&"spoiled":
			foley.play("hiss", _thing(e), 1.0, 0.8)
		&"bent":
			foley.play("bent", _at(e), 1.0, _rng.randf_range(0.92, 1.1))
			_warm(0.3)
		&"stroke":
			# On its own anvil it is only Tuesday. On anything else it is news.
			var home: bool = e["on"] == &"anvil"
			foley.play("drop_hammer", _at(e), -3.0 if home else 3.0, 1.0 if home else 0.86)
			if not home:
				_warm(0.7)
		&"hoist":
			foley.play("catch", _thing(e), -5.0)
		&"pour":
			foley.play("pour", _thing(e), 3.0)
			_warm(1.0)
		&"cooled":
			foley.play("sizzle", _thing(e), -6.0, _rng.randf_range(0.8, 1.15))
		&"hot":
			foley.play("sizzle", _at(e), 0.0, 0.8)


func _bake(e: Dictionary) -> void:
	match e["k"]:
		&"dough":
			var up: bool = float(e["by"]) > 0.0
			foley.play("dough", _thing(e), 2.0 if up else -2.0, 1.0 if up else 0.72)
		&"baking":
			foley.play("whoomp", _thing(e), -3.0, 1.1)
			_warm(0.5)
		&"baked":
			foley.play("loaf", _thing(e), 4.0)


## Two things that go up and down, and what happens when they do not.
func _puff(e: Dictionary) -> void:
	match e["k"]:
		&"pump":
			foley.play("pump_dry", _at(e), 2.0)
		&"ablaze":
			foley.play("whoomp", _middle(), 4.0, 0.9)
			foley.play("flames", _middle(), 1.0, 0.8)
			_warm(1.0)
		&"breath":
			foley.play("dragon_breath", _at(e), 4.0, _rng.randf_range(0.94, 1.05))
			_warm(1.0)
		&"sneeze":
			foley.play("dragon_sneeze", _at(e), 3.0)
			_warm(0.4)
		&"out_of_puff":
			foley.play("dragon_puff", _at(e), 3.0)


## What the fen thinks of it.
func _fen(e: Dictionary) -> void:
	match e["k"]:
		&"gas":
			foley.play("gas", _at(e), -3.0, _rng.randf_range(0.85, 1.1))
		&"whoomp":
			foley.play("whoomp", _at(e), lerpf(-3.0, 4.0, clampf(float(e["r"]) / 4.0, 0.0, 1.0)))
			_warm(0.9)
			_land()
		&"flood":
			foley.play("flood", _at(e), 3.0)
			_warm(1.0)
		&"vent":
			var plugged: bool = not bool(e.get("open", true))
			match e["s"]:
				&"hiss":
					foley.play("kettle", _at(e), -8.0 if plugged else -3.0)
				&"blow" when plugged:
					# It is not getting out, and says so.
					foley.play("metal_large", _at(e), -11.0, 0.8)
				&"blow":
					foley.play("geyser", _at(e), 1.0)
		&"duck":
			foley.play("turtle", _at(e), 2.0)
		&"step":
			if e["what"] == "sink":
				foley.play("going_under", _middle(), 2.0)
			elif e["what"] == "walk":
				_machines.walk(float(e["ticks"]) / Units.TICKS_PER_SECOND)
		&"foundered":
			foley.play("splash_big", _at(e), 0.0, 0.7)
			foley.play("going_under", _at(e), -2.0, 1.25)
			_warm(0.4)


func _middle() -> Vector3:
	var p: Vector2 = _stage.middle()
	return Vector3(p.x, p.y, 0.0)


func _actor(e: Dictionary) -> void:
	var a: ActorView = _stage.actors.get(int(e["id"]))
	if a == null:
		return
	if e["s"] == &"out":
		foley.play("fly", a.position, 0.0)
		foley.play("body" if a.kind == "royal" else "armour", a.position, 2.0)
		if a.kind == "royal" and not _over:
			band.sting("got", 0.0, 1.0)
			_warm(0.5)


func _at(e: Dictionary) -> Vector3:
	var p: Vector2 = e["p"]
	return Vector3(p.x, p.y, 0.0)


func _thing(e: Dictionary) -> Vector3:
	var n: Node3D = _stage.things.get(int(e["id"]))
	return n.position if n != null else _camera.global_position + Vector3(0, 0, -10)


func _warm(by: float) -> void:
	_heat = minf(_heat + by, 1.6)


## The first touch ends the held breath and lets the band in.
func _land() -> void:
	_held = 0.0
	if _flying:
		_flying = false
		band.mood = Band.Mood.MAYHEM


func _impact(e: Dictionary) -> void:
	var p: Vector3 = _at(e)
	var k: float = clampf(float(e["v"]) / 20.0, 0.1, 1.3)
	var g: float = lerpf(-14.0, 3.0, minf(k, 1.0))
	match str(e["on"]):
		"ground" when Data.look_id == "frost":
			foley.play("snow_large", p, g + 1.0)
			foley.play("stone_medium", p, g - 12.0, 0.7)
			_land()
			return
		"ground" when Data.look_id == "embers":
			# It is all cinders, and rings a little.
			foley.play("body", p, g - 2.0, 0.7)
			foley.play("rubble" if k > 0.5 else "stone_small", p, g - 7.0, 1.25)
			_land()
			return
		"ground" when Data.look_id == "fog":
			foley.play("body", p, g, 0.6)
			foley.play("bog", p, g - 5.0, 1.15)
			_land()
			return
		"ground":
			foley.play("body", p, g, 0.7)
			foley.play("stone_medium", p, g - 6.0, 0.75)
			_land()
			return
		"ground" when Data.look_id == "tempest":
			# Nothing up here but rock, and the rock is wet.
			foley.play("stone_large" if k > 0.5 else "stone_medium", p, g - 1.0, 0.9)
			foley.play("rubble", p, g - 6.0, 1.1)
			_land()
			return
		"card":
			foley.play("card", p, g + 5.0, 0.8)
			foley.play("shuffle", p, g + 1.0)
		"balloon":
			foley.play("awning", p, g + 1.0, 0.8)
		"wood", "drawbridge":
			foley.play("wood_large" if k > 0.4 else "wood_medium", p, g)
		"thatch":
			foley.play("thatch", p, g + 3.0)
			foley.play("wood_medium", p, g - 7.0)
		"iron":
			foley.play("metal_large", p, g)
		"ice", "glacier":
			foley.play("ice_large" if k > 0.4 else "ice_medium", p, g + 1.0)
		"snow", "packed":
			foley.play("snow_large" if k > 0.4 else "snow_hit", p, g + 2.0)
		"dough":
			foley.play("body", p, g, 0.55)
			foley.play("bog", p, g - 3.0, 0.8)
		"molten":
			foley.play("sizzle", p, g + 4.0, 0.8)
		_:
			foley.play("stone_large" if k > 0.4 else "stone_medium", p, g)
	_warm(0.55 * k)
	if k > 0.25:
		_land()


func _hit(e: Dictionary) -> void:
	var n: float = float(e["n"])
	var p: Vector3 = _at(e)
	var g: float = clampf(linear_to_db(n / 4200.0) * 0.55 - 3.0, -34.0, 0.0)
	var tag: String = str(e["tag"])
	if tag == "bell":
		foley.play("bell", p, clampf(g + 8.0, -14.0, 3.0))
		return
	if tag == "gong":
		foley.play("gong", p, clampf(g + 10.0, -12.0, 4.0))
		return
	if tag == "organ" and g > -20.0:
		foley.play("organ", p, clampf(g + 6.0, -12.0, 1.0))
	var size: String = "small" if n < 500.0 else ("medium" if n < 3200.0 else "large")
	match str(e["m"]):
		"wood":
			foley.play("wood_" + size, p, g)
		"thatch", "cloth":
			foley.play("thatch", p, g - 4.0)
		"card":
			foley.play("card", p, clampf(g + 5.0, -20.0, 2.0), _rng.randf_range(0.85, 1.15))
		"balloon":
			foley.play("awning", p, g - 6.0, 0.8)
		"iron":
			foley.play("metal_large" if n > 1800.0 else "metal_small", p, g)
		"glass", "clay":
			foley.play("crockery", p, g - 4.0)
		"ice", "glacier":
			foley.play("ice_" + size, p, g)
		"snow", "packed":
			foley.play("snow_large" if size == "large" else "snow_hit", p, g - 3.0)
		"dough":
			foley.play("body", p, g - 2.0, 0.6)
		"molten":
			foley.play("sizzle", p, g - 2.0, _rng.randf_range(0.8, 1.2))
		_:
			foley.play("stone_" + size, p, g)


func _broken(e: Dictionary) -> void:
	_touched = true
	var p: Vector3 = _at(e)
	var area: float = float(e["area"])
	var g: float = clampf(linear_to_db(area / 1.2) * 0.7, -16.0, 2.0)
	match str(e["m"]):
		"wood":
			foley.play("wood_break", p, g + 1.0)
			_timber += area
			if str(e["tag"]) in ["limb", "twig", "trunk"]:
				foley.play("leaves", p, g + 3.0)
		"card":
			foley.play("card", p, g + 4.0)
			foley.play("shuffle", p, g + 2.0)
		"balloon":
			foley.play("pop", p, 3.0)
		"thatch", "cloth":
			foley.play("thatch", p, g + 1.0)
			_timber += area * 0.6
		"iron":
			foley.play("metal_large", p, g)
		"glass", "clay":
			foley.play("crockery", p, g + 3.0)
		"ice", "glacier":
			foley.play("ice_break", p, g + 2.0)
			if str(e["tag"]) == "lake":
				foley.play("lake", p, g + 3.0)
		"snow", "packed":
			foley.play("snow_large", p, g)
		"dough":
			foley.play("bog", p, g, 0.7)
		"molten":
			foley.play("sizzle", p, g)
		_:
			foley.play("stone_break", p, g)
			_debris += area
	if str(e["tag"]) == "organ":
		foley.play("organ", p, 2.0, 0.8)
	if str(e["tag"]) == "bathtub":
		foley.play("splash_big", p, 2.0)
	_debris_at = _debris_at.lerp(p, 0.4) if _debris + _timber > area * 1.5 else p
	_warm(clampf(area * 0.09, 0.02, 0.2))


func _blast(e: Dictionary) -> void:
	var p: Vector3 = _at(e)
	foley.play("powder", p, 5.0)
	foley.play("far_boom", _engine(), 2.0, 1.0, 0.75)
	_debris += 6.0
	_debris_at = p
	_heat = 1.6
	_land()


# ------------------------------------------------------------------- frame ---
## The siege stops driving the frame when paused; the band plays on, next door.
func _process(delta: float) -> void:
	if get_tree().paused:
		show_frame(delta / maxf(Engine.time_scale, 0.01))


func show_frame(real: float) -> void:
	var slow: float = clampf(Engine.time_scale, 0.1, 1.0)
	foley.slur = lerpf(0.72, 1.0, slow) if slow < 0.99 else 1.0
	foley.show_frame(real)
	_tails(real)
	_music(real)
	_beds(real)
	_machines.show_frame(real)
	if _sky != null:
		_sky.show_frame(real, not get_tree().paused)
	band.show_frame(real)
	# Slow motion and held breath close the curtains on the treble.
	var open: float = 20500.0 if slow > 0.8 else 2600.0
	if _held > 0.0:
		open = 700.0
	if get_tree().paused:
		open = 900.0
	_low.cutoff_hz = lerpf(
		_low.cutoff_hz, open, 1.0 - exp(-real * (22.0 if open < _low.cutoff_hz else 9.0))
	)


## Once enough has given way, it keeps coming down for a while.
func _tails(real: float) -> void:
	_tail_wait -= real
	if _tail_wait <= 0.0:
		if _debris > 2.2:
			foley.play("rubble", _debris_at, clampf(_debris * 0.7 - 6.0, -5.0, 4.0))
			_debris = 0.0
			_tail_wait = 0.8
		if _timber > 2.4:
			foley.play("timber", _debris_at, clampf(_timber * 0.6 - 5.0, -5.0, 3.0))
			_timber = 0.0
			_tail_wait = 0.8
	_debris = maxf(0.0, _debris - real * 1.4)
	_timber = maxf(0.0, _timber - real * 1.4)
	# A castle that has been hit does not settle quietly.
	_creak_wait -= real * (1.0 + _heat * 5.0)
	if _creak_wait < 0.0:
		_creak_wait = _rng.randf_range(5.0, 12.0)
		if _heat > 0.06:
			foley.play("creak", _debris_at, -5.0, _rng.randf_range(0.8, 1.1))


func _music(real: float) -> void:
	_heat = maxf(0.0, _heat - real * (0.16 + _heat * 0.16))
	if band.mood == Band.Mood.MAYHEM and _heat < 0.12 and not _over:
		band.mood = Band.Mood.STROLL
	elif band.mood == Band.Mood.HUSH and not _flying and not _replaying:
		band.mood = Band.Mood.STROLL
	_speaking = maxf(0.0, _speaking - real)
	band.duck = -40.0 if _held > 0.0 else (-6.0 if _speaking > 0.0 else 0.0)
	_held = maxf(0.0, _held - real * 0.55)


func _beds(real: float) -> void:
	_ride(_air, -40.0 if _held > 0.0 else (-10.0 if _flying else 0.0), real, 40.0)
	_ride(_strain, lerpf(-34.0, 1.0, sqrt(_tension)) if _tension > 0.0 else -80.0, real, 220.0)
	_strain.pitch_scale = lerpf(0.8, 1.45, _tension * _tension)
	var p: Vector3 = _stage.threat_point()
	var up: bool = _flying and p != Vector3.INF and _held <= 0.0
	_ride(_wind, -7.0 if up else -80.0, real, 120.0)
	_wind.pitch_scale = (
		0.9 + 0.5 * clampf(_camera.position.distance_to(p) / -60.0 + 1.0, 0.0, 1.0) if up else 0.9
	)
	var n: int = _burning.size()
	_ride(_blaze, clampf(-14.0 + n * 2.6, -14.0, 1.0) if n > 0 else -80.0, real, 40.0)


func _ride(p: AudioStreamPlayer, to: float, real: float, speed: float) -> void:
	if to > -50.0 and p.volume_db < -50.0:
		p.volume_db = -50.0
	p.volume_db = move_toward(p.volume_db, to, speed * real)
