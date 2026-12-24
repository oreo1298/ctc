# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Plays a castle the way a person does and reports how it went
## (docs/DESIGN.md §7). It sees what a player sees: where the royals are,
## the predicted arc, and where its own last shot went. It does not know the
## solution, and its thumb is off by `--error` ms (20 by default).
##
##   scripts/human.sh CASTLE [--runs=24] [--error=20] [--seed=1] [--max=14]

const REACH_LIMIT: float = 71.0

var castle_id: String = "greenmantle-keep"
var runs: int = 24
var first: int = 0
var error_ms: float = 20.0
var most: int = 14
var verbose: bool = false
var only: PackedStringArray = PackedStringArray()

var _curves: Array[SwingCurve] = []


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var v: String = a.get_slice("=", 1)
		match a.get_slice("=", 0).trim_prefix("--"):
			"castle":
				castle_id = v
			"runs":
				runs = int(v)
			"first":
				first = int(v)
			"error":
				error_ms = v.to_float()
			"max":
				most = int(v)
			"ammo":
				only = v.split(",")
			"verbose":
				verbose = true
	_run.call_deferred()


func _run() -> void:
	var data: CastleData = CastleData.load_file("res://data/castles/%s.json" % castle_id)
	if not data.is_valid():
		print("[human] ", data.errors)
		get_tree().quit(1)
		return
	for r: int in range(first, first + runs):
		var out: Dictionary = await _play(data, r)
		print("[run] ", JSON.stringify(out))
	get_tree().quit()


