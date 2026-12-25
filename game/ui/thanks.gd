# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Thanks
extends VBoxContainer
## Who made what the game is made of. The whole list, with every source, is in
## CREDITS.md; whoever is named here has to be named there as well, and the
## licences of the voices ask for it to be seen by players.

const VOICES: PackedStringArray = [
	(
		"Cori Samuel: Hi-Fi Multi-Speaker English TTS Dataset, by E. Bakhturina, V. Lavrukhin, "
		+ "B. Ginsburg and Y. Zhang (CC BY 4.0)"
	),
	(
		"Alba speech corpus, by Cassia Valentini-Botinhao and Junichi Yamagishi, "
		+ "University of Edinburgh (CC BY 4.0)"
	),
	(
		"Crowdsourced UK and Ireland English Dialect speech data set, by I. Demirsahin, "
		+ "O. Kjartansson, A. Gutkin and C. Rivera (CC BY-SA 4.0)"
	),
	"John, Bryce and Norman, readers of LibriVox",
	"Piper, by the Rhasspy project",
]


func _ready() -> void:
	add_theme_constant_override("separation", 6)
	_say(
		tr("The game"),
		(
			"Siegefall contributors. "
			+ tr("It is free, and yours to copy and to change.")
			+ " (MIT, CC BY-SA 4.0)"
		)
	)
	_say(
		tr("The voices"),
		tr("They were given other words, and said nothing of the kind.") + "\n" + "\n".join(VOICES)
	)
	_say(
		tr("Bodies and movements"),
		"Blender Studio (Dan Ulrich), Mesh2Motion (Scott Petrovic and contributors)"
	)
	_say(
		tr("Stone, wood, mud and skies"),
		(
			"Poly Haven: Dimitrios Savva, Rico Cilliers, Rob Tuytel, Charlotte Baglioni, "
			+ "Jarod Guest, Sergej Majboroda, Greg Zaal, Sergey Rudavin, James Ray Cock, "
			+ "Jenelle van Heerden, Dario Barresi. ambientCG."
		)
	)
	_say(tr("Instruments"), "Versilian Studios: VSCO 2 Community Edition, VCSL")
	_say(
		tr("Bangs, creaks and one sheep"),
		(
			"rubberduck, qubodup, StarNinjas, themightyglider, Joth, eXpl0it3r, Thimras, "
			+ "wforster1, AntumDeluge, bart, artisticdude, PagDev, Spring Spring, Pyranostudios"
		)
	)
	_say(tr("Lettering"), "The Fraunces Project Authors, The Nunito Project Authors (OFL 1.1)")
	_say(
		tr("Engine"),
		"Godot Engine. godot-rapier, by appsinacup and contributors. Rapier, by Dimforge."
	)
	var b := Button.new()
	b.text = tr("The small print")
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(_unroll.bind(b))
	add_child(b)


## Long enough to need a real text field: a label would lay out all of it.
func _unroll(b: Button) -> void:
	Foley.tap("ui_press")
	var t := TextEdit.new()
	t.text = Notices.text()
	t.editable = false
	t.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	t.custom_minimum_size.y = 280
	t.add_theme_font_size_override("font_size", roundi(14 * Settings.text_scale))
	t.add_theme_color_override("font_readonly_color", Paper.INK)
	add_child(t)
	b.queue_free()
	t.grab_focus()


func _say(what: String, who: String) -> void:
	add_child(Paper.label(what, 21, Paper.CRIMSON, true))
	var l: Label = Paper.label(who, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(l)
