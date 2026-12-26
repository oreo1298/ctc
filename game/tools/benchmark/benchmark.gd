# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Plays the same recorded siege on every quality tier as fast as the machine
## can draw it, and writes down how long the frames took (scripts/benchmark.sh).
##   --tiers=high,medium,low   which to run
##   --size=3840x2160          3D resolution for all of them, instead of SIZES
##   --seconds=N               stop each run early (for trying the tool out)
##   --out=FILE                where the report goes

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

var _tiers: PackedStringArray = ["high", "medium", "low"]
var _want: Vector2i = Vector2i.ZERO
var _limit: float = INF
var _out: String = "user://benchmark.md"
var _frames: PackedFloat32Array = []
var _gpu: PackedFloat32Array = []
var _cpu: PackedFloat32Array = []
var _measuring: bool = false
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
			"--seconds":
				_limit = v.to_float()
			"--out":
				_out = v
	process_priority = 1000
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
	RenderingServer.viewport_set_measure_render_time(root.get_viewport_rid(), true)
	var rows := PackedStringArray()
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
		if not is_sound(r):
			_failed = true
		if GOALS.has(tier) or not is_sound(r):
			verdicts.append("* " + verdict(tier, r, _strong()))
		if is_capped(r["p50"], DisplayServer.screen_get_refresh_rate()):
			verdicts.append(
				"* %s tier: that is the pace of the screen. Something waits for it." % tier
			)
	_write(rows, verdicts)
	get_tree().quit(1 if _failed else 0)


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


func _siege(tier: String, what: String) -> Dictionary:
	var root: Window = get_tree().root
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
	_last = 0
	_measuring = true
	var started: int = Time.get_ticks_msec()
	while is_instance_valid(siege) and siege.phase != Siege.Phase.RESULT:
		await get_tree().process_frame
		if (Time.get_ticks_msec() - started) / 1000.0 > _limit:
			break
	_measuring = false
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
	if _last > 0:
		_frames.append((now - _last) / 1000.0)
		var rid: RID = get_tree().root.get_viewport_rid()
		_gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		_cpu.append(
			(
				RenderingServer.viewport_get_measured_render_time_cpu(rid)
				+ RenderingServer.get_frame_setup_time_cpu()
			)
		)
	_last = now


func _write(rows: PackedStringArray, verdicts: PackedStringArray) -> void:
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
	var text: String = "\n".join(t) + "\n"
	print("\n" + text)
	var f := FileAccess.open(_out, FileAccess.WRITE)
	if f == null:
		push_error("cannot write %s" % _out)
		return
	f.store_string(text)
	print("[benchmark] saved %s" % ProjectSettings.globalize_path(_out))
