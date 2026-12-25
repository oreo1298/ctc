# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name StageFx
extends Node3D
## Dust, splinters, fire, water and flashes, in answer to timeline events.

const STONE_DUST := Color(0.93, 0.85, 0.7, 0.75)
const EARTH_DUST := Color(0.6, 0.47, 0.34, 0.8)
const SMOKE := Color(0.26, 0.24, 0.25, 0.72)
const FLOUR := Color(1.0, 0.97, 0.9, 0.8)
const SNOW_DUST := Color(0.95, 0.98, 1.05, 0.78)
const STEAM := Color(1.0, 1.02, 1.05, 0.5)
const SNOW_CHIP := Color(1.35, 1.4, 1.5)
const ICE_CHIP := Color(1.05, 1.25, 1.35)
const FALL: float = 9.8

var castle: CastleData
var clock: float = 0.0
## 0-1: fewer bits on slow machines and with reduced motion.
## For people who are better off without flashes.
var gentle: bool = false
var amount: float = 1.0

var _puffs: Motes
## Fire has its own, so that a falling castle cannot use it all up on dust.
var _fires: Motes
var _chips: Motes
var _rng := RandomNumberGenerator.new()
var _flashes: Array[OmniLight3D] = []
var _flash_next: int = 0
var _trails: Dictionary[int, Trail] = {}
var _voids: Dictionary[int, Node3D] = {}
var _burn_debt: float = 0.0
var _scorch_debt: float = 0.0
## Rockets on their way: part id -> seconds of fire left.
var _rockets: Dictionary[int, float] = {}
## Snowballs from the other side, in the air.
var _hers: Array[int] = []
## Pebbles from the other side, which are only pebbles.
var _stones: Array[int] = []
var _snore: float = 0.0
var _drip_debt: float = 0.0
## How many blasts there have been lately, near enough, and when the last was.
var _din: float = 0.0
var _last_blast: float = -INF


func setup(data: CastleData, light: StageLight, tier: StageLight.Tier) -> void:
	castle = data
	_rng.seed = 11
	amount = [0.45, 0.75, 1.0][tier]
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	var bright: float = float(Data.look.get("dust", 1.0))
	_puffs = Motes.new()
	_fires = Motes.new()
	for m: Motes in [_fires, _puffs]:
		add_child(m)
		m.setup(
			quad,
			preload("res://stage/shaders/puff.gdshader"),
			int((1400 if m == _puffs else 900) * amount)
		)
		m.sorting_offset = 20.0 if m == _puffs else 21.0
		m.set_param(&"sun_color", light.sun.light_color * 1.05 * bright)
		m.set_param(&"shade_color", light.env.ambient_light_color * 0.62 * bright)
	var kit := MeshKit.new()
	kit.slab(
		PackedVector2Array(
			[
				Vector2(-1, -0.7),
				Vector2(0.3, -0.95),
				Vector2(1.0, -0.2),
				Vector2(0.6, 0.85),
				Vector2(-0.7, 0.75)
			]
		),
		-0.6,
		0.6,
		0.3,
		true
	)
	_chips = Motes.new()
	add_child(_chips)
	_chips.setup(kit.commit(null), preload("res://stage/shaders/chip.gdshader"), int(1800 * amount))
	_chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 3:
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 16.0
		l.visible = false
		add_child(l)
		_flashes.append(l)


func clear() -> void:
	_puffs.clear()
	_fires.clear()
	_din = 0.0
	_last_blast = -INF
	_chips.clear()
	for id: int in _trails:
		_trails[id].queue_free()
	_trails.clear()
	for id: int in _voids:
		_voids[id].queue_free()
	_voids.clear()
	_rockets.clear()
	_hers.clear()
	_stones.clear()


func show_frame(dt: float, things: Dictionary[int, Node3D], breeze: float) -> void:
	clock += dt
	_puffs.tick(clock)
	_fires.tick(clock)
	_chips.tick(clock)
	for l: OmniLight3D in _flashes:
		if l.visible:
			l.light_energy *= exp(-dt * 7.0)
			l.visible = l.light_energy > 0.05
	for id: int in _trails.keys():
		var n: Node3D = things.get(id)
		if not _trails[id].follow(n, dt):
			_trails[id].queue_free()
			_trails.erase(id)
	_burn(dt, things, breeze)
	_drip(dt, things)
	_breath(dt, things)
	for id: int in _hers.duplicate():
		var n: Node3D = things.get(id)
		if n == null:
			_hers.erase(id)
			continue
		n.rotation.z += dt * 4.0
		dust(n.position, 1, SNOW_DUST, Vector3.ZERO, 0.35, 0.34, 1.1)
	for id: int in _rockets.keys():
		_jet(id, things.get(id), dt)
	for id: int in _voids:
		_voids[id].rotation.z -= dt * 5.0


