# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Fires every sensible first shot at a fresh castle and prints what each one
## does, to see that the designed routes exist and how wide they are.
##   --castle=ID --ammo=boulder,keg --loads=1-5 --steps=16 --part=0/4
##   --after=keg:3:0.61[@40]   fire this first, then sweep the second shot
##   --tricks                  also use the third tap, where the shot comes closest
##   --count=loose,melt        also count these events
##   --perf                    also say what a tick costs (run it alone)

var _after: Dictionary = {}
var _tricks: bool = false
## When the last shot came closest to somebody, in ticks after its release.
var _closest: int = -1
var _tick_ms: PackedFloat32Array = []
var _perf: bool = false
var _count: PackedStringArray = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var opt: Dictionary = {
		"castle": "", "ammo": "boulder", "loads": "1-5", "steps": "16", "part": "0/1"
	}
	for a: String in OS.get_cmdline_user_args():
		opt[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	_perf = opt.has("perf")
	if opt.has("count"):
		_count = str(opt["count"]).split(",")
	if opt.has("after"):
		_after = ShotText.parse(str(opt["after"]))
	_tricks = opt.has("tricks")
	var data := CastleData.load_file("res://data/castles/%s.json" % opt["castle"])
	var lo: int = str(opt["loads"]).get_slice("-", 0).to_int()
	var hi: int = str(opt["loads"]).get_slice("-", 1).to_int()
	var steps: int = str(opt["steps"]).to_int()
	var part: int = str(opt["part"]).get_slice("/", 0).to_int()
	var parts: int = str(opt["part"]).get_slice("/", 1).to_int()
	var n: int = 0
	for ammo: String in str(opt["ammo"]).split(","):
		for load: int in range(lo, hi + 1):
			for k: int in steps:
				n += 1
				if n % parts == part:
					await _shot(data, ammo, load, (k + 0.5) / steps)
					if (
						_tricks
						and _closest > 0
						and str(Data.ammo_def(ammo)["tap_action"]) != "none"
					):
						await _shot(data, ammo, load, (k + 0.5) / steps, _closest)
	if _perf:
		print(
			(
				"[sweep] %d ticks: median %.2f ms, 95 %% %.2f, 99 %% %.2f, worst %.2f"
				% [
					_tick_ms.size(),
					PerfProbe.percentile(_tick_ms, 0.5),
					PerfProbe.percentile(_tick_ms, 0.95),
					PerfProbe.percentile(_tick_ms, 0.99),
					PerfProbe.percentile(_tick_ms, 1.0)
				]
			)
		)
	get_tree().quit()


func _shot(data: CastleData, ammo: String, load: int, along: float, trick: int = -1) -> void:
	var sim := Simulation.new()
	add_child(sim)
	sim.build(data)
	while sim.warming_up():
		await get_tree().physics_frame
	if not _after.is_empty():
		sim.order_fire(_after["ammo"], int(_after["load"]), float(_after["phase"]))
		await _rest(sim, 260, int(_after.get("trick", -1)))
	var curve: SwingCurve = SwingCurve.make(sim.model, sim.model.load_scale(load))
	var phase: float = snappedf(lerpf(curve.band_start, curve.band_end, along), 0.0001)
	if sim.order_fire(ammo, load, phase):
		await _rest(sim, 90, trick)
		var out := PackedStringArray()
		for a: SimActor in sim.actors:
			if not a.hideouts.is_empty() and not a.is_out():
				out.append("%s in %s" % [a.actor_name, a.hideouts[a.hideout]["room"]])
		for a: SimActor in sim.actors:
			if a.is_out():
				out.append("%s: %s" % [a.actor_name, a.out_by])
		for what: String in _count:
			var n: int = 0
			for e: Dictionary in sim.timeline.events:
				n += int(e["k"] == StringName(what))
			out.append("%s %d" % [what, n])
		var goals: int = 0
		var down: int = 0
		for a: SimActor in sim.actors:
			goals += int(a.is_target)
			down += int(a.is_target and a.is_out())
		print(
			(
				"[sweep] %s:%d:%.4f%s down %d/%d wrecked %.2f out [%s] styles %s code %s"
				% [
					ammo,
					load,
					phase,
					"@%d" % trick if trick > 0 else "",
					down,
					goals,
					sim.wrecked(),
					", ".join(out),
					sim.score.styles,
					ReplayCode.encode(data.id, sim.journal)
				]
			)
		)
	remove_child(sim)
	sim.queue_free()


## Until everything lies still. `trick` ticks after the release comes the third tap.
func _rest(sim: Simulation, how_long: int, trick: int = -1) -> void:
	var quiet: int = 0
	var flown: int = 0
	var near: float = INF
	_closest = -1
	for i: int in 900:
		var s: SimShot = sim.lead_shot()
		if s != null:
			flown += 1
			if flown == trick:
				sim.order_trick()
			for a: SimActor in sim.actors if s.can_trick() else []:
				if a.is_target and not a.is_out() and a.position.distance_to(s.position) < near:
					near = a.position.distance_to(s.position)
					_closest = flown
		var from: int = Time.get_ticks_usec()
		await get_tree().physics_frame
		if _perf and i > 0:
			_tick_ms.append((Time.get_ticks_usec() - from) / 1000.0)
		quiet = quiet + 1 if not sim.shot_in_play() and sim.calm() else 0
		if quiet > how_long:
			return
