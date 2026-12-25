# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Tent
extends Node3D
## The King's tent at night: a table with a map on it, too few candles, the
## King, and Pip holding the lantern.

const TOP: float = 0.8
const MAP := Vector2(2.4, 1.5)
const CANVAS := Color(0.92, 0.74, 0.58)

## His chair goes to war with him.
const SEAT := Vector3(-0.3, 0.06, -1.3)

var king: Person
var pip: Person
var env: Environment
## What the two of them are looking at.
var gaze: Vector3 = Vector3(0, TOP, 0)

var _lantern: OmniLight3D
var _flames: Array[OmniLight3D] = []
var _burn: Array[float] = []
var _t: float = 0.0
var _act: float = 0.0
var _puffs: Motes
var _vellum: MeshInstance3D
var _rng := RandomNumberGenerator.new()


func setup(map: Texture2D, tier: StageLight.Tier) -> void:
	_rng.seed = 5
	_light(tier)
	add_child(_canvas().instance())
	add_child(_table().instance())
	add_child(_clutter().instance())
	_vellum = MeshInstance3D.new()
	add_child(_vellum)
	lay_map(map)
	var chair := MeshInstance3D.new()
	chair.mesh = Props.build("bench", {"size": Vector2(1.0, 1.7)}, 3)
	chair.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(SEAT.x, 0.85, SEAT.z - 0.1))
	add_child(chair)
	_company()
	_puffs = Motes.new()
	add_child(_puffs)
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_puffs.setup(quad, preload("res://stage/shaders/puff.gdshader"), 220)
	_puffs.set_param(&"sun_color", Color(1.0, 0.8, 0.55))
	_puffs.set_param(&"shade_color", Color(0.3, 0.22, 0.18))


## Where a point of the map (0-1, 0-1) lies on the table.
static func on_map(uv: Vector2) -> Vector3:
	return Vector3((uv.x - 0.5) * MAP.x, TOP + 0.006, (uv.y - 0.5) * MAP.y)


# ------------------------------------------------------------------ light ---
func _light(tier: StageLight.Tier) -> void:
	var m: Dictionary = Data.stage["light"]
	var world := WorldEnvironment.new()
	env = Environment.new()
	world.environment = env
	add_child(world)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Units.color(m["haze"])
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Units.color(m["ambient"])
	env.ambient_light_energy = float(m["ambient_energy"])
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = float(m["exposure"])
	env.adjustment_enabled = true
	env.adjustment_contrast = float(m["contrast"])
	env.adjustment_saturation = float(m["saturation"])
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	if tier >= StageLight.Tier.MEDIUM:
		env.ssao_enabled = true
		env.ssao_radius = 0.09
		env.ssao_intensity = 2.2
		env.ssao_light_affect = 0.15
	# The lamp on the ridge pole.
	var lamp := SpotLight3D.new()
	lamp.position = Vector3(-0.75, 2.5, 1.15)
	lamp.rotation_degrees = Vector3(-60.0, -24.0, 0.0)
	lamp.light_color = Color(1.0, 0.82, 0.6)
	lamp.light_energy = 2.9
	lamp.spot_range = 4.6
	lamp.spot_angle = 50.0
	lamp.spot_angle_attenuation = 0.7
	lamp.shadow_enabled = true
	lamp.shadow_bias = 0.02
	lamp.shadow_normal_bias = 0.6
	lamp.shadow_blur = 1.4
	lamp.light_size = 0.05 if tier == StageLight.Tier.HIGH else 0.0
	add_child(lamp)
	# A little of the grey night through the door.
	var door := DirectionalLight3D.new()
	door.rotation_degrees = Vector3(-26.0, 62.0, 0.0)
	door.light_color = Color(0.55, 0.68, 0.9)
	door.light_energy = 0.32
	add_child(door)


func _candle(b: Bundle, at: Vector3, tall: float, shadow: bool) -> void:
	Furniture.candle(b, at, tall)
	var o := OmniLight3D.new()
	o.position = at + Vector3(0, tall + 0.07, 0)
	o.light_color = Color(1.0, 0.62, 0.3)
	o.omni_range = 1.7
	o.omni_attenuation = 1.3
	o.shadow_enabled = shadow
	o.shadow_bias = 0.02
	o.shadow_normal_bias = 0.5
	add_child(o)
	_flames.append(o)
	_burn.append(_rng.randf() * 10.0)