## Sparks and a rope of smoke out of its tail.
func _jet(id: int, n: Node3D, dt: float) -> void:
	_rockets[id] -= dt
	if n == null or _rockets[id] < -0.4:
		_rockets.erase(id)
		return
	var tail: Vector3 = -n.global_transform.basis.y
	var at: Vector3 = n.position + tail * 0.55
	sparks(at, 5, tail * 7.0, 1.5)
	dust(at + tail * 0.3, 2, SMOKE, tail * 2.0, 0.35, 0.36, 1.5)
	fire_ball(at, 1, 0.16)


## Where a beam of sunlight has settled.
func scorch(at: Vector3, dt: float) -> void:
	if not at.is_finite():
		return
	_scorch_debt += dt * 14.0
	while _scorch_debt > 1.0:
		_scorch_debt -= 1.0
		if _rng.randf() < 0.45:
			sparks(at, 1, Vector3(0, 2.0, 0.6), 0.9)
		dust(at, 1, SMOKE, Vector3(0.2, 1.7, 0.2), 0.15, 0.24, 1.3)


## Water off whatever the fire has got to, and steam.
func _drip(dt: float, things: Dictionary[int, Node3D]) -> void:
	_drip_debt += dt
	if _drip_debt < 0.09:
		return
	_drip_debt = 0.0
	for id: int in things:
		var v := things[id] as PartView
		if v == null or not v.melting() or not v.spec.has("size"):
			continue
		if v.material_id in ["molten", "dough"]:
			continue
		var half: Vector2 = (v.spec["size"] as Vector2) * 0.5
		var p: Vector3 = v.position + Vector3(_rng.randf_range(-1, 1) * half.x, -half.y * 0.7, 1.1)
		_chips.add(
			p,
			Vector3(0, -0.3, 0),
			1.6,
			Vector2(0.022, 0.07),
			Color(0.42, 0.52, 0.58, 1.0),
			Vector3(0.3, FALL, floor_at(p.x, p.z)),
			Vector3(0.0, _rng.randf(), 1.0)
		)
		dust(p + Vector3(0, half.y, -0.4), 1, STEAM, Vector3(0.1, 1.5, 0.2), 0.3, 0.42, 1.8)


## Breath in cold air: slow while it sleeps. And what a bear kicks up.
func _breath(dt: float, things: Dictionary[int, Node3D]) -> void:
	_snore += dt
	for id: int in things:
		var b := things[id] as BearView
		if b == null:
			continue
		var each: float = 4.6 if b.state == &"asleep" else 1.3
		if _snore > each:
			_snore = 0.0
			dust(b.snout(), 4, STEAM, Vector3(-0.7, 0.25, 0.5), 0.14, 0.2, 1.7)
		if b.state == &"up" and _rng.randf() < dt * 14.0:
			var white: bool = float(Data.look.get("snow", 0.0)) > 0.5
			dust(
				b.position + Vector3(0, -0.6, 0.6),
				2,
				SNOW_DUST if white else STONE_DUST,
				Vector3(0, 1.1, 0.5),
				0.8,
				0.4,
				1.1
			)


## Snow that has got up and is going somewhere.
func powder(at: Vector3, fast: float) -> void:
	if _rng.randf() > clampf(fast / 11.0, 0.06, 0.8):
		return
	var z: float = _rng.randf_range(-3.2, 1.3)
	dust(
		at + Vector3(0, 0.4, z),
		1,
		SNOW_DUST,
		Vector3(-fast * 0.35, 1.2 + fast * 0.14, 0.7),
		0.8,
		0.55 + fast * 0.055,
		2.3
	)
	if fast > 4.0 and _rng.randf() < 0.5:
		chips(
			at + Vector3(0, 0.3, 0.8), 2, SNOW_CHIP, Vector3(-fast * 0.4, 2.5, 0.8), 1.4, 0.09, 1.0
		)


# ------------------------------------------------------------ ingredients ---
func _spread(s: float) -> Vector3:
	return Vector3(_rng.randfn(), _rng.randfn(), _rng.randfn()) * s


func dust(
	at: Vector3, n: int, color: Color, push: Vector3, spread: float, size: float, life: float
) -> void:
	for i: int in ceili(n * amount):
		var s: float = size * _rng.randf_range(0.6, 1.3)
		_puffs.add(
			at + _spread(size * 0.35),
			push * _rng.randf_range(0.3, 1.1) + _spread(spread),
			life * _rng.randf_range(0.6, 1.25),
			Vector2(s * 0.45, s * 1.7),
			color * Color(1, 1, 1, _rng.randf_range(0.6, 1.0)),
			Vector3(2.6, -0.22, -99.0),
			Vector3(_rng.randf_range(-0.6, 0.6), _rng.randf(), 1.0)
		)


