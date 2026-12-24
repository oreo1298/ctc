# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SiegeTalk
extends Node
## Decides who gets to speak: one voice at a time, the most interesting
## first, and nobody repeats themselves straight away.

var _castle: CastleData
var _stage: Stage
var _camera: StageCamera
var _hud: SiegeHud
var _sound: SiegeSound
var _speaker: Node3D = null
var _rank: int = 0
var _quiet_for: float = 0.0
var _last: Dictionary = {}
var _skip: bool = false
var _rng := RandomNumberGenerator.new()


func setup(castle: CastleData, stage: Stage, camera: StageCamera, hud: SiegeHud, sound: SiegeSound) -> void:
	_castle = castle
	_stage = stage
	_camera = camera
	_hud = hud
	_sound = sound
	_rng.randomize()
	stage.said.connect(say)


func say(who: StringName, line: StringName, from: Node3D) -> void:
	var d: Dictionary = Data.lines
	var mine: Dictionary = (d["lines"] as Dictionary).get(str(who), {})
	var choices: Array = mine.get(str(line), [])
	if choices.is_empty() or from == null:
		return
	var rank: int = int((d["rank"] as Dictionary).get(str(line), 1))
	if _hud.bubble.speaking and rank <= _rank or rank < 5 and _quiet_for > 0.0:
		return
	if _rng.randf() > float((d["chance"] as Dictionary).get(str(line), 1.0)):
		return
	var key: String = "%s/%s" % [who, line]
	var i: int = _rng.randi() % choices.size()
	if choices.size() > 1 and _last.get(key, -1) == i:
		i = (i + 1) % choices.size()
	_last[key] = i
	_rank = rank
	_utter(who, str(choices[i]), from, line)


func _utter(who: StringName, words: String, from: Node3D, line: StringName = &"") -> void:
	var sp: Dictionary = (Data.lines["speakers"] as Dictionary).get(str(who), {})
	var name_: String = str(sp.get("name", ""))
	var a := from as ActorView
	if a != null and a.actor_name != "":
		name_ = a.actor_name
	var text: String = tr(words)
	var secs: float = _sound.voice(who, text, line, from)
	_speaker = from
	_quiet_for = secs + 2.2
	_hud.bubble.speak(tr(name_), text, secs)
	if a != null and a.puppet != null:
		a.puppet.talk(secs)
	elif from is Puppet:
		(from as Puppet).talk(secs)


## The King explains why we are here. A tap moves things along.
func grievance(lines: PackedStringArray) -> void:
	var king: Puppet = _stage.camp.king
	await _wait(0.7)
	for l: String in lines:
		_skip = false
		_utter(&"king", l, king)
		_stage.camp.rant()
		_hud.bubble.step(0.0)
		while _hud.bubble.speaking and not _skip:
			await get_tree().process_frame
			if not is_inside_tree():
				return
		_hud.bubble.hush()
		await _wait(0.12)


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func skip() -> void:
	if not _hud.bubble.finish_typing():
		_skip = true


func show_frame(dt: float) -> void:
	_quiet_for = maxf(0.0, _quiet_for - dt)
	if not is_instance_valid(_speaker) or not _speaker.is_inside_tree():
		_hud.bubble.hush()
		return
	var p: Vector3 = Stage.mouth_of(_speaker)
	if not _camera.is_position_behind(p):
		_hud.bubble.target = _camera.unproject_position(p)
