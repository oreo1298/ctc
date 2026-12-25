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
const PACED_FROM: float = -40.0
const BACK: float = -150.0
## Height of the field in front, unless the castle itself stands lower.
const MEADOW: float = -4.6
## Outside these nobody aims, but the camera looks along the land behind every
## shot: the country goes on, and comes round towards the lens at both ends
## until it closes the view.
const EDGES := Vector2(-36.0, 92.0)
const ENDS := Vector2(-280.0, 340.0)

var castle: CastleData
var meadow_y: float = MEADOW
var tier: StageLight.Tier = StageLight.Tier.HIGH
## Where the land is rocks in a sea of cloud, those (see Cragland).
var rocks: Array[Cragland.Crag] = []

var _noise := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()
var _look: Dictionary = {}
var _paces: PackedFloat32Array = PackedFloat32Array()
var _xs := PackedFloat32Array()
var _sandy: bool = false
## As flat as it can be got, and most of it under water.
var _fen: bool = false
var _crags: bool = false
## What moves when a pool fills up: its surface, and the slice through it.
var _tops: Array[MeshInstance3D] = []
var _sides: Array[ShaderMaterial] = []


func setup(data: CastleData, t: StageLight.Tier) -> void:
	castle = data
	tier = t
	meadow_y = field(data)
	_rng.seed = hash(data.id + "land")
	_noise.seed = _rng.randi() % 100000
	_noise.frequency = 0.021
	_noise.fractal_octaves = 3
	_fine.seed = _noise.seed + 1
	_fine.frequency = 0.16
	_look = Data.stage["land"]
	_sandy = str(Data.look.get("terrain", "")) == "dunes"
	_fen = str(Data.look.get("terrain", "")) == "fen"
	_crags = str(Data.look.get("terrain", "")) == "crags"
	if _crags:
		rocks = Cragland.crags(data)
		Cragland.raise(self)
		_grass(int(5200 * _turf()), Vector2(-26.0, 60.0), Vector2(-12.0, FACE - 0.05), 0.85, 0.0)
		_grass(int(2600 * _turf()), Vector2(-26.0, 60.0), Vector2(FACE - 0.22, FACE), 1.0, 0.0)
		Battlefield.dress(self)
		return
	_make_columns()
	_ground_sheet()
	_cut_face()
	_meadow()
	_water()
	_scatter()
	_buried()


## How high the field in front of `c` lies: below anything somebody lives on.
static func field(c: CastleData) -> float:
	var y: float = MEADOW
	for w: Dictionary in c.water:
		# A lake with no water in it yet.
		if float(w["y"]) - float(w["bottom"]) < 0.5 and str(w.get("kind", "water")) == "water":
			y = minf(y, float(w["y"]) - 1.1)
	return y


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
	var full: float = minf(left, right)
	if full > y + 1.0 and _is_valley(x):
		return y
	return maxf(y, full)


## The level of the land on both sides of a narrow piece of water.
func _bank(x: float) -> float:
	for w: Dictionary in castle.water:
		var a: float = float(w["x0"])
		var b: float = float(w["x1"])
		if b - a < 12.0 and x > a - 0.3 and x < b + 0.3:
			return minf(castle.ground_y(a - 0.4), castle.ground_y(b + 0.4))
	return -INF


## Low ground that one can walk down into goes on behind the castle; only
## what has been dug is covered up.
func _is_valley(x: float) -> bool:
	for i: int in castle.ground.size() - 1:
		var a: Vector2 = castle.ground[i]
		var b: Vector2 = castle.ground[i + 1]
		if b.x < x - 12.0 or a.x > x + 12.0:
			continue
		if absf(b.y - a.y) > 1.0 and absf(b.y - a.y) > 1.6 * (b.x - a.x):
			return false
	return true


## Metres past the part that matters.
func _outside(x: float) -> float:
	return maxf(0.0, maxf(EDGES.x - x, x - EDGES.y))


## Rising ground out there.
func _beyond(x: float) -> float:
	var out: float = _outside(x)
	if out <= 0.0:
		return 0.0
	var tall: float = 0.55 + _noise.get_noise_2d(x * 0.9, 40.0)
	return smoothstep(0.0, 98.0, out) * tall * (5.0 if _sandy else 2.0 if _fen else 13.0)


