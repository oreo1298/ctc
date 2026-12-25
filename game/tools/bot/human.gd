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

const HUNCH: float = 0.5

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
	var at_a_loss: int = 0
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
			# Out of reach. Some things come down again, some go away.
			at_a_loss += 1
			if at_a_loss > 12:
				break
			for i: int in 60:
				await get_tree().physics_frame
			continue
		at_a_loss = 0
		# In a storm, wait for the weather the plan was made for.
		var gust: float = float(plan.get("gust", 0.0))
		while not data.gusts.is_empty() and absf(data.gust_at(sim.tick + 1) - gust) > 0.06:
			await get_tree().physics_frame
		# At a clock, wait until it will just have struck.
		var there: float = float(plan.get("far", 0.0)) * Units.TICKS_PER_SECOND
		while _clock(sim) != null and not _clock(sim).shows(there + rng.randf_range(0.0, 40.0)):
			await get_tree().physics_frame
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


## Every other shot or so, somebody who has read the plaque tries the thing it
## is about: a rope, a chock, a stack of firewood (the castle's `tells`).
func _hunch(sim: Simulation, rng: RandomNumberGenerator) -> Dictionary:
	if sim.castle.tells.is_empty() or rng.randf() > HUNCH:
		return {}
	var tell: Dictionary = sim.castle.tells[rng.randi() % sim.castle.tells.size()]
	var goal: Vector2
	var thing: SimBody
	if tell.has("link"):
		var k: SimLink = sim.links[int(tell["link"])]
		if k.cut:
			return {}
		thing = k.b
		goal = Units.to_m(k.anchor_a().lerp(k.anchor_b(), rng.randf_range(0.2, 0.8)))
	else:
		var p: SimPart = sim.part_named(str(tell["part"]))
		if p == null or p.position.distance_to(p.home) > 60.0:
			return {}
		thing = p
		goal = p.pos_m()
	goal += Vector2(rng.randfn(0.0, 0.25), rng.randfn(0.0, 0.25))
	var best: Dictionary = {}
	var best_v: float = -INF
	for ammo: String in sim.supply:
		if not sim.has_supply(ammo) or (tell.has("ammo") and not ammo in tell["ammo"]):
			continue
		var def: Dictionary = Data.ammo_def(ammo)
		for load: int in range(1, sim.model.load_scales.size() + 1):
			var scale: float = sim.model.load_scale(load) * float(def.get("speed_scale", 1.0))
			var wind: float = SimShot.wind_accel_for(sim.castle.wind, def)
			for f: Dictionary in _ways(sim, thing, goal, scale, wind):
				if not _curves[load - 1].in_band(f["phase"]):
					continue
				var v: float = (
					_judge(sim, f["goal"], f["phase"], scale, def, ammo, wind)
					+ rng.randfn(0.0, 0.55)
				)
				if v > best_v:
					best_v = v
					best = {"ammo": ammo, "load": load, "phase": f["phase"], "who": "a hunch"}
					best["far"] = _seconds(sim, f["phase"], scale, f["goal"])
	return best


## Look at the castle, pick somebody, pick an arc that seems to get there.
func _choose(sim: Simulation, rng: RandomNumberGenerator, misses: Dictionary) -> Dictionary:
	var hunch: Dictionary = _hunch(sim, rng)
	if not hunch.is_empty():
		return hunch
	var best: Dictionary = {}
	var best_v: float = -INF
	var weather: Array[float] = [0.0]
	if not sim.castle.gusts.is_empty():
		weather.append(1.0)
	var goals: Dictionary[SimBody, Vector2] = {}
	for a: SimActor in sim.actors:
		if a.is_target and not a.is_out():
			# People aim at the body, near enough.
			goals[a as SimBody] = a.pos_m() + Vector2(rng.randfn(0.0, 0.25), rng.randfn(0.0, 0.25))
			if _clock(sim) != null:
				goals[a as SimBody] += _clock(sim).to_the_front(a)
	if sim.marsh != null:
		# From where they stand, a well-painted aunt is an aunt.
		for p: SimPart in sim.marsh.plausible():
			goals[p as SimBody] = p.pos_m() + Vector2(rng.randfn(0.0, 0.25), rng.randfn(0.0, 0.25))
	for ammo: String in sim.supply:
		if not sim.has_supply(ammo) or (not only.is_empty() and not ammo in only):
			continue
		var def: Dictionary = Data.ammo_def(ammo)
		for load: int in range(1, sim.model.load_scales.size() + 1):
			var scale: float = sim.model.load_scale(load) * float(def.get("speed_scale", 1.0))
			for gust: float in weather:
				var mps: float = sim.castle.wind + gust * float(sim.castle.gusts.get("speed", 0.0))
				var wind: float = SimShot.wind_accel_for(mps, def)
				var plans: Array[Dictionary] = _banks(sim, goals, load, scale, def)
				for a: SimBody in goals:
					for f: Dictionary in _ways(sim, a, goals[a], scale, wind):
						if _curves[load - 1].in_band(f["phase"]):
							var v: float = _judge(
								sim, f["goal"], f["phase"], scale, def, ammo, wind
							)
							var plan: Dictionary = {"phase": f["phase"], "who": _called(a), "v": v}
							plan["far"] = _seconds(sim, f["phase"], scale, f["goal"])
							plans.append(plan)
				for p: Dictionary in plans:
					var bored: float = float(misses.get(p["who"], 0))
					var v: float = (
						float(p["v"]) + rng.randfn(0.0, 0.55) - bored * 0.35 * rng.randf()
					)
					if v > best_v:
						best_v = v
						best = {
							"ammo": ammo,
							"load": load,
							"phase": p["phase"],
							"who": p["who"],
							"gust": gust,
							"far": p.get("far", 0.0)
						}
	return best


