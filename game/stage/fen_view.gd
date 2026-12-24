# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name FenView
extends Node3D
## The fen at work: a lake that arrives, air one should not take a light to,
## and three hot springs with a gauge on each. Reads the timeline; decides
## nothing (see Marsh).

## Depth of a spring's shaft below the floor, m.
const SHAFT: float = 3.0
const DIAL: float = 0.62

var castle: CastleData
var land: Diorama
var fx: StageFx
## Set by the stage every frame: the tick the audience is at.
var cursor: float = 0.0

var _rules: Dictionary = {}
var _flood: Dictionary = {}
var _gas: Array[Dictionary] = []
var _vents: Array[Dictionary] = []
var _debt: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(data: CastleData, where: Diorama, effects: StageFx) -> void:
	castle = data
	land = where
	fx = effects
	_rules = data.marsh
	_rng.seed = 21
	for i: int in castle.water.size():
		land.set_level(i, float(castle.water[i]["y"]))
	for g: Dictionary in _rules.get("gas", []):
		_gas.append(_cloud(Units.vec2(g["at"])))
	for v: Dictionary in _rules.get("vents", []):
		_vents.append(_spring(v))


func on_event(e: Dictionary, quiet: bool) -> void:
	match e["k"]:
		&"flood":
			_flood = e
		&"gas":
			if int(e["i"]) < _gas.size():
				_gas[int(e["i"])]["want"] = float(e["r"])
				if quiet:
					_gas[int(e["i"])]["r"] = float(e["r"])
		&"vent":
			var v: Dictionary = _vents[int(e["i"])]
			if e["s"] == &"open":
				v["open"] = true
			else:
				v["s"] = e["s"]
				v["since"] = 0.0


func show_frame(dt: float) -> void:
	_debt += dt * 60.0 * fx.amount
	var n: int = int(_debt)
	_debt -= n
	if not _flood.is_empty():
		_rise(n)
	for g: Dictionary in _gas:
		_drift(g, dt)
	for i: int in _vents.size():
		_boil(i, dt, n)


# --------------------------------------------------------------- the lake ---
func _rise(n: int) -> void:
	var k: float = (cursor - float(_flood["t"])) / float(_flood["ticks"])
	var y: float = CastleData.flood_level(float(_flood["from"]), float(_flood["to"]), k)
	land.set_level(int(_flood["pool"]), y)
	if k >= 1.0:
		return
	# Everything that was behind the gate, in a hurry.
	var p: Vector2 = _flood["p"]
	var rush: float = 1.0 - k
	var sill: float = castle.ground_y(p.x - 1.0)
	for i: int in ceili(n * 3 * rush):
		var at := Vector3(
			p.x + _rng.randf_range(-0.6, 1.4),
			maxf(y, sill) + _rng.randf_range(0.0, 1.9) * rush,
			_rng.randf_range(-2.4, 1.5)
		)
		fx.gush(at, Vector3(4.5 + 5.0 * rush, 1.2, 0.0), 2.2, y)
	if n > 0:
		var x: float = p.x + _rng.randf_range(3.0, 9.0)
		fx.dust(
			Vector3(x, y + 0.3, _rng.randf_range(-2.0, 1.6)),
			1,
			StageFx.STEAM,
			Vector3(2.0, 1.2, 0.3),
			0.8,
			0.7 + rush,
			1.6
		)


# ---------------------------------------------------------------- bad air ---
func _cloud(at: Vector2) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(at.x, at.y, 0.0)
	add_child(root)
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	for k: int in 3:
		var m := ShaderMaterial.new()
		m.shader = preload("res://stage/shaders/gas.gdshader")
		m.set_shader_parameter("seed", at.x * 1.7 + k * 5.3)
		m.set_shader_parameter("thick", [0.5, 0.4, 0.34][k])
		m.set_shader_parameter("color", Color(0.46, 0.5, 0.24))
		m.set_shader_parameter("floor_y", castle.ground_y(at.x))
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = m
		mi.position.z = [-1.7, 0.2, 1.95][k]
		mi.scale = Vector3.ONE * [1.0, 0.97, 1.0][k]
		mi.sorting_offset = float(k)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	root.scale = Vector3.ONE * 0.001
	return {"node": root, "r": 0.0, "want": 0.0, "t": at.x}


func _drift(g: Dictionary, dt: float) -> void:
	var want: float = g["want"]
	# It comes up slowly. It leaves at once.
	var pace: float = 9.0 if want <= 0.0 else 0.9
	g["r"] = lerpf(float(g["r"]), want, 1.0 - exp(-dt * pace))
	g["t"] = float(g["t"]) + dt
	var root: Node3D = g["node"]
	root.visible = float(g["r"]) > 0.05
	var breath: float = 1.0 + 0.015 * sin(float(g["t"]) * 0.9)
	root.scale = Vector3(1.0, 1.0, 0.0) * float(g["r"]) * breath + Vector3(0.0, 0.0, 1.0)