## How far towards us the ground reaches there.
func _round(x: float) -> float:
	return 70.0 * pow(smoothstep(0.0, 168.0, _outside(x)), 1.4)


## Height of the land at (x, z).
func height(x: float, z: float) -> float:
	if _crags:
		return Cragland.height(self, x, z)
	var sim_y: float = castle.ground_y(x)
	if z > -1.35:
		return sim_y + _beyond(x)
	# The moat swings away behind the castle instead of running straight.
	var bend: float = maxf(0.0, -z - 3.0)
	var swung: float = x + bend * bend * 0.011 * lerpf(1.0, 0.6, smoothstep(18.0, 42.0, x))
	var y: float = _lid(swung)
	var far: float = smoothstep(4.0, 34.0, -z)
	y += _beyond(x) * (1.0 - far * 0.6)
	if _sandy:
		return y + far * _dunes(x, z) + _fine.get_noise_2d(x, z) * 0.12 * smoothstep(1.4, 4.0, -z)
	if _fen:
		return (
			y + Fenland.lie(self, x, z) + _fine.get_noise_2d(x, z) * 0.1 * smoothstep(1.4, 4.0, -z)
		)
	var hills: float = (_noise.get_noise_2d(x * 1.1, z * 1.6) + 0.12) * 9.0
	hills += (
		smoothstep(38.0, 130.0, -z) * (9.0 + 13.0 * _noise.get_noise_2d(x * 0.5 + 300.0, z * 0.4))
	)
	# A moat was dug by people, and they stopped at the first hill.
	y = lerpf(y, maxf(y, _bank(swung)), smoothstep(0.3, 1.3, far * hills))
	y += far * hills
	y += _fine.get_noise_2d(x, z) * 0.16 * smoothstep(1.4, 4.0, -z)
	# Churned and gullied.
	y += (0.5 - absf(_fine.get_noise_2d(x * 0.5, z * 0.7))) * 1.5 * smoothstep(5.0, 22.0, -z)
	y += _fine.get_noise_2d(x * 2.6, z * 2.6) * 0.12 * smoothstep(1.6, 3.5, -z)
	return y


## Long backs that the wind has climbed, and short steep faces in its lee.
func _dunes(x: float, z: float) -> float:
	var y: float = 0.0
	for k: int in 2:
		var size: float = [1.0, 2.7][k]
		var u: float = (x * 0.03 - z * 0.034) / size + _noise.get_noise_2d(x * 0.5, z * 0.7) * 1.5
		u = fposmod(u + k * 0.37, 1.0)
		var up: float = smoothstep(0.0, 0.72, u) * (1.0 - smoothstep(0.74, 1.0, u))
		var tall: float = 0.55 + 0.9 * _noise.get_noise_2d(x * 0.4 + 90.0, z * 0.5)
		y += up * maxf(tall, 0.1) * (2.6 if k == 0 else 8.5 * smoothstep(20.0, 90.0, -z))
	return y - 0.5


## Broad and small unevenness, −1 to 1, for whoever dresses this land.
func rough(x: float, z: float) -> float:
	return _noise.get_noise_2d(x, z)


func fine(x: float, z: float) -> float:
	return _fine.get_noise_2d(x, z)


## The same, but on the sheet as it is drawn: far away its rows are metres
## apart, and a tree on the formula would hang in the air between two of them.
func _drawn_height(x: float, z: float) -> float:
	var zs: PackedFloat32Array = _rows()
	for r: int in range(1, zs.size()):
		if z >= zs[r]:
			var y0: float = height(x, zs[r - 1])
			var y1: float = height(x, zs[r])
			return lerpf(y0, y1, (z - zs[r - 1]) / (zs[r] - zs[r - 1]))
	return height(x, z)


func _make_columns() -> void:
	var xs: Array[float] = []
	var x: float = ENDS.x
	while x <= ENDS.y:
		xs.append(x)
		x += 7.0 if _outside(x + 7.0) > 0.0 else 0.6 if x > -8.0 and x < 56.0 else 1.6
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
			var worn: float = trodden(fx, zs[r])
			st.set_color(Color(dug, worn, smoothstep(30.0, 130.0, -zs[r]), 1.0))
			st.set_uv(Vector2(_paced(fx), zs[r]))
			var near: float = maxf(0.0, (zs[r] + 1.34) / (FACE + 1.34))
			st.add_vertex(Vector3(fx, y, zs[r] + _round(fx) * near))
	for r: int in zs.size() - 1:
		for k: int in n - 1:
			var a: int = r * n + k
			for i: int in [a, a + n, a + 1, a + 1, a + n, a + n + 1]:
				st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = land_material()
	add_child(mi)


