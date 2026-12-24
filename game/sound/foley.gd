# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Foley
extends Node3D
## Plays sound effects where they happen. Panning follows the camera; loudness
## is set here, because in this theatre the audience never sits far away.

const DIR: String = "res://art/audio/foley"
const POOL: int = 30
## Not more than this many of one sound within `CROWD` seconds.
const CROWD: float = 0.07

static var _bank: Dictionary[String, Array] = {}
static var _here: Foley = null

## Pitch and dullness of everything new: slow motion lowers both.
var slur: float = 1.0
var _pool: Array[AudioStreamPlayer3D] = []
var _rank: PackedFloat32Array = PackedFloat32Array()
var _flat: Array[AudioStreamPlayer] = []
var _flat_next: int = 0
var _last: Dictionary[String, int] = {}
var _when: Dictionary[String, float] = {}
var _clock: float = 0.0
var _late: Array[Dictionary] = []
var _on: bool = true
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Foley"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	_here = self
	_on = Mixer.audible()
	_rng.randomize()
	_scan()
	for i: int in POOL:
		var p := AudioStreamPlayer3D.new()
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.panning_strength = 0.75
		p.bus = &"SFX"
		add_child(p)
		_pool.append(p)
		_rank.append(0.0)
	for i: int in 4:
		var p := AudioStreamPlayer.new()
		p.bus = &"UI"
		add_child(p)
		_flat.append(p)


func _exit_tree() -> void:
	if _here == self:
		_here = null


static func _scan() -> void:
	if not _bank.is_empty():
		return
	var d := DirAccess.open(DIR)
	if d == null:
		return
	for f: String in d.get_files():
		# Exported games list what was imported, not the files themselves.
		var file: String = f.trim_suffix(".import").trim_suffix(".remap")
		if not file.ends_with(".ogg"):
			continue
		var stem: String = file.get_basename()
		var tail: String = stem.get_slice("_", stem.get_slice_count("_") - 1)
		var key: String = stem.trim_suffix("_" + tail) if tail.is_valid_int() else stem
		if not _bank.has(key):
			_bank[key] = []
		var path: String = DIR.path_join(file)
		if not _bank[key].has(path):
			_bank[key].append(path)


static func has(what: String) -> bool:
	_scan()
	return _bank.has(what)


static func stream(what: String, i: int = 0) -> AudioStream:
	_scan()
	var all: Array = _bank.get(what, [])
	return load(all[i % all.size()]) if not all.is_empty() else null


## A looping player the caller mixes itself.
func bed(what: String, bus: StringName = &"SFX") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStream = stream(what)
	if s is AudioStreamOggVorbis:
		(s as AudioStreamOggVorbis).loop = true
	p.stream = s
	p.bus = bus
	p.volume_db = -80.0
	add_child(p)
	if _on and s != null:
		p.play()
	return p


## Buttons, cards and seals. Works from anywhere in the interface.
static func tap(what: String, gain: float = 0.0) -> void:
	if _here != null:
		_here._tap(what, gain)


func _tap(what: String, gain: float) -> void:
	var s: AudioStream = _choose(what)
	if s == null or not _on:
		return
	var p: AudioStreamPlayer = _flat[_flat_next]
	_flat_next = (_flat_next + 1) % _flat.size()
	p.stream = s
	p.volume_db = gain
	p.pitch_scale = _rng.randf_range(0.97, 1.03)
	p.play()


func play(
	what: String, at: Vector3, gain: float = 0.0, pitch: float = 1.0, wait: float = 0.0
) -> void:
	if wait > 0.0:
		_late.append({"what": what, "at": at, "gain": gain, "pitch": pitch, "wait": wait})
		return
	if gain < -34.0 or _clock - _when.get(what, -1.0) < CROWD:
		return
	var s: AudioStream = _choose(what)
	if s == null or not _on:
		return
	_when[what] = _clock
	var k: int = _free(gain)
	if k < 0:
		return
	var p: AudioStreamPlayer3D = _pool[k]
	_rank[k] = gain
	p.stream = s
	p.position = at
	p.volume_db = gain + _rng.randf_range(-1.2, 0.8)
	p.pitch_scale = pitch * slur * _rng.randf_range(0.94, 1.06)
	p.play()


## A free player, or the quietest one if this sound matters more.
func _free(gain: float) -> int:
	var worst: int = -1
	for i: int in _pool.size():
		if not _pool[i].playing:
			return i
		var left: float = _rank[i] - _pool[i].get_playback_position() * 7.0
		if worst < 0 or left < _rank[worst] - _pool[worst].get_playback_position() * 7.0:
			worst = i
	return worst if _rank[worst] - _pool[worst].get_playback_position() * 7.0 < gain else -1


func _choose(what: String) -> AudioStream:
	var all: Array = _bank.get(what, [])
	if all.is_empty():
		return null
	var i: int = _rng.randi() % all.size()
	if all.size() > 1 and i == _last.get(what, -1):
		i = (i + 1) % all.size()
	_last[what] = i
	return load(all[i])


## Lets what is ringing die away quickly: the breath before a hit.
func hush(gain: float) -> void:
	for i: int in _pool.size():
		if _pool[i].playing:
			_pool[i].volume_db += gain


func show_frame(real: float) -> void:
	_clock += real
	for i: int in range(_late.size() - 1, -1, -1):
		var l: Dictionary = _late[i]
		l["wait"] -= real
		if l["wait"] <= 0.0:
			_late.remove_at(i)
			play(l["what"], l["at"], l["gain"], l["pitch"])