# ------------------------------------------------------------------- room ---
func _canvas() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 3
	b.on("earth", Color(0.75, 0.68, 0.6)).box(Vector3(-5, -0.2, -4), Vector3(5, 0.0, 3), 0.01)
	b.on("cloth", Color(0.42, 0.13, 0.12), 0.0).box(
		Vector3(-2.1, 0.0, -1.9), Vector3(2.1, 0.02, 1.4), 0.01
	)
	# Heavy cloth hanging in folds round the back.
	var rings: Array[PackedVector3Array] = []
	for r: int in 9:
		var v: float = r / 8.0
		var ring := PackedVector3Array()
		for k: int in 121:
			var u: float = k / 120.0
			var a: float = lerpf(-1.95, 1.95, u)
			var fold: float = sin(u * 74.0 + 1.6 * sin(u * 21.0)) * 0.055 * (1.0 - v * 0.55)
			var out: float = 2.75 + fold - 1.15 * smoothstep(0.55, 1.0, v)
			ring.append(Vector3(sin(a) * out * 1.28, v * 3.1, -cos(a) * out * 0.95))
		rings.append(ring)
	var k: MeshKit = b.on("linen", CANVAS, 0.0)
	k.skin(rings, false)
	for x: float in [-1.9, 1.9]:
		b.on("oak").tube(PackedVector3Array([Vector3(x, 0, -2.0), Vector3(x, 3.1, -1.75)]), 0.05, 8)
		b.on("rope").tube(
			PackedVector3Array([Vector3(x - 0.055, 1.9, -1.88), Vector3(x + 0.055, 1.96, -1.88)]),
			0.06,
			8
		)
	# The standard he takes everywhere.
	var flag: Transform3D = Transform3D(Basis(), Vector3(0.0, 1.35, -2.05))
	b.place("linen", flag, Color(0.36, 0.17, 0.38)).slab(
		PackedVector2Array(
			[
				Vector2(0, -0.42),
				Vector2(0.42, -0.2),
				Vector2(0.42, 1.1),
				Vector2(-0.42, 1.1),
				Vector2(-0.42, -0.2)
			]
		),
		0.0,
		0.02,
		0.01
	)
	b.place("gold", flag).slab(
		PackedVector2Array(
			[Vector2(-0.2, 0.18), Vector2(0.2, 0.18), Vector2(0.22, 0.32), Vector2(-0.22, 0.32)]
		),
		0.02,
		0.035,
		0.006
	)
	for x: float in [-0.17, 0.0, 0.17]:
		b.on("gold").slab(
			PackedVector2Array(
				[Vector2(x - 0.075, 0.3), Vector2(x + 0.075, 0.3), Vector2(x * 1.25, 0.56)]
			),
			0.02,
			0.034,
			0.006
		)
	b.move(Transform3D.IDENTITY)
	b.on("oak").tube(
		PackedVector3Array([Vector3(-0.6, 2.47, -2.05), Vector3(0.6, 2.47, -2.05)]), 0.025, 8
	)
	return b


func _table() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 8
	var x: float = MAP.x * 0.5 + 0.2
	var z: float = MAP.y * 0.5 + 0.12
	for i: int in 7:
		var z0: float = lerpf(-z, z, i / 7.0)
		var z1: float = lerpf(-z, z, (i + 1) / 7.0)
		var y: float = TOP + b.rng.randf_range(-0.003, 0.0)
		var out: float = b.rng.randf_range(0.0, 0.03)
		# Planks lie flat: a slab laid on its back.
		var lay := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, y - 0.045, 0))
		b.place("oak", lay, Color(1.15, 1.0, 0.86)).slab(
			MeshKit.rect(-x - out, -z1 + 0.002, x + out, -z0 - 0.002), 0.0, 0.045, 0.006, true
		)
	b.move(Transform3D.IDENTITY)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			b.on("oak").box(
				Vector3(sx * (x - 0.16) - 0.05, 0, sz * (z - 0.14) - 0.05),
				Vector3(sx * (x - 0.16) + 0.05, TOP - 0.05, sz * (z - 0.14) + 0.05),
				0.012,
				true
			)
	return b


