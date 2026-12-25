# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ActorView
extends Node3D
## Somebody in the castle: watches the shot come in, panics, celebrates a
## miss, is flung about, and ends up in the front meadow with a white flag.

## (view, line id): something worth a voice and a subtitle.
signal says(who: ActorView, what: StringName)

const MEADOW_Z: float = 3.1
## How far above the bottom of the tub one sits.
const BATH: float = -0.42
const STATURE: Dictionary = {
	"wendel": 1.76,
	"hortensia": 1.62,
	"pumble": 1.66,
	"odo": 1.72,
	"sybil": 1.6,
	"edwin": 1.7,
	"agnes": 1.54,
	"tobias": 1.68,
	"griselda": 1.68,
	"hob": 1.7,
	"wilf": 1.66,
	"barnaby": 1.78,
	"prudence": 1.7,
	"osbert": 1.6,
	"osgar": 1.6,
	"constance": 1.64,
	"humphrey": 1.72,
	"matilda": 1.66,
	"ermintrude": 1.64,
	"theobald": 1.62,
	"dinah": 1.64,
	"priscilla": 1.62,
	"leopold": 1.76,
	"cosmo": 1.74,
	"philippa": 1.66,
	"aurelio": 1.78,
	"balthazar": 1.76,
	"valentine": 1.72,
	"ottilie": 1.64,
	"thaddeus": 1.74,
	"rufus": 1.72,
	"rosalind": 1.62,
	"cordelia": 1.7,
	"isidore": 1.7,
	"hieronymus": 1.72,
	"ignatius": 1.7,
	"delphine": 1.68,
	"florian": 1.7,
	"beatrix": 1.7,
	"crispin": 1.72,
	"linus": 1.78,
	"basil": 1.7,
	"zenobia": 1.76,
	"casimir": 1.72,
	"frode": 1.74,
	"sigrun": 1.72,
	"arvid": 1.72,
	"linnea": 1.64,
	"ragnar": 1.8,
	"hedvig": 1.62,
	"torsten": 1.82,
	"solveig": 1.64,
	"bjarne": 1.74,
	"thyra": 1.5,
	"joost": 1.74,
	"griet": 1.62,
	"maarten": 1.76,
	"fenna": 1.66,
	"pieter": 1.8,
	"cornelis": 1.9,
	"lotte": 1.64,
	"saskia": 1.66,
	"huib": 1.68,
	"wilhelmina": 1.7,
	"dilys": 1.66,
	"emlyn": 1.72,
	"blodwen": 1.58,
	"idris": 1.84,
	"gethin": 1.8,
	"angharad": 1.68,
	"emrys": 1.76,
	"myfanwy": 1.64,
	"ifor": 1.6,
	"bronwen": 1.62,
	"mother": 1.56,
	"ruprecht": 1.95,
	"walburga": 1.68,
	"balduin": 1.76,
	"kunigunde": 1.68,
	"eberhard": 1.7,
	"roswitha": 1.62,
	"leberecht": 1.66,
	"adelbert": 1.7,
	"irmgard": 1.64,
}
## role: [clip, speed, mood, which way they face if not at us].
const ROLES: Dictionary = {
	"stand": ["idle-a", 1.0, "smug"],
	"fish": ["fishing-reel", 0.6, "calm", 0.95],
	"guard": ["polearm-idle", 1.0, "calm"],
	"feast": ["idle-torch", 0.8, "smug"],
	"collect": ["idle-torch", 0.7, "smug"],
	"read": ["idle-torch", 0.6, "calm"],
	"stargaze": ["idle-torch", 0.6, "calm"],
	"throne": ["sitting-idle", 0.6, "beaten", -0.5],
	"mill": ["idle-foldarms", 0.9, "smug"],
	"brew": ["idle-torch", 0.9, "joy"],
	"preach": ["idle-talking", 1.0, "angry"],
	"weigh": ["idle-foldarms", 0.9, "smug"],
	"build": ["hammering", 0.8, "calm", -1.1],
	"wait": ["idle-torch", 0.4, "beaten"],
	"wed": ["idle-subtle", 0.9, "joy"],
	"attend": ["idle-listening", 0.8, "smug"],
	"play": ["drumming", 0.7, "joy", -1.75],
	"sell": ["idle-talking", 1.1, "joy"],
	# In profile, as on the best walls, and trying not to breathe.
	"pose": ["idle-foldarms", 0.12, "smug", -1.35],
	"carve": ["hammering", 0.7, "calm", -1.2],
	"sweep": ["shovel-dig", 0.8, "angry", -0.9],
	"sunbathe": ["sit-ground-idle", 0.4, "joy", -0.5],
	"polish": ["hammering", 0.45, "calm", -1.2],
	"skate": ["idle-foldarms", 0.8, "joy", -1.2],
	# As quietly as it can be done.
	"tiptoe": ["idle-listening", 0.5, "alert"],
	"knit": ["idle-rail", 0.6, "smug"],
	"sob": ["tired-hunched", 0.8, "beaten"],
	"keep": ["idle-torch", 0.5, "calm"],
	# As tall as he can.
	"proud": ["idle-foldarms", 0.45, "smug", 0.25],
	"spy": ["idle-torch", 0.35, "alert", -0.9],
	# Up, and down, and up. For the good of the parish.
	"pump": ["mining", 0.75, "alert", -1.15],
	"forge": ["hammering", 0.75, "calm", -1.1],
	"knead": ["drumming", 0.55, "calm", -0.7],
}
## What is in which hand (see Handful).
const HANDS: Dictionary = {
	"feast": {"l": "goblet"},
	"guard": {"r": "polearm"},
	"fish": {"r": "rod"},
	"collect": {"l": "purse"},
	"read": {"l": "ledger"},
	"stargaze": {"l": "astrolabe"},
	"brew": {"l": "tankard"},
	"preach": {"l": "psalter"},
	"build": {"r": "mallet"},
	"wait": {"l": "hourglass"},
	"sell": {"l": "purse"},
	"pose": {"l": "sceptre"},
	"carve": {"r": "mallet", "l": "chisel"},
	"sweep": {"r": "broom"},
	"polish": {"r": "rag"},
	"sob": {"l": "handkerchief"},
	"keep": {"l": "candle"},
	"spy": {"l": "spyglass"},
	"forge": {"r": "hammer"},
}

