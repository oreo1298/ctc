# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name StageCamera
extends Camera3D
## The eye of the show (docs/DESIGN.md §3.4). Its resting place always holds
## the engine, the King and the whole castle, so nobody ever aims blind. It
## leaves only to follow a shot, and always comes back.

enum Mode { HOME, LOOK, FREE, FOLLOW, WATCH, FACE }

const LENS: float = 24.0
const YAW: float = -7.0
const PITCH: float = -5.5
## Over the shoulder of a shot in flight.
const CHASE_YAW: float = -62.0
const CHASE_PITCH: float = -9.0
const CHASE_LENS: float = 38.0
## Parts of the screen kept clear of the action for the interface
## (left, top, right, bottom).
const MARGIN := Vector4(0.02, 0.085, 0.02, 0.165)

var mode: Mode = Mode.HOME
var stage: Stage
## Off: no shake, no kicks.
var shaky: bool = true
## Where the shot last hit.
var hit_at: Vector3 = Vector3.INF

var _at: Vector3 = Vector3.ZERO
var _at_v: Vector3 = Vector3.ZERO
## Distance, yaw, pitch, lens: smoothed together.
var _pose := Vector4(60.0, YAW, PITCH, LENS)
var _pose_v := Vector4.ZERO
var _goal_at: Vector3 = Vector3.ZERO
var _goal: Vector4 = Vector4(60.0, YAW, PITCH, LENS)
var _half: float = 0.3
var _half_goal: float = 0.3
var _trauma: float = 0.0
var _time: float = 0.0
var _shot_at: Vector3 = Vector3.INF
var _shot_v: Vector3 = Vector3.ZERO
var _punch: float = 0.0
var _punch_v: float = 0.0
var _free_at: Vector3 = Vector3.ZERO
var _free_dist: float = 60.0
var _noise := FastNoiseLite.new()


func setup(on: Stage) -> void:
	stage = on
	far = 700.0
	near = 0.3
	fov = LENS
	attributes = stage.light.attributes
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.frequency = 1.0
	go_home(0.0)
	cut()


# ---------------------------------------------------------------- framing ---
## Everything a player must see while aiming.
static func home_points(data: CastleData) -> PackedVector3Array:
	var t: Vector2 = data.trebuchet
	var out := PackedVector3Array(
		[
			# The King, the engine at rest and the top of its swing.
			Vector3(t.x - 7.0, t.y, 1.5),
			Vector3(t.x - 7.0, t.y + 5.0, 0.0),
			Vector3(t.x - 1.5, t.y + 12.4, 0.0),
			Vector3(t.x + 3.0, t.y + 11.0, 0.0),
		]
	)
	out.append_array(castle_points(data))
	return out


static func castle_points(data: CastleData) -> PackedVector3Array:
	var b: Rect2 = data.bounds
	var low: float = maxf(b.position.y, -3.6)
	var out := PackedVector3Array()
	for x: float in [b.position.x, b.end.x]:
		for y: float in [low, b.end.y]:
			for z: float in [-1.2, 1.2]:
				out.append(Vector3(x, y, z))
	for a: Dictionary in data.actors:
		var p := Vector2(float(a["pos"][0]), float(a["pos"][1])) if a.has("pos") else Vector2.ZERO
		if p != Vector2.ZERO:
			out.append(Vector3(p.x, p.y + 1.9, 0.0))
			out.append(Vector3(p.x, p.y - 0.2, 0.0))
	return out


