# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name AimGuide
extends Node3D
## Chalk marks in the air: where a release right now would send the stone
## (short, and fading), and where the last one went.

const DOTS: int = 40
const EVERY: int = 5
const CHALK := Color(1.0, 0.98, 0.9)

## How much of the way to the ground the live arc shows, 0-1.
var reach: float = 0.62

var _live: MultiMesh
var _past: MultiMesh
var _live_node: MultiMeshInstance3D
var _past_node: MultiMeshInstance3D
var _track: PackedVector2Array = PackedVector2Array()
var _show: float = 0.0
var _past_show: float = 0.0
var _past_now: float = 0.0
var _want: float = 0.0
var _hold: float = 0.0


func _init() -> void:
	# Redrawn every frame: interpolating it would show nothing at all.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_live_node = _make(DOTS)
	_live = _live_node.multimesh
	_past_node = _make(90)
	_past = _past_node.multimesh


func _make(n: int) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = preload("res://stage/shaders/chalk.gdshader")
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = n
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3(-60, -20, -5), Vector3(200, 120, 10))
	add_child(node)
	return node


## The arc for a release right now. `hold` keeps a passing hint up for a
## moment after the last call.
func aim(from: Vector2, vel: Vector2, wind_accel: float, floor_y: float, hold: float = 0.0) -> void:
	var pts: PackedVector2Array = AimSolver.arc(from, vel, wind_accel, floor_y, 9.0, EVERY)
	var n: int = mini(DOTS, ceili(pts.size() * reach))
	for i: int in n:
		var k: float = float(i) / maxf(1.0, n)
		var size: float = lerpf(0.62, 0.36, k)
		var p: Vector2 = pts[i]
		_live.set_instance_transform(
			i, Transform3D(Basis().scaled(Vector3.ONE * size), Vector3(p.x, p.y, 0.6))
		)
		_live.set_instance_color(i, Color(CHALK, (1.0 - k * k) * minf(1.0, i * 0.5)))
	_live.visible_instance_count = n
	_want = 1.0
	_hold = hold


## Remember where a real shot goes.
func track(p: Vector3) -> void:
	if p == Vector3.INF:
		return
	var q := Vector2(p.x, p.y)
	if _track.is_empty() or _track[-1].distance_to(q) > 1.1:
		_track.append(q)


func begin_track() -> void:
	_track.clear()


## The shot is over: show its path, faintly, until the next one.
func show_track(end: Vector3) -> void:
	var n: int = mini(_track.size(), _past.instance_count - 8)
	for i: int in n:
		_past.set_instance_transform(
			i,
			Transform3D(Basis().scaled(Vector3.ONE * 0.3), Vector3(_track[i].x, _track[i].y, 0.6))
		)
		_past.set_instance_color(i, Color(CHALK, 0.5))
	if end != Vector3.INF:
		# A chalk cross where it hit.
		for j: int in 8:
			var a: float = (j / 4) * PI * 0.5 + PI * 0.25
			var d: float = (j % 4 - 1.5) * 0.26
			_past.set_instance_transform(
				n + j,
				Transform3D(
					Basis().scaled(Vector3.ONE * 0.34),
					Vector3(end.x + cos(a) * d, end.y + sin(a) * d, 1.3)
				)
			)
			_past.set_instance_color(n + j, Color(CHALK, 0.8))
		n += 8
	_past.visible_instance_count = n
	_past_show = 1.0


func hide_track() -> void:
	_past_show = 0.0


## `aiming`: nobody needs chalk marks over the wreckage they are watching.
func show_frame(dt: float, aiming: bool = true) -> void:
	_hold -= dt
	if _hold < 0.0:
		_want = 0.0
	_show = move_toward(_show, _want, dt * (9.0 if _want > _show else 3.0))
	_live_node.visible = _show > 0.01
	(_live_node.multimesh.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(
		"strength", _show
	)
	var m := _past_node.multimesh.mesh.surface_get_material(0) as ShaderMaterial
	_past_now = move_toward(_past_now, _past_show if aiming else 0.0, dt * 2.5)
	m.set_shader_parameter("strength", _past_now)
	_past_node.visible = _past_now > 0.01