## Metres walked to get to x, so that a hillside is not one long smear.
func _paced(x: float) -> float:
	if _paces.is_empty():
		var sum: float = PACED_FROM
		for i: int in 1100:
			_paces.append(sum)
			var a: float = castle.ground_y(PACED_FROM + i * 0.1)
			var b: float = castle.ground_y(PACED_FROM + (i + 1) * 0.1)
			# Pits and ditches have their own way of dealing with this.
			sum += 0.1 * (sqrt(1.0 + pow((b - a) * 10.0, 2.0)) if b > a and a >= 0.0 else 1.0)
	var at: float = (x - PACED_FROM) * 10.0
	var k: int = clampi(floori(at), 0, _paces.size() - 1)
	return _paces[k] + (at - k) * 0.1


## The path from the trebuchet to the gate, and the yard inside.
func trodden(x: float, z: float) -> float:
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


func land_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/land.gdshader")
	var from: Dictionary = {"turf": "grass", "soil": "mud", "drift": "snow"}
	from.merge(Data.look.get("ground", {}), true)
	for layer: String in from:
		m.set_shader_parameter(layer, load("res://art/scans/%s.webp" % from[layer]))
		m.set_shader_parameter(layer + "_n", load("res://art/scans/%s_n.webp" % from[layer]))
	for k: String in ["grass_dark", "grass", "grass_light"]:
		m.set_shader_parameter(k, Units.color(_look[k]))
	for k: String in ["wet", "snow"]:
		m.set_shader_parameter(k, float(Data.look.get(k, 0.0)))
	m.set_shader_parameter("soil_tint", Units.color(_look.get("soil_tint", "#ffffff")))
	m.set_shader_parameter("ripples", 1.0 if _sandy else 0.0)
	return m


## The slice through the ground: turf, soil, clay, bedrock.
func _cut_face() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = _xs.size()
	var rows: int = 12
	for r: int in rows + 1:
		for x: float in _xs:
			var top: float = castle.ground_y(x) + _beyond(x)
			var y: float = lerpf(top, meadow_y - 0.6, r / float(rows))
			var out: float = (
				FACE + 0.02 + (0.35 * r / rows) + _fine.get_noise_2d(x * 3.0, y * 3.0) * 0.12
			)
			st.set_uv(Vector2(x, y))
			st.set_uv2(Vector2(top - y, _lid(x) + _beyond(x) - y))
			st.add_vertex(Vector3(x, y, (out if r > 0 else FACE) + _round(x)))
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
	var from: String = "res://art/scans/"
	m.set_shader_parameter("soil", load(from + "earth.webp"))
	m.set_shader_parameter("soil_n", load(from + "earth_n.webp"))
	m.set_shader_parameter("rock", load(from + "rubble.webp"))
	for k: String in ["grass", "soil_dark", "soil_mid", "soil_light", "rock_dark", "rock_light"]:
		m.set_shader_parameter(k, Units.color(_look[k]))
	m.set_shader_parameter("snow", 0.26 * smoothstep(0.5, 0.9, float(Data.look.get("snow", 0.0))))
	mi.material_override = m
	add_child(mi)


## A lower field in front, close to the lens and soft.
func _meadow() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var zs := PackedFloat32Array([FACE - 0.5, 2.6, 3.6, 5.0, 7.0, 10.0, 14.0, 20.0, 28.0, 70.0])
	var xs := PackedFloat32Array()
	for k: int in 32:
		xs.append(ENDS.x + k * 7.3)
	for k: int in 80:
		xs.append(-46.0 + k * 1.85)
	for k: int in 32:
		xs.append(xs[-1] + 7.0)
	for z: float in zs:
		for x: float in xs:
			var y: float = meadow_y + _fine.get_noise_2d(x * 0.6, z) * 0.5 - (z - 2.0) * 0.12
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
	var m: ShaderMaterial = land_material()
	# Darker than the lawn: a quiet frame for the interface to sit on.
	for tone: String in ["grass_dark", "grass", "grass_light"]:
		m.set_shader_parameter(tone, Units.color(_look[tone]).darkened(0.3))
	m.set_shader_parameter("shade", 0.55)
	mi.material_override = m
	add_child(mi)


