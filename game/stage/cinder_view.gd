# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name CinderView
extends Node3D
## Cinderreach at work: hoses, a hammer, a cauldron, a loaf, a lodestone and
## something in tin that breathes fire. Reads the timeline; decides nothing
## (see Cinder).

const FLAME := Color(1.0, 0.55, 0.2)
## Seconds a loaf takes to brown, and a drop of bronze to set.
const BROWNS: float = 1.6
const SETS: float = 1.8
## Seconds a drop of water spends in the air on its way to the fire.
const FLIGHT: float = 1.25
const DRAG: float = 0.25
## How wide a beam of light the back of its throat makes, m.
const THROAT: float = 5.0

var castle: CastleData
var fx: StageFx
## Set by the stage every frame: the tick the audience is at.
var cursor: float = 0.0

var _rng := RandomNumberGenerator.new()
## Tick at which each of these ends; before that they are going on.
var _breath: Dictionary = {}
var _spoiled: Dictionary = {}
var _dough: Dictionary = {}
var _baking: int = -1
var _pumping: bool = false
var _dries_at: float = INF
var _breathing: bool = false
## Tick of the last breath, and the light at the back of its throat.
var _spent: float = -INF
var _throat: OmniLight3D
var _pulling: bool = false
var _hot: Array[int] = []
var _drops: Array[int] = []
var _lights: Array[OmniLight3D] = []
var _jets: Array[MeshInstance3D] = []
var _lever: MeshInstance3D
var _strokes: float = 0.0
var _debt: float = 0.0


func setup(data: CastleData, effects: StageFx) -> void:
	castle = data
	fx = effects
	_rng.seed = 33
	_pumping = castle.cinder.has("pump")
	_breathing = castle.cinder.has("dragon")
	_pulling = castle.cinder.has("magnet")
	for i: int in 3:
		var l := OmniLight3D.new()
		l.light_color = FLAME
		l.omni_range = 7.0
		l.omni_attenuation = 1.3
		l.light_energy = 0.0
		l.visible = false
		add_child(l)
		_lights.append(l)