# ------------------------------------------------------------ hot springs ---
## A brick shaft, the water in it, a lid, and a dial that somebody polishes.
func _spring(rule: Dictionary) -> Dictionary:
	var at: Vector2 = Units.vec2(rule["at"])
	var w: float = float(rule["width"]) * 0.5
	var b := Bundle.new()
	b.rng.seed = roundi(at.x)
	# Clear of the ground, which is not cut as straight as all that.
	var z: float = Diorama.FACE + 0.36
	b.on("cinder").box(Vector3(-w, -SHAFT, z - 0.4), Vector3(w, 0.02, z + 0.03), 0.0)
	for sx: float in [-1.0, 1.0]:
		var x0: float = minf(sx * w, sx * (w + 0.24))
		for k: int in ceili(SHAFT / 0.36):
			b.on("brick", Color.WHITE, 0.12).box(
				Vector3(x0, -SHAFT + k * 0.36, z - 0.5),
				Vector3(x0 + 0.24, -SHAFT + k * 0.36 + 0.34, z + 0.12),
				0.015
			)
	# The pipe up to the dial, and its brackets.
	var dial := Vector3(w + 0.24 + DIAL + 0.22, -1.25, z + 0.16)
	b.on("bronze", Color(1.3, 1.1, 0.8)).tube(
		PackedVector3Array(
			[
				Vector3(w, -2.3, z + 0.1),
				Vector3(dial.x - 0.12, -2.3, z + 0.1),
				Vector3(dial.x, -2.2, z + 0.1),
				Vector3(dial.x, dial.y - DIAL, z + 0.1)
			]
		),
		0.06,
		9
	)
	var flat := Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), dial)
	b.place("bronze", flat, Color(1.35, 1.15, 0.8)).lathe(
		PackedVector2Array(
			[
				Vector2(DIAL + 0.09, -0.14),
				Vector2(DIAL + 0.1, 0.03),
				Vector2(DIAL + 0.05, 0.08),
				Vector2(DIAL, 0.05)
			]
		),
		Vector3.ZERO,
		32
	)
	b.place("wax", flat, Color(0.96, 0.92, 0.8)).lathe(
		PackedVector2Array([Vector2(DIAL + 0.02, 0.03), Vector2(0.0, 0.031)]), Vector3.ZERO, 32
	)
	b.move(Transform3D.IDENTITY)
	for k: int in 12:
		var a: float = k * TAU / 12.0
		var out := Vector3(sin(a), cos(a), 0.0)
		b.on("cinder").tube(
			PackedVector3Array(
				[
					dial + out * DIAL * (0.7 if k % 3 == 0 else 0.8) + Vector3(0, 0, 0.034),
					dial + out * DIAL * 0.92 + Vector3(0, 0, 0.034)
				]
			),
			0.022 if k % 3 == 0 else 0.013,
			4
		)
	# The part of the hour when it is better to be elsewhere.
	var red := PackedVector2Array()
	for k: int in 7:
		var a: float = lerpf(-0.16, 0.0, k / 6.0) * TAU
		red.append(Vector2(sin(a), cos(a)) * DIAL * 0.92)
	for k: int in range(6, -1, -1):
		var a: float = lerpf(-0.16, 0.0, k / 6.0) * TAU
		red.append(Vector2(sin(a), cos(a)) * DIAL * 0.62)
	red.reverse()
	var mark: MeshKit = b.on("wax", Color(0.72, 0.1, 0.07), 0.0)
	mark.xf = Transform3D(Basis.IDENTITY, dial)
	mark.slab(red, 0.03, 0.036, 0.0)
	mark.xf = Transform3D.IDENTITY
	var works: MeshInstance3D = b.instance()
	works.position = Vector3(at.x, at.y, 0.0)
	add_child(works)

	var pin := Bundle.new()
	pin.on("cinder").slab(
		PackedVector2Array(
			[
				Vector2(-0.045, -0.14),
				Vector2(0.045, -0.14),
				Vector2(0.03, 0.2),
				Vector2(0.0, DIAL * 0.84),
				Vector2(-0.03, 0.2)
			]
		),
		0.0,
		0.02,
		0.004
	)
	pin.on("bronze").lump(Vector3(0, 0, 0.02), Vector3(0.07, 0.07, 0.035), 12)
	var needle: MeshInstance3D = pin.instance()
	needle.position = works.position + dial + Vector3(0, 0, 0.05)
	add_child(needle)

	var l := Bundle.new()
	l.on("iron", Color(0.8, 0.8, 0.85)).box(
		Vector3(0.0, 0.0, -1.35), Vector3(w * 2.0, 0.09, 1.25), 0.03
	)
	for k: int in 3:
		l.on("bronze").box(
			Vector3(0.0, 0.08, -1.1 + k * 0.95), Vector3(w * 2.0, 0.125, -0.95 + k * 0.95), 0.015
		)
	var lid: MeshInstance3D = l.instance()
	lid.position = works.position + Vector3(-w, 0.01, 0.0)
	add_child(lid)

	var quad := QuadMesh.new()
	quad.size = Vector2(w * 1.9, 1.0)
	quad.center_offset = Vector3(0.0, 0.5, 0.0)
	var water := MeshInstance3D.new()
	water.mesh = quad
	var wm := ShaderMaterial.new()
	wm.shader = preload("res://stage/shaders/water_side.gdshader")
	wm.set_shader_parameter("deep", Color(0.05, 0.16, 0.17))
	wm.set_shader_parameter("shallow", Color(0.25, 0.5, 0.48))
	wm.set_shader_parameter("foam", 0.8)
	water.material_override = wm
	water.position = Vector3(at.x, at.y - SHAFT, z + 0.05)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

	var jets: Array[MeshInstance3D] = []
	for k: int in 2:
		var tall := QuadMesh.new()
		tall.size = Vector2.ONE
		tall.center_offset = Vector3(0.0, 0.5, 0.0)
		var m := ShaderMaterial.new()
		m.shader = preload("res://stage/shaders/geyser.gdshader")
		m.set_shader_parameter("seed", at.x + k * 3.1)
		var jet := MeshInstance3D.new()
		jet.mesh = tall
		jet.material_override = m
		jet.position = Vector3(at.x, at.y, [-0.5, 1.1][k])
		jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		jet.visible = false
		add_child(jet)
		jets.append(jet)
	return {
		"at": at,
		"w": w,
		"high": float(rule["high"]),
		"lid": lid,
		"needle": needle,
		"water": water,
		"mat": wm,
		"jets": jets,
		"s": &"rest",
		"since": 9.0,
		"open": not rule.has("plug"),
		"power": 0.0,
		"ajar": 0.0
	}


