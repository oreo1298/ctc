# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Governor
extends RefCounted
## Decides how sharp the 3D picture may be, so that the frame rate holds: the
## picture gives way before the frame rate does. It only looks at numbers, so
## it can be tested without a graphics card (docs/DESIGN.md §6.4).

## Of the full resolution, along each side.
const STEPS: Array[float] = [1.0, 0.9, 0.8, 0.7, 0.6, 0.5]
## Frames looked at before anything is decided.
const WINDOW: int = 45
## Seconds of plenty before it tries a sharper picture.
const PATIENCE: float = 6.0

## Frames per second worth having.
var target: float = 60.0
var scale: float = 1.0
## Even the coarsest picture is too much: something else has to go.
var beaten: bool = false

var _frames: PackedFloat32Array = []
var _gpu: PackedFloat32Array = []
var _easy: float = 0.0
var _struggle: float = 0.0
## Tried and found too much; not tried again.
var _ceiling: float = 1.0
var _since_up: float = INF


## One frame took this long, and the graphics card this much of it. Returns
## whether the scale changed.
func feed(frame_ms: float, gpu_ms: float) -> bool:
	if gpu_ms <= 0.0:
		return false
	_frames.append(frame_ms)
	_gpu.append(gpu_ms)
	if _frames.size() < WINDOW:
		return false
	var frame: float = _middle(_frames)
	var gpu: float = _middle(_gpu)
	var passed: float = 0.0
	for f: float in _frames:
		passed += f / 1000.0
	_frames.clear()
	_gpu.clear()
	_since_up += passed
	var due: float = 1000.0 / target
	# Late, and because of the picture: a slow processor gains nothing from it.
	# Compared with what there is, not with the frame: whoever misses a refresh
	# by a hair waits for the whole of the next one.
	if frame > due * 1.08 and gpu > due * 0.85:
		_easy = 0.0
		return _down(gpu, due, passed)
	_struggle = 0.0
	_easy = _easy + passed if gpu < due * _room_needed() else 0.0
	if _easy >= PATIENCE and scale < _ceiling:
		_easy = 0.0
		_since_up = 0.0
		scale = STEPS[STEPS.find(scale) - 1]
		return true
	return false


## A new scene: the old numbers say nothing about it.
func forget() -> void:
	_frames.clear()
	_gpu.clear()
	_easy = 0.0
	_struggle = 0.0
	_ceiling = 1.0
	_since_up = INF


func _down(gpu: float, due: float, passed: float) -> bool:
	if _since_up < 12.0:
		_ceiling = STEPS[mini(STEPS.find(scale) + 1, STEPS.size() - 1)]
	if scale <= STEPS[-1]:
		_struggle += passed
		beaten = beaten or _struggle > 3.0
		return false
	# Most of the cost goes with the number of pixels.
	var want: float = scale * sqrt(due * 0.9 / gpu)
	var i: int = STEPS.find(scale) + 1
	while i < STEPS.size() - 1 and STEPS[i] > want:
		i += 1
	scale = STEPS[i]
	return true


## The next step up costs more; it has to fit, with some air.
func _room_needed() -> float:
	var i: int = STEPS.find(scale)
	if i <= 0:
		return 0.0
	return 0.85 * pow(scale / STEPS[i - 1], 2.0)


static func _middle(of: PackedFloat32Array) -> float:
	var s: PackedFloat32Array = of.duplicate()
	s.sort()
	return s[s.size() / 2]
