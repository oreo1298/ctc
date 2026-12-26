# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Plays the same recorded siege on every quality tier as fast as the machine
## can draw it, and writes down how long the frames took (scripts/benchmark.sh).
##   --tiers=high,medium,low   which to run
##   --size=3840x2160          3D resolution for all of them, instead of SIZES
##   --seconds=N               stop each run early (for trying the tool out)
##   --still=700+70            ms to wait and frames to measure for each of --knobs
##   --out=FILE                where the report goes
##   --inside                  what the graphics card does in a frame, instead of
##                             how long it takes; needs Godot's --gpu-profile and
##                             adds to the report that is there
##   --knobs[=TEXT]            what each ingredient of the picture costs, at a quiet
##                             moment and at the heaviest; adds to the report too

const CODE: String = "SR1.greenmantle-keep.91keg5_5332-439fir3_6387-193iro3_6223.f77d02"
## Goals from docs/DESIGN.md §6.4: tier -> [frames per second, where].
const GOALS: Dictionary = {
	"high": [120.0, "4K on an RTX 4090"],
	"low": [60.0, "1080p on integrated graphics or an M1"],
}
## What each tier is drawn at, whatever the size of the screen.
const SIZES: Dictionary[String, Vector2i] = {
	"high": Vector2i(3840, 2160), "medium": Vector2i(2560, 1440), "low": Vector2i(1920, 1080)
}
## Fewer frames than this say nothing about a siege of twenty seconds.
const ENOUGH: int = 200
const WHOLE: String = "whole"
const WOBBLE: String = "wobble"
const PARTS: Dictionary[String, Array] = {
	"aiming": [Siege.Phase.READY, Siege.Phase.SWING],
	"in the air, and falling": [Siege.Phase.FLIGHT],
	"the win, slowly": [Siege.Phase.WON],
	"replay": [Siege.Phase.REPLAY],
}

var _tiers: PackedStringArray = ["high", "medium", "low"]
var _want: Vector2i = Vector2i.ZERO
var _limit: float = INF
var _out: String = "user://benchmark.md"
var _frames: PackedFloat32Array = []
var _gpu: PackedFloat32Array = []
var _cpu: PackedFloat32Array = []
## Which part of the siege each frame belongs to.
var _when: PackedInt32Array = []
## The longest wait behind a shut curtain, where nobody sees it.
var _hidden: float = 0.0
var _siege_now: Siege
var _inside: bool = false
var _knobs: bool = false
## Where the replay was heaviest, in ticks, and how heavy.
var _worst_at: float = -1.0
var _worst: float = 0.0
## Steps of drawing -> ms, one for every frame.
var _steps: Array[Dictionary] = []
var _steps_of: int = -1
var _measuring: bool = false
## Tells whoever watches that this is not stuck.
var _sign: Label
var _round: int = 0
var _still := Vector2i(700, 70)
## Only the ingredients with this in their name.
var _only: String = ""
var _last: int = 0
var _failed: bool = false


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var v: String = a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--tiers":
				_tiers = v.split(",", false)
			"--size":
				_want = Vector2i(int(v.get_slice("x", 0)), int(v.get_slice("x", 1)))
			"--still":
				_still = Vector2i(int(v.get_slice("+", 0)), int(v.get_slice("+", 1)))
			"--seconds":
				_limit = v.to_float()
			"--out":
				_out = v
			"--inside":
				_inside = true
			"--knobs":
				_knobs = true
				_only = v if a.contains("=") else ""
	process_priority = 1000
	process_mode = Node.PROCESS_MODE_ALWAYS
	var top := CanvasLayer.new()
	top.layer = 120
	_sign = Label.new()
	_sign.position = Vector2(16, 12)
	_sign.add_theme_color_override("font_outline_color", Color.BLACK)
	_sign.add_theme_constant_override("outline_size", 8)
	top.add_child(_sign)
	add_child(top)
	# Every machine draws the same number of pixels here.
	Game.sharpness.idle = true
	Game.sharpness.refresh()
	_stay.call_deferred()


## The game replaces the current scene, so this must not be it any more.
func _stay() -> void:
	get_tree().current_scene = null
	_run()


