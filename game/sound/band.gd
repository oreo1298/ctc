# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Band
extends Node
## The King's band. Five stems run in step for ever and are only ever faded, so
## the music can turn on a sixpence without missing a beat.

enum Mood { SILENT, STROLL, SWING, HUSH, MAYHEM, PARADE }

const STEMS: Array[String] = ["stroll", "tune", "drive", "pomp", "hush"]
const OFF: float = -60.0
## Gain per stem, in the order above.
const MIX: Dictionary[int, Array] = {
	Mood.SILENT: [OFF, OFF, OFF, OFF, OFF],
	Mood.STROLL: [0.0, 0.0, OFF, OFF, OFF],
	Mood.SWING: [-10.0, OFF, -3.0, OFF, OFF],
	Mood.HUSH: [OFF, OFF, OFF, OFF, 0.0],
	Mood.MAYHEM: [-6.0, OFF, 0.0, 0.0, OFF],
	Mood.PARADE: [-3.0, -3.0, -8.0, -4.0, OFF],
}
## Decibels per second, in and out.
const RISE: Dictionary[int, float] = {
	Mood.SILENT: 60.0,
	Mood.STROLL: 26.0,
	Mood.SWING: 60.0,
	Mood.HUSH: 160.0,
	Mood.MAYHEM: 700.0,
	Mood.PARADE: 60.0
}
const FALL: Dictionary[int, float] = {
	Mood.SILENT: 90.0,
	Mood.STROLL: 24.0,
	Mood.SWING: 50.0,
	Mood.HUSH: 240.0,
	Mood.MAYHEM: 90.0,
	Mood.PARADE: 40.0
}

var mood: Mood = Mood.SILENT
## 0..1: how far the drive has built during a swing.
var build: float = 0.0
## Extra gain while somebody speaks or the game holds its breath.
var duck: float = 0.0
var _gains: PackedFloat32Array = [OFF, OFF, OFF, OFF, OFF]
var _duck: float = 0.0
var _player: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var _sting_left: float = 0.0
var _delay: float = -1.0
var _on: bool = true


func _init() -> void:
	name = "Band"
	process_mode = Node.PROCESS_MODE_ALWAYS


func setup(tune_book: String) -> void:
	_on = Mixer.audible()
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = STEMS.size()
	for i: int in STEMS.size():
		var s := (
			load("res://art/audio/music/%s/%s.ogg" % [tune_book, STEMS[i]]) as AudioStreamOggVorbis
		)
		s.loop = true
		_sync.set_sync_stream(i, s)
		_sync.set_sync_stream_volume(i, OFF)
	_player = AudioStreamPlayer.new()
	_player.stream = _sync
	_player.bus = &"Music"
	add_child(_player)
	_sting = AudioStreamPlayer.new()
	_sting.bus = &"Music"
	add_child(_sting)


## Curtain up: a flourish, and the band comes in on its last note.
func overture() -> void:
	sting("open", 0.0, 0.0)
	_delay = 1.071
	mood = Mood.STROLL
	for i: int in STEMS.size():
		_gains[i] = MIX[mood][i]
		_sync.set_sync_stream_volume(i, _gains[i])


func start() -> void:
	mood = Mood.STROLL
	_delay = 0.0


## A phrase over the top; the band makes room for `room` seconds.
func sting(what: String, gain: float = 0.0, room: float = 1.2) -> void:
	if not _on:
		return
	_sting.stream = load("res://art/audio/music/stings/%s.ogg" % what)
	_sting.volume_db = gain
	_sting.play()
	_sting_left = room


func show_frame(real: float) -> void:
	if _delay >= 0.0:
		_delay -= real
		if _delay < 0.0 and _on:
			_player.play()
	_sting_left = maxf(0.0, _sting_left - real)
	var want: Array = MIX[mood]
	for i: int in STEMS.size():
		var g: float = want[i]
		if mood == Mood.SWING and STEMS[i] == "drive":
			g = lerpf(-26.0, 1.0, build)
		var speed: float = RISE[mood] if g > _gains[i] else FALL[mood]
		# Quiet stems jump straight to where they can be heard.
		if g > -40.0 and _gains[i] < -40.0:
			_gains[i] = -40.0
		_gains[i] = move_toward(_gains[i], g, speed * real)
		_sync.set_sync_stream_volume(i, _gains[i])
	var low: float = minf(duck, -7.0 if _sting_left > 0.0 else 0.0)
	_duck = move_toward(_duck, low, (90.0 if low < _duck else 14.0) * real)
	_player.volume_db = _duck