func _play(data: CastleData, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 13
	var sim := Simulation.new()
	add_child(sim)
	sim.build(data)
	if _curves.is_empty():
		for k: int in sim.model.load_scales.size():
			_curves.append(SwingCurve.make(sim.model, sim.model.load_scale(k + 1)))
	while sim.warming_up():
		await get_tree().physics_frame
	var used: Dictionary = {}
	var misses: Dictionary = {}
	while not sim.won and sim.shots_fired < most:
		# Wait for the dust to settle and for anyone running to arrive.
		var patience: int = 0
		while patience < 150 and (not sim.calm() or _someone_moving(sim)):
			patience += 1
			await get_tree().physics_frame
		if sim.won:
			break
		var plan: Dictionary = _choose(sim, rng, misses)
		if plan.is_empty():
			break
		var curve: SwingCurve = _curves[int(plan["load"]) - 1]
		# The thumb: a normal error in the moment of release.
		var t: float = curve.time_at(float(plan["phase"])) + rng.randfn(0.0, error_ms / 1000.0)
		var phase: float = snappedf(curve.phase_at(t), 0.0001)
		if not sim.order_fire(str(plan["ammo"]), int(plan["load"]), phase):
			break
		var where: String = ""
		for a: SimActor in sim.actors:
			if a.actor_name == plan["who"]:
				where = "(%.1f, %.1f) hp %.0f" % [a.pos_m().x, a.pos_m().y, a.hp]
		used[plan["ammo"]] = int(used.get(plan["ammo"], 0)) + 1
		var before: int = sim.royals_left
		var trick: int = int(plan.get("trick", -1))
		await get_tree().physics_frame
		var ticks: int = 0
		while sim.shot_in_play() and ticks < 900:
			ticks += 1
			if ticks == trick:
				sim.order_trick()
			await get_tree().physics_frame
		if sim.royals_left == before:
			misses[plan["who"]] = int(misses.get(plan["who"], 0)) + 1
		else:
			misses.clear()
		if verbose:
			print(
				(
					"  shot %d %s:%d:%.4f at %s %s -> royals %d wrecked %.2f"
					% [
						sim.shots_fired,
						plan["ammo"],
						plan["load"],
						phase,
						plan["who"],
						where,
						sim.royals_left,
						sim.wrecked()
					]
				)
			)
	var result: Dictionary = {
		"seed": seed_value,
		"won": sim.won,
		"shots": sim.shots_fired,
		"wrecked": snappedf(sim.wrecked(), 0.01),
		"code": ReplayCode.encode(data.id, sim.journal),
		"ammo": used,
		"score": sim.score.points,
		"styles": sim.score.styles.map(func(s: StringName) -> String: return str(s)),
	}
	remove_child(sim)
	sim.queue_free()
	return result


func _someone_moving(sim: Simulation) -> bool:
	for a: SimActor in sim.actors:
		if (
			a.is_target
			and not a.is_out()
			and a.state in [SimActor.State.SHOUT, SimActor.State.DASH, SimActor.State.HIDDEN]
		):
			return true
	return false


## Look at the castle, pick somebody, pick an arc that seems to get there.
func _choose(sim: Simulation, rng: RandomNumberGenerator, misses: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_v: float = -INF
	var wind: float = sim.castle.wind * SimShot.WIND_ACCEL
	for a: SimActor in sim.actors:
		if not a.is_target or a.is_out():
			continue
		var bored: float = float(misses.get(a.actor_name, 0))
		# People aim at the body, near enough.
		var goal: Vector2 = a.pos_m() + Vector2(rng.randfn(0.0, 0.25), rng.randfn(0.0, 0.25))
		for ammo: String in sim.supply:
			if not sim.has_supply(ammo) or (not only.is_empty() and not ammo in only):
				continue
			var def: Dictionary = Data.ammo_def(ammo)
			for load: int in range(1, sim.model.load_scales.size() + 1):
				var scale: float = sim.model.load_scale(load) * float(def.get("speed_scale", 1.0))
				for f: Dictionary in AimSolver.phases_through(
					sim.model,
					sim.castle.trebuchet,
					scale,
					wind * float(def.get("wind_factor", 1.0)),
					goal
				):
					var phase: float = f["phase"]
					if not _curves[load - 1].in_band(phase):
						continue
					var v: float = _judge(sim, goal, phase, scale, def, ammo)
					v += rng.randfn(0.0, 0.55) - bored * 0.35 * rng.randf()
					if v > best_v:
						best_v = v
						best = {"ammo": ammo, "load": load, "phase": phase, "who": a.actor_name}
						if str(def.get("tap_action", "")) == "open":
							best["trick"] = -1
	return best


## How promising an arc looks: what is in the way, and how hard it lands.
func _judge(
	sim: Simulation, goal: Vector2, phase: float, scale: float, def: Dictionary, ammo: String
) -> float:
	var p: Vector2 = sim.launch_position(phase)
	var v: Vector2 = sim.model.launch_velocity(phase, scale)
	var blocked: float = 0.0
	var space: PhysicsDirectSpaceState2D = sim.world_2d.direct_space_state
	var seen: Dictionary = {}
	var pts: PackedVector2Array = AimSolver.arc(p, v, 0.0, -5.0, 9.0, 3)
	for i: int in pts.size() - 1:
		if pts[i].x > goal.x + 0.3 and v.x > 0.0:
			break
		var q := PhysicsRayQueryParameters2D.create(Units.to_px(pts[i]), Units.to_px(pts[i + 1]))
		q.collision_mask = SimBody.Layer.PARTS | SimBody.Layer.WORLD
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or seen.has(hit["collider"]):
			continue
		seen[hit["collider"]] = true
		var part := hit["collider"] as SimPart
		if part == null:
			if Units.to_m(hit["position"]).distance_to(goal) > 1.2:
				blocked += 4.0
			break
		blocked += (
			part.hp
			/ (520.0 * float((def.get("damage_vs", {}) as Dictionary).get(part.material_id, 1.0)))
		)
	var worth: float = -minf(blocked, 6.0)
	match ammo:
		"keg":
			worth += 1.0
		"firepot":
			worth += 0.4 if blocked < 2.0 else -0.4
		"iron", "chain":
			worth += 0.35
		"scatter":
			worth += 0.2 if blocked < 1.0 else -0.8
		"void":
			worth += 0.7
	return worth