func on_event(e: Dictionary, things: Dictionary[int, Node3D], quiet: bool) -> void:
	var id: int = int(e.get("id", -1))
	var v := things.get(id) as PartView
	match e["k"]:
		&"magnet":
			_pulling = bool(e["on"])
			if not bool(e["on"]) and v != null and not quiet:
				fx.dust(
					v.position + Vector3(0, -1.2, 0.8),
					16,
					StageFx.SMOKE,
					Vector3(0, -1, 0.5),
					1.4,
					0.5,
					1.4
				)
		&"spoiled":
			_spoiled = {"id": id, "until": float(e["t"]) + float(e["ticks"])}
		&"bent":
			if not quiet:
				var at := Vector3(e["p"].x, e["p"].y, 0.2)
				fx.sparks(at, 14, Vector3(3.0, 1.0, 0.5), 2.2)
				fx.flash(at + Vector3(0, 0, 0.8), Color(0.65, 0.75, 1.0), 1.6, 5.0)
		&"stroke":
			if not quiet:
				_struck(Vector3(e["p"].x, e["p"].y, 0.4), e["on"] == &"ground")
		&"pour":
			if v != null and not quiet:
				fx.sparks(v.position + Vector3(0, 0.7, 0.5), 50, Vector3(0, 3.0, 0.6), 2.6)
				fx.flash(v.position + Vector3(0, 0.8, 1.2), FLAME, 4.0, 11.0)
		&"cooled":
			_drops.erase(id)
			if v != null:
				v.set_melting(0.01 if quiet else SETS)
				if not quiet:
					fx.dust(
						v.position + Vector3(0, 0.2, 0.3),
						2,
						StageFx.STEAM,
						Vector3(0, 1.1, 0),
						0.2,
						0.3,
						1.4
					)
		&"dough":
			_dough = {
				"id": id, "until": float(e["t"]) + float(e["secs"]) * 60.0, "by": float(e["by"])
			}
		&"baking":
			_baking = id
			if v != null and not quiet:
				fx.fire_ball(v.position + Vector3(0, 0, 1.0), 12, 0.7)
		&"baked":
			_baking = -1
			if v != null:
				v.set_melting(0.01 if quiet else BROWNS)
				if not quiet:
					fx.dust(
						v.position + Vector3(0, 1.4, 1.0),
						24,
						StageFx.STEAM,
						Vector3(0, 1.7, 0.6),
						1.3,
						0.9,
						2.2
					)
		&"pump":
			_dries_at = float(e["t"]) + float(e["ticks"])
		&"ablaze":
			_pumping = false
			if not quiet:
				for p: PartView in _burning(things):
					fx.fire_ball(p.position + Vector3(0, 0.4, 0.8), 14, 1.2)
					fx.sparks(p.position + Vector3(0, 0.5, 0.8), 40, Vector3(0, 6.0, 1.0), 2.5)
		&"breath":
			_breath = {
				"p": e["p"],
				"dir": e["dir"],
				"r": float(e["r"]),
				"until": float(e["t"]) + float(e["ticks"])
			}
			_spent = float(e["t"]) + float(e["ticks"])
			if not quiet:
				fx.flash(Vector3(e["p"].x - 1.0, e["p"].y, 1.6), FLAME, 6.0, 18.0)
		&"sneeze":
			if not quiet:
				var at := Vector3(e["p"].x, e["p"].y, 0.3)
				fx.dust(at, 34, StageFx.STEAM, Vector3(-5.0, 0.6, 0.6), 1.2, 0.7, 2.0)
				fx.sparks(at, 18, Vector3(-6.0, 1.0, 0.5), 1.6)
		&"out_of_puff":
			_breathing = false
			_breath = {}
			if not quiet:
				var at := Vector3(e["p"].x, e["p"].y, 0.3)
				fx.dust(at, 20, StageFx.SMOKE, Vector3(-1.2, -0.3, 0.2), 0.5, 0.5, 2.6)
		&"hot":
			_hot.append(id)
			if things.get(id) is ShotView:
				(things[id] as ShotView).heat()


## A drop of bronze has turned up.
func add_drop(id: int) -> void:
	_drops.append(id)


func show_frame(dt: float, things: Dictionary[int, Node3D]) -> void:
	_debt += dt * 60.0 * fx.amount
	var n: int = mini(int(_debt), 6)
	_debt = minf(_debt - int(_debt), 1.0)
	_strokes += dt
	_hoses(dt, n, things)
	_bellows(things)
	_filings(n, things)
	_breathe(n)
	_rise(n, things)
	_glow(dt, n, things)


## What is running just now, and where, for whoever does the noise.
func state(things: Dictionary[int, Node3D]) -> Dictionary:
	var out: Dictionary = {
		"pulling": _pulling and (_spoiled.is_empty() or cursor >= float(_spoiled["until"])),
		"pumping": _pumping and cursor < _dries_at - 150.0,
		"breathing": _breathing,
	}
	var rules: Dictionary = castle.cinder
	if rules.has("pump"):
		out["pump_at"] = _place(str(rules["pump"]["parts"][0]), things)
	if rules.has("dragon"):
		out["bellows_at"] = _place(str(rules["dragon"]["bellows"]), things)
	if rules.has("hammer"):
		out["hammer_at"] = _place(str(rules["hammer"]["part"]), things)
		out["hammer_y"] = (out["hammer_at"] as Vector3).y
	return out


func _place(id: String, things: Dictionary[int, Node3D]) -> Vector3:
	var v: PartView = _named(id, things)
	return v.position if v != null else Vector3.ZERO


func _named(id: String, things: Dictionary[int, Node3D]) -> PartView:
	for t: Node3D in things.values():
		var v := t as PartView
		if v != null and v.generation == 0 and str(v.spec.get("id", "")) == id:
			return v
	return null