func chips(
	at: Vector3,
	n: int,
	color: Color,
	push: Vector3,
	spread: float,
	size: float,
	stretch: float,
	box: Vector2 = Vector2.ZERO
) -> void:
	# Nothing that breaks out here is clean.
	color = color.lerp(Color.WHITE * color.get_luminance(), 0.4) * 0.72
	for i: int in ceili(n * amount):
		var p: Vector3 = (
			at
			+ Vector3(
				_rng.randf_range(-0.5, 0.5) * box.x,
				_rng.randf_range(-0.5, 0.5) * box.y,
				_rng.randf_range(-0.9, 1.0)
			)
		)
		var v: float = _rng.randf_range(0.75, 1.15)
		_chips.add(
			p,
			(
				push * _rng.randf_range(0.2, 1.1)
				+ _spread(spread)
				+ Vector3(0, spread * 0.6, spread * 0.35)
			),
			_rng.randf_range(2.2, 4.5),
			Vector2.ONE * size * _rng.randf_range(0.45, 1.25),
			Color(color.r * v, color.g * v, color.b * v, 1.0),
			Vector3(0.35, FALL, floor_at(p.x, p.z) + size * 0.4),
			Vector3(_rng.randf_range(-16, 16), _rng.randf(), stretch)
		)


func sparks(at: Vector3, n: int, push: Vector3, spread: float) -> void:
	for i: int in ceili(n * amount):
		_chips.add(
			at,
			push * _rng.randf() + _spread(spread) + Vector3(0, spread * 0.4, 0),
			_rng.randf_range(0.35, 1.0),
			Vector2(0.07, 0.03),
			Color(1, 1, 1, 2.0),
			Vector3(0.9, FALL * 0.7, floor_at(at.x, at.z)),
			Vector3(0, _rng.randf(), 1.0)
		)


func feathers(at: Vector3, n: int, color: Color) -> void:
	for i: int in ceili(n * amount):
		_chips.add(
			at + _spread(0.35),
			_spread(2.4) + Vector3(0, 4.0, 0.8),
			_rng.randf_range(4.0, 7.5),
			Vector2(0.075, 0.07),
			Color(color.r, color.g, color.b, -1.0),
			Vector3(3.4, 0.55, floor_at(at.x, 0.0) + 0.05),
			Vector3(_rng.randf_range(-3, 3), _rng.randf(), 2.4)
		)


func fire_ball(at: Vector3, n: int, r: float) -> void:
	var lands: float = floor_at(at.x, at.z)
	var low: bool = at.y - r < lands
	for i: int in ceili(n * amount):
		var d: Vector3 = _spread(1.0).normalized()
		if low:
			# The ground gives none of it back.
			d.y = absf(d.y) * 0.8
		# Not into the audience: they would like to see what it did.
		d.z = d.z * 0.4 - 0.15
		_fires.add(
			at + d * r * 0.12,
			d * r * _rng.randf_range(1.2, 4.2) + Vector3(0, r * 0.7, 0),
			_rng.randf_range(0.5, 1.35),
			Vector2(r * 0.2, r * _rng.randf_range(0.34, 0.68)),
			Color(SMOKE.r, SMOKE.g, SMOKE.b, 2.97),
			Vector3(3.8, -1.3, lands),
			Vector3(_rng.randf_range(-1.3, 1.3), _rng.randf(), 1.0)
		)


## A tongue of it, blown: thin at the lips, fat and slow at the far end.
func flame(at: Vector3, dir: Vector3, reach: float) -> void:
	var v: Vector3 = dir * reach * _rng.randf_range(1.9, 3.1) + _spread(reach * 0.13)
	_puffs.add(
		at + dir * _rng.randf() * 0.5,
		v,
		_rng.randf_range(0.45, 0.95),
		Vector2(0.14, _rng.randf_range(0.7, 1.5)),
		Color(SMOKE.r, SMOKE.g, SMOKE.b, 1.9),
		Vector3(2.7, -0.8, -99.0),
		Vector3(_rng.randf_range(-1.6, 1.6), _rng.randf(), 1.0)
	)


## Water under somebody's thumb. `step` is how long the frame was, s.
func spray(at: Vector3, v: Vector3, spread: float, lands: float, step: float) -> void:
	var off: Vector3 = v + _spread(spread)
	_chips.add(
		at + off * _rng.randf() * step,
		off,
		_rng.randf_range(1.2, 1.7),
		Vector2(0.012, 0.024) * _rng.randf_range(0.6, 1.4),
		Color(0.66, 0.6, 0.58, 1.0),
		Vector3(0.25, FALL, lands),
		Vector3(3.0, _rng.randf(), 2.2)
	)


## A nail that has somewhere to be.
func filing(from: Vector3, to: Vector3) -> void:
	_chips.add(
		from,
		(to - from) * 1.9,
		0.55,
		Vector2(0.016, 0.06),
		Color(0.34, 0.33, 0.36, 1.0),
		Vector3(0.0, 0.0, -99.0),
		Vector3(3.0, _rng.randf(), 2.6)
	)


## One drop of a great deal, going where the rest is going.
func gush(at: Vector3, v: Vector3, spread: float, lands: float) -> void:
	_chips.add(
		at,
		v * _rng.randf_range(0.8, 1.1) + _spread(spread),
		_rng.randf_range(0.8, 2.6),
		Vector2(0.03, 0.09) * _rng.randf_range(0.7, 1.9),
		Color(0.62, 0.76, 0.8, 1.0),
		Vector3(0.25, FALL, lands),
		Vector3(4.0, _rng.randf(), 1.0)
	)