# ----------------------------------------------------------------- water ---
## A lake somebody is standing on. The part that can break is made of floes.
func _frozen() -> bool:
	for p: Dictionary in castle.parts:
		if str(p.get("tag", "")) == "lake":
			return true
	return false


func _ice_sheet(x0: float, x1: float) -> void:
	var kit := MeshKit.new()
	var y: float = castle.ground_y(x0 - 0.5) - 0.05
	var zs := PackedFloat32Array([-2.72, -4.0, -6.0, -9.0, -13.0, -18.0, -24.0, -31.0])
	for k: int in zs.size() - 1:
		var s0: float = maxf(0.0, -zs[k] - 3.0)
		var s1: float = maxf(0.0, -zs[k + 1] - 3.0)
		var o0: float = s0 * s0 * 0.011
		var o1: float = s1 * s1 * 0.011
		kit.quad(
			Vector3(x0 - 0.8 - o0, y, zs[k]),
			Vector3(x1 + 0.8 - o0, y, zs[k]),
			Vector3(x1 + 0.8 - o1, y, zs[k + 1]),
			Vector3(x0 - 0.8 - o1, y, zs[k + 1])
		)
	kit.quad(
		Vector3(x0 - 0.8, y - 0.4, -2.72),
		Vector3(x1 + 0.8, y - 0.4, -2.72),
		Vector3(x1 + 0.8, y, -2.72),
		Vector3(x0 - 0.8, y, -2.72)
	)
	var m: ShaderMaterial = Forge.material("ice").duplicate()
	m.set_shader_parameter("swept", 1.0)
	var mi := MeshInstance3D.new()
	mi.mesh = kit.commit(m)
	add_child(mi)


func water_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/water.gdshader")
	m.set_shader_parameter("rain", 1.0 if Data.look.get("weather", "") == "rain" else 0.0)
	m.set_shader_parameter("deep", Units.color(_look["water_deep"]))
	m.set_shader_parameter("shallow", Units.color(_look["water_light"]))
	return m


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
				Vector3(x0 - 0.4 - o0, 0.0, zs[k]),
				Vector3(x1 + 0.4 - o0, 0.0, zs[k]),
				Vector3(x1 + 0.4 - o1, 0.0, zs[k + 1]),
				Vector3(x0 - 0.4 - o1, 0.0, zs[k + 1])
			)
		var bog: bool = str(w.get("kind", "water")) == "bog"
		var mi := MeshInstance3D.new()
		mi.mesh = kit.commit(_bog("bog") if bog else water_material())
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = y
		add_child(mi)
		if _frozen():
			_ice_sheet(x0, x1)
		# The slice through the water.
		var side := MeshKit.new()
		var bottom: float = w["bottom"]
		var cols: int = 14
		var brim: float = _brim(w)
		for k: int in cols:
			var a: float = lerpf(x0, x1, k / float(cols))
			var b: float = lerpf(x0, x1, (k + 1) / float(cols))
			side.quad(
				Vector3(a, maxf(bottom, castle.ground_y(a)), FACE + 0.03),
				Vector3(b, maxf(bottom, castle.ground_y(b)), FACE + 0.03),
				Vector3(b, brim, FACE + 0.03),
				Vector3(a, brim, FACE + 0.03),
				0.0,
				1.0
			)
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://stage/shaders/water_side.gdshader")
		sm.set_shader_parameter("deep", Units.color(_look["water_deep"]))
		sm.set_shader_parameter("shallow", Units.color(_look["water_light"]))
		sm.set_shader_parameter("surface_y", y)
		sm.set_shader_parameter("foam", 0.12)
		if bog:
			sm = _bog("bog_side")
			sm.set_shader_parameter("surface_y", y)
		var si := MeshInstance3D.new()
		si.mesh = side.commit(sm)
		si.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(si)
		_tops.append(mi)
		_sides.append(sm)