## What holds the map's corners down, and what has been put on it since.
func _clutter() -> Bundle:
	var b := Bundle.new()
	b.rng.seed = 21
	_candle(b, Vector3(-1.27, TOP, -0.66), 0.17, true)
	_candle(b, Vector3(-1.19, TOP, -0.76), 0.1, false)
	_candle(b, Vector3(1.25, TOP, -0.74), 0.14, false)
	Furniture.book(
		b, Vector3(1.27, TOP, 0.52), Vector3(0.2, 0.05, 0.27), Color(1.2, 0.5, 0.42), 0.3
	)
	Furniture.book(
		b, Vector3(1.28, TOP + 0.05, 0.5), Vector3(0.17, 0.035, 0.23), Color(0.6, 0.8, 0.9), -0.2
	)
	Props.goblet(b, Vector3(0.36, TOP + 0.004, -0.71))
	Furniture.coins(b, Vector3(-1.28, TOP, 0.55), 11, 0.09)
	# A dagger through the corner, because pins are for tailors.
	var at := Transform3D(
		Basis(Vector3(0, 0, 1), 0.24) * Basis(Vector3(1, 0, 0), -0.16), Vector3(1.13, TOP, -0.64)
	)
	b.place("steel", at).slab(
		PackedVector2Array(
			[
				Vector2(0, -0.02),
				Vector2(0.014, 0.05),
				Vector2(0.012, 0.16),
				Vector2(-0.012, 0.16),
				Vector2(-0.014, 0.05)
			]
		),
		-0.002,
		0.002,
		0.001,
		true
	)
	b.place("bronze", at).box(
		Vector3(-0.045, 0.16, -0.007), Vector3(0.045, 0.173, 0.007), 0.003, true
	)
	b.place("leather", at).tube(
		PackedVector3Array([Vector3(0, 0.17, 0), Vector3(0, 0.255, 0)]), 0.0095, 8
	)
	b.place("bronze", at).lump(Vector3(0, 0.262, 0), Vector3.ONE * 0.014, 8)
	b.move(Transform3D.IDENTITY)
	b.on("stone", Color(0.7, 0.68, 0.64)).rock(Vector3(-1.13, TOP + 0.025, 0.7), 0.045, b.rng)
	# A pie. Nobody has admitted to the pie.
	b.on("bronze").lathe(
		PackedVector2Array([Vector2(0.1, 0.0), Vector2(0.125, 0.012), Vector2(0.0, 0.01)]),
		Vector3(0.98, TOP + 0.005, 0.78),
		18
	)
	b.on("bone", Color(0.95, 0.62, 0.34)).lathe(
		PackedVector2Array(
			[Vector2(0.085, 0.0), Vector2(0.095, 0.035), Vector2(0.06, 0.055), Vector2(0.0, 0.06)]
		),
		Vector3(0.98, TOP + 0.015, 0.78),
		18
	)
	return b


func lay_map(tex: Texture2D) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	# The lamp hangs right over it.
	m.albedo_color = Color(0.74, 0.71, 0.68)
	m.roughness = 0.88
	m.metallic_specular = 0.25
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_vellum.material_override = m
	unroll(1.0)


## Vellum that would rather be a scroll: `k` of it lies flat, 0-1, and the rest
## is wound up at the right-hand end.
func unroll(k: float) -> void:
	_vellum.visible = k > 0.0
	if k <= 0.0:
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx: int = 48 if k >= 1.0 else 150
	var nz: int = 30 if k >= 1.0 else 4
	var flat: float = k * MAP.x
	for j: int in nz + 1:
		for i: int in nx + 1:
			var u: float = i / float(nx)
			var v: float = j / float(nz)
			var x: float = u * MAP.x
			var y: float = 0.0022 + 0.0016 * sin(u * 9.0 + v * 4.0) * sin(v * 7.0 + 1.0)
			if x > flat:
				# Round and round, each turn lying on the one before.
				var wide: float = 0.05
				var a: float = (x - flat) / wide
				var r: float = wide - a * 0.0009
				x = flat + sin(a) * r
				y = 0.003 + wide - cos(a) * r
			elif k >= 1.0:
				var edge: float = smoothstep(0.06, 0.0, minf(u, 1.0 - u))
				y += edge * edge * 0.016 * (0.5 + 0.5 * sin(v * 5.0 + u * 3.0))
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(x - MAP.x * 0.5, TOP + y, (v - 0.5) * MAP.y))
	for j: int in nz:
		for i: int in nx:
			var a: int = j * (nx + 1) + i
			for n: int in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(n)
	st.generate_normals()
	st.generate_tangents()
	_vellum.mesh = st.commit()