func _boil(i: int, dt: float, n: int) -> void:
	var v: Dictionary = _vents[i]
	var rule: Dictionary = _rules["vents"][i]
	var every: float = float(rule["every"]) * Units.TICKS_PER_SECOND
	var k: float = fposmod(
		(cursor - float(rule.get("late", 0.0)) * Units.TICKS_PER_SECOND) / every, 1.0
	)
	var at: Vector2 = v["at"]
	var w: float = v["w"]
	v["since"] = float(v["since"]) + dt
	var blow: bool = v["s"] == &"blow"
	var needle: Node3D = v["needle"]
	var tremble: float = 0.05 * sin(cursor * 0.9) * smoothstep(0.84, 0.95, k)
	needle.rotation.z = -k * TAU + tremble
	# It fills as the hour goes round.
	var full: float = 1.0 if blow else 0.12 + 0.86 * k * k
	var top: float = at.y - SHAFT + SHAFT * full
	var water: MeshInstance3D = v["water"]
	water.scale.y = SHAFT * full + 0.1
	(v["mat"] as ShaderMaterial).set_shader_parameter("surface_y", top)
	var open: bool = v["open"]
	var shake: float = 0.0
	if v["s"] == &"hiss":
		shake = 0.02 + 0.03 * absf(sin(cursor * 0.8))
	elif blow and not open:
		shake = 0.06 + 0.09 * absf(sin(cursor * 1.1))
	elif blow:
		shake = 1.0
	v["ajar"] = lerpf(float(v["ajar"]), shake, 1.0 - exp(-dt * 16.0))
	(v["lid"] as Node3D).rotation.z = float(v["ajar"]) * 1.75
	if n > 0 and (v["s"] == &"hiss" or blow):
		# Steam, wherever it can get out.
		var side: float = 1.0 if _rng.randf() < 0.5 else -1.0
		fx.dust(
			Vector3(at.x + side * w, at.y + 0.15, _rng.randf_range(-0.8, 1.5)),
			1,
			StageFx.STEAM,
			Vector3(side * (3.4 if blow else 1.4), 0.9, 0.5),
			0.4,
			0.5 if blow else 0.3,
			1.1
		)
	var want: float = 1.0 if blow and open else 0.0
	v["power"] = lerpf(float(v["power"]), want, 1.0 - exp(-dt * (13.0 if want > 0.5 else 4.0)))
	var power: float = v["power"]
	for jet: MeshInstance3D in v["jets"]:
		jet.visible = power > 0.03
		var tall: float = float(v["high"]) * (0.25 + 0.75 * power)
		jet.scale = Vector3(w * 2.5, tall, 1.0)
		var m := jet.material_override as ShaderMaterial
		m.set_shader_parameter("tall", tall)
		m.set_shader_parameter("power", power)
	if want > 0.5:
		var high: float = v["high"]
		for j: int in n * 4:
			var up: float = sqrt(2.0 * StageFx.FALL * high) * _rng.randf_range(0.5, 1.02)
			fx.gush(
				Vector3(
					at.x + _rng.randf_range(-w, w) * 0.7, at.y + 0.2, _rng.randf_range(-0.6, 1.4)
				),
				Vector3(_rng.randfn() * 0.8, up, 0.3),
				0.7,
				at.y
			)
		fx.dust(
			Vector3(at.x, at.y + high * _rng.randf_range(0.5, 0.95), 0.8),
			n,
			StageFx.STEAM,
			Vector3(0.0, 2.2, 0.5),
			1.8,
			1.3,
			2.4
		)