## As high as this pool will ever stand.
func _brim(w: Dictionary) -> float:
	var y: float = w["y"]
	if castle.marsh.has("flood") and castle.water[int(castle.marsh["flood"]["pool"])] == w:
		y = maxf(y, float(castle.marsh["flood"]["to"]))
	return y


func _bog(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://stage/shaders/%s.gdshader" % shader)
	return m


## The water in pool `i` now stands at `y`.
func set_level(i: int, y: float) -> void:
	if _tops[i].position.y == y:
		return
	_tops[i].position.y = y
	_sides[i].set_shader_parameter("surface_y", y)


# ------------------------------------------------------------- vegetation ---
func _open_ground(x: float, z: float) -> bool:
	if _in_water(x, 0.35) and z > -32.0:
		return false
	return trodden(x, z) < 0.35


## How much grass there is, out of all the grass there could be.
func _turf() -> float:
	var share: float = [0.35, 0.7, 1.0][tier] * (1.0 - 0.75 * float(Data.look.get("snow", 0.0)))
	return share * float(Data.look.get("grass_share", 1.0))


func _scatter() -> void:
	var share: float = _turf()
	_grass(int(9000 * share), Vector2(-14.0, 60.0), Vector2(-16.0, FACE - 0.05), 0.85, 0.0)
	_grass(int(2600 * share), Vector2(-14.0, 60.0), Vector2(FACE - 0.22, FACE + 0.02), 1.0, 0.0)
	_grass(int(6200 * share), Vector2(-24.0, 74.0), Vector2(2.4, 30.0), 1.7, 1.0)
	_trees()
	_smoke(int(Data.look.get("smoke", 0)))
	if _sandy:
		_storm_wall()
		Monuments.raise(self)
	if _fen:
		Fenland.raise(self)
	if str(Data.look.get("terrain", "")) == "works":
		Slagland.raise(self)
	Battlefield.dress(self)


func scatter(mesh: Mesh, xforms: Array[Transform3D], tints: PackedColorArray) -> void:
	_multi(mesh, xforms, tints, false)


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
			y = meadow_y + _fine.get_noise_2d(x * 0.6, z) * 0.5 - (z - 2.0) * 0.12
		else:
			if not _open_ground(x, z):
				continue
			y = height(x, z)
			if _crags and Cragland.on(self, x, z) == null:
				continue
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


func _trees() -> void:
	var kinds: int = 4
	var xf: Array = []
	var cols: Array = []
	for k: int in kinds:
		xf.append([] as Array[Transform3D])
		cols.append(PackedColorArray())
	var n: int = int([130, 220, 320][tier] * float(Data.look.get("tree_share", 1.0)))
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
			Vector3(x, _drawn_height(x, z) - 0.25, z)
		)
		xf[k].append(t)
		var v: float = _rng.randf_range(0.82, 1.12)
		cols[k].append(Color(v * _rng.randf_range(0.92, 1.2), v, v * 0.9, _rng.randf()))
	for k: int in kinds:
		var tree: Mesh = Greenery.palm(k) if _sandy else Greenery.bare_tree(k)
		if _fen and k != 3:
			tree = Fenland.pollard(k)
		_multi(tree, xf[k], cols[k], true)


## What the relatives here call weather.
func _storm_wall() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(330.0, 46.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/storm_wall.gdshader")
	m.set_shader_parameter("seed", _rng.randf() * 40.0)
	m.set_shader_parameter("lit", Units.color(Data.look["storm"][0]))
	m.set_shader_parameter("dark", Units.color(Data.look["storm"][1]))
	m.set_shader_parameter("haze", Units.color(Data.stage["light"]["haze"]).darkened(0.2))
	quad.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.position = Vector3(24.0, 25.0, BACK + 4.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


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
		if y < meadow_y + 0.2:
			continue
		var r: float = _rng.randf_range(0.1, 0.34)
		kit.tint = Color.WHITE * _rng.randf_range(0.75, 1.1)
		kit.rnd = _rng.randf()
		kit.xf = Transform3D(
			Basis(Vector3(0, 0, 1), _rng.randf_range(-0.5, 0.5)).scaled(Vector3(1.0, 0.75, 1.0)),
			Vector3(x, y, FACE + 0.1 + (lid - y) * 0.06)
		)
		kit.rock(Vector3.ZERO, r, _rng, 12)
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
