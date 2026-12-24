# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ReplayDirector
extends RefCounted
## Shows the last shot again, properly: from beside the sling, over the
## stone's shoulder, and then right in the victim's face, slowly.

## Ticks of swing shown before the release.
const LEAD_IN: float = 62.0
const TAIL: float = 100.0

var _stage: Stage
var _camera: StageCamera
var _curve: SwingCurve
var _fired: int = 0
var _phase: float = 0.6
var _impact: float = INF
var _moments: Array[Dictionary] = []
var _end: float = 0.0
var _cut: int = -1
var _t: float = 0.0


func setup(
	stage: Stage, camera: StageCamera, curves: Array[SwingCurve], journal: Array[Dictionary]
) -> void:
	_stage = stage
	_camera = camera
	_curve = curves[0]
	for j: Dictionary in journal:
		if j["what"] == "fire":
			_fired = int(j["t"])
			_phase = float(j["phase"])
			_curve = curves[int(j["load"]) - 1]
	var line: Timeline = stage.timeline
	for i: int in range(line.event_index_at(_fired), line.events.size()):
		var e: Dictionary = line.events[i]
		if e["k"] == &"impact" and _impact == INF:
			_impact = float(e["t"])
		elif e["k"] == &"actor" and e["s"] == &"out":
			_moments.append({"t": float(e["t"]), "p": e.get("p", Vector2.ZERO)})
	var last: float = _moments[-1]["t"] if not _moments.is_empty() else float(_fired) + 200.0
	_end = minf(last + TAIL, float(line.tick - 1))
	_stage.rewind(maxi(0, _fired - int(LEAD_IN)))
	_stage.engine.set_payload(ShotView.model(_ammo(journal), 0.4))
	_pose()
	_direct(0.0)


static func _ammo(journal: Array[Dictionary]) -> String:
	for i: int in range(journal.size() - 1, -1, -1):
		if journal[i]["what"] == "fire":
			return str(journal[i]["ammo"])
	return "boulder"


## True when it is over.
func play(dt: float) -> bool:
	_t += dt
	var c: float = _stage.cursor
	var pace: float = 1.0
	for m: Dictionary in _moments:
		var d: float = (c - float(m["t"]) + 3.0) / 13.0
		pace = minf(pace, 1.0 - 0.83 * exp(-d * d))
	var r: float = (c - _fired) / 9.0
	pace = minf(pace, 1.0 - 0.6 * exp(-r * r))
	_stage.advance(minf(c + dt * 60.0 * pace, _end), dt * pace)
	_pose()
	_direct(dt)
	return _stage.cursor >= _end - 0.01


func _pose() -> void:
	var secs: float = (_stage.cursor - float(_fired)) / 60.0
	var at: float = _curve.time_at(_phase)
	_stage.engine.pose(_curve.phase_at(at + secs * (1.0 if secs < 0.0 else 1.35)))


func _direct(_dt: float) -> void:
	var c: float = _stage.cursor
	var next: Dictionary = {}
	for m: Dictionary in _moments:
		if c < float(m["t"]) + 34.0:
			next = m
			break
	var shot: int = 0
	if not next.is_empty() and c > float(next["t"]) - 30.0:
		shot = 10 + _moments.find(next)
	elif next.is_empty() and not _moments.is_empty():
		shot = 90
	elif c > _fired + 16.0:
		shot = 1
	var fresh: bool = shot != _cut
	if fresh:
		_cut = shot
		_t = 0.0
	var e: Vector3 = _stage.engine.global_position
	var victim := Vector3.ZERO
	if not next.is_empty():
		victim = Vector3((next["p"] as Vector2).x, (next["p"] as Vector2).y, 0.0)
	match shot:
		0:
			_camera.shoot(
				e + Vector3(0.4 + _t * 0.5, 5.2, 0.0), 12.5, 24.0 - _t * 5.0, 5.0, 30.0, 0.3
			)
		1:
			var p: Vector3 = _stage.threat_point()
			if p == Vector3.INF:
				p = victim
			var k: float = clampf(_t * 0.5, 0.0, 1.0)
			_camera.shoot(
				p.lerp(victim, 0.25 * k) + Vector3(0.6, 0.0, 0.0),
				lerpf(6.5, 11.0, k),
				lerpf(-58.0, -34.0, k),
				lerpf(-9.0, -5.0, k),
				38.0,
				0.05
			)
		90:
			var b: Rect2 = _stage.castle.bounds
			_camera.shoot(
				Vector3(b.get_center().x, b.get_center().y * 0.8, 0.0),
				23.0 - _t * 1.2,
				16.0 - _t * 3.0,
				-4.0,
				26.0,
				0.3
			)
		_:
			_camera.shoot(
				victim + Vector3(0.0, 0.3 + _t * 0.2, 0.0),
				6.4 + _t * 0.7,
				20.0 - _t * 6.0,
				-3.0,
				30.0,
				0.2
			)
	if fresh:
		_camera.cut()


## Hand the stage back, caught up with the end of the siege.
func finish() -> void:
	_stage.engine.pose(0.0)
	_stage.engine.take_payload()
	_stage.advance(float(_stage.timeline.tick), 0.5)
