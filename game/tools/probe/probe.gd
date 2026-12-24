# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Runs a castle headless and prints what happens. For castle builders:
##   scripts/probe.sh greenmantle-keep [--shots=boulder:3:0.55,keg:4:0.6@1.1]
##                    [--aim=x,y] [--ticks=900] [--dump=/path/frames.json]
##                    [--follow=sledge,roof] where these are, four times a second

var sim: Simulation
var ticks: int = 600
var shots: Array[Dictionary] = []
var dump: String = ""
var quiet: Array[String] = ["hit", "worn", "part", "gone", "link", "cast"]
var aim: Vector2 = Vector2.INF
var follow: PackedStringArray = []
var _seen: int = 0
var _t0: int = 0
var _trick_at: int = -1


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		var v: String = kv[1] if kv.size() > 1 else ""
		match kv[0]:
			"castle":
				_start(v)
			"ticks":
				ticks = v.to_int()
			"dump":
				dump = v
			"aim":
				aim = Vector2(v.get_slice(",", 0).to_float(), v.get_slice(",", 1).to_float())
			"follow":
				follow = v.split(",", false)
			"loud":
				quiet.clear()
			"shots":
				for s: String in v.split(",", false):
					shots.append(ShotText.parse(s))


func _start(id: String) -> void:
	var c := CastleData.load_file("res://data/castles/%s.json" % id)
	if not c.is_valid():
		printerr("\n".join(c.errors))
		get_tree().quit(1)
		return
	sim = Simulation.new()
	add_child(sim)
	sim.build(c)
	_t0 = Time.get_ticks_msec()


func _physics_process(_delta: float) -> void:
	if sim == null:
		return
	while _seen < sim.timeline.events.size():
		var e: Dictionary = sim.timeline.events[_seen]
		_seen += 1
		if not str(e["k"]) in quiet:
			print(e)
	if not follow.is_empty() and sim.tick % 15 == 0:
		_print_places()
	if sim.tick == Simulation.WARMUP_TICKS and aim != Vector2.INF:
		_print_aims()
	if (
		not shots.is_empty()
		and sim.tick > Simulation.WARMUP_TICKS
		and not sim.shot_in_play()
		and sim.calm()
	):
		var s: Dictionary = shots.pop_front()
		sim.order_fire(s["ammo"], s["load"], s["phase"])
		_trick_at = sim.tick + int(s["trick"]) if int(s["trick"]) >= 0 else -1
	if sim.tick == _trick_at:
		sim.order_trick()
	if sim.tick >= ticks:
		_finish()


func _print_places() -> void:
	var line: String = "follow %d" % sim.tick
	for n: String in follow:
		var p: SimPart = sim.part_named(n)
		if p == null:
			line += "  %s gone" % n
			continue
		var v: float = p.linear_velocity.length() / Units.PX_PER_M
		line += (
			"  %s %.1f,%.1f at %.1f m/s %.2f rad" % [n, p.pos_m().x, p.pos_m().y, v, -p.rotation]
		)
	print(line)


func _print_aims() -> void:
	for ammo: String in sim.castle.supply:
		var def: Dictionary = Data.ammo_def(ammo)
		var line: String = ""
		for stones: int in range(1, 6):
			for a: Dictionary in AimSolver.phases_through(
				sim.model,
				sim.castle.trebuchet,
				sim.model.load_scale(stones) * float(def.get("speed_scale", 1.0)),
				SimShot.wind_accel_for(sim.castle.wind, def),
				aim
			):
				line += " %s:%d:%.4f(%.0f)" % [ammo, stones, a["phase"], a["angle"]]
		print("aim", line)


func _finish() -> void:
	for id: int in sim.bodies:
		var b: SimBody = sim.bodies[id]
		if not b.freeze and not b.sleeping and b.linear_velocity.length() > 18.0:
			print(
				(
					"restless: %s %d at %s, %.2f m/s"
					% [b.blame(), id, b.pos_m(), b.linear_velocity.length() / 100.0]
				)
			)
	var moved: int = 0
	var worst: float = 0.0
	for id: int in sim.bodies:
		var p := sim.bodies[id] as SimPart
		if p != null and p.generation == 0:
			var d: float = p.position.distance_to(p.home) / Units.PX_PER_M
			worst = maxf(worst, d)
			if d > 0.05:
				moved += 1
				if d > 0.12:
					print(
						(
							"moved %.2f m: %s at %s"
							% [d, p.spec.get("id", p.spec.get("style")), p.spec["pos"]]
						)
					)
	print(
		(
			(
				"[probe] ticks=%d bodies=%d broken=%d moved=%d worst=%.2f calm=%s royals=%d "
				+ "wrecked=%.2f score=%d hash=%s ms/tick=%.2f"
			)
			% [
				sim.tick,
				sim.bodies.size(),
				sim.timeline.count(&"broken"),
				moved,
				worst,
				sim.calm(),
				sim.royals_left,
				sim.wrecked(),
				sim.score.points,
				sim.state_hash(),
				float(Time.get_ticks_msec() - _t0) / sim.tick
			]
		)
	)
	if not dump.is_empty():
		_write_dump()
	get_tree().quit(0)


func _write_dump() -> void:
	var out: Array[Dictionary] = []
	for id: int in sim.bodies:
		var b: SimBody = sim.bodies[id]
		var poly: Array = []
		if b is SimPart:
			for q: Vector2 in b.transform * ShapeGeometry.polygon_for((b as SimPart).spec):
				poly.append([q.x / 100.0, -q.y / 100.0])
		else:
			var cs := b.get_child(0) as CollisionShape2D
			if cs.shape is ConvexPolygonShape2D:
				for q: Vector2 in b.transform * (cs.shape as ConvexPolygonShape2D).points:
					poly.append([q.x / 100.0, -q.y / 100.0])
		var kind: String = (b as SimPart).material_id if b is SimPart else "actor"
		out.append({"m": kind, "p": poly})
	var f := FileAccess.open(dump, FileAccess.WRITE)
	f.store_string(JSON.stringify({"bodies": out}))