var eid: int = -1
var kind: String = "royal"
var actor_name: String = ""
var look: String = ""
var role: String = "stand"
var height: float = 1.6
var out: bool = false
var figure: Person
var goat: GoatView
## Where the shot is, or INF.
var threat: Vector3 = Vector3.INF
var seat: int = 0

var _face_y: float = -0.7
var _state: StringName = &"calm"
var _act: float = 0.0
var _act_mood: StringName = &""
var _bob: float = 0.0
var _door: Node3D = null
var _backing: Backing
var _dash: float = 0.0
var _vel: Vector3 = Vector3.ZERO
var _spin: Vector3 = Vector3.ZERO
var _landed: float = -1.0
var _flag: Node3D
var _extra: Array[Node3D] = []
var _goal_x: float = 0.0
var _hurried: bool = false


func _field_y() -> float:
	return _backing.field_y if _backing != null else Diorama.MEADOW


func setup(e: Dictionary, backing: Backing) -> void:
	eid = int(e["id"])
	kind = str(e["kind"])
	actor_name = str(e["name"])
	look = str(e["look"])
	role = str(e["role"])
	height = float(e["height"])
	_backing = backing
	var p: Vector2 = e["p"]
	position = Vector3(p.x, p.y + height * 0.5, 0.0)
	if bool(e["flip"]):
		_face_y = -0.9
	if kind == "goat":
		goat = GoatView.new()
		add_child(goat)
		goat.setup(Vector2(1.25, height))
		goat.position.y = -height * 0.5
		return
	figure = Person.new()
	add_child(figure)
	figure.setup(look, eid)
	figure.scale = Vector3.ONE * _stature() / figure.tall
	_props()
	_rest_pose()
	figure.snap(fposmod(float(eid) * 0.618, 1.0))


