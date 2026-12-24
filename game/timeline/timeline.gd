# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Timeline
extends RefCounted
## What happened in a siege, tick by tick: the only thing the simulation and
## the presentation share (docs/DESIGN.md §6.1).
##
## The simulation writes it, the stage reads it. The stage cannot tell a live
## timeline from a recorded one, which is what makes replays exact.
##
## Units are metres, y up, radians counter-clockwise.

## Floats per moved entity in a frame: id, x, y, rotation.
const STRIDE: int = 4

## Newest complete tick (-1 = nothing yet).
var tick: int = -1
## Per tick: STRIDE floats for every entity that moved during it.
var frames: Array[PackedFloat32Array] = []
## In order. Every event has "t" (tick) and "k" (kind); see Simulation.
var events: Array[Dictionary] = []

var _open: PackedFloat32Array = PackedFloat32Array()


## `data` must not have a "t" or a "k" of its own: those are the event's.
func add_event(at_tick: int, kind: StringName, data: Dictionary = {}) -> void:
	assert(not data.has("t") and not data.has("k"), "an event's own words would be lost")
	data["t"] = at_tick
	data["k"] = kind
	events.append(data)


func add_move(id: int, x: float, y: float, rot: float) -> void:
	_open.append_array([float(id), x, y, rot])


func close_tick() -> void:
	frames.append(_open)
	_open = PackedFloat32Array()
	tick += 1


## Index of the first event at or after `at_tick`.
func event_index_at(at_tick: int) -> int:
	var lo: int = 0
	var hi: int = events.size()
	while lo < hi:
		var mid: int = (lo + hi) / 2
		if int(events[mid]["t"]) < at_tick:
			lo = mid + 1
		else:
			hi = mid
	return lo


## Tick of the last event of `kind` at or before `at_tick`, or -1.
func last_event_tick(kind: StringName, at_tick: int = 0x7fffffff) -> int:
	for i: int in range(events.size() - 1, -1, -1):
		var e: Dictionary = events[i]
		if e["k"] == kind and int(e["t"]) <= at_tick:
			return int(e["t"])
	return -1


func count(kind: StringName) -> int:
	var n: int = 0
	for e: Dictionary in events:
		if e["k"] == kind:
			n += 1
	return n
