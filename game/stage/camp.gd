# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Camp
extends Node3D
## King Grumbold and his squire beside the engine. They react to the siege;
## they never do anything to it.

signal says(who: StringName, what: StringName)

var king: Puppet
var squire: Puppet
var threat: Vector3 = Vector3.INF

var _act: float = 0.0
var _busy: float = 0.0
var _home: Vector3 = Vector3(-5.3, 0.0, 0.95)
var _post: Vector3 = Vector3(-3.6, 0.0, 1.15)


func setup() -> void:
	king = Puppet.new()
	add_child(king)
	king.setup("grumbold", 1)
	king.scale = Vector3.ONE * 1.22
	king.position = _home
	king.rotation.y = 0.75
	king.set_mood(&"angry")
	squire = Puppet.new()
	add_child(squire)
	squire.setup("squire", 2)
	squire.scale = Vector3.ONE * 0.82
	squire.position = _post
	squire.rotation.y = 1.0
	var b := Bundle.new()
	b.on("wood").tube(
		PackedVector3Array([Vector3(-0.84, 1.1, -0.25), Vector3(-0.84, 1.1, 0.55)]), 0.028, 7
	)
	b.on("oak").box(Vector3(-0.98, 0.95, 0.45), Vector3(-0.7, 1.25, 0.72), 0.03, true)
	squire.piece("hand.r", b)
	_furniture()


## A pile of stones, a stool, the royal standard.
func _furniture() -> void:
	var b := Bundle.new()
	b.rng.seed = 12
	for p: Vector3 in [
		Vector3(0, 0, 0),
		Vector3(0.75, 0, 0.1),
		Vector3(0.35, 0, 0.62),
		Vector3(-0.42, 0, 0.6),
		Vector3(0.36, 0.6, 0.25),
		Vector3(1.05, 0, 0.75)
	]:
		var prof := PackedVector2Array()
		for i: int in 9:
			var a: float = PI * i / 8.0
			prof.append(Vector2(sin(a) * 0.41 * b.rng.randf_range(0.94, 1.04), -cos(a) * 0.4))
		(
			b
			. place(
				"rubble",
				Transform3D(
					Basis(Vector3(1, 0, 0), b.rng.randf() * 2.0), p + Vector3(-8.0, 0.4, -1.1)
				),
				Color(1.2, 1.16, 1.08)
			)
			. lathe(prof, Vector3.ZERO, 13)
		)
	b.move(Transform3D.IDENTITY)
	var pole := Vector3(-6.6, 0, -0.9)
	b.on("wood").tube(PackedVector3Array([pole, pole + Vector3(0, 5.0, 0)]), 0.055, 8, 0.7)
	b.on("gold").lump(pole + Vector3(0, 5.08, 0), Vector3.ONE * 0.12, 10)
	add_child(b.instance())
	add_child(
		Pennant.make(
			pole + Vector3(0.05, 4.9, 0), Vector2(1.7, 1.05), Color(0.36, 0.15, 0.35), true
		)
	)


func on_event(e: Dictionary) -> void:
	match e["k"]:
		&"wind":
			_do_king("Spellcast_Raise", &"alert", 9.0)
			squire.play("Interact", 1.0, 0.1, true)
			_busy = 0.6
		&"fired":
			_do_king("Throw", &"alert", 1.0)
			says.emit(&"king", &"loose")
		&"shot_over":
			threat = Vector3.INF
		&"won":
			_do_king("Cheer", &"joy", 60.0)
			squire.play("Cheer")
			squire.set_mood(&"joy")
			_busy = 60.0
			says.emit(&"king", &"won")
		&"actor":
			if e["s"] == &"out" and e.get("kind", "") == "goat":
				var well: bool = bool(e.get("freed", false))
				_do_king("Cheer" if well else "Hit_A", &"joy" if well else &"alert", 2.0)
				says.emit(&"king", &"goat_free" if well else &"goat_hit")
			elif e["s"] == &"out":
				_do_king("Cheer", &"joy", 2.4)
				says.emit(&"king", &"got_one")


func on_result(good: bool) -> void:
	if _act > 30.0:
		return
	if good:
		_do_king("Cheer", &"joy", 1.8)
	else:
		_do_king("Hit_A", &"angry", 1.6)
		says.emit(&"king", &"missed")


## Pointing at things and shouting, for the opening speech.
func rant() -> void:
	_do_king(["Throw", "Interact", "Cheer"][randi() % 3], &"angry", 1.6)


## The crown is back where it belongs, and he is not putting it down.
func celebrate() -> void:
	PuppetLooks.crown_king(king)
	# To the audience: this is what he came for.
	threat = Vector3.INF
	king.rotation.y = -0.42
	squire.rotation.y = -0.2
	_do_king("Cheer", &"joy", 1.0e6)
	squire.play("Cheer")
	squire.set_mood(&"joy")
	_busy = 1.0e6


func speak(seconds: float) -> void:
	king.talk(seconds)


func _do_king(clip: String, mood: StringName, seconds: float) -> void:
	king.play(clip, 1.0, 0.12, true)
	king.set_mood(mood)
	_act = seconds


func show_frame(dt: float) -> void:
	king.gaze = threat
	squire.gaze = threat
	if _act > 0.0:
		_act -= dt
		if _act <= 0.0:
			king.play("Idle")
			king.set_mood(&"angry")
	if _busy > 0.0:
		_busy -= dt
		if _busy <= 0.0:
			squire.play("Idle")
			squire.set_mood(&"calm")
	king.show_frame(dt)
	squire.show_frame(dt)
