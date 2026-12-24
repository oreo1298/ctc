# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SiegeRecorder
extends RefCounted
## Runs a siege from a list of shots and hands back its timeline. Used by the
## film tool and the bot; replays use the same orders.


## Shots go off as soon as the one before is over. A shot may name the tick
## it is fired on ("t") and when its mid-air trick happens ("trick", ticks
## after release).
static func record(
	host: Node, data: CastleData, shots: Array[Dictionary], ticks: int
) -> Timeline:
	var sim := Simulation.new()
	host.add_child(sim)
	sim.build(data)
	var queue: Array[Dictionary] = shots.duplicate()
	var trick_at: int = -1
	while sim.tick < ticks:
		if not queue.is_empty() and sim.tick >= Simulation.WARMUP_TICKS and not sim.shot_in_play():
			var s: Dictionary = queue[0]
			if sim.tick >= int(s.get("t", 0)):
				queue.pop_front()
				if sim.order_fire(str(s["ammo"]), int(s["load"]), float(s["phase"])):
					trick_at = sim.tick + int(s["trick"]) if int(s.get("trick", -1)) >= 0 else -1
		if trick_at >= 0 and sim.tick >= trick_at:
			trick_at = -1
			sim.order_trick()
		await host.get_tree().physics_frame
	var line: Timeline = sim.timeline
	host.remove_child(sim)
	sim.queue_free()
	return line