func _run() -> void:
	var root: Window = get_tree().root
	if _inside:
		await _look_inside()
		return
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	if _knobs:
		await _turn_knobs()
		return
	var rows := PackedStringArray()
	var parts := PackedStringArray()
	var verdicts := PackedStringArray()
	for tier: String in _tiers:
		Game.cli["quality"] = tier
		# Once to meet every shader for the first time, once to measure.
		var first: Dictionary = await _siege(tier, "first visit")
		var r: Dictionary = await _siege(tier, "measured")
		rows.append(
			(
				"| %s | %d×%d | %d | %.0f | %.0f | %.1f | %.1f | %.1f | %.1f | %.1f | %.0f |"
				% [
					tier,
					r["size"].x,
					r["size"].y,
					r["frames"],
					r["fps"],
					r["low"],
					r["p50"],
					r["p99"],
					r["max"],
					r["gpu"],
					r["cpu"],
					first["max"]
				]
			)
		)
		parts.append_array(_by_part(tier))
		if not is_sound(r):
			_failed = true
		if GOALS.has(tier) or not is_sound(r):
			verdicts.append("* " + verdict(tier, r, _strong()))
		if is_capped(r["p50"], DisplayServer.screen_get_refresh_rate()):
			verdicts.append(
				"* %s tier: that is the pace of the screen. Something waits for it." % tier
			)
	_write(rows, verdicts, parts)
	get_tree().quit(1 if _failed else 0)


## Which part of the siege is the slow one?
func _by_part(tier: String) -> PackedStringArray:
	var out := PackedStringArray()
	for part: String in PARTS:
		var ms := PackedFloat32Array()
		var gpu := PackedFloat32Array()
		for i: int in _frames.size():
			if _when[i] in PARTS[part]:
				ms.append(_frames[i])
				gpu.append(_gpu[i])
		if ms.is_empty():
			continue
		(
			out
			. append(
				(
					"| %s | %s | %d | %.1f | %.1f | %.1f | %.1f | %.1f |"
					% [
						tier,
						part,
						ms.size(),
						PerfProbe.percentile(ms, 0.5),
						PerfProbe.percentile(ms, 0.99),
						PerfProbe.percentile(ms, 1.0),
						PerfProbe.percentile(gpu, 0.5),
						PerfProbe.percentile(gpu, 0.99),
					]
				)
			)
		)
	return out


## One siege on the first tier, with a clock on every step of drawing.
func _look_inside() -> void:
	Game.cli["quality"] = _tiers[0]
	await _siege(_tiers[0], "inside")
	_append(step_table(_tiers[0], _steps))
	get_tree().quit(1 if _steps.is_empty() else 0)


## Two pictures that stand still: the first aim, and the heaviest of the replay.
func _turn_knobs() -> void:
	Game.cli["quality"] = _tiers[0]
	await _siege(_tiers[0], "looking for the heaviest moment")
	var quiet: Dictionary = {}
	var heavy: Dictionary = {}
	var ask := func(s: Siege) -> void:
		if quiet.is_empty() and s.phase == Siege.Phase.READY:
			await _cost_of_each(s, quiet)
		elif heavy.is_empty() and s.phase == Siege.Phase.REPLAY and s.stage.cursor >= _worst_at:
			if not s.hud.is_shut():
				await _cost_of_each(s, heavy)
	await _siege(_tiers[0], "one thing at a time", ask)
	var text: String = knob_table(_tiers[0], quiet, heavy)
	_append(text)
	get_tree().quit(1 if text.contains("Nothing measured") else 0)


## The whole picture is measured again before every change, because a graphics
## card warms up and changes its pace. `into`: change -> ms saved.
func _cost_of_each(s: Siege, into: Dictionary) -> void:
	get_tree().paused = true
	_sign.text = "Benchmark: the picture stands still for about a minute. It goes on by itself."
	var knobs := BenchmarkKnobs.new(s.stage, get_tree().root)
	var whole := PackedFloat32Array([await _still_frame()])
	for what: String in BenchmarkKnobs.NAMES:
		if not _only.is_empty() and not what.contains(_only):
			continue
		knobs.turn(what)
		var without: float = await _still_frame()
		knobs.turn_back()
		whole.append(await _still_frame())
		into[what] = (whole[-2] + whole[-1]) * 0.5 - without
	into[WHOLE] = PerfProbe.percentile(whole, 0.5)
	into[WOBBLE] = PerfProbe.percentile(whole, 0.9) - PerfProbe.percentile(whole, 0.1)
	get_tree().paused = false