func _stature() -> float:
	return STATURE.get(look, 1.74)


## What they were doing before we came along.
func _rest_pose() -> void:
	if figure == null:
		return
	figure.position = Vector3(0.0, -height * 0.5, 0.0)
	figure.rotation = Vector3(0.0, _face_y, 0.0)
	match role:
		"sleep":
			figure.play("sleeping", 0.7)
			# On his back, rolled a little towards the audience.
			figure.rotation = Vector3(0.0, PI * 0.5, 0.3)
			figure.position = Vector3(0.2, -height * 0.5 + 0.1, 0.12)
			figure.set_mood(&"sleep")
		"bathe":
			figure.play("sit-ground-idle", 0.8)
			figure.position.y = -height * 0.5 + BATH
			figure.position.z = -0.05
			figure.position.x = 0.12
			figure.rotation.y = -1.25
			figure.set_mood(&"calm")
		_:
			var r: Array = ROLES.get(role, ROLES["stand"])
			figure.play(str(r[0]), float(r[1]))
			figure.set_mood(StringName(str(r[2])) if kind == "royal" else &"calm")
			if r.size() > 3:
				figure.rotation.y = float(r[3])
			if role == "weigh":
				# Each keeps an eye on the other.
				figure.rotation.y = 0.75 if _face_y > -0.8 else -0.75


func _props() -> void:
	if role == "sleep":
		_blanket()
		return
	for side: String in ["l", "r"]:
		var what: String = str((HANDS.get(role, {}) as Dictionary).get(side, ""))
		if look == "ermintrude" and side == "l":
			what = "bouquet"
		elif look == "knight" and role == "wed":
			what = ""
		if what != "":
			_extra.append(
				figure.hold(
					side,
					Handful.of(what),
					what not in ["polearm", "mallet", "broom", "rag", "chisel", "hammer"]
				)
			)


## It belongs to the bed's owner, not the bed.
func _blanket() -> void:
	var b := Bundle.new()
	b.on("linen", Color(0.3, 0.16, 0.24), 0.0).lump(
		Vector3(0.5, -0.02, 0.1), Vector3(0.66, 0.26, 0.56), 18, 0.7
	)
	b.on("linen", Color(0.7, 0.66, 0.58), 0.0).lump(
		Vector3(-0.1, 0.02, 0.12), Vector3(0.09, 0.23, 0.55), 14, 0.65
	)
	var mi: MeshInstance3D = b.instance()
	mi.position.y = -height * 0.5 + 0.22
	add_child(mi)
	_extra.append(mi)


# ---------------------------------------------------------------- events ---
func on_state(e: Dictionary) -> void:
	var s: StringName = e["s"]
	if s == &"out":
		_go_out(e)
		return
	match s:
		&"falling":
			_perform("freefall", &"panic", 9.0)
			says.emit(self, &"fall")
		&"down":
			_perform("hit-knockback", &"hurt", 9.0)
		&"calm":
			_act = 0.0
			_leave_door()
			if _state == &"hidden":
				says.emit(self, &"boo")
				_perform("insult", &"smug", 1.5)
			else:
				_settle()
		&"shout":
			_perform("angry", &"panic", 1.2)
			says.emit(self, &"leave")
		&"dash":
			_hurried = true
			_door = _backing.door_near(position.x, position.y - height * 0.5)
			_dash = 0.0
			figure.play("sprint", 1.5)
			figure.set_mood(&"panic")
		&"hidden":
			visible = false
	_state = s


func on_hurt() -> void:
	if goat != null:
		goat.bleat()
		says.emit(self, &"baa")
		return
	_perform("hit-chest", &"hurt", 0.7)
	says.emit(self, &"ouch")


