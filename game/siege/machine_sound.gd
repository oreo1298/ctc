# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name MachineSound
extends RefCounted
## The things in a castle that move by themselves: casks that roll, sails that
## turn, a beam that tips, and masons who have not been told to stop. All of it
## is heard from what the stage shows, so slow motion and replays need nothing.

const MOVERS: Array[String] = [
	"cask_end",
	"sails",
	"scale_beam",
	"sand",
	"snow",
	"snow_belly",
	"snow_chest",
	"snow_head",
	"runners"
]
const SNOWBALLS: Array[String] = ["snow_belly", "snow_chest", "snow_head"]

var _stage: Stage
var _foley: Foley
var _roll: AudioStreamPlayer
var _sails: AudioStreamPlayer
var _sand: AudioStreamPlayer
var _glare: AudioStreamPlayer
var _gust: AudioStreamPlayer
var _snow: AudioStreamPlayer
var _sledge: AudioStreamPlayer
var _snore: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _rush: float = 0.0
var _run: float = 0.0
var _hers: float = 0.0
var _hers_all: float = 1.0
var _hers_tooth: int = 0
var _drip_wait: float = 0.0
## Seconds of walking a certain island still has to do, and until its next foot.
var _walk: float = 0.0
var _foot: float = 0.0
var _slide: float = 0.0
var _was: Dictionary[int, Vector3] = {}
var _speed: float = 0.0
var _turn: float = 0.0
var _beam_wait: float = 0.0
var _tap_wait: float = 1.0
## Seconds until the pump, the bellows and the hammer's winch next say so.
var _pump_wait: float = 0.3
var _heave: float = 0.5
var _cog: float = 0.0
var _hammer_y: float = INF
var _rng := RandomNumberGenerator.new()


func _init(stage: Stage, foley: Foley) -> void:
	_stage = stage
	_foley = foley
	_rng.randomize()
	var parts: Array[String] = []
	for p: Dictionary in stage.castle.parts:
		parts.append(str(p.get("tag", "")) + " " + str(p.get("style", "")))
	# A loop costs a voice, so only castles that need it get one.
	if parts.any(func(s: String) -> bool: return s.begins_with("cask ")):
		_roll = foley.bed("rolling")
	if parts.any(func(s: String) -> bool: return s.ends_with(" sails")):
		_sails = foley.bed("sails")
	if parts.any(func(s: String) -> bool: return s.ends_with(" sand")):
		_sand = foley.bed("sand")
	if parts.any(func(s: String) -> bool: return s.begins_with("mirror ")):
		_glare = foley.bed("glare")
	if parts.any(
		func(s: String) -> bool: return s.begins_with("cornice ") or s.begins_with("snowball ")
	):
		_snow = foley.bed("avalanche")
	if parts.any(func(s: String) -> bool: return s.begins_with("sledge ")):
		_sledge = foley.bed("sledge")
	if stage.castle.winter.has("bear"):
		_snore = foley.bed("bear_snore")
	if stage.castle.cinder.has("magnet"):
		_hum = foley.bed("lodestone")
	if stage.castle.has_gusts():
		_gust = foley.bed("gust")