# ------------------------------------------------------------- the pump ---
func _burning(things: Dictionary[int, Node3D]) -> Array[PartView]:
	var out: Array[PartView] = []
	for name_of: String in (castle.cinder.get("pump", {}) as Dictionary).get("burning", []):
		var v: PartView = _named(name_of, things)
		if v != null:
			out.append(v)
	return out


## Two people on a lever, and eleven barrels a day through the window.
func _hoses(dt: float, n: int, things: Dictionary[int, Node3D]) -> void:
	if not _pumping:
		for j: MeshInstance3D in _jets:
			j.queue_free()
		_jets.clear()
		if _lever != null and is_instance_valid(_lever):
			_lever.rotation.z = lerpf(_lever.rotation.z, 0.42, 1.0 - exp(-dt * 6.0))
		return
	var engine: PartView = _named(str(castle.cinder["pump"]["parts"][0]), things)
	if engine == null:
		return
	if _lever == null or not is_instance_valid(_lever):
		_lever = _make_lever(engine)
	var fails: bool = cursor >= _dries_at - 150.0 and _dries_at < INF
	if not fails:
		_lever.rotation.z = 0.3 * sin(_strokes * 4.4)
	# What is in the hose goes on for a bit.
	var left: float = clampf((_dries_at - cursor) / 150.0, 0.0, 1.0) if fails else 1.0
	var half: Vector2 = (engine.spec["size"] as Vector2) * 0.5
	var nozzle: Vector3 = engine.position + Vector3(-half.x - 2.35, 0.25, 0.4)
	var aims: Array[PartView] = _burning(things)
	for i: int in aims.size():
		var goal: Vector3 = aims[i].position + Vector3(0.2, 0.5, 0.7)
		goal = nozzle.lerp(goal, 0.35 + 0.65 * left)
		var v: Vector3 = _lob(nozzle, goal)
		_jet(i, nozzle, v, left)
		for k: int in n * 2:
			if _rng.randf() < left:
				fx.spray(nozzle, v, 0.16, fx.floor_at(goal.x, 0.7) + 0.05, dt)
		if n > 0 and left > 0.5 and _rng.randf() < 0.5:
			fx.dust(goal, 1, StageFx.STEAM, Vector3(0, 1.4, 0.3), 0.5, 0.5, 1.8)


func _jet(i: int, from: Vector3, v: Vector3, left: float) -> void:
	while _jets.size() <= i:
		var strip := PlaneMesh.new()
		strip.subdivide_width = 47
		var mi := MeshInstance3D.new()
		mi.mesh = strip
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The shader puts it somewhere else entirely.
		mi.custom_aabb = AABB(Vector3(-200, -50, -50), Vector3(400, 150, 100))
		var stuff := ShaderMaterial.new()
		stuff.shader = preload("res://stage/shaders/jet.gdshader")
		stuff.set_shader_parameter("flight", FLIGHT)
		stuff.set_shader_parameter("fall", StageFx.FALL)
		stuff.set_shader_parameter("drag", DRAG)
		mi.material_override = stuff
		add_child(mi)
		_jets.append(mi)
	var m: ShaderMaterial = _jets[i].material_override
	m.set_shader_parameter("from", from)
	m.set_shader_parameter("going", v)
	m.set_shader_parameter("strength", left)


## The start that gets a drop from here to there, allowing for the air (see
## StageFx.gush).
static func _lob(from: Vector3, to: Vector3) -> Vector3:
	var k: float = (1.0 - exp(-DRAG * FLIGHT)) / DRAG
	var off: Vector3 = to - from
	var g: float = StageFx.FALL
	return Vector3(off.x / k, (off.y + g * FLIGHT / DRAG) / k - g / DRAG, off.z / k)


