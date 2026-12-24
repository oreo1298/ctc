# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Mixer
extends Object
## The bus layout of the 2.0 game: Master with a limiter; SFX, Voice, UI, Music
## and Air. Music steps back by itself when something loud happens.

static var _filter: AudioEffectLowPassFilter = null


## False when nobody could hear it: headless runs and machines without sound.
static func audible() -> bool:
	return AudioServer.get_driver_name() != "Dummy" or OS.has_feature("movie")


static func build() -> void:
	for bus: String in ["SFX", "Music", "UI", "Voice", "Air"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			var i: int = AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, &"Master")
	AudioServer.set_bus_send(AudioServer.get_bus_index(&"Air"), &"Music")
	if AudioServer.get_bus_effect_count(0) == 0:
		var wall := AudioEffectHardLimiter.new()
		wall.ceiling_db = -0.8
		wall.pre_gain_db = 2.0
		wall.release = 0.18
		AudioServer.add_bus_effect(0, wall)
	var m: int = AudioServer.get_bus_index(&"Music")
	if AudioServer.get_bus_effect_count(m) == 0:
		_filter = AudioEffectLowPassFilter.new()
		_filter.cutoff_hz = 20500.0
		AudioServer.add_bus_effect(m, _filter)
		var duck := AudioEffectCompressor.new()
		duck.sidechain = &"SFX"
		duck.threshold = -20.0
		duck.ratio = 3.0
		duck.attack_us = 1500.0
		duck.release_ms = 320.0
		AudioServer.add_bus_effect(m, duck)


static func low_pass() -> AudioEffectLowPassFilter:
	build()
	return _filter


static func clear() -> void:
	if _filter != null:
		_filter.cutoff_hz = 20500.0


static func volumes() -> void:
	var v: Dictionary[StringName, float] = {
		&"Master": Settings.master_volume,
		&"SFX": Settings.sfx_volume,
		&"UI": Settings.sfx_volume,
		&"Voice": Settings.voice_volume,
		&"Music": Settings.music_volume,
	}
	for bus: StringName in v:
		AudioServer.set_bus_volume_db(
			AudioServer.get_bus_index(bus), linear_to_db(maxf(v[bus], 0.0001))
		)
