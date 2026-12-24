# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Diorama
extends Node3D
## The model landscape a castle stands on: turf and earth sliced open at the
## front so that cellars and moats can be seen into, meadow before it, hills
## and woods behind (docs/DESIGN.md §2.2). Looks only; the simulation has its
## own ground.

## Where the front of the ground is cut, metres towards the viewer.
const FACE: float = 1.75
const BACK: float = -150.0
const MEADOW_Y: float = -4.6

var castle: CastleData
var tier: StageLight.Tier = StageLight.Tier.HIGH

var _noise := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _look: Dictionary = {}
var _xs := PackedFloat32Array()
## Scans, mud and bare trees instead of felt hills (data/looks).
var _real: bool = false


func setup(data: CastleData, t: StageLight.Tier) -> void:
	castle = data
	tier = t
	_rng.seed = hash(data.id + "land")
	_noise.seed = _rng.randi() % 100000
	_noise.frequency = 0.021
	_noise.fractal_octaves = 3
	_fine.seed = _noise.seed + 1
	_fine.frequency = 0.16
	var looks: Dictionary = Data.stage.get("lands", {})
	_look = looks.get(data.realm, looks["greenmantle"])
	_real = not Data.look.is_empty()
	_make_columns()
	_ground_sheet()
	_cut_face()
	_meadow()
	_water()
	_scatter()
	_buried()


# ----------------------------------------------------------------- shape ---
func _in_water(x: float, margin: float = 0.0) -> bool:
	for w: Dictionary in castle.water:
		if x > float(w["x0"]) - margin and x < float(w["x1"]) + margin:
			return true
	return false


## The surface as if cellars were filled in.
func _lid(x: float) -> float:
	var y: float = castle.ground_y(x)
	if _in_water(x, 0.2):
		return y
	var left: float = y
	var right: float = y
	for p: Vector2 in castle.ground:
		if p.x <= x:
			left = maxf(left, p.y) if absf(p.x - x) < 12.0 else left
		else:
			right = maxf(right, p.y) if absf(p.x - x) < 12.0 else right
	return maxf(y, minf(left, right))


## Height of the land at (x, z).
func height(x: float, z: float) -> float:
	var sim_y: float = castle.ground_y(x)
	if z > -1.35:
		return sim_y
	# The moat swings away behind the castle instead of running straight.
	var bend: float = maxf(0.0, -z - 3.0)
	var y: float = _lid(x + bend * bend * 0.011 * (1.0 if x < 30.0 else 0.6))
	var far: float = smoothstep(4.0, 34.0, -z)
	var hills: float = (_noise.get_noise_2d(x * 1.1, z * 1.6) + 0.12) * 9.0
	hills += (
		smoothstep(38.0, 130.0, -z) * (9.0 + 13.0 * _noise.get_noise_2d(x * 0.5 + 300.0, z * 0.4))
	)
	y += far * hills
	y += _fine.get_noise_2d(x, z) * 0.16 * smoothstep(1.4, 4.0, -z)
	if _real:
		# Churned and gullied instead of rolled out.
		y += (0.5 - absf(_fine.get_noise_2d(x * 0.5, z * 0.7))) * 1.5 * smoothstep(5.0, 22.0, -z)
		y += _fine.get_noise_2d(x * 2.6, z * 2.6) * 0.12 * smoothstep(1.6, 3.5, -z)
	return y


func _make_columns() -> void:
	var xs: Array[float] = []
	var x: float = -46.0
	while x <= 100.0:
		xs.append(x)
		x += 0.6 if x > -8.0 and x < 56.0 else 1.6
	for p: Vector2 in castle.ground:
		if p.x > -46.0 and p.x < 100.0:
			xs.append(p.x)
	xs.sort()
	for v: float in xs:
		if _xs.is_empty() or v - _xs[-1] > 0.02:
			_xs.append(v)