## `lands`: how high the water stands there; it falls no further.
func water(at: Vector3, n: int, up: float, color: Color, lands: float = NAN) -> void:
	if is_nan(lands):
		lands = at.y - 0.1
	for i: int in ceili(n * amount):
		_chips.add(
			at + Vector3(_rng.randf_range(-0.4, 0.4), 0, _rng.randf_range(-0.6, 0.6)),
			Vector3(
				_rng.randfn() * up * 0.22,
				up * _rng.randf_range(0.35, 1.0),
				_rng.randfn() * up * 0.18
			),
			_rng.randf_range(1.0, 1.8),
			Vector2(0.09, 0.05),
			Color(color.r, color.g, color.b, 1.0),
			Vector3(0.3, FALL, lands),
			Vector3(4.0, _rng.randf(), 1.0)
		)
	dust(
		at + Vector3(0, 0.3, 0),
		n / 4,
		Color(0.92, 0.98, 1.0, 0.6),
		Vector3(0, up * 0.45, 0),
		up * 0.12,
		0.55,
		0.9
	)


## `gentle`: lights still come and go, but never flash.
func flash(at: Vector3, color: Color, energy: float, reach: float) -> void:
	var l: OmniLight3D = _flashes[_flash_next]
	_flash_next = (_flash_next + 1) % _flashes.size()
	l.position = at + Vector3(0, 0, 1.6)
	l.light_color = color
	l.light_energy = minf(energy, 1.6) if gentle else energy
	l.omni_range = reach
	l.visible = true


## Where falling bits come to rest.
func floor_at(x: float, z: float) -> float:
	return Diorama.field(castle) if z > Diorama.FACE else castle.ground_y(x)


# ----------------------------------------------------------------- events ---
func on_event(e: Dictionary, things: Dictionary[int, Node3D]) -> void:
	match e["k"]:
		&"shot":
			var t := Trail.new()
			add_child(t)
			t.setup(float(e["r"]), str(e["ammo"]))
			_trails[int(e["id"])] = t
		&"impact":
			_impact(e)
		&"broken":
			_broken(e)
		&"hit":
			_hit(e)
		&"splash" when not bool(e.get("cloud", false)):
			_splash(e)
		&"blast":
			_blast(e)
		&"burst":
			_burst(e)
		&"whoomp":
			_whoomp(e)
		&"foundered":
			var p: Vector3 = _at(e["p"])
			for k: int in 5:
				water(p + Vector3((k - 2) * 1.5, 0.1, 0.8), 40, 5.0, Color(0.6, 0.72, 0.76))
			dust(p, 16, STEAM, Vector3(0, 1.4, 0.5), 1.6, 0.8, 2.0)
		&"duck":
			var p: Vector3 = _at(e["p"], 1.6)
			dust(p, 12, EARTH_DUST, Vector3(0, 0.9, 0.6), 1.6, 0.5, 1.4)
		&"loose":
			# A tick from the root, and a little of what held it.
			var p: Vector3 = _at(e["p"])
			var n: Node3D = things.get(int(e["id"]))
			var v := n as PartView
			if v != null and v.spec.has("size"):
				p.y += (v.spec["size"] as Vector2).y * 0.5
			dust(p, 5, SNOW_DUST, Vector3(0, -0.2, 0.3), 0.5, 0.26, 1.2)
			chips(p, 12, ICE_CHIP, Vector3(0, 0.4, 0.4), 0.9, 0.035, 1.6)
		&"adrift":
			var p: Vector3 = _at(e["p"])
			for k: int in 5:
				water(p + Vector3((k - 2) * 1.6, 0.1, 1.0), 26, 3.2, Color(0.78, 0.92, 0.96))
		&"hush":
			if float(e["n"]) >= 1.0:
				var p: Vector3 = _at(e["p"])
				dust(p, 30, SNOW_DUST, Vector3(-3.0, 1.2, 0.8), 1.8, 1.2, 2.6)
				chips(p, 60, SNOW_CHIP, Vector3(-3.0, 2.0, 1.0), 2.4, 0.12, 1.0)
		&"reply" when e["what"] == &"pebble":
			_stones.append(int(e["id"]))
		&"reply":
			var p: Vector3 = _at(e["p"], 0.6)
			_hers.append(int(e["id"]))
			dust(p, 10, SNOW_DUST, Vector3(-2.0, 2.0, 0.4), 1.2, 0.5, 1.2)
		&"beast":
			if e["s"] == &"up":
				var p: Vector3 = _at(e["p"], 0.8)
				dust(p, 18, STONE_DUST, Vector3(0, 1.0, 0.7), 1.8, 0.6, 1.5)
		&"thud" when int(e["id"]) in _stones:
			_stones.erase(int(e["id"]))
			dust(_at(e["p"], 0.6), 7, EARTH_DUST, Vector3(-0.8, 1.6, 0.5), 0.6, 0.4, 1.2)
			chips(_at(e["p"], 0.6), 10, EARTH_DUST, Vector3(-1.0, 2.6, 0.6), 1.2, 0.05, 1.0)
		&"thud":
			var p: Vector3 = _at(e["p"], 0.6)
			dust(p, 46, SNOW_DUST, Vector3(-1.0, 3.2, 0.8), 2.6, 1.3, 2.6)
			chips(p, 120, SNOW_CHIP, Vector3(-1.0, 5.0, 1.0), 3.2, 0.13, 1.0)
		&"rocket":
			_rockets[int(e["id"])] = float(e["n"]) / Units.TICKS_PER_SECOND
			dust(_at(e["p"]), 12, SMOKE, Vector3(0, 0.6, 0.5), 1.6, 0.7, 1.7)
			flash(_at(e["p"], 1.0), Color(1.0, 0.7, 0.35), 3.0, 7.0)
		&"void":
			_void(e)
		&"laid" when castle.heights.is_empty():
			# Mortar, a knock, and somebody pleased with himself.
			var p: Vector3 = _at(e["p"], 0.8)
			dust(p, 6, FLOUR, Vector3(0, 0.3, 0.4), 0.8, 0.3, 0.9)
			chips(p, 9, Color(0.75, 0.73, 0.68), Vector3(0, 1.4, 0.8), 1.2, 0.035, 2.0)
		&"trick":
			var p: Vector3 = _at(e["p"])
			dust(p, 7, Color(1, 0.97, 0.88, 0.8), Vector3.ZERO, 2.2, 0.35, 0.5)
			sparks(p, 12, Vector3.ZERO, 3.0)
		&"cut":
			var p: Vector3 = _at(e["p"])
			chips(p, 10, Color(0.75, 0.6, 0.36), Vector3.ZERO, 1.6, 0.03, 5.0)
			if e["how"] == &"shot":
				sparks(p, 10, Vector3.ZERO, 2.4)
		&"fuse":
			var n: Node3D = things.get(int(e["id"]))
			if n != null:
				sparks(n.position + Vector3(0.1, 0.4, 0.3), 16, Vector3(0, 1.5, 0.6), 1.3)
		&"actor":
			if e["s"] == &"out":
				var p: Vector3 = _at(e["p"])
				dust(p, 9, Color(1.0, 0.97, 0.9, 0.85), Vector3(0, 1.0, 0.8), 1.8, 0.5, 0.7)
				chips(p, 14, Color(1.0, 0.8, 0.25), Vector3(0, 3.0, 1.2), 2.2, 0.055, 1.0)
		&"gone":
			var n: Node3D = things.get(int(e["id"]))
			if n != null and e["how"] == &"crumble":
				dust(n.position, 2, STONE_DUST, Vector3.ZERO, 0.3, 0.3, 0.8)


