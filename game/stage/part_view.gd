# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name PartView
extends MeshInstance3D
## One piece of castle on the stage. Follows the timeline, nothing else.

var eid: int = -1
var from: int = -1
var material_id: String = "stone"
var style: String = ""
var tag: String = ""
var generation: int = 0
var size_m: float = 0.3
var spec: Dictionary = {}
## Where it stood when the siege began.
var home: Vector3 = Vector3.ZERO
var home_turn: float = 0.0
var burning: bool = false
## The room wall behind it has been told that it is gone.
var let_go: bool = false

var _worn: float = 0.0
## A stretched cloth that something has just landed on.
var _twang: float = 0.0
var _since: float = 0.0
var _char: float = 0.0
var _frost: float = 0.0
var _melt: float = 0.0
## Seconds it takes to go; 0 while nothing is melting it.
var _melts_in: float = 0.0
## What a rolling ball has picked up since.
var _coat: MeshInstance3D


func setup(e: Dictionary) -> void:
	eid = int(e["id"])
	from = int(e.get("from", -1))
	spec = e["spec"]
	var whole: Dictionary = spec.get("whole", spec)
	material_id = str(e["material"])
	style = str(whole.get("style", ""))
	tag = str(whole.get("tag", ""))
	generation = int(e["gen"])
	size_m = sqrt(maxf(0.01, ShapeGeometry.area_m2(spec)))
	var p: Vector2 = e["p"]
	position = Vector3(p.x, p.y, 0.0)
	rotation.z = float(e["rot"])
	home = position
	home_turn = rotation.z
	_worn = float(e.get("worn", 0.0))
	_push()
	if style == "chandelier" and generation == 0 and Data.look.has("lamps"):
		_candles()


## In the darker looks its candles really light the room, and the light comes
## down with it.
func _candles() -> void:
	var l := OmniLight3D.new()
	l.position = Vector3(0.0, 0.1, 0.9)
	l.light_color = Color(1.0, 0.66, 0.34)
	l.light_energy = 1.1 * float(Data.look["lamps"])
	l.omni_range = 7.5
	l.omni_attenuation = 1.2
	add_child(l)


## Half its width as it stood when built.
func reach() -> float:
	return mesh.get_aabb().size.x * 0.5 if mesh != null else 0.0


func set_worn(d: float) -> void:
	_worn = d
	_push()


func set_burning(on: bool) -> void:
	burning = on


func melting() -> bool:
	return _melts_in > 0.0


func set_melting(seconds: float) -> void:
	_melts_in = seconds


## It has been rolling, and this is its radius now. Whatever stuck out of it
## is snowed under.
func grow(r: float) -> void:
	if _coat == null:
		_coat = snowball(eid)
		add_child(_coat)
	_coat.scale = Vector3.ONE * r


## A plain ball of snow one metre in radius.
static func snowball(seed_value: int) -> MeshInstance3D:
	var b := Bundle.new()
	b.rng.seed = seed_value
	Frostwork._lump(b, Vector3.ZERO, Vector3.ONE, 2.0, 0.07, 14)
	return b.instance()


## One of Emlyn's. A metre across, for the caller to shrink.
static func pebble(seed_value: int) -> MeshInstance3D:
	var b := Bundle.new()
	b.rng.seed = seed_value
	b.on("stone", Color(0.8, 0.78, 0.76)).blob(
		Vector3.ZERO, Vector3(1.1, 0.85, 0.9), 2.4, 0.1, 5, 9
	)
	return b.instance()


func set_frozen() -> void:
	_frost = 1.0
	burning = false
	_push()


## Slow changes; called once per shown frame while something is going on.
func age(dt: float) -> void:
	if _melts_in > 0.0 and _melt < 1.0:
		_melt = minf(1.0, _melt + dt / _melts_in)
		set_instance_shader_parameter(&"melt", _melt)
	if burning and _char < 1.0:
		_char = minf(1.0, _char + dt / 5.0)
		_push()


func twang(hard: float) -> void:
	_twang = clampf(hard * 9.0, 1.5, 7.0)
	_since = 0.0


## Down with it, and back, and back again.
func show_twang(dt: float) -> void:
	if _twang <= 0.0:
		return
	_since += dt
	var k: float = _twang * exp(-_since * 3.4)
	if k < 0.05:
		_twang = 0.0
		scale.y = 1.0
		return
	scale.y = 1.0 + k * absf(cos(_since * 19.0)) * (1.0 if cos(_since * 19.0) > 0.0 else -0.55)


func _push() -> void:
	set_instance_shader_parameter(&"damage", clampf(_worn, 0.0, 1.0))
	set_instance_shader_parameter(&"charred", _char)
	set_instance_shader_parameter(&"frost", _frost)
	set_instance_shader_parameter(&"glow", 1.0 if burning else 0.0)
