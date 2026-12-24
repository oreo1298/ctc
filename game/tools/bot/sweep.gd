# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Fires every sensible first shot at a fresh castle and prints what each one
## does, to see that the designed routes exist and how wide they are.
##   --castle=ID --ammo=boulder,keg --loads=1-5 --steps=16 --part=0/4
##   --after=boulder:3:0.61    fire this first, then sweep the second shot
##   --count=loose,melt        also count these events
##   --perf                    also say what a tick costs (run it alone)

var _after: PackedStringArray = []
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
		_after = str(opt["after"]).split(":")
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


func _shot(data: CastleData, ammo: String, load: int, along: float) -> void:
	var sim := Simulation.new()
	add_child(sim)
	sim.build(data)
	while sim.warming_up():
		await get_tree().physics_frame
	if not _after.is_empty():
		sim.order_fire(_after[0], _after[1].to_int(), _after[2].to_float())
		await _rest(sim, 260)
	var curve: SwingCurve = SwingCurve.make(sim.model, sim.model.load_scale(load))
	var phase: float = snappedf(lerpf(curve.band_start, curve.band_end, along), 0.0001)
	if sim.order_fire(ammo, load, phase):
		await _rest(sim, 90)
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
		print(
			(
				"[sweep] %s:%d:%.4f wrecked %.2f out [%s] styles %s code %s"
				% [
					ammo,
					load,
					phase,
					sim.wrecked(),
					", ".join(out),
					sim.score.styles,
					ReplayCode.encode(data.id, sim.journal)
				]
			)
		)
	remove_child(sim)
	sim.queue_free()


func _rest(sim: Simulation, how_long: int) -> void:
	var quiet: int = 0
	for i: int in 900:
		var from: int = Time.get_ticks_usec()
		await get_tree().physics_frame
		if _perf and i > 0:
			_tick_ms.append((Time.get_ticks_usec() - from) / 1000.0)
		quiet = quiet + 1 if not sim.shot_in_play() and sim.calm() else 0
		if quiet > how_long:
			return