func _make_lever(engine: PartView) -> MeshInstance3D:
	var b := Bundle.new()
	b.on("oak", Color(0.95, 0.8, 0.66)).box(
		Vector3(-1.25, -0.045, -0.05), Vector3(1.25, 0.045, 0.05), 0.02, true
	)
	for sx: float in [-1.0, 1.0]:
		b.on("oak", Color(0.95, 0.8, 0.66)).box(
			Vector3(sx * 1.25 - 0.04, -0.04, -0.4),
			Vector3(sx * 1.25 + 0.04, 0.05, 0.42),
			0.02,
			true
		)
	b.on("gold", Color(1.0, 0.9, 0.72)).lump(Vector3(0, 0, 0.06), Vector3(0.07, 0.07, 0.03), 10)
	var mi: MeshInstance3D = b.instance()
	mi.position = Vector3(0.0, (engine.spec["size"] as Vector2).y * 0.5 - 0.1, 0.0)
	engine.add_child(mi)
	return mi


# ----------------------------------------------------------- the lodestone ---
## Nails, filings and somebody's thimble, on their way.
func _filings(n: int, things: Dictionary[int, Node3D]) -> void:
	if not _spoiled.is_empty():
		var hot := things.get(int(_spoiled["id"])) as PartView
		var over: bool = cursor >= float(_spoiled["until"])
		if hot != null:
			var left: float = 0.0 if over else 0.75
			hot.set_instance_shader_parameter(&"glow", left)
			if n > 0 and not over and _rng.randf() < 0.4:
				fx.dust(
					hot.position + Vector3(_rng.randf_range(-1, 1), 0.7, 0.6),
					1,
					StageFx.SMOKE,
					Vector3(0, 1.5, 0.2),
					0.3,
					0.45,
					2.2
				)
		if over:
			_spoiled = {}
	if not _pulling or n == 0 or _rng.randf() > 0.22 * n:
		return
	var stone: PartView = _named(str(castle.cinder["magnet"]["part"]), things)
	if stone == null:
		return
	var a: float = _rng.randf_range(-PI, PI)
	var far: float = _rng.randf_range(2.2, 4.2)
	var from: Vector3 = (
		stone.position + Vector3(cos(a) * far, sin(a) * far, _rng.randf_range(-0.3, 1.1))
	)
	fx.filing(from, stone.position + Vector3(cos(a), sin(a) * 0.6, 0.5))


# ----------------------------------------------------------- the big hammer ---
func _struck(at: Vector3, ground: bool) -> void:
	for sx: float in [-1.0, 1.0]:
		fx.dust(
			at + Vector3(sx * 0.8, 0.1, 0.5),
			9 if ground else 5,
			StageFx.STONE_DUST,
			Vector3(sx * 3.4, 0.7, 0.8),
			0.7,
			0.6,
			1.5
		)
	if not ground:
		fx.sparks(at + Vector3(0, 0.1, 0.8), 26, Vector3(0, 3.5, 1.8), 3.4)


# -------------------------------------------------------------- the dragon ---
func _bellows(things: Dictionary[int, Node3D]) -> void:
	if not castle.cinder.has("dragon"):
		return
	var bag: PartView = _named(str(castle.cinder["dragon"]["bellows"]), things)
	if bag == null:
		return
	var pace: float = 9.0 if not _breath.is_empty() else 3.4
	_gorge(things)
	bag.scale.y = 0.92 + 0.08 * sin(_strokes * pace) if _breathing else 0.84


## One can see it filling up again. That is what one is meant to go by.
func _gorge(things: Dictionary[int, Node3D]) -> void:
	var rule: Dictionary = castle.cinder["dragon"]
	var head: PartView = _named(str(rule["head"]), things)
	if head == null:
		return
	if _throat == null or not is_instance_valid(_throat):
		_throat = OmniLight3D.new()
		_throat.light_color = FLAME
		_throat.omni_range = THROAT
		_throat.position = Vector3(-0.35, -0.12, 0.9)
		head.add_child(_throat)
	var full: float = clampf((cursor - _spent) / (float(rule["breath"]) * 60.0), 0.0, 1.0)
	var flicker: float = 0.9 + 0.1 * sin(_strokes * 13.0) * sin(_strokes * 7.3)
	_throat.light_energy = (0.2 + 2.2 * full * full) * flicker if _breathing else 0.0