# ----------------------------------------------------------------- people ---
func _company() -> void:
	king = Person.new()
	add_child(king)
	king.setup("grumbold", 1)
	king.scale = Vector3.ONE * 1.95 / king.tall
	king.position = SEAT
	king.play("sitting-idle", 0.8, 0.0)
	king.set_mood(&"angry")
	king.snap(0.3)
	pip = Person.new()
	add_child(pip)
	pip.setup("squire", 2)
	pip.scale = Vector3.ONE * 1.58 / pip.tall
	pip.position = Vector3(0.5, 0.0, -1.3)
	pip.rotation.y = -0.3
	pip.play("idle-lantern", 1.0, 0.0)
	pip.snap(0.6)
	var b := Bundle.new()
	b.rng.seed = 2
	b.on("iron").tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -0.12, 0)]), 0.004, 5)
	for y: float in [-0.12, -0.33]:
		b.on("iron").lathe(
			PackedVector2Array([Vector2(0.06, 0.0), Vector2(0.06, 0.016), Vector2(0.0, 0.016)]),
			Vector3(0, y, 0),
			8
		)
	for k: int in 4:
		var a: float = TAU * k / 4.0
		var p := Vector3(cos(a), 0, sin(a)) * 0.054
		b.on("iron").tube(
			PackedVector3Array([p + Vector3(0, -0.12, 0), p + Vector3(0, -0.33, 0)]), 0.004, 5
		)
	Props.flame(b, Vector3(0, -0.3, 0), 0.8)
	pip.hold("r", b, true)
	_lantern = OmniLight3D.new()
	_lantern.light_color = Color(1.0, 0.68, 0.36)
	_lantern.omni_range = 2.6
	_lantern.omni_attenuation = 1.2
	add_child(_lantern)


## The King does something for a while, then folds his arms again.
func act(clip: String, mood: StringName, seconds: float) -> void:
	king.play(clip, 1.0, 0.18, true)
	king.set_mood(mood)
	_act = seconds


## The saucepan is for as long as somebody else has the crown. Afterwards he
## goes without: he has it back, and the goat has it.
func at_peace(on: bool) -> void:
	king.wear("Hat", not on)


func dust(at: Vector3, n: int, wide: float, color: Color = Color(0.72, 0.66, 0.58, 0.5)) -> void:
	for i: int in n:
		var out: Vector2 = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf()
		_puffs.add(
			at + Vector3(out.x * wide, _rng.randf() * 0.03, out.y * wide * 0.4),
			Vector3(out.x * 0.12, _rng.randf_range(0.02, 0.1), out.y * 0.1),
			_rng.randf_range(0.7, 1.7),
			Vector2(0.012, _rng.randf_range(0.035, 0.07)),
			color,
			Vector3(2.4, -0.01, -99.0),
			Vector3(_rng.randf_range(-0.8, 0.8), _rng.randf(), 1.0)
		)


func show_frame(dt: float) -> void:
	_t += dt
	_puffs.tick(_t)
	for i: int in _flames.size():
		var f: float = _t * 7.0 + _burn[i]
		_flames[i].light_energy = 0.62 + 0.09 * sin(f) * sin(f * 0.37 + 1.0) + 0.05 * sin(f * 2.3)
	if _act > 0.0:
		_act -= dt
		if _act <= 0.0:
			king.play("sitting-idle", 0.8, 0.5)
			king.set_mood(&"angry")
	_lantern.light_energy = 0.85 + 0.08 * sin(_t * 9.0) * sin(_t * 3.1)
	_lantern.position = pip.grip("r").global_position + Vector3(0.0, -0.24, 0.12)
	king.gaze = gaze
	pip.gaze = gaze
	var to: Vector3 = gaze - king.position
	king.rotation.y = lerp_angle(king.rotation.y, atan2(to.x, to.z) * 0.25, 1.0 - exp(-dt * 2.0))
	king.show_frame(dt)
	pip.show_frame(dt)