func show_frame(real: float) -> void:
	# Seconds on stage, which slow motion stretches.
	var dt: float = real * clampf(Engine.time_scale, 0.05, 1.0)
	if dt < 0.0005 or _stage.get_tree().paused:
		for p: AudioStreamPlayer in [_roll, _sand, _glare, _gust, _snow, _sledge, _snore, _hum]:
			_ride(p, -80.0, real)
		return
	var rolling: float = 0.0
	var turning: float = 0.0
	var sliding: float = 0.0
	var rushing: float = 0.0
	var running: float = 0.0
	var wet: Array[Vector3] = []
	for id: int in _stage.things:
		var v := _stage.things[id] as PartView
		if v != null and v.melting():
			wet.append(v.position)
		if v == null or not v.style in MOVERS:
			continue
		var now := Vector3(v.position.x, v.position.y, v.rotation.z)
		var before: Vector3 = _was.get(id, now)
		_was[id] = now
		var spin: float = absf(angle_difference(before.z, now.z)) / dt
		if v.style == "sails" and v.generation == 0:
			turning = spin
		elif v.style == "sand":
			sliding += minf(Vector2(now.x - before.x, now.y - before.y).length() / dt, 6.0)
		elif v.style == "snow":
			rushing += minf(Vector2(now.x - before.x, now.y - before.y).length() / dt, 9.0)
		elif v.style in SNOWBALLS:
			var pace: float = Vector2(now.x - before.x, now.y - before.y).length() / dt
			rushing += minf(pace, 14.0) * (4.0 if v.generation == 0 else 1.0)
		elif v.style == "runners":
			running += minf(Vector2(now.x - before.x, now.y - before.y).length() / dt, 14.0)
		elif v.style == "cask_end" and v.generation == 0:
			rolling += minf(Vector2(now.x - before.x, now.y - before.y).length() / dt, 14.0)
		elif v.style == "scale_beam" and spin > 0.22 and _beam_wait <= 0.0:
			_beam_wait = _rng.randf_range(1.1, 2.0)
			_foley.play("scales", v.position, clampf(linear_to_db(spin) - 1.0, -14.0, 1.0))
	_beam_wait -= dt
	_speed = lerpf(_speed, rolling, 1.0 - exp(-dt * 9.0))
	_ride(_roll, clampf(linear_to_db(_speed / 16.0), -30.0, 3.0) if _speed > 0.6 else -80.0, real)
	if _roll != null:
		_roll.pitch_scale = clampf(0.75 + _speed * 0.012, 0.75, 1.25) * _foley.slur
	_turn = lerpf(_turn, turning, 1.0 - exp(-dt * 3.0))
	_ride(_sails, lerpf(-34.0, -9.0, clampf(_turn, 0.0, 1.0)) if _turn > 0.05 else -80.0, real)
	if _sails != null:
		_sails.pitch_scale = clampf(0.55 + _turn * 0.6, 0.55, 1.6) * _foley.slur
	_desert(dt, real, sliding)
	_north(dt, real, rushing, running)
	_drips(dt, wet)
	_feet(dt)
	_works(dt, real)
	_masons(dt)


## Her windlass, from over there: it takes `seconds`, and she is not rushing.
func wind_hers(seconds: float) -> void:
	_hers = seconds
	_hers_all = maxf(seconds, 0.1)
	_hers_tooth = 0


## An island is going for a cabbage.
func walk(seconds: float) -> void:
	_walk = seconds
	_foot = 0.15


func _feet(dt: float) -> void:
	if _walk <= 0.0 or _stage.turtle == null or not is_instance_valid(_stage.turtle):
		return
	_walk -= dt
	_foot -= dt
	if _foot <= 0.0:
		_foot = 0.62
		_foley.play("paddle", _stage.turtle.global_position, 1.0, _rng.randf_range(0.9, 1.05))


## Whatever is running in the slag country, which is all of it, all night.
func _works(dt: float, real: float) -> void:
	var rules: Dictionary = _stage.castle.cinder
	if rules.is_empty():
		return
	var state: Dictionary = _stage.works_state()
	_ride(_hum, -5.0 if bool(state["pulling"]) else -80.0, real)
	if bool(state["pumping"]):
		_pump_wait -= dt
		if _pump_wait <= 0.0:
			_pump_wait = 0.72
			_foley.play("pump", state["pump_at"], -4.0, _rng.randf_range(0.95, 1.05))
	if bool(state["breathing"]):
		_heave -= dt
		if _heave <= 0.0:
			_heave = 1.85
			_foley.play("bellows", state["bellows_at"], -1.0, _rng.randf_range(0.94, 1.04))
	if rules.has("hammer"):
		var y: float = float(state["hammer_y"])
		_cog -= dt
		if y > _hammer_y + 0.0005 and _cog <= 0.0:
			_cog = 0.21
			_foley.play("ratchet", state["hammer_at"], -9.0, 0.62)
		_hammer_y = y