func _breathe(n: int) -> void:
	if _breath.is_empty():
		return
	if cursor >= float(_breath["until"]):
		_breath = {}
		return
	var dir := Vector3(_breath["dir"].x, _breath["dir"].y, 0.0)
	var at := Vector3(_breath["p"].x, _breath["p"].y, 0.2)
	for i: int in n * 3:
		fx.flame(at, dir, float(_breath["r"]))
	if n > 0:
		fx.sparks(at + dir * 0.6, 2, dir * 14.0, 2.4)


# --------------------------------------------------------------- the dough ---
func _rise(n: int, things: Dictionary[int, Node3D]) -> void:
	if not _dough.is_empty():
		var v := things.get(int(_dough["id"])) as PartView
		if cursor >= float(_dough["until"]) or v == null:
			_dough = {}
		elif n > 0 and _rng.randf() < 0.3 * n:
			var half: Vector2 = (v.spec["size"] as Vector2) * 0.5
			var up: bool = float(_dough["by"]) > 0.0
			var at := Vector3(
				_rng.randf_range(-1, 1) * half.x, half.y * 0.8, _rng.randf_range(0.2, 1.1)
			)
			fx.dust(
				v.position + at,
				1 if up else 3,
				StageFx.FLOUR,
				Vector3(0, 0.5 if up else 1.8, 0.4),
				0.4,
				0.4,
				1.6
			)
	var loaf := things.get(_baking) as PartView
	if loaf != null and n > 0 and _rng.randf() < 0.35 * n:
		var half: Vector2 = (loaf.spec["size"] as Vector2) * 0.5
		var at := Vector3(_rng.randf_range(-1, 1) * half.x, half.y * 0.9, 0.7)
		fx.dust(loaf.position + at, 1, StageFx.STEAM, Vector3(0, 1.6, 0.2), 0.4, 0.6, 2.2)


# -------------------------------------------------------- whatever is hot ---
func _glow(dt: float, n: int, things: Dictionary[int, Node3D]) -> void:
	for id: int in _hot.duplicate():
		var s: Node3D = things.get(id)
		if s == null:
			_hot.erase(id)
			continue
		if n > 0:
			fx.fire_ball(s.position, 2, 0.3)
			fx.sparks(s.position, 1, Vector3(1.0, 0.6, 0.2), 1.0)
	var live: Array[Vector3] = []
	for id: int in _drops.duplicate():
		var d: Node3D = things.get(id)
		if d == null:
			_drops.erase(id)
			continue
		live.append(d.position)
		if n > 0 and _rng.randf() < 0.045 * n:
			fx.sparks(d.position + Vector3(0, 0.1, 0.3), 2, Vector3(0, 2.4, 0.5), 0.9)
		if n > 0 and _rng.randf() < 0.02 * n:
			fx.dust(
				d.position + Vector3(0, 0.2, 0.2),
				1,
				StageFx.SMOKE,
				Vector3(0, 1.5, 0),
				0.2,
				0.4,
				1.9
			)
	live.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.y > b.y)
	for i: int in _lights.size():
		var l: OmniLight3D = _lights[i]
		var from: int = live.size() * i / _lights.size()
		var to: int = live.size() * (i + 1) / _lights.size()
		var want: float = 0.0
		if to > from:
			var at := Vector3.ZERO
			for k: int in range(from, to):
				at += live[k]
			at = at / float(to - from) + Vector3(0, 0.2, 1.1)
			l.position = at if not l.visible else l.position.lerp(at, 1.0 - exp(-dt * 9.0))
			want = 1.1 + 0.5 * minf(float(to - from), 8.0)
		l.light_energy = lerpf(l.light_energy, want, 1.0 - exp(-dt * 5.0))
		l.visible = l.light_energy > 0.02
