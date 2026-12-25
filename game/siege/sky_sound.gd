# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SkySound
extends RefCounted
## What it sounds like up there: the thunder, the clock, the post, the lodger
## on the roof, and Mother's bell. Everything is heard from what the stage
## shows, so slow motion, pauses and replays need nothing.

var _stage: Stage
var _foley: Foley
var _pipe: AudioStreamPlayer
var _lamps: AudioStreamPlayer
## Shots on their way to somebody's desk, by id.
var _posted: Dictionary[int, bool] = {}
## Which side of the case the pendulum was on.
var _side: float = 0.0
var _tick: bool = false
var _rng := RandomNumberGenerator.new()


func _init(stage: Stage, foley: Foley) -> void:
	_stage = stage
	_foley = foley
	_rng.randomize()
	var rules: Dictionary = stage.castle.heights
	if rules.has("post"):
		_pipe = foley.bed("post")
	if rules.has("ceiling"):
		_lamps = foley.bed("burner")


## Plays `e`, and says how much of an occasion it was.
func hear(e: Dictionary) -> float:
	match e["k"]:
		&"crackle":
			_foley.play("static", _at(e), 0.0 if bool(e["safe"]) else 4.0, _pitch(0.1))
		&"brewing":
			_foley.play("brewing", _middle(), 2.0)
		&"strike":
			var safe: bool = bool(e["safe"])
			_foley.play("thunder", _at(e), 0.0 if safe else 3.0, _pitch(0.06), 0.03)
			if safe:
				_foley.play("earthed", _at(e), 3.0, 1.0, 0.12)
				return 0.25
			_foley.play("timber", _at(e), 0.0, 1.0, 0.25)
			return 1.2
		&"post":
			return _post(e)
		&"clock":
			return _clock(e)
		&"door":
			_foley.play("doors", _thing(e), -3.0 if bool(e["open"]) else 0.0, _pitch(0.12))
		&"up":
			_foley.play("dinner_bell", _mother(), 0.0)
			_foley.play("get_up", _at(e), 2.0, _pitch(0.08), 0.45)
		&"no_room":
			_foley.play("dinner_bell", _mother(), 2.0, 0.84)
		_:
			return _bird(e)
	return 0.0


## The post is a very good post. It is only that everybody can hear it.
func _post(e: Dictionary) -> float:
	var id: int = int(e["id"])
	match e["s"]:
		&"in":
			_posted[id] = true
			_foley.play("post_in", _at(e), 3.0)
			return 0.2
		&"lost":
			_posted.erase(id)
			_foley.play("post_in", _at(e), 2.0, 0.7)
			_foley.play("metal_large", _at(e), 0.0, 0.9)
			return 0.6
	_posted.erase(id)
	_foley.play("post_out", _at(e), 3.0)
	return 0.5


func _clock(e: Dictionary) -> float:
	match e["s"]:
		&"whirr":
			_foley.play("whirr", _middle(), 0.0)
		&"strike":
			_foley.play("strike", _middle(), 0.0)
			_foley.play("cuckoo", _middle() + Vector3(0, 3, 0), 1.0, _pitch(0.03), 1.25)
			_foley.play("cuckoo", _middle() + Vector3(0, 3, 0), 0.0, _pitch(0.03), 3.1)
		&"stopped":
			_foley.play("run_down", _middle(), 4.0)
			_foley.play("cuckoo", _middle() + Vector3(0, 3, 0), -5.0, 0.62, 2.6)
			return 0.8
	return 0.0


func _bird(e: Dictionary) -> float:
	match e["k"]:
		&"snatch":
			_foley.play("wings", _at(e), 3.0, _pitch(0.06))
			_foley.play("clatter", _at(e), 1.0, 1.0, 0.7)
			return 0.3
		&"laid":
			_foley.play("nest", _at(e), 1.0)
			_foley.play("clatter", _at(e), 0.0, _pitch(0.05), 0.5)
		&"creak":
			var k: float = clampf(float(e["share"]), 0.0, 1.0)
			_foley.play("creak", _at(e), lerpf(-7.0, 3.0, k), lerpf(1.0, 0.7, k))
			if k > 0.6:
				_foley.play("nest", _at(e), -6.0, 0.85, 0.2)
		&"gave":
			_foley.play("timber", _at(e), 3.0, 0.85)
			return 1.0
		&"flown":
			_foley.play("flown", _at(e), 3.0)
			return 0.4
	return 0.0


## Somebody else has disposed of it.
func forget(id: int) -> void:
	_posted.erase(id)


func show_frame(real: float, moving: bool) -> void:
	_ride(_pipe, 0.0 if moving and not _posted.is_empty() else -80.0, real, 260.0)
	if _pipe != null:
		_pipe.pitch_scale = _foley.slur
	if not _stage.castle.heights.has("clock") and _lamps == null:
		return
	var up: int = 0
	for id: int in _stage.things:
		var v := _stage.things[id] as PartView
		if v == null or v.generation > 0:
			continue
		if v.style == "balloon":
			up += 1
		elif v.style == "pendulum":
			_beat(v)
	_ride(_lamps, -16.0 + 1.6 * minf(up, 5.0) if moving and up > 0 else -80.0, real, 90.0)


## Once each way through the middle, for as long as it goes on doing it.
func _beat(bob: PartView) -> void:
	var a: float = wrapf(bob.rotation.z, -PI, PI)
	if absf(a) < 0.02:
		return
	var side: float = signf(a)
	if _side != 0.0 and side != _side and absf(a) < 0.6:
		_tick = not _tick
		_foley.play("tock", bob.position, -6.0, 1.0 if _tick else 0.9)
	_side = side


func _mother() -> Vector3:
	for id: int in _stage.actors:
		var a: ActorView = _stage.actors[id]
		if a.look == "mother":
			return a.position
	return _middle()


func _middle() -> Vector3:
	var p: Vector2 = _stage.middle()
	return Vector3(p.x, p.y, 0.0)


func _at(e: Dictionary) -> Vector3:
	var p: Vector2 = e["p"]
	return Vector3(p.x, p.y, 0.0)


func _thing(e: Dictionary) -> Vector3:
	var n: Node3D = _stage.things.get(int(e["id"]))
	return n.position if n != null else _middle()


func _pitch(by: float) -> float:
	return _rng.randf_range(1.0 - by, 1.0 + by)


func _ride(p: AudioStreamPlayer, to: float, real: float, speed: float) -> void:
	if p == null:
		return
	if to > -50.0 and p.volume_db < -50.0:
		p.volume_db = -50.0
	p.volume_db = move_toward(p.volume_db, to, speed * real)