func _rows() -> PackedFloat32Array:
	return PackedFloat32Array(
		[
			FACE,
			0.8,
			0.0,
			-1.34,
			-1.36,
			-2.0,
			-2.8,
			-3.8,
			-5.0,
			-6.5,
			-8.5,
			-11.0,
			-14.0,
			-18.0,
			-23.0,
			-29.0,
			-36.0,
			-45.0,
			-56.0,
			-70.0,
			-88.0,
			-110.0,
			BACK
		]
	)


func _ground_sheet() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs: PackedFloat32Array = _rows()
	var n: int = _xs.size()
	for r: int in zs.size():
		for x: float in _xs:
			# Far rows fan out so the horizon reaches past the frame.
			var fx: float = x + (x - 24.0) * smoothstep(20.0, 150.0, -zs[r]) * 1.3
			var y: float = height(fx, zs[r])
			# x: 0 on turf, 1 where the ground has been dug.
			var dug: float = clampf((_lid(x) - y) * 3.0, 0.0, 1.0) if zs[r] > -1.35 else 0.0
			if _in_water(x, 0.0) and zs[r] > -34.0:
				dug = maxf(dug, smoothstep(-0.1, -0.7, y))
			var worn: float = _trodden(fx, zs[r])
			st.set_color(Color(dug, worn, smoothstep(30.0, 130.0, -zs[r]), 1.0))
			st.set_uv(Vector2(fx, zs[r]))
			st.add_vertex(Vector3(fx, y, zs[r]))
	for r: int in zs.size() - 1:
		for k: int in n - 1:
			var a: int = r * n + k
			for i: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _land_material()
	add_child(mi)


## The path from the trebuchet to the gate, and the yard inside.
func _trodden(x: float, z: float) -> float:
	var b: Rect2 = castle.bounds
	var yard: float = (
		smoothstep(b.position.x - 1.5, b.position.x + 0.5, x)
		* (1.0 - smoothstep(b.end.x - 0.5, b.end.x + 2.0, x))
		* (1.0 - smoothstep(1.5, 6.0, -z))
	)
	var path: float = (
		(1.0 - smoothstep(0.5, 1.5, absf(z + 0.2 + sin(x * 0.35) * 0.5)))
		* (1.0 - smoothstep(b.position.x - 1.0, b.position.x, x))
	)
	var camp: float = 1.0 - smoothstep(2.5, 6.0, Vector2(x, z * 1.4).length())
	return clampf(maxf(maxf(yard, path * 0.8), camp), 0.0, 1.0)


func _land_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if _real:
		m.shader = preload("res://stage/shaders/land_real.gdshader")
		for pair: Array in [["turf", "grass"], ["soil", "mud"], ["drift", "snow"]]:
			m.set_shader_parameter(pair[0], load("res://art/scans/%s.webp" % pair[1]))
			m.set_shader_parameter(pair[0] + "_n", load("res://art/scans/%s_n.webp" % pair[1]))
		for k: String in ["grass_dark", "grass", "grass_light"]:
			m.set_shader_parameter(k, Units.color(_look[k]))
		for k: String in ["wet", "snow"]:
			m.set_shader_parameter(k, float(Data.look.get(k, 0.0)))
		return m
	m.shader = preload("res://stage/shaders/land.gdshader")
	for pair: Array in [["turf", "grass"], ["soil", "earth"]]:
		m.set_shader_parameter(pair[0], load("res://art/surfaces/%s.webp" % pair[1]))
		m.set_shader_parameter(pair[0] + "_n", load("res://art/surfaces/%s_n.webp" % pair[1]))
	for k: String in ["grass_dark", "grass", "grass_light", "soil_dark", "soil_mid", "soil_light"]:
		m.set_shader_parameter(k, Units.color(_look[k]))
	return m