static func _at(v: Variant, z: float = 0.0) -> Vector3:
	var p: Vector2 = v
	return Vector3(p.x, p.y, z)


func _impact(e: Dictionary) -> void:
	var p: Vector3 = _at(e["p"])
	var d2: Vector2 = e["dir"]
	var dir := Vector3(d2.x, d2.y, 0.0)
	var v: float = float(e["v"])
	var k: float = clampf(v / 20.0, 0.2, 1.4)
	p += dir * float(e["r"])
	var white: bool = float(Data.look.get("snow", 0.0)) > 0.5
	match e["on"]:
		&"snow", &"packed":
			dust(p, int(26 * k), SNOW_DUST, -dir * 2.0 + Vector3(0, 1.4, 0.8), 1.7, 0.8, 1.8)
			chips(p, int(46 * k), SNOW_CHIP, -dir * 3.0 + Vector3(0, 1.6, 0.5), 2.2, 0.09, 1.1)
		&"ice", &"glacier":
			dust(p, int(9 * k), SNOW_DUST, -dir * 2.0, 1.4, 0.45, 1.0)
			chips(p, int(64 * k), ICE_CHIP, -dir * 4.4, 2.8, 0.06, 1.9)
		&"ground":
			if white:
				dust(p, int(30 * k), SNOW_DUST, Vector3(dir.x * 1.5, 4.2 * k, 0.6), 1.7, 0.85, 2.0)
				chips(p, int(50 * k), SNOW_CHIP, Vector3(dir.x * 2.2, 5.0 * k, 0.6), 1.9, 0.08, 1.0)
			else:
				dust(p, int(16 * k), EARTH_DUST, Vector3(dir.x * 1.5, 3.6 * k, 0.6), 1.5, 0.8, 1.5)
			chips(
				p,
				int(34 * k),
				Color(0.33, 0.23, 0.15),
				Vector3(dir.x * 2.5, 4.8 * k, 0.5),
				1.7,
				0.075,
				1.0
			)
			chips(
				p,
				int(16 * k),
				Color(0.42, 0.55, 0.2),
				Vector3(dir.x * 2.0, 4.2 * k, 0.5),
				1.6,
				0.045,
				3.5
			)
		&"thatch":
			chips(
				p,
				int(80 * k),
				Color(0.83, 0.63, 0.27),
				-dir * 3.0 + Vector3(0, 2.5, 0.5),
				2.2,
				0.045,
				8.0
			)
			dust(p, int(9 * k), Color(0.9, 0.75, 0.45, 0.6), -dir * 1.6, 1.2, 0.7, 1.4)
		&"wood", &"drawbridge":
			chips(p, int(36 * k), Color(0.6, 0.42, 0.25), -dir * 3.4, 2.2, 0.06, 5.0)
			dust(p, int(7 * k), STONE_DUST, -dir * 1.5, 1.0, 0.5, 0.9)
		_:
			dust(p, int(17 * k), STONE_DUST, -dir * 2.4 + Vector3(0, 0.8, 0.8), 1.7, 0.75, 1.4)
			chips(p, int(40 * k), Color(0.72, 0.64, 0.5), -dir * 4.0, 2.4, 0.06, 1.2)
			sparks(p, int(14 * k), -dir * 4.0, 2.4)
	if v > 8.0:
		# A thin ring of dust runs outwards: the punch behind the hit.
		for i: int in int(22 * amount):
			var a: float = TAU * i / 22.0
			var out := Vector3(cos(a), sin(a), 0.0)
			_puffs.add(
				p + out * 0.2,
				out * (8.0 * k),
				0.4,
				Vector2(0.12, 0.34),
				Color(1, 0.96, 0.86, 0.6),
				Vector3(5.0, 0, -99),
				Vector3(0, _rng.randf(), 1)
			)