## Closest view from this angle that holds every point: {"at", "dist"}.
static func fit(
	points: PackedVector3Array,
	yaw: float,
	pitch: float,
	lens: float,
	aspect: float,
	margin: Vector4
) -> Dictionary:
	var b := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0))
	var ty: float = tan(deg_to_rad(lens * 0.5))
	var tx: float = ty * aspect
	# Usable half-tangents on each side, measured from the lens axis.
	var l: float = tx * (1.0 - 2.0 * margin.x)
	var r: float = tx * (1.0 - 2.0 * margin.z)
	var u: float = ty * (1.0 - 2.0 * margin.y)
	var d: float = ty * (1.0 - 2.0 * margin.w)
	var hi_x: float = -INF
	var lo_x: float = INF
	var hi_y: float = -INF
	var lo_y: float = INF
	for p: Vector3 in points:
		var q: Vector3 = p * b
		# Depth in front of a camera at the origin is -q.z.
		hi_x = maxf(hi_x, q.x + r * q.z)
		lo_x = minf(lo_x, q.x - l * q.z)
		hi_y = maxf(hi_y, q.y + u * q.z)
		lo_y = minf(lo_y, q.y - d * q.z)
	var dist_x: float = (hi_x - lo_x) / (l + r)
	var dist_y: float = (hi_y - lo_y) / (u + d)
	var dist: float = maxf(dist_x, dist_y)
	# Centre the slack.
	var cx: float = (hi_x - r * dist + lo_x + l * dist) * 0.5
	var cy: float = (hi_y - u * dist + lo_y + d * dist) * 0.5
	var eye: Vector3 = b * Vector3(cx, cy, dist)
	# The point on the z = 0 plane under the lens axis.
	var fwd: Vector3 = -b.z
	var to_plane: float = -eye.z / fwd.z
	return {"at": eye + fwd * to_plane, "dist": to_plane}


func aspect() -> float:
	var s: Vector2 = get_viewport().get_visible_rect().size
	return s.x / maxf(1.0, s.y)


func _frame(points: PackedVector3Array, yaw: float, pitch: float, margin: Vector4 = MARGIN) -> void:
	var f: Dictionary = fit(points, yaw, pitch, LENS, aspect(), margin)
	_goal_at = f["at"]
	_goal = Vector4(f["dist"], yaw, pitch, LENS)


## A view `tall` metres high around a point.
func _around(
	p: Vector3, tall: float, yaw: float = YAW, pitch: float = PITCH, lens: float = LENS
) -> void:
	_goal_at = p
	_goal = Vector4(tall * 0.5 / tan(deg_to_rad(lens * 0.5)), yaw, pitch, lens)


# ----------------------------------------------------------------- orders ---
func go_home(half: float = 0.2) -> void:
	mode = Mode.HOME
	_half_goal = half


## The quick closer look at the castle; again to go back.
func toggle_look() -> void:
	if mode == Mode.HOME:
		mode = Mode.LOOK
		_half_goal = 0.16
	else:
		go_home(0.16)


func is_away() -> bool:
	return mode in [Mode.LOOK, Mode.FREE]


func _begin_free() -> void:
	if mode == Mode.FREE:
		return
	mode = Mode.FREE
	_free_at = _at
	_free_dist = _pose.x
	_half_goal = 0.045


## Drag the view, in screen pixels.
func pan(px: Vector2) -> void:
	_begin_free()
	var per_px: float = (
		2.0 * _free_dist * tan(deg_to_rad(LENS * 0.5)) / get_viewport().get_visible_rect().size.y
	)
	_free_at += Vector3(-px.x, px.y, 0.0) * per_px
	_keep_near()


## Bigger than 1 goes closer; the point under `px` stays put.
func zoom(factor: float, px: Vector2) -> void:
	_begin_free()
	var s: Vector2 = get_viewport().get_visible_rect().size
	var old: float = _free_dist
	_free_dist = clampf(_free_dist / factor, 16.0, home_distance() * 1.12)
	var off: Vector2 = (px / s - Vector2(0.5, 0.5)) * 2.0
	var ty: float = tan(deg_to_rad(LENS * 0.5))
	var slide: float = old - _free_dist
	_free_at += Vector3(off.x * ty * aspect() * slide, -off.y * ty * slide, 0.0)
	_keep_near()