## The slice through the ground: turf, soil, clay, bedrock.
func _cut_face() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = _xs.size()
	var rows: int = 12
	for r: int in rows + 1:
		for x: float in _xs:
			var top: float = castle.ground_y(x)
			var y: float = lerpf(top, MEADOW_Y - 0.6, r / float(rows))
			var out: float = (
				FACE + 0.02 + (0.35 * r / rows) + _fine.get_noise_2d(x * 3.0, y * 3.0) * 0.12
			)
			st.set_uv(Vector2(x, y))
			st.set_uv2(Vector2(top - y, _lid(x) - y))
			st.add_vertex(Vector3(x, y, out if r > 0 else FACE))
	for r: int in rows:
		for k: int in n - 1:
			var a: int = r * n + k
			for i: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/strata.gdshader")
	var from: String = "res://art/scans/" if _real else "res://art/surfaces/"
	m.set_shader_parameter("soil", load(from + "earth.webp"))
	m.set_shader_parameter("soil_n", load(from + "earth_n.webp"))
	m.set_shader_parameter("rock", load(from + "rubble.webp"))
	for k: String in ["grass", "soil_dark", "soil_mid", "soil_light", "rock_dark", "rock_light"]:
		m.set_shader_parameter(k, Units.color(_look[k]))
	mi.material_override = m
	add_child(mi)


## A lower field in front, close to the lens and soft.
func _meadow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs := PackedFloat32Array([FACE - 0.5, 2.6, 3.6, 5.0, 7.0, 10.0, 14.0, 20.0, 28.0])
	var xs := PackedFloat32Array()
	for k: int in 80:
		xs.append(-46.0 + k * 1.85)
	for z: float in zs:
		for x: float in xs:
			var y: float = MEADOW_Y + _fine.get_noise_2d(x * 0.6, z) * 0.5 - (z - 2.0) * 0.12
			st.set_color(Color(0.0, 0.0, 0.0, 1.0))
			st.set_uv(Vector2(x, z))
			st.add_vertex(Vector3(x, y, z))
	var n: int = xs.size()
	for r: int in zs.size() - 1:
		for k: int in n - 1:
			var a: int = r * n + k
			for i: int in [a, a + 1, a + n, a + 1, a + n + 1, a + n]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: ShaderMaterial = _land_material()
	# Darker than the lawn: a quiet frame for the interface to sit on.
	for tone: String in ["grass_dark", "grass", "grass_light"]:
		m.set_shader_parameter(tone, Units.color(_look[tone]).darkened(0.3))
	m.set_shader_parameter("shade", 0.55)
	mi.material_override = m
	add_child(mi)


# ----------------------------------------------------------------- water ---
func _water() -> void:
	for w: Dictionary in castle.water:
		var x0: float = w["x0"]
		var x1: float = w["x1"]
		var y: float = w["y"]
		var kit := MeshKit.new()
		var zs := PackedFloat32Array(
			[FACE + 0.04, 0.0, -2.0, -4.0, -7.0, -11.0, -16.0, -22.0, -30.0]
		)
		for k: int in zs.size() - 1:
			var s0: float = maxf(0.0, -zs[k] - 3.0)
			var s1: float = maxf(0.0, -zs[k + 1] - 3.0)
			var o0: float = s0 * s0 * 0.011
			var o1: float = s1 * s1 * 0.011
			kit.quad(
				Vector3(x0 - 0.4 - o0, y, zs[k]),
				Vector3(x1 + 0.4 - o0, y, zs[k]),
				Vector3(x1 + 0.4 - o1, y, zs[k + 1]),
				Vector3(x0 - 0.4 - o1, y, zs[k + 1])
			)
		var m := ShaderMaterial.new()
		m.shader = preload("res://stage/shaders/water.gdshader")
		if _real:
			m.shader = preload("res://stage/shaders/water_real.gdshader")
			m.set_shader_parameter("rain", 1.0 if Data.look.get("weather", "") == "rain" else 0.0)
		m.set_shader_parameter("deep", Units.color(_look["water_deep"]))
		m.set_shader_parameter("shallow", Units.color(_look["water_light"]))
		var mi := MeshInstance3D.new()
		mi.mesh = kit.commit(m)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		# The slice through the water.
		var side := MeshKit.new()
		var bottom: float = w["bottom"]
		var cols: int = 14
		for k: int in cols:
			var a: float = lerpf(x0, x1, k / float(cols))
			var b: float = lerpf(x0, x1, (k + 1) / float(cols))
			side.quad(
				Vector3(a, maxf(bottom, castle.ground_y(a)), FACE + 0.03),
				Vector3(b, maxf(bottom, castle.ground_y(b)), FACE + 0.03),
				Vector3(b, y, FACE + 0.03),
				Vector3(a, y, FACE + 0.03),
				0.0,
				1.0
			)
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://stage/shaders/water_side.gdshader")
		sm.set_shader_parameter("deep", Units.color(_look["water_deep"]))
		sm.set_shader_parameter("shallow", Units.color(_look["water_light"]))
		sm.set_shader_parameter("surface_y", y)
		sm.set_shader_parameter("foam", 0.12 if _real else 1.0)
		var si := MeshInstance3D.new()
		si.mesh = side.commit(sm)
		si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(si)