## Waits until nothing changes any more, and then looks.
func _still_frame() -> float:
	var from: int = Time.get_ticks_msec()
	var waited: int = 0
	while waited < 5 or Time.get_ticks_msec() - from < _still.x:
		await get_tree().process_frame
		waited += 1
	var ms := PackedFloat32Array()
	for i: int in _still.y:
		await get_tree().process_frame
		ms.append(
			RenderingServer.viewport_get_measured_render_time_gpu(
				get_tree().root.get_viewport_rid()
			)
		)
	return PerfProbe.percentile(ms, 0.5)


static func knob_table(tier: String, quiet: Dictionary, heavy: Dictionary) -> String:
	var t: String = "## What each ingredient costs (%s)\n\n" % tier
	if float(quiet.get(WHOLE, 0.0)) <= 0.0 or float(heavy.get(WHOLE, 0.0)) <= 0.0:
		return t + "**Nothing measured.**\n"
	t += (
		"The whole picture takes the graphics card %.2f ms while aiming and %.2f ms at the\n"
		% [quiet[WHOLE], heavy[WHOLE]]
	)
	t += (
		"heaviest moment. Differences under %.2f and %.2f ms mean nothing.\n\n"
		% [quiet[WOBBLE], heavy[WOBBLE]]
	)
	t += "| Changed | saves while aiming (ms) | saves at the heaviest (ms) |\n|---|---|---|\n"
	for what: String in heavy:
		if what in BenchmarkKnobs.NAMES:
			t += "| %s | %.2f | %.2f |\n" % [what, float(quiet.get(what, 0.0)), heavy[what]]
	return t


func _append(text: String) -> void:
	print("\n" + text)
	var f := FileAccess.open(_out, FileAccess.READ_WRITE)
	if f == null:
		f = FileAccess.open(_out, FileAccess.WRITE)
	if f != null:
		f.seek_end()
		f.store_string("\n" + text)


## A quiet frame beside the heaviest hundredth, step by step.
static func step_table(tier: String, steps: Array[Dictionary]) -> String:
	var t: String = "## What the graphics card does (%s)\n\n" % tier
	if steps.is_empty():
		return t + "**Nothing measured.**\n"
	var by_cost: Array[Dictionary] = steps.duplicate()
	by_cost.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool: return float(a[&"all"]) < float(b[&"all"])
	)
	var n: int = by_cost.size()
	var some: int = maxi(1, n / 100)
	var where: Dictionary[String, int] = {}
	for d: Dictionary in by_cost.slice(n - some):
		for part: String in PARTS:
			if int(d.get(&"phase", -1)) in PARTS[part]:
				where[part] = where.get(part, 0) + 1
	var quiet: Dictionary = _mean(by_cost.slice(maxi(0, n / 2 - some), n / 2 + some))
	var heavy: Dictionary = _mean(by_cost.slice(n - some))
	var names: Array = heavy.keys()
	names.sort_custom(
		func(a: StringName, b: StringName) -> bool: return float(heavy[a]) > float(heavy[b])
	)
	t += "| Step | typical frame (ms) | heaviest 1 % (ms) |\n|---|---|---|\n"
	for what: StringName in names:
		if what == &"phase":
			continue
		if float(heavy[what]) >= 0.05 or float(quiet.get(what, 0.0)) >= 0.05:
			t += "| %s | %.2f | %.2f |\n" % [what, float(quiet.get(what, 0.0)), heavy[what]]
	var said := PackedStringArray()
	for part: String in where:
		said.append("%s (%d frames)" % [part, where[part]])
	return t + "\nThe heaviest are in: %s\n" % ", ".join(said)


