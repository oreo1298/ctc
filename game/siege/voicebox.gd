# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Voicebox
extends AudioStreamPlayer3D
## Everybody's voice, one at a time. Recordings are filed under the speaker
## and the English line.

const FILES: String = "res://art/audio/voices/%s_%s.ogg"


func _init() -> void:
	attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	panning_strength = 0.6
	bus = &"Voice"


## Returns how long it takes to say.
func say(who: StringName, words: String, at: Vector3) -> float:
	var path: String = FILES % [who, words.md5_text().left(10)]
	if not ResourceLoader.exists(path):
		return clampf(words.length() / 17.0, 0.5, 4.0)
	var s := load(path) as AudioStream
	if Mixer.audible():
		position = at
		stream = s
		play()
	return s.get_length()
