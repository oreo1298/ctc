# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ArmView
extends Node3D
## The throwing arm of Grandmother's engine. The simulation only knows when
## she lets go; this winds it down, loads it and swings it so that the arm is
## there in time.

## Degrees from the horizontal, long end to the right.
const REST: float = -62.0
const LETS_GO: float = 111.0
const SPENT: float = 128.0
const LONG: float = 2.75
## Seconds a swing takes.
const SWING: float = 0.36

var _arm: Node3D
var _box: Node3D
var _ball: Node3D
var _turn: float = REST
var _from: float = REST
## Seconds until she lets go; below zero when nobody is winding.
var _due: float = -1.0
var _lasts: float = 1.0
var _over: float = -1.0
var _t: float = 0.0


## For the frame of an engine `size` big.
func setup(size: Vector2) -> void:
	position = Vector3(0.0, size.y * 0.5 - 0.38, 1.24)
	var pin := Bundle.new()
	pin.place("iron", Transform3D(Basis(Vector3(1, 0, 0), PI * 0.5), Vector3.ZERO)).lathe(
		PackedVector2Array([Vector2(0.09, -0.4), Vector2(0.09, 0.2), Vector2(0.0, 0.2)]),
		Vector3.ZERO,
		12
	)
	add_child(pin.instance())
	_arm = Node3D.new()
	add_child(_arm)
	var b := Bundle.new()
	b.rng.seed = 7
	b.on("wood").slab(
		PackedVector2Array(
			[Vector2(-0.95, -0.15), Vector2(LONG, -0.06), Vector2(LONG, 0.06), Vector2(-0.95, 0.15)]
		),
		-0.12,
		0.12,
		0.03,
		true
	)
	for x: float in [-0.5, 0.4, 1.1, 1.8]:
		var h: float = lerpf(0.15, 0.06, (x + 0.95) / (LONG + 0.95)) + 0.012
		b.on("iron").box(Vector3(x - 0.05, -h, -0.135), Vector3(x + 0.05, h, 0.135), 0.01, true)
	# A sleeve against the cold, in the family colours.
	for k: int in 9:
		var x: float = 0.52 + k * 0.055
		b.on("linen", Frostwork.WOOL[(k / 2) % 3] * 1.5, 0.06).box(
			Vector3(x, -0.17, -0.16), Vector3(x + 0.053, 0.17, 0.16 + 0.01 * (k % 2)), 0.025, true
		)
	# The spoon: she never held with slings.
	b.place("oak", Transform3D(Basis(Vector3(0, 0, 1), 0.0), Vector3(LONG + 0.28, 0, 0))).lathe(
		PackedVector2Array(
			[
				Vector2(0.0, -0.18),
				Vector2(0.26, -0.12),
				Vector2(0.4, 0.05),
				Vector2(0.36, 0.05),
				Vector2(0.22, -0.06),
				Vector2(0.0, -0.1)
			]
		),
		Vector3.ZERO,
		14
	)
	b.move(Transform3D.IDENTITY)
	_arm.add_child(b.instance())
	var s := Bundle.new()
	s.rng.seed = 5
	Frostwork._lump(s, Vector3(LONG + 0.28, 0.24, 0), Vector3.ONE * 0.36, 2.0, 0.05, 7)
	_ball = s.instance()
	_arm.add_child(_ball)
	_box = Node3D.new()
	_box.position = Vector3(-0.85, 0, 0)
	_arm.add_child(_box)
	var w := Bundle.new()
	w.rng.seed = 9
	w.on("iron").box(Vector3(-0.03, -0.35, -0.03), Vector3(0.03, 0.05, 0.03), 0.01, true)
	for k: int in 3:
		w.on("oak", Color.WHITE, 0.12).box(
			Vector3(-0.38, -0.95 + k * 0.2, -0.3), Vector3(0.38, -0.76 + k * 0.2, 0.3), 0.015, true
		)
	for k: int in 5:
		w.on("stone").rock(
			Vector3(-0.24 + 0.12 * k, -0.33, 0.12 * (k % 2)),
			w.rng.randf_range(0.12, 0.17),
			w.rng,
			10
		)
	_box.add_child(w.instance())
	_pose()


## Her turn: she lets go in `seconds`.
func wind(seconds: float) -> void:
	_due = seconds
	_lasts = maxf(seconds, 0.1)
	_from = _turn
	_over = -1.0


## Something has come up.
func stop() -> void:
	_due = -1.0


func let_go() -> void:
	_due = -1.0
	_over = 0.0
	_ball.visible = false


func show_frame(dt: float) -> void:
	_t += dt
	if _over >= 0.0:
		_over += dt
		_turn = (
			lerpf(LETS_GO, SPENT, 1.0 - exp(-_over * 7.0))
			+ sin(_over * 9.0) * 5.0 * exp(-_over * 2.0)
		)
		if _over > 4.0:
			_over = -1.0
	elif _due > 0.0:
		_due -= dt
		if _due > SWING:
			var k: float = clampf((_lasts - _due) / maxf(0.1, _lasts - SWING - 0.25), 0.0, 1.0)
			_turn = lerpf(_from, REST, k * k * (3.0 - 2.0 * k)) + sin(_t * 31.0) * 0.4 * (1.0 - k)
			_ball.visible = _ball.visible or k > 0.93
		else:
			var u: float = 1.0 - clampf(_due / SWING, 0.0, 1.0)
			_turn = lerpf(REST, LETS_GO, u * u)
	_pose()


func _pose() -> void:
	_arm.rotation.z = deg_to_rad(_turn)
	_box.rotation.z = -_arm.rotation.z + sin(_t * 2.1) * 0.03