static func _mean(of: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for d: Dictionary in of:
		for what: StringName in d:
			out[what] = float(out.get(what, 0.0)) + float(d[what]) / of.size()
	return out


func _read_steps() -> void:
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd == null or rd.get_captured_timestamps_frame() == _steps_of:
		return
	_steps_of = rd.get_captured_timestamps_frame()
	var n: int = rd.get_captured_timestamps_count()
	var d: Dictionary = {}
	for i: int in n - 1:
		var ms: float = (
			(rd.get_captured_timestamp_gpu_time(i + 1) - rd.get_captured_timestamp_gpu_time(i))
			/ 1e6
		)
		var what := StringName(rd.get_captured_timestamp_name(i).lstrip("<> "))
		d[what] = float(d.get(what, 0.0)) + ms
	if n > 1:
		d[&"all"] = (
			(rd.get_captured_timestamp_gpu_time(n - 1) - rd.get_captured_timestamp_gpu_time(0))
			/ 1e6
		)
		d[&"phase"] = _siege_now.phase if is_instance_valid(_siege_now) else -1
		_steps.append(d)


## A graphics card of its own says nothing about machines without one.
static func _strong() -> bool:
	return RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU


## Whether the siege was played to its end and seen.
static func is_sound(r: Dictionary) -> bool:
	return bool(r["whole"]) and int(r["frames"]) >= ENOUGH


static func is_capped(typical_ms: float, hertz: float) -> bool:
	return hertz > 0.0 and absf(typical_ms * hertz / 1000.0 - 1.0) < 0.02


## What may be said about a goal, and nothing more than that.
static func verdict(tier: String, r: Dictionary, strong: bool) -> String:
	if not is_sound(r):
		return (
			"%s tier: **nothing measured** (%d frames%s)"
			% [tier, r["frames"], "" if bool(r["whole"]) else ", and not to the end"]
		)
	var goal: float = GOALS[tier][0]
	var said: String = "%s tier, goal %.0f fps (%s): " % [tier, goal, GOALS[tier][1]]
	if (r["size"] as Vector2i).y < SIZES[tier].y:
		return said + "**cannot be said**, it was drawn smaller than that"
	var quick: bool = float(r["p99"]) <= 1000.0 / goal
	if tier == "low" and strong and quick:
		return said + "met here, but this machine is far stronger, so it is **still open**"
	return (
		said
		+ (
			"**met**, 99 % of frames in time"
			if quick
			else "**not met** by the slowest 1 % of frames"
		)
	)


func _siege(tier: String, what: String, each_frame: Callable = Callable()) -> Dictionary:
	var root: Window = get_tree().root
	_round += 1
	_sign.text = (
		"Benchmark (%s), round %d of %d. It ends by itself."
		% [tier, _round, 1 if _inside else 2 if _knobs else _tiers.size() * 2]
	)
	# The last one stays on the screen until the picture has faded, with its
	# siege already over. It is not the one to watch.
	var last: int = get_tree().current_scene.get_instance_id() if get_tree().current_scene else 0
	Game.watch_replay(ReplayCode.decode(CODE))
	var siege: Siege = null
	while siege == null or siege.stage == null or siege.phase == Siege.Phase.ARRIVE:
		await get_tree().process_frame
		var now: Node = get_tree().current_scene
		siege = now as Siege if now != null and now.get_instance_id() != last else null
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	root.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var want: Vector2i = _want if _want.y > 0 else SIZES[tier]
	root.scaling_3d_scale = clampf(float(want.y) / float(root.size.y), 0.25, 2.0)
	_frames.clear()
	_gpu.clear()
	_cpu.clear()
	_when.clear()
	_steps.clear()
	_hidden = 0.0
	_siege_now = siege
	_last = 0
	_measuring = true
	var started: int = Time.get_ticks_msec()
	while is_instance_valid(siege) and siege.phase != Siege.Phase.RESULT:
		await get_tree().process_frame
		if each_frame.is_valid():
			await each_frame.call(siege)
		if (Time.get_ticks_msec() - started) / 1000.0 > _limit:
			break
	_measuring = false
	_siege_now = null
	var total: float = 0.0
	for f: float in _frames:
		total += f
	var out: Dictionary = {
		"frames": _frames.size(),
		"whole": is_instance_valid(siege) and siege.phase == Siege.Phase.RESULT,
		"size": Vector2i((Vector2(root.size) * root.scaling_3d_scale).round()),
		"fps": 1000.0 * _frames.size() / maxf(total, 0.001),
		"low": 1000.0 / maxf(PerfProbe.percentile(_frames, 0.99), 0.001),
		"p50": PerfProbe.percentile(_frames, 0.5),
		"p99": PerfProbe.percentile(_frames, 0.99),
		"max": PerfProbe.percentile(_frames, 1.0),
		"gpu": PerfProbe.percentile(_gpu, 0.5),
		"cpu": PerfProbe.percentile(_cpu, 0.5),
	}
	print(
		(
			"[benchmark] %s, %s: %d frames, %.0f fps, slowest 1%% %.1f ms, worst %.1f ms"
			% [tier, what, _frames.size(), out["fps"], out["p99"], out["max"]]
		)
	)
	return out


func _process(_delta: float) -> void:
	if not _measuring:
		return
	var now: int = Time.get_ticks_usec()
	if _inside:
		_read_steps()
	var ms: float = (now - _last) / 1000.0
	if _last > 0 and is_instance_valid(_siege_now) and _siege_now.hud.is_shut():
		_hidden = maxf(_hidden, ms)
	elif _last > 0:
		_frames.append(ms)
		_when.append(_siege_now.phase if is_instance_valid(_siege_now) else -1)
		var rid: RID = get_tree().root.get_viewport_rid()
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		if _when[-1] == Siege.Phase.REPLAY and _gpu[-1] > _worst:
			_worst = _gpu[-1]
			_worst_at = _siege_now.stage.cursor
		_cpu.append(
			(
				RenderingServer.viewport_get_measured_render_time_cpu(rid)
				+ RenderingServer.get_frame_setup_time_cpu()
			)
		)
	_last = now


func _write(rows: PackedStringArray, verdicts: PackedStringArray, parts: PackedStringArray) -> void:
	var root: Window = get_tree().root
	var t := PackedStringArray(
		[
			"# Siegefall benchmark",
			"",
			(
				"* Graphics: %s (%s)"
				% [
					RenderingServer.get_video_adapter_name(),
					" ".join(OS.get_video_adapter_driver_info())
				]
			),
			"* Processor: %s, %d threads" % [OS.get_processor_name(), OS.get_processor_count()],
			(
				"* System: %s %s, %s"
				% [OS.get_distribution_name(), OS.get_version(), DisplayServer.get_name()]
			),
			(
				"* Renderer: %s, Godot %s, Siegefall %s"
				% [
					RenderingServer.get_current_rendering_method(),
					Engine.get_version_info()["string"],
					ProjectSettings.get_setting("application/config/version")
				]
			),
			(
				"* Window %d×%d, screen %.0f Hz"
				% [root.size.x, root.size.y, DisplayServer.screen_get_refresh_rate()]
			),
			"* Siege: `%s`" % CODE,
			"",
			(
				"| Tier | 3D drawn at | frames | fps | slowest 1 % fps | typical frame (ms) | slowest 1 % (ms) "
				+ "| worst (ms) | GPU (ms) | render CPU (ms) | worst on first visit (ms) |"
			),
			"|---|---|---|---|---|---|---|---|---|---|---|",
		]
	)
	t.append_array(rows)
	t.append("")
	t.append_array(verdicts)
	(
		t
		. append_array(
			[
				"",
				"## Where the slow frames are",
				"",
				(
					"| Tier | part of the siege | frames | typical (ms) | slowest 1 % (ms) "
					+ "| worst (ms) | GPU typical (ms) | GPU slowest 1 % (ms) |"
				),
				"|---|---|---|---|---|---|---|---|",
			]
		)
	)
	t.append_array(parts)
	t.append("")
	t.append("Not counted: %.0f ms behind the shut curtain, where the replay is set up." % _hidden)
	var text: String = "\n".join(t) + "\n"
	print("\n" + text)
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % _out)
		return
	f.store_string(text)
	print("[benchmark] saved %s" % ProjectSettings.globalize_path(_out))
