# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimBody
extends RigidBody2D
## Anything with an id that moves in a Simulation. Draws nothing.

enum Layer { WORLD = 1, PARTS = 2, ACTORS = 4, SHOTS = 8, LOOSE = 16, ALOOF = 32 }

var eid: int = -1
var sim: Simulation = null
## Velocity (px/s) at the start of the current step; what neighbours read to
## judge how hard two things were closing before the solver changed both.
var pre_velocity: Vector2 = Vector2.ZERO
var gone: bool = false
## What whatever it stands on is doing, px/s: a boat's way, a raft's roll.
var carry: Vector2 = Vector2.ZERO
## Transform last written to the timeline.
var _sent: Vector3 = Vector3(INF, INF, INF)


## One tick of game rules, called by the simulation in id order.
func tick_rules() -> void:
	pre_velocity = linear_velocity


## What a victim's epitaph calls this ("bell", "stone", "boulder"...).
func blame() -> StringName:
	return &"thing"


func write_move(tl: Timeline) -> void:
	var p: Vector2 = position
	var now := Vector3(p.x, p.y, rotation)
	if now.is_equal_approx(_sent):
		return
	_sent = now
	tl.add_move(eid, p.x / Units.PX_PER_M, -p.y / Units.PX_PER_M, -rotation)


## Radius (m) of something that rolls; 0 for everything else.
func ball_radius() -> float:
	return 0.0


## Half its width on the ground.
func girth_px() -> float:
	return 0.0


## Gets bigger by `dr` metres. Only what rolls does.
func swell(_dr: float) -> void:
	pass


func pos_m() -> Vector2:
	return Units.to_m(position)


static func smooth_material(grip: float, spring: float) -> PhysicsMaterial:
	var pm := PhysicsMaterial.new()
	pm.friction = grip
	pm.bounce = spring
	return pm