func home_distance() -> float:
	return fit(home_points(stage.castle), YAW, PITCH, LENS, aspect(), MARGIN)["dist"]


func _keep_near() -> void:
	var b: Rect2 = stage.castle.bounds
	_free_at.x = clampf(_free_at.x, stage.castle.trebuchet.x - 6.0, b.end.x)
	_free_at.y = clampf(_free_at.y, -3.0, b.end.y + 3.0)


## Chase the shot.
func follow() -> void:
	mode = Mode.FOLLOW
	hit_at = Vector3.INF
	_shot_at = Vector3.INF
	_half_goal = 0.13


## Stay with what the shot did.
func watch(p: Vector3) -> void:
	if mode == Mode.FOLLOW:
		mode = Mode.WATCH
		hit_at = p
		_half_goal = 0.24


## Somebody's close-up.
func face(
	p: Vector3, tall: float, yaw: float = YAW, pitch: float = -2.0, half: float = 0.4
) -> void:
	mode = Mode.FACE
	_around(p, tall, yaw, pitch)
	_half_goal = half


## For replays: any angle, any lens.
func shoot(p: Vector3, tall: float, yaw: float, pitch: float, lens: float, half: float) -> void:
	mode = Mode.FACE
	_around(p, tall, yaw, pitch, lens)
	_half_goal = half


## Jump to the goal.
func cut() -> void:
	_aim()
	_at = _goal_at
	_pose = _goal
	_at_v = Vector3.ZERO
	_pose_v = Vector4.ZERO
	_half = _half_goal
	_apply()


## How far the view still is from where it is going, in metres.
func distance_to_go() -> float:
	return _at.distance_to(_goal_at) + absf(_pose.x - _goal.x)


func shake(amount: float) -> void:
	if shaky:
		_trauma = minf(1.0, _trauma + amount)


## A shove towards the scene, for the moment of release and heavy hits.
func punch(amount: float) -> void:
	if shaky:
		_punch_v += amount


# ------------------------------------------------------------------ frame ---
func _aim(dt: float = 0.0) -> void:
	match mode:
		Mode.HOME:
			_frame(home_points(stage.castle), YAW, PITCH)
		Mode.LOOK:
			_frame(castle_points(stage.castle), YAW, PITCH, Vector4(0.03, 0.09, 0.03, 0.15))
		Mode.FREE:
			_goal_at = _free_at
			_goal = Vector4(_free_dist, YAW, PITCH, LENS)
		Mode.FOLLOW:
			_chase(dt)
		Mode.WATCH:
			var f: Dictionary = _castle_view()
			_goal_at = (f["at"] as Vector3).lerp(hit_at, 0.4)
			_goal = Vector4(float(f["dist"]) * 0.86, YAW + 2.0, PITCH + 1.0, LENS)


func _castle_view() -> Dictionary:
	return fit(
		castle_points(stage.castle), YAW, PITCH, LENS, aspect(), Vector4(0.02, 0.03, 0.02, 0.05)
	)