# ------------------------------------------------------------- vegetation ---
func _open_ground(x: float, z: float) -> bool:
	if _in_water(x, 0.35) and z > -32.0:
		return false
	return _trodden(x, z) < 0.35


func _scatter() -> void:
	var share: float = [0.35, 0.7, 1.0][tier] * (1.0 - 0.75 * float(Data.look.get("snow", 0.0)))
	_grass(int(9000 * share), Vector2(-14.0, 60.0), Vector2(-16.0, FACE - 0.05), 0.85, 0.0)
	_grass(int(2600 * share), Vector2(-14.0, 60.0), Vector2(FACE - 0.22, FACE + 0.02), 1.0, 0.0)
	_grass(int(6200 * share), Vector2(-24.0, 74.0), Vector2(2.4, 30.0), 1.7, 1.0)
	if not _real:
		_flowers(int(620 * share))
	_trees()
	_smoke(int(Data.look.get("smoke", 0)))
	if _real:
		Battlefield.dress(self)


func _multi(mesh: Mesh, xforms: Array[Transform3D], tints: PackedColorArray, shadow: bool) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i: int in xforms.size():
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, tints[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = (
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if shadow
		else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	)
	add_child(mi)


func _grass(n: int, xr: Vector2, zr: Vector2, size: float, low: float) -> void:
	var mesh: Mesh = Greenery.tuft(_look)
	var xf: Array[Transform3D] = []
	var cols := PackedColorArray()
	for i: int in n:
		var x: float = _rng.randf_range(xr.x, xr.y)
		# Denser near the front.
		var z: float = lerpf(zr.y, zr.x, pow(_rng.randf(), 1.5 if low <= 0.0 else 0.55))
		var y: float = 0.0
		if low > 0.0:
			y = MEADOW_Y + _fine.get_noise_2d(x * 0.6, z) * 0.5 - (z - 2.0) * 0.12
		else:
			if not _open_ground(x, z):
				continue
			y = height(x, z)
			if absf(castle.ground_y(x) - _lid(x)) > 0.05 and z > -1.4:
				continue
		var patch: float = _noise.get_noise_2d(x * 5.0, z * 5.0) * 0.5 + 0.5
		if low <= 0.0 and _rng.randf() > 0.35 + patch * 0.8:
			continue
		var s: float = size * _rng.randf_range(0.55, 1.2) * (0.7 + patch * 0.6)
		var b := Basis(Vector3.UP, _rng.randf() * TAU).scaled(
			Vector3(s, s * _rng.randf_range(0.8, 1.3), s)
		)
		xf.append(Transform3D(b, Vector3(x, y - 0.02, z)))
		var v: float = _rng.randf_range(0.8, 1.15) * (0.7 if low > 0.0 else 1.0)
		cols.append(Color(v * lerpf(0.92, 1.14, patch), v, v * 0.92, _rng.randf()))
	_multi(mesh, xf, cols, false)


func _flowers(n: int) -> void:
	var by_kind: Array = _look.get("flowers", ["#f4efe2", "#e7b43c", "#c9566a"])
	for kind: int in by_kind.size():
		var xf: Array[Transform3D] = []
		var cols := PackedColorArray()
		for i: int in n / by_kind.size():
			var low: bool = _rng.randf() < 0.55
			var x: float = _rng.randf_range(-14.0, 58.0)
			var clump: float = _noise.get_noise_2d(x * 4.0 + kind * 90.0, kind * 50.0)
			if clump < -0.02:
				continue
			var z: float = _rng.randf_range(2.6, 10.0) if low else _rng.randf_range(-9.0, 1.6)
			if not low and (not _open_ground(x, z) or absf(castle.ground_y(x) - _lid(x)) > 0.05):
				continue
			var y: float = (
				MEADOW_Y + _fine.get_noise_2d(x * 0.6, z) * 0.5 - (z - 2.0) * 0.12
				if low
				else height(x, z)
			)
			var s: float = _rng.randf_range(0.7, 1.25) * (1.7 if low else 1.0)
			xf.append(
				Transform3D(
					Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y, z)
				)
			)
			cols.append(Color(1, 1, 1, _rng.randf()))
		_multi(Greenery.flower(_look, Units.color(by_kind[kind])), xf, cols, false)