func _broken(e: Dictionary) -> void:
	var p: Vector3 = _at(e["p"])
	var v2: Vector2 = e["v"]
	var push := Vector3(v2.x, v2.y, 0.0).limit_length(6.0) * 0.5
	var area: float = float(e["area"])
	var s: float = sqrt(area)
	var n: float = clampf(area * 14.0, 2.0, 24.0)
	var box := Vector2(s, s)
	if str(e["style"]) == "melt":
		water(p, 26, 1.6, Color(0.5, 0.62, 0.68), floor_at(p.x, p.z))
		dust(p, 7, STEAM, Vector3(0, 1.6, 0.4), 0.6, 0.6, 2.2)
		return
	match e["m"]:
		"packed", "snow":
			dust(p, int(n * 1.6), SNOW_DUST, push * 0.7 + Vector3(0, 0.8, 0.6), 1.4, 0.8, 2.3)
			chips(p, int(n * 3.0), SNOW_CHIP, push + Vector3(0, 0.8, 0.3), 2.0, 0.1, 1.1, box)
		"ice", "glacier":
			chips(p, int(n * 4.0) + 14, ICE_CHIP, push, 2.3, 0.06, 1.9, box)
			dust(p, int(n * 0.5) + 2, SNOW_DUST, push * 0.5 + Vector3(0, 0.3, 0.4), 1.0, 0.5, 1.4)
		&"wood", "wood":
			chips(p, int(n * 1.6), Color(0.58, 0.4, 0.23), push, 2.0, 0.055, 6.0, box)
			dust(p, int(n * 0.35), STONE_DUST, push * 0.5, 0.8, 0.45 + s * 0.2, 1.0)
		&"thatch", "thatch":
			chips(
				p,
				int(n * 3.5),
				Color(0.83, 0.63, 0.27),
				push + Vector3(0, 1.5, 0),
				2.0,
				0.045,
				8.0,
				box
			)
			dust(p, int(n * 0.5), Color(0.9, 0.75, 0.45, 0.6), push * 0.4, 0.9, 0.7, 1.7)
		"card":
			feathers(p, int(n * 0.8) + 8, Color(1.0, 0.95, 0.86))
			feathers(p, int(n * 0.3) + 3, Color(0.7, 0.1, 0.09))
		"balloon":
			feathers(p, 26, Color(0.95, 0.88, 0.7))
			feathers(p, 20, Color(0.75, 0.2, 0.12))
			dust(p, 16, STEAM, Vector3.ZERO, 3.4, 0.9, 0.7)
			fire_ball(p + Vector3(0, -s * 0.5, 0.4), 6, 0.5)
		&"cloth", "cloth":
			chips(p, 10, Color(0.7, 0.12, 0.14), push + Vector3(0, 1.0, 0), 1.4, 0.08, 2.0, box)
		&"iron", "iron":
			sparks(p, 22, push, 2.6)
			chips(p, int(n), Color(0.3, 0.32, 0.36), push, 1.8, 0.05, 2.0, box)
		_:
			chips(p, int(n * 1.8), Color(0.74, 0.66, 0.52), push, 1.8, 0.065, 1.2, box)
			dust(
				p,
				int(n * 0.75),
				STONE_DUST,
				push * 0.6 + Vector3(0, 0.3, 0.5),
				1.0,
				0.55 + s * 0.45,
				2.1
			)
	if str(e["m"]) == "flour":
		dust(p, 26, FLOUR, push * 0.5 + Vector3(0, 0.8, 0.6), 1.3, 0.7, 2.8)
	match str(e["tag"]):
		"cake":
			chips(p, 90, Color(1.0, 0.96, 0.88), push + Vector3(0, 3.0, 1.0), 2.6, 0.08, 1.4, box)
			dust(p, 10, FLOUR, push * 0.4, 1.0, 0.4, 1.2)
		"bed":
			feathers(p + Vector3(0, 0.4, 0), 90, Color(1.0, 0.99, 0.96))
		"bathtub":
			water(p, 90, 6.5, Color(0.8, 0.94, 0.98))
			# The suds: soft, slow and in no hurry to come down.
			for i: int in int(34 * amount):
				var suds: float = _rng.randf_range(0.14, 0.34)
				_puffs.add(
					p + _spread(0.35),
					_spread(1.3) + Vector3(0, 2.6, 0.8),
					_rng.randf_range(1.8, 3.6),
					Vector2(suds, suds * 0.7),
					Color(1.0, 1.02, 1.05, 0.95),
					Vector3(1.9, 1.6, -99.0),
					Vector3(_rng.randf_range(-0.5, 0.5), _rng.randf(), 1.0)
				)


