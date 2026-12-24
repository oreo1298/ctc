# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Camp
extends Node3D
## King Grumbold and his squire beside the engine. They react to the siege;
## they never do anything to it.

signal says(who: StringName, what: StringName)

var king: Person
var squire: Person
var threat: Vector3 = Vector3.INF

var _act: float = 0.0
var _busy: float = 0.0
## Her snowball, on top of our engine: 1 = just landed, 0 = dug out.
var _mound: MeshInstance3D
var _snowed: float = 0.0
var _home: Vector3 = Vector3(-5.3, 0.0, 0.95)
var _post: Vector3 = Vector3(-3.6, 0.0, 1.15)


func setup() -> void:
	king = Person.new()
	add_child(king)
	king.setup("grumbold", 1)
	king.scale = Vector3.ONE * 1.95 / king.tall
	king.position = _home
	king.rotation.y = 0.75
	king.play("idle-foldarms", 1.0, 0.0)
	king.set_mood(&"angry")
	squire = Person.new()
	add_child(squire)
	squire.setup("squire", 2)
	squire.scale = Vector3.ONE * 1.58 / squire.tall
	squire.position = _post
	squire.rotation.y = 1.0
	var b := Bundle.new()
	b.on("wood").tube(PackedVector3Array([Vector3(0, 0.12, 0), Vector3(0, -0.62, 0.05)]), 0.018, 8)
	b.on("oak").box(Vector3(-0.075, -0.72, -0.1), Vector3(0.075, -0.55, 0.2), 0.02, true)
	squire.hold("r", b, true)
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
		(
			b
			. place(
				"stone",
				Transform3D(
					Basis(Vector3(1, 0, 0), b.rng.randf() * 2.0), p + Vector3(-8.0, 0.4, -1.1)
				),
				Color(0.72, 0.7, 0.67)
			)
			. rock(Vector3.ZERO, 0.45, b.rng)
		)
	b.move(Transform3D.IDENTITY)
	var pole := Vector3(-6.6, 0, -0.9)
	b.on("wood").tube(PackedVector3Array([pole, pole + Vector3(0, 5.0, 0)]), 0.055, 8, 0.7)
	b.on("gold").lump(pole + Vector3(0, 5.08, 0), Vector3.ONE * 0.12, 10)
	add_child(b.instance())
	add_child(
		Pennant.make(pole + Vector3(0.05, 4.9, 0), Vector2(1.7, 1.05), Color(0.2, 0.1, 0.18), true)
	)


func on_event(e: Dictionary) -> void:
	match e["k"]:
		&"wind":
			_do_king("cheer-one-arms", &"alert", 9.0)
			squire.play("hammering", 1.3, 0.1, true)
			_busy = 1.0
		&"fired":
			_do_king("overhandthrow", &"alert", 1.2)
			says.emit(&"king", &"loose")
		&"shot_over":
			threat = Vector3.INF
		&"won":
			_do_king("victory-fist-pump", &"joy", 60.0)
			squire.play("cheer-two-arms")
			squire.set_mood(&"joy")
			_busy = 60.0
			says.emit(&"king", &"won")
		&"actor":
			if e["s"] == &"out" and e.get("kind", "") == "goat":
				var well: bool = bool(e.get("freed", false))
				_do_king(
					"cheer-two-arms" if well else "confused", &"joy" if well else &"alert", 2.0
				)
				says.emit(&"king", &"goat_free" if well else &"goat_hit")
			elif e["s"] == &"out":
				_do_king("insult", &"joy", 2.4)
				says.emit(&"king", &"got_one")


func bury() -> void:
	if _mound == null:
		var b := Bundle.new()
		b.rng.seed = 77
		Frostwork._lump(b, Vector3.ZERO, Vector3(2.7, 1.3, 1.3), 2.3, 0.22, 14)
		Frostwork._lump(b, Vector3(-1.9, -0.3, 0.45), Vector3(1.3, 0.7, 0.85), 2.2, 0.2, 9)
		Frostwork._lump(b, Vector3(2.1, -0.35, 0.3), Vector3(1.2, 0.6, 0.95), 2.2, 0.2, 9)
		_mound = b.instance()
		add_child(_mound)
	_snowed = 1.0
	_mound.visible = true
	_do_king("angry", &"angry", 3.0)
	squire.play("shovel-dig", 1.5, 0.2, true)
	squire.set_mood(&"alert")
	says.emit(&"king", &"buried")


## A pebble, on the crown, from a hundred yards. One has to admire it.
func bean() -> void:
	_do_king("dizzy", &"panic", 2.4)
	squire.set_mood(&"alert")
	says.emit(&"king", &"beaned")


## `left`: how much of it is still there, 1 to 0.
func dig(left: float) -> void:
	_snowed = left
	if left <= 0.0:
		dig_out()


func dig_out() -> void:
	_snowed = 0.0
	if _mound != null:
		_mound.visible = false


func on_result(good: bool) -> void:
	if _act > 30.0:
		return
	if good:
		_do_king("yes", &"joy", 1.8)
	else:
		_do_king("reject", &"angry", 1.8)
		says.emit(&"king", &"missed")


## Somewhere else than beside the stones, both of them looking at `what`.
func gather(king_at: Vector3, squire_at: Vector3, what: Vector3) -> void:
	king.position = king_at
	squire.position = squire_at
	for p: Person in [king, squire]:
		p.rotation.y = atan2(what.x - p.position.x, what.z - p.position.z) * 0.72
	threat = what


func admire(pleased: bool) -> void:
	_do_king("yes" if pleased else "reject", &"smug" if pleased else &"angry", 2.0)


## Pointing at things and shouting, for the opening speech.
func rant() -> void:
	_do_king(["angry", "insult", "idle-talking", "reject"][randi() % 4], &"angry", 1.8)


## The crown is back where it belongs, and he is not putting it down.
func celebrate() -> void:
	king.wear("Hat", false)
	king.wear("Crown", true)
	# To the audience: this is what he came for.
	threat = Vector3.INF
	king.rotation.y = -0.42
	squire.rotation.y = -0.2
	_do_king("cheer-two-arms", &"joy", 1.0e6)
	squire.play("clapping")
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
			king.play("idle-foldarms")
			king.set_mood(&"angry")
	if _busy > 0.0:
		_busy -= dt
		if _busy <= 0.0:
			squire.play("idle-a")
			squire.set_mood(&"calm")
	if _mound != null and _mound.visible:
		_snowed -= dt / 7.0
		_busy = maxf(_busy, 0.3)
		if _snowed <= 0.0:
			dig_out()
		# It goes down from the top, and shakes with every shovelful.
		_mound.position = Vector3(0.1, 0.15 - (1.0 - _snowed) * 1.0, 0.1)
		_mound.scale = Vector3(1.0, 0.35 + 0.65 * _snowed, 1.0)
	king.show_frame(dt)
	squire.show_frame(dt)