## Releases that end at a goal; for one that is under way, at where it will
## have got to by then.
func _ways(
	sim: Simulation, who: SimBody, goal: Vector2, scale: float, wind: float
) -> Array[Dictionary]:
	var out: Array[Dictionary] = AimSolver.phases_through(
		sim.model, sim.castle.trebuchet, scale, wind, goal
	)
	var deck: Carrier = sim.marsh.deck_under(who) if sim.marsh != null else null
	var under_way: bool = deck != null and deck.kind == "sail"
	for i: int in out.size():
		out[i]["goal"] = goal
		if not under_way:
			continue
		var aim: Vector2 = goal
		for again: int in 3:
			var from: Vector2 = sim.launch_position(out[i]["phase"])
			var vx: float = sim.model.launch_velocity(out[i]["phase"], scale).x
			aim = goal + deck.ahead((aim.x - from.x) / maxf(vx, 1.0) * Units.TICKS_PER_SECOND)
			var best: float = INF
			var kept: float = out[i]["phase"]
			for f: Dictionary in AimSolver.phases_through(
				sim.model, sim.castle.trebuchet, scale, wind, aim
			):
				if absf(float(f["phase"]) - float(out[i]["phase"])) < best:
					best = absf(float(f["phase"]) - float(out[i]["phase"]))
					kept = f["phase"]
			out[i]["phase"] = kept
		out[i]["goal"] = aim
	return out


func _called(b: SimBody) -> String:
	return (b as SimActor).actor_name if b is SimActor else "a board"


func _clock(sim: Simulation) -> CuckooClock:
	return sim.heights.clock if sim.heights != null else null


## Seconds until it gets there.
func _seconds(sim: Simulation, phase: float, scale: float, goal: Vector2) -> float:
	var vx: float = maxf(sim.model.launch_velocity(phase, scale).x, 1.0)
	return (goal.x - sim.launch_position(phase).x) / vx


## Off an awning and up again: which of a handful of arcs ends near somebody.
func _banks(
	sim: Simulation, goals: Dictionary[SimBody, Vector2], load: int, scale: float, def: Dictionary
) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _has_awnings(sim) or str(def.get("material", "")) == "iron" or def["shape"] == "flask":
		return out
	var space: PhysicsDirectSpaceState2D = sim.world_2d.direct_space_state
	for i: int in range(40, 86):
		var phase: float = i / 100.0
		if not _curves[load - 1].in_band(phase):
			continue
		var p: Vector2 = Units.to_px(sim.launch_position(phase))
		var v: Vector2 = Units.to_px(sim.model.launch_velocity(phase, scale))
		var bounced: bool = false
		var near: float = INF
		var who: String = ""
		for step: int in 200:
			var next: Vector2 = p + v / 30.0
			v.y += 980.0 / 30.0
			if bounced:
				for a: SimBody in goals:
					var d: float = (
						Geometry2D
						. get_closest_point_to_segment(a.position, p, next)
						. distance_to(a.position)
					)
					if d < near:
						near = d
						who = _called(a)
			var q := PhysicsRayQueryParameters2D.create(p, next)
			q.collision_mask = SimBody.Layer.PARTS | SimBody.Layer.WORLD
			var hit: Dictionary = space.intersect_ray(q)
			if hit.is_empty():
				p = next
				continue
			var part := hit["collider"] as SimPart
			if part == null or not part.springy():
				break
			bounced = true
			var n: Vector2 = hit["normal"]
			v -= n * v.dot(n) * (1.0 + float(part.spec["spring"]))
			p = (hit["position"] as Vector2) + n * 8.0
		if near < 90.0:
			out.append({"phase": phase, "who": who, "v": 0.25 - near / 90.0})
	return out


func _has_awnings(sim: Simulation) -> bool:
	for id: int in sim.bodies:
		var p := sim.bodies[id] as SimPart
		if p != null and p.springy():
			return true
	return false


## How promising an arc looks: what is in the way, and how hard it lands.
func _judge(
	sim: Simulation,
	goal: Vector2,
	phase: float,
	scale: float,
	def: Dictionary,
	ammo: String,
	wind: float
) -> float:
	var p: Vector2 = sim.launch_position(phase)
	var v: Vector2 = sim.model.launch_velocity(phase, scale)
	var blocked: float = 0.0
	var space: PhysicsDirectSpaceState2D = sim.world_2d.direct_space_state
	var seen: Dictionary = {}
	var pts: PackedVector2Array = AimSolver.arc(p, v, wind, -5.0, 9.0, 3)
	for i: int in pts.size() - 1:
		if pts[i].x > goal.x + 0.3 and wind >= 0.0 or pts[i].distance_to(goal) < 0.5:
			break
		var q := PhysicsRayQueryParameters2D.create(Units.to_px(pts[i]), Units.to_px(pts[i + 1]))
		q.collision_mask = SimBody.Layer.PARTS | SimBody.Layer.WORLD
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty() or seen.has(hit["collider"]):
			continue
		seen[hit["collider"]] = true
		var part := hit["collider"] as SimPart
		if part != null and part.springy() and str(def.get("material", "")) != "iron":
			blocked += 5.0
			break
		if part != null and (part.freeze and part.held.is_empty()):
			blocked += 6.0
			break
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