func _hit(e: Dictionary) -> void:
	var j: float = float(e["n"])
	if j < 900.0:
		return
	var p: Vector3 = _at(e["p"], 0.6)
	dust(p, clampi(int(j / 900.0), 1, 6), STONE_DUST, Vector3(0, 0.3, 0.5), 0.7, 0.4, 1.1)


func _splash(e: Dictionary) -> void:
	var p: Vector3 = _at(e["p"])
	for w: Dictionary in castle.water:
		if p.x > float(w["x0"]) and p.x < float(w["x1"]):
			p.y = float(w["y"])
	var k: float = clampf(float(e["v"]) * sqrt(float(e["mass"])) / 90.0, 0.25, 1.6)
	water(p, int(80 * k), 3.0 + 5.0 * k, Color(0.78, 0.92, 0.96))


## Blue first, then green, then a great deal of regret.
func _whoomp(e: Dictionary) -> void:
	var p: Vector3 = _at(e["p"], 0.8)
	var r: float = float(e["r"])
	flash(p, Color(0.5, 0.75, 1.0), 14.0, r * 6.0)
	for i: int in int(40 * amount):
		var a: float = _rng.randf() * TAU
		var way := Vector3(cos(a), absf(sin(a)) * 0.8, _rng.randf_range(-0.2, 0.7))
		_puffs.add(
			p + way * r * 0.3,
			way * r * _rng.randf_range(2.0, 3.6),
			_rng.randf_range(0.3, 0.75),
			Vector2(r * 0.12, r * 0.4),
			Color(0.35, 0.5, 0.55, 1.7),
			Vector3(3.0, -0.8, -99.0),
			Vector3(_rng.randf_range(-1.5, 1.5), _rng.randf(), 1.0)
		)


func _blast(e: Dictionary) -> void:
	var p: Vector3 = _at(e["p"])
	var r: float = float(e["r"]) * float(e.get("show", 1.0))
	if str(e.get("by", "")) == "flour":
		# First the cloud, then the cloud catches.
		dust(p, 60, FLOUR, Vector3(0, 1.4, 0.8), r * 1.5, r * 0.4, 3.2)
	flash(p, Color(1.0, 0.72, 0.36), 26.0, r * 5.0)
	# One of many in the same breath needs less of everything.
	_din = _din * exp(-(clock - _last_blast) * 1.6) + 1.0
	_last_blast = clock
	fire_ball(p, ceili(46.0 / sqrt(_din)), r * 0.62)
	sparks(p, 90, Vector3(0, 2.0, 0.5), r * 2.4)
	chips(p, 60, Color(0.16, 0.13, 0.12), Vector3(0, 3.0, 0.6), r * 1.5, 0.07, 2.0)
	# Smoke that hangs about afterwards, behind the castle.
	for i: int in int(26 * amount / _din):
		_puffs.add(
			p + _spread(r * 0.22) + Vector3(0, 0, -3.4),
			_spread(r * 0.28) + Vector3(0, r * _rng.randf_range(0.3, 1.0), -0.8),
			_rng.randf_range(2.2, 4.4),
			Vector2(r * 0.22, r * 0.7),
			Color(0.3, 0.27, 0.27, 0.62),
			Vector3(1.3, -0.3, floor_at(p.x, p.z)),
			Vector3(_rng.randf_range(-0.4, 0.4), _rng.randf(), 1.0),
			_rng.randf_range(0.1, 0.45)
		)
	# The ground jumps.
	for i: int in int(40 * amount):
		var a: float = _rng.randf_range(-1.0, 1.0)
		_puffs.add(
			Vector3(p.x + a, castle.ground_y(p.x) + 0.2, 0.8),
			Vector3(signf(a) * _rng.randf_range(4.0, 12.0), 0.5, 0.6),
			1.4,
			Vector2(0.3, 1.0),
			STONE_DUST,
			Vector3(2.2, -0.1, -99.0),
			Vector3(0.3, _rng.randf(), 1.0)
		)