func _trees() -> void:
	var kinds: int = 4
	var xf: Array = []
	var cols: Array = []
	for k: int in kinds:
		xf.append([] as Array[Transform3D])
		cols.append(PackedColorArray())
	var n: int = int([130, 220, 320][tier] * float(Data.look.get("tree_share", 1.0)))
	var bare: bool = Data.look.get("trees", "") == "bare"
	var b: Rect2 = castle.bounds
	for i: int in n * 9:
		if n <= 0:
			break
		var z: float = -lerpf(9.0, 125.0, pow(_rng.randf(), 1.25))
		var spread: float = 34.0 + -z * 0.62
		var x: float = 22.0 + _rng.randf_range(-spread, spread)
		# Woods come in clumps, and never right behind the castle's outline.
		var wood: float = _noise.get_noise_2d(x * 1.25 + 70.0, z * 1.5)
		var near: bool = z > -26.0
		if wood < (0.2 if near else 0.13):
			continue
		# Open hillside behind the castle, so its outline reads.
		if z > -78.0 and x > b.position.x - 6.0 and x < b.end.x + 9.0 and wood < 0.42:
			continue
		if near and x > b.position.x - 5.0 and x < b.end.x + 5.0:
			continue
		if near and x > -9.0 and x < 12.0 and z > -14.0:
			continue
		if _in_water(x + pow(maxf(0.0, -z - 3.0), 2.0) * 0.011, 1.5) and z > -32.0:
			continue
		n -= 1
		var k: int = 3 if _rng.randf() < 0.3 else _rng.randi() % 3
		var s: float = _rng.randf_range(0.75, 1.3)
		var t := Transform3D(
			Basis(Vector3.UP, _rng.randf() * TAU).scaled(
				Vector3(s, s * _rng.randf_range(0.9, 1.15), s)
			),
			Vector3(x, height(x, z) - 0.15, z)
		)
		xf[k].append(t)
		var v: float = _rng.randf_range(0.82, 1.12)
		cols[k].append(Color(v * _rng.randf_range(0.92, 1.2), v, v * 0.9, _rng.randf()))
	for k: int in kinds:
		_multi(Greenery.bare_tree(k) if bare else Greenery.tree(_look, k), xf[k], cols[k], true)