## Snow on its way down, a house on its way south, and the lodger.
func _north(dt: float, real: float, rushing: float, running: float) -> void:
	_rush = lerpf(_rush, rushing, 1.0 - exp(-dt * (8.0 if rushing > _rush else 2.5)))
	_ride(_snow, clampf(linear_to_db(_rush / 60.0), -30.0, 5.0) if _rush > 1.5 else -80.0, real)
	if _snow != null:
		_snow.pitch_scale = clampf(1.15 - _rush * 0.0015, 0.8, 1.15) * _foley.slur
	_run = lerpf(_run, running, 1.0 - exp(-dt * 8.0))
	_ride(_sledge, clampf(linear_to_db(_run / 6.0), -30.0, 4.0) if _run > 0.4 else -80.0, real)
	if _sledge != null:
		_sledge.pitch_scale = clampf(0.75 + _run * 0.05, 0.75, 1.3) * _foley.slur
	var napping: bool = _stage.bear != null and _stage.bear.state == &"asleep"
	_ride(_snore, -4.0 if napping else -80.0, real)
	if _hers > 0.0:
		_hers -= dt
		var tooth: int = int((1.0 - _hers / _hers_all) * 11.0)
		if tooth != _hers_tooth:
			_hers_tooth = tooth
			var from: Vector2 = Units.vec2(_stage.castle.winter["reply"]["from"])
			_foley.play("ratchet", Vector3(from.x, from.y, 0.0), -5.0, 0.72 + 0.02 * tooth)


## Every wet block drips in its own time.
func _drips(dt: float, wet: Array[Vector3]) -> void:
	_drip_wait -= dt
	if wet.is_empty() or _drip_wait > 0.0:
		return
	_drip_wait = _rng.randf_range(0.1, 0.5) / sqrt(float(wet.size()))
	_foley.play("drip", wet[_rng.randi() % wet.size()], 4.0, _rng.randf_range(0.8, 1.3))


## Sand on the move, sunlight on the loose, and the wind when it is its turn.
func _desert(dt: float, real: float, sliding: float) -> void:
	_slide = lerpf(_slide, sliding, 1.0 - exp(-dt * 7.0))
	_ride(_sand, clampf(linear_to_db(_slide / 40.0), -30.0, 3.0) if _slide > 1.2 else -80.0, real)
	if _sand != null:
		_sand.pitch_scale = clampf(0.8 + _slide * 0.004, 0.8, 1.2) * _foley.slur
	_ride(_glare, -9.0 if _stage.shining() else -80.0, real)
	if _gust != null:
		var k: float = _stage.castle.gust_at(_stage.cursor)
		_ride(_gust, lerpf(-34.0, -4.0, sqrt(k)) if k > 0.01 else -80.0, real)
		_gust.pitch_scale = lerpf(0.8, 1.1, k) * _foley.slur


func _masons(dt: float) -> void:
	_tap_wait -= dt
	if _tap_wait > 0.0:
		return
	_tap_wait = _rng.randf_range(1.6, 3.4)
	var busy: Array[Vector3] = []
	for id: int in _stage.actors:
		var a: ActorView = _stage.actors[id]
		if a.role == "build" and not a.out:
			busy.append(a.position)
	if not busy.is_empty():
		_foley.play("mason", busy[_rng.randi() % busy.size()], -7.0)


func _ride(p: AudioStreamPlayer, to: float, real: float) -> void:
	if p == null:
		return
	if to > -50.0 and p.volume_db < -50.0:
		p.volume_db = -50.0
	p.volume_db = move_toward(p.volume_db, to, 120.0 * real)