## Behind the shot looking downrange, then round to the front as it arrives,
## so the castle rushes up and the hit is seen side on. With a calm
## camera stays square to the stage and only travels.
func _chase(dt: float) -> void:
	var p: Vector3 = stage.threat_point()
	if p == Vector3.INF:
		return
	if _shot_at != Vector3.INF and dt > 0.0:
		_shot_v = _shot_v.lerp((p - _shot_at) / dt, 1.0 - exp(-dt * 12.0))
	else:
		_shot_v = Vector3.ZERO
	_shot_at = p
	var from: float = stage.castle.trebuchet.x
	var k: float = clampf((p.x - from) / (stage.castle.bounds.position.x + 3.0 - from), 0.0, 1.0)
	var open: float = smoothstep(0.35, 0.92, k)
	var pts: PackedVector3Array = castle_points(stage.castle)
	pts.append(p + Vector3(0.0, 2.5, 0.0))
	var f: Dictionary = fit(pts, YAW, PITCH, LENS, aspect(), Vector4(0.02, 0.05, 0.02, 0.04))
	# Looking a little ahead makes up for the camera being pulled along.
	var lead: Vector3 = _shot_v.limit_length(40.0) * _half * 1.45
	if Settings.calm_camera:
		var flat: float = 15.0 * 0.5 / tan(deg_to_rad(LENS * 0.5))
		_goal_at = (p + lead + Vector3(2.4, -1.6, 0.0)).lerp(f["at"], open)
		_goal = Vector4(lerpf(flat, float(f["dist"]), open), YAW, PITCH, LENS)
		return
	# From behind, the exact fit of the ball and the whole castle ahead of it.
	var chase: PackedVector3Array = castle_points(stage.castle)
	for r: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.BACK]:
		chase.append(p + lead * 0.5 + r * 1.5)
	var c: Dictionary = fit(
		chase, CHASE_YAW, CHASE_PITCH, CHASE_LENS, aspect(), Vector4(0.04, 0.12, 0.05, 0.04)
	)
	_goal_at = (c["at"] as Vector3).lerp(f["at"], open)
	_goal = Vector4(
		lerpf(float(c["dist"]), float(f["dist"]), open),
		lerpf(CHASE_YAW, YAW, open),
		lerpf(CHASE_PITCH, PITCH, open),
		lerpf(CHASE_LENS, LENS, open)
	)


## `dt` is real time: slow motion slows the world, not the eye.
func show_frame(dt: float) -> void:
	_aim(dt)
	_time += dt
	# The pace itself eases in, so nothing starts with a jerk.
	_half = lerpf(_half, _half_goal, 1.0 - exp(-dt * 9.0))
	var y: float = 2.0 * 0.69314718 / maxf(_half, 0.001)
	var e: float = exp(-y * dt)
	var j: Vector3 = _at - _goal_at
	var jv: Vector3 = _at_v + j * y
	_at = _goal_at + (j + jv * dt) * e
	_at_v = (_at_v - jv * y * dt) * e
	var k: Vector4 = _pose - _goal
	var kv: Vector4 = _pose_v + k * y
	_pose = _goal + (k + kv * dt) * e
	_pose_v = (_pose_v - kv * y * dt) * e
	# In small steps: a stiff spring taken in the strides of a slow machine
	# swings wider every time, and takes the camera out of the world with it.
	var steps: int = maxi(1, ceili(dt * 120.0))
	for i: int in steps:
		_punch_v += (-_punch * 220.0 - _punch_v * 22.0) * dt / steps
		_punch += _punch_v * dt / steps
	_trauma = maxf(0.0, _trauma - dt * 1.35)
	_apply()


func _apply() -> void:
	var b := Basis.from_euler(Vector3(deg_to_rad(_pose.z), deg_to_rad(_pose.y), 0.0))
	var s: float = _trauma * _trauma
	var wide: float = _pose.x * 0.011 * s
	var t: float = _time * 23.0
	var off := Vector3(_noise.get_noise_2d(t, 0.0), _noise.get_noise_2d(t, 9.0), 0.0) * wide
	basis = b * Basis(Vector3(0, 0, 1), _noise.get_noise_2d(t, 17.0) * 0.022 * s)
	position = _at + b * (Vector3(0.0, 0.0, _pose.x * (1.0 - _punch * 0.05)) + off)
	fov = _pose.w
	var a := attributes as CameraAttributesPractical
	if a != null and stage.tier >= StageLight.Tier.MEDIUM:
		a.dof_blur_far_enabled = true
		a.dof_blur_far_distance = _pose.x + 16.0
		a.dof_blur_far_transition = 60.0
		a.dof_blur_near_enabled = true
		a.dof_blur_near_distance = _pose.x - 5.0
		a.dof_blur_near_transition = 9.0
		a.dof_blur_amount = 0.055