## Farms burning beyond the hills.
func _smoke(n: int) -> void:
	for i: int in n:
		var quad := QuadMesh.new()
		var tall: float = _rng.randf_range(34.0, 62.0)
		quad.size = Vector2(tall * 0.75, tall)
		var m := ShaderMaterial.new()
		m.shader = preload("res://stage/shaders/plume.gdshader")
		m.set_shader_parameter("seed", _rng.randf() * 40.0)
		m.set_shader_parameter("lean", _rng.randf_range(0.5, 1.0))
		quad.material = m
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var x: float = lerpf(-60.0, 112.0, (i + _rng.randf_range(0.2, 0.8)) / n)
		var z: float = _rng.randf_range(-120.0, -92.0)
		mi.position = Vector3(x + tall * 0.2, height(x, z) + tall * 0.44, z)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)


# ---------------------------------------------------------------- secrets ---
## Things in the soil for people who look closely.
func _buried() -> void:
	var kit := MeshKit.new()
	var bones := MeshKit.new()
	for i: int in 46:
		var x: float = _rng.randf_range(-12.0, 56.0)
		var lid: float = _lid(x)
		if castle.ground_y(x) < lid - 0.05 or _in_water(x, 0.6):
			continue
		var y: float = lid - _rng.randf_range(0.7, 4.3)
		if y < MEADOW_Y + 0.2:
			continue
		var r: float = _rng.randf_range(0.1, 0.34)
		var rings := PackedVector2Array()
		for k: int in 7:
			var a: float = PI * k / 6.0
			rings.append(Vector2(sin(a) * r * _rng.randf_range(0.9, 1.1), -cos(a) * r * 0.72))
		kit.tint = Color.WHITE * _rng.randf_range(0.75, 1.1)
		kit.rnd = _rng.randf()
		kit.uv_shift = Vector2(_rng.randf(), _rng.randf()) * 5.0
		kit.xf = Transform3D(Basis(Vector3(0, 0, 1), _rng.randf_range(-0.5, 0.5)), Vector3.ZERO)
		kit.lathe(rings, Vector3(0, 0, 0), 9)
		kit.xf = Transform3D.IDENTITY
		var from: int = kit.verts.size() - 7 * 10
		for v: int in range(from, kit.verts.size()):
			kit.verts[v] += Vector3(x, y, FACE + 0.1 + (lid - y) * 0.06)
	_skeleton(bones, Vector3(8.4, -2.6, FACE + 0.22))
	for m: Array in [[kit, "rubble"], [bones, "bone"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (m[0] as MeshKit).commit(Forge.material(m[1]))
		mi.set_instance_shader_parameter(&"sheltered", 1.0)
		add_child(mi)


## An earlier visitor.
func _skeleton(k: MeshKit, at: Vector3) -> void:
	k.xf = Transform3D(Basis(Vector3(0, 0, 1), 0.2), at)
	var skull := PackedVector2Array(
		[
			Vector2(0.0, -0.14),
			Vector2(0.1, -0.12),
			Vector2(0.12, -0.02),
			Vector2(0.17, 0.08),
			Vector2(0.13, 0.18),
			Vector2(0.0, 0.22)
		]
	)
	k.lathe(skull, Vector3(-0.75, 0.02, 0.0), 12)
	for i: int in 5:
		var x: float = -0.42 + i * 0.12
		k.box(
			Vector3(x - 0.02, -0.2 + i * 0.015, 0.0),
			Vector3(x + 0.025, 0.17 - i * 0.012, 0.08),
			0.02,
			true
		)
	k.box(Vector3(-0.55, -0.03, 0.02), Vector3(0.3, 0.02, 0.08), 0.02, true)
	k.box(Vector3(0.24, -0.15, 0.0), Vector3(0.36, 0.14, 0.08), 0.03, true)
	for s: float in [-0.1, 0.09]:
		k.box(Vector3(0.36, s - 0.025, 0.0), Vector3(0.86, s + 0.025, 0.06), 0.02, true)
		k.box(Vector3(0.9, s - 0.02 - 0.03, 0.0), Vector3(1.32, s + 0.02 - 0.03, 0.06), 0.02, true)
	k.box(Vector3(-0.3, 0.2, 0.0), Vector3(0.32, 0.25, 0.06), 0.02, true)
	k.xf = Transform3D.IDENTITY