## A loud noise, close by. Wood does not do this.
func on_flinch() -> void:
	if figure != null and not out and (_state == &"calm" or _state == &""):
		_perform("defend", &"panic", 0.9)


## The floor has been put down rather suddenly.
func on_jolt() -> void:
	if figure != null and not out and (_state == &"calm" or _state == &""):
		_perform("dizzy", &"panic", 1.3)


## Overarm, with feeling.
func on_throw() -> void:
	_perform("overhandthrow", &"angry", 1.1)


func on_fired() -> void:
	if out or _state != &"calm" and _state != &"":
		return
	if figure != null:
		figure.set_mood(&"alert" if role != "sleep" else &"sleep")


## The shot has come to nothing (or not). `hit` = something was damaged.
func on_shot_over(hit: bool) -> void:
	threat = Vector3.INF
	if goat != null:
		goat.mood = &"calm"
		return
	if out or _state in [&"shout", &"dash", &"hidden", &"falling", &"down"]:
		return
	if role == "sleep":
		return
	if hit:
		_perform("angry", &"angry", 1.6)
		if randf() < 0.4:
			says.emit(self, &"shaken")
	else:
		match randi() % 4:
			0:
				_perform("insult", &"smug", 1.9)
			1:
				_perform("clapping", &"smug", 1.9)
			2:
				_perform("victory-fist-pump", &"joy", 1.9)
			_:
				_perform("cheer-two-arms", &"joy", 1.9)
		if randf() < 0.55:
			says.emit(self, &"taunt")


func _perform(clip: String, mood: StringName, seconds: float) -> void:
	if figure == null or out:
		return
	_act = seconds
	_act_mood = mood
	figure.play(clip, 1.0, 0.12, true)
	figure.set_mood(mood)
	if role == "sleep" and not _extra.is_empty() and _extra[0].visible:
		_wake()


func _wake() -> void:
	role = "stand"
	figure.position = Vector3(0.0, -height * 0.5, 0.0)
	figure.rotation = Vector3(0.0, _face_y, 0.0)


func _settle() -> void:
	if figure != null and not out:
		_rest_pose()


func _leave_door() -> void:
	visible = true
	_hurried = false
	if figure != null:
		figure.position.z = 0.0
		figure.rotation.y = _face_y


# ---------------------------------------------------------------- the end ---
## Up, brushed off, and back in place. Mother does not say things twice.
func get_up() -> void:
	out = false
	visible = true
	_state = &"calm"
	_act = 0.0
	_landed = -1.0
	rotation = Vector3.ZERO
	_vel = Vector3.ZERO
	_spin = Vector3.ZERO
	position.z = 0.0
	for n: Node3D in _extra:
		n.visible = true
	_settle()
	_perform("dizzy", &"beaten", 1.4)


func _go_out(e: Dictionary) -> void:
	out = true
	visible = true
	_landed = -1.0
	for n: Node3D in _extra:
		n.visible = false
	if figure != null:
		# It was never his.
		figure.wear("Crown", false)
	var v: Vector2 = e.get("v", Vector2.ZERO)
	var by: StringName = e.get("by", &"")
	var p: Vector2 = e.get("p", Vector2(position.x, position.y))
	position = Vector3(p.x, p.y, position.z)
	var ground: float = _field_y() - 0.1
	# Tossed clear of the ruins, over the edge and into the front meadow.
	var up: float = clampf(5.6 + absf(v.y) * 0.2, 5.6, 9.0)
	var fall: float = position.y - ground
	var time: float = (up + sqrt(up * up + 2.0 * 9.8 * maxf(0.1, fall))) / 9.8
	_goal_x = clampf(position.x + clampf(v.x, -4.0, 4.0) * 0.6, position.x - 4.0, position.x + 4.0)
	_vel = Vector3(
		(_goal_x - position.x) / time, up, (MEADOW_Z + 0.5 * (seat % 2) - position.z) / time
	)
	_spin = Vector3(2.0, 1.2, (-1.0 if v.x >= 0.0 else 1.0) * 5.5)
	if figure != null:
		figure.position = Vector3(0, -_stature() * 0.5, 0)
		figure.play("freefall", 1.6)
		figure.set_mood(&"panic")
	if goat != null:
		goat.free_from_cage()
		goat.mood = &"panic"
	match by:
		&"water":
			says.emit(self, &"splash")
		&"surrender":
			says.emit(self, &"yield")
		_:
			says.emit(self, &"beaten")