func _burst(e: Dictionary) -> void:
	var p: Vector3 = _at(e["p"])
	var r: float = float(e["r"])
	if e["what"] == &"fire" or str(e["what"]) == "fire":
		flash(p, Color(1.0, 0.55, 0.2), 10.0, r * 6.0)
		fire_ball(p, 24, r * 0.75)
		sparks(p, 44, Vector3(0, 2.0, 0), 3.6)
		chips(p, 16, Color(0.62, 0.27, 0.15), Vector3(0, 2.0, 0.5), 2.6, 0.06, 1.4)
	else:
		flash(p, Color(0.5, 0.8, 1.0), 8.0, r * 6.0)
		dust(p, 34, Color(0.85, 0.95, 1.05, 0.85), Vector3.ZERO, r * 1.4, r * 0.45, 1.8)
		chips(p, 60, Color(0.75, 0.93, 1.0), Vector3(0, 1.5, 0.4), 3.4, 0.055, 3.0)


func _void(e: Dictionary) -> void:
	var id: int = int(e["id"])
	if not bool(e["on"]):
		if _voids.has(id):
			var p: Vector3 = _voids[id].position
			_voids[id].queue_free()
			_voids.erase(id)
			flash(p, Color(0.7, 0.4, 1.0), 14.0, 14.0)
			dust(p, 20, Color(0.5, 0.35, 0.7, 0.8), Vector3.ZERO, 4.0, 0.7, 0.9)
		return
	var b := Bundle.new()
	b.on("cinder", Color(0.1, 0.05, 0.16), 0.0).lump(Vector3.ZERO, Vector3.ONE * 0.8, 18)
	for k: int in 14:
		var a: float = TAU * k / 14.0
		b.on("flame", Color(0.55, 0.25, 1.0), 0.0).tube(
			PackedVector3Array(
				[
					Vector3(cos(a), sin(a), 0) * 0.85,
					Vector3(cos(a + 0.5), sin(a + 0.5), 0) * 1.25,
					Vector3(cos(a + 1.1), sin(a + 1.1), 0) * 1.5
				]
			),
			0.05,
			5,
			0.1
		)
	var n: MeshInstance3D = b.instance()
	n.position = _at(e["p"])
	add_child(n)
	_voids[id] = n


func on_landed(at: Vector3, size: float) -> void:
	dust(at, 4, STONE_DUST, Vector3(0, 0.6, 0.6), 0.8, size * 0.7, 1.5)
	chips(at, 5, Color(0.72, 0.64, 0.5), Vector3(0, 1.4, 0.4), 1.2, 0.06, 1.2)


# ------------------------------------------------------------------- fire ---
func _burn(dt: float, things: Dictionary[int, Node3D], breeze: float) -> void:
	_burn_debt += dt
	if _burn_debt < 0.07:
		return
	var steps: int = mini(4, int(_burn_debt / 0.07))
	_burn_debt = 0.0
	for id: int in things:
		var v := things[id] as PartView
		if v == null or not v.burning:
			continue
		var s: float = clampf(v.size_m, 0.2, 2.2)
		for i: int in steps:
			var half: Vector2 = Vector2.ONE * s * 0.5
			if v.spec.has("size"):
				half = (v.spec["size"] as Vector2) * 0.5
			var o := (
				Vector2(_rng.randf_range(-1, 1) * half.x, _rng.randf_range(-0.5, 1) * half.y)
				. rotated(v.rotation.z)
			)
			var p: Vector3 = v.position + Vector3(o.x, o.y, _rng.randf_range(0.2, 1.15))
			var f: float = clampf(s * 0.42, 0.16, 0.6) * _rng.randf_range(0.7, 1.3)
			_puffs.add(
				p,
				Vector3(breeze * 0.5 + _rng.randfn() * 0.25, _rng.randf_range(1.0, 2.2), 0.15),
				_rng.randf_range(0.6, 1.15),
				Vector2(f, f * 1.25),
				Color(0.3, 0.27, 0.27, 1.8),
				Vector3(0.6, -0.9, -99.0),
				Vector3(_rng.randf_range(-1, 1), _rng.randf(), 1.0)
			)
			if _rng.randf() < 0.3:
				_puffs.add(
					p + Vector3(0, 0.8, 0),
					Vector3(breeze + 0.3, 1.9, 0),
					3.2,
					Vector2(0.3, 1.2),
					Color(0.3, 0.28, 0.3, 0.42),
					Vector3(0.25, -0.12, -99.0),
					Vector3(0.4, _rng.randf(), 1.0),
					0.35
				)
			if _rng.randf() < 0.22:
				sparks(p, 1, Vector3(breeze, 2.6, 0.3), 0.7)
