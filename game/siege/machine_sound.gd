# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name MachineSound
extends RefCounted
## The things in a castle that move by themselves: casks that roll, sails that
## turn, a beam that tips, and masons who have not been told to stop. All of it
## is heard from what the stage shows, so slow motion and replays need nothing.

var _stage: Stage
var _foley: Foley
var _roll: AudioStreamPlayer
var _sails: AudioStreamPlayer
var _sand: AudioStreamPlayer
var _glare: AudioStreamPlayer
var _gust: AudioStreamPlayer
var _slide: float = 0.0
var _was: Dictionary[int, Vector3] = {}
var _speed: float = 0.0
var _turn: float = 0.0
var _beam_wait: float = 0.0
var _tap_wait: float = 1.0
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
	if stage.castle.has_gusts():
		_gust = foley.bed("gust")


func show_frame(real: float) -> void:
	# Seconds on stage, which slow motion stretches.
	var dt: float = real * clampf(Engine.time_scale, 0.05, 1.0)
	if dt < 0.0005 or _stage.get_tree().paused:
		for p: AudioStreamPlayer in [_roll, _sand, _glare, _gust]:
			_ride(p, -80.0, real)
		return
	var rolling: float = 0.0
	var turning: float = 0.0
	var sliding: float = 0.0
	for id: int in _stage.things:
		var v := _stage.things[id] as PartView
		if v == null or not v.style in ["cask_end", "sails", "scale_beam", "sand"]:
			continue
		var now := Vector3(v.position.x, v.position.y, v.rotation.z)
		var before: Vector3 = _was.get(id, now)
		_was[id] = now
		var spin: float = absf(angle_difference(before.z, now.z)) / dt
		if v.style == "sails" and v.generation == 0:
			turning = spin
		elif v.style == "sand":
			sliding += minf(Vector2(now.x - before.x, now.y - before.y).length() / dt, 6.0)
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
	_masons(dt)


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