func _fly(dt: float) -> void:
	if _landed >= 0.0:
		_landed += dt
		if figure != null and _landed > 0.5 and _flag == null:
			_flag = _white_flag()
			figure.play("sit-ground-crying", 0.8, 0.5)
			figure.set_mood(&"beaten")
		return
	_vel.y -= 9.8 * dt
	position += _vel * dt
	rotation += _spin * dt
	if position.y < _field_y() + 0.35 and _vel.y < 0.0:
		_landed = 0.0
		position.y = _field_y() - 0.15
		rotation = Vector3.ZERO
		if figure != null:
			figure.position = Vector3.ZERO
			figure.rotation = Vector3(0.0, -0.25, 0.0)
			figure.play("sit-ground-idle", 1.0, 0.08)
			figure.set_mood(&"hurt")
		if goat != null:
			goat.position = Vector3.ZERO
			goat.mood = &"calm"
		says.emit(self, &"landed")


func _white_flag() -> Node3D:
	var b := Bundle.new()
	b.on("wood").tube(
		PackedVector3Array([Vector3(0, -0.2, 0.02), Vector3(0, 1.02, 0.12)]), 0.013, 6
	)
	b.on("linen", Color(0.95, 0.93, 0.88), 0.0).slab(
		MeshKit.rect(0.01, 0.62, 0.5, 0.98), 0.1, 0.11, 0.004, true
	)
	return figure.hold("l", b, true)


# ----------------------------------------------------------------- frame ---
func show_frame(dt: float) -> void:
	_bob += dt
	if out:
		_fly(dt)
	if goat != null:
		if threat != Vector3.INF and position.distance_to(threat) < 9.0:
			goat.mood = &"panic"
		goat.show_frame(dt)
		return
	figure.gaze = threat
	if not out:
		if _act > 0.0:
			_act -= dt
			if _act <= 0.0 and _state in [&"calm", &"", &"shout"]:
				_settle()
		elif threat != Vector3.INF and _state != &"dash":
			_watch()
		if _state == &"dash" and _door != null:
			_run_to_door(dt)
		if role == "bathe":
			figure.position.y = -height * 0.5 + BATH + sin(_bob * 1.7) * 0.012
		if role == "sleep" and not _extra.is_empty():
			_extra[0].scale.y = 1.0 + 0.07 * sin(_bob * 1.9)
	figure.show_frame(dt)


func _watch() -> void:
	var d: float = Vector2(threat.x - position.x, threat.y - position.y).length()
	if role == "sleep":
		return
	if d < 7.5:
		figure.set_mood(&"panic")
		if role != "bathe":
			figure.play("defend" if d < 4.0 else "freefall", 1.4)
	elif d < 24.0:
		figure.set_mood(&"alert")


func _run_to_door(dt: float) -> void:
	_dash += dt
	var k: float = clampf(_dash / 0.36, 0.0, 1.0)
	_door.rotation.y = lerpf(0.0, -1.9, clampf(_dash / 0.14, 0.0, 1.0))
	var target := Vector3(_door.position.x + 0.48 - position.x, figure.position.y, Backing.Z - 0.3)
	figure.position = Vector3(target.x * k, figure.position.y, target.z * k)
	figure.rotation.y = lerp_angle(_face_y, PI, minf(1.0, k * 2.5))
