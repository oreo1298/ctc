# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Film strips for reviewing the look of the game without playing it
## (docs/ART_REVIEW.md). Runs a siege, then shows chosen moments and saves
## them:
##   scripts/film.sh CASTLE [--shots=…] [--at=tick,tick,…] [--out=dir]
##                   [--code=SR1.…] [--list=ticks]
##                   [--cam=x,y,width[,yaw,pitch]/…] [--tier=0..2]
## --list only says what happens in the first so many ticks, and when.
## Several cameras are separated by "/": each takes every moment.

const MOMENTS: Array[StringName] = [
	&"strike",
	&"post",
	&"clock",
	&"door",
	&"snatch",
	&"laid",
	&"creak",
	&"gave",
	&"flown",
	&"up",
	&"no_room",
	&"fired",
	&"impact",
	&"blast",
	&"won",
	&"adrift",
	&"reply",
	&"thud",
	&"loose",
	&"beast",
	&"spoiled",
	&"bent",
	&"dough",
	&"baking",
	&"baked",
	&"pump",
	&"ablaze",
	&"pour",
	&"breath",
	&"stroke",
	&"magnet",
	&"hot",
	&"sneeze",
	&"out_of_puff"
]

var out_dir: String = ""
var at: PackedInt32Array = PackedInt32Array()
var shots: Array[Dictionary] = []
var castle_id: String = "greenmantle-keep"
var tier: int = 2
var listing: int = 0
var cams: Array[PackedFloat32Array] = []
var angle: PackedFloat32Array = PackedFloat32Array([-7.0, -5.5])


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var v: String = a.get_slice("=", 1)
		match a.get_slice("=", 0).trim_prefix("--"):
			"castle":
				castle_id = v
			"at":
				for s: String in v.split(","):
					at.append(int(s))
			"shots":
				for s: String in v.split(",", false):
					shots.append(ShotText.parse(s))
			"code":
				var siege: Dictionary = ReplayCode.decode(v)
				castle_id = str(siege["castle"])
				for j: Dictionary in siege["journal"]:
					if j["what"] == "trick":
						shots[-1]["trick"] = int(j["t"]) - int(shots[-1]["t"]) - 1
						continue
					var s: Dictionary = j.duplicate()
					s["t"] = int(j["t"]) - 1
					shots.append(s)
			"list":
				listing = int(v)
			"cam":
				for s: String in v.split("/"):
					cams.append(_floats(s))
			"angle":
				angle = _floats(v)
			"out":
				out_dir = v
			"look":
				Data.only_look = v
			"tier":
				tier = int(v)
	_run.call_deferred()


func _floats(s: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for x: float in s.split_floats(","):
		out.append(x)
	return out


func _run() -> void:
	var data: CastleData = CastleData.load_file("res://data/castles/%s.json" % castle_id)
	var last: int = listing
	for t: int in at:
		last = maxi(last, t)
	var t0: int = Time.get_ticks_msec()
	var line: Timeline = await SiegeRecorder.record(self, data, shots, last + 2)
	print("[film] simulated %d ticks in %d ms" % [line.tick, Time.get_ticks_msec() - t0])
	for e: Dictionary in line.events:
		if e["k"] in MOMENTS or (e["k"] == &"actor" and e["s"] == &"out"):
			print("[film] tick %d %s %s" % [e["t"], e["k"], e.get("s", "")])
	if listing > 0:
		OS.kill(OS.get_process_id())
		return
	t0 = Time.get_ticks_msec()
	var stage := Stage.new()
	add_child(stage)
	stage.setup(data, line, tier)
	stage.advance(0.0, 0.0)
	print("[film] stage built in %d ms" % (Time.get_ticks_msec() - t0))
	var c := Camera3D.new()
	c.fov = 24.0
	c.far = 600.0
	add_child(c)
	if cams.is_empty():
		cams.append(PackedFloat32Array([21.5, 6.6, 52.0]))
	c.attributes = stage.light.attributes
	c.make_current()
	for t: int in at:
		while stage.cursor < float(t):
			stage.advance(stage.cursor + 1.0, 1.0 / 60.0)
		t0 = Time.get_ticks_msec()
		for k: int in cams.size():
			_aim(c, cams[k])
			for i: int in 4:
				await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			var id: String = "%05d" % t if cams.size() == 1 else "%05d_%d" % [t, k]
			var path: String = out_dir.path_join(id + ".png")
			img.save_png(path)
			print("[film] %s (%d ms)" % [path, Time.get_ticks_msec() - t0])
		_count()
	# Quitting while shaders are still compiling in the background can hang the
	# engine for good. Everything is saved, so leave by the window.
	OS.kill(OS.get_process_id())


func _aim(c: Camera3D, v: PackedFloat32Array) -> void:
	var aspect: float = get_viewport().get_visible_rect().size.aspect()
	var a: PackedFloat32Array = v.slice(3) if v.size() > 4 else angle
	c.rotation_degrees = Vector3(a[1], a[0], 0.0)
	c.position = (
		Vector3(v[0], v[1], 0.0) + c.basis.z * v[2] * 0.5 / (tan(deg_to_rad(12.0)) * aspect)
	)


## What is on screen, and what it costs in triangles.
func _count() -> void:
	print(
		(
			"[film] %d draw calls, %.2f M triangles, %d objects"
			% [
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
				Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1.0e6,
				Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
			]
		)
	)
	print(
		(
			"[film] %.0f MB of pictures, %.0f MB of shapes, %d lamps"
			% [
				Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
				Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0,
				get_tree().root.find_children("*", "OmniLight3D", true, false).size()
			]
		)
	)
	var most: Array[Dictionary] = []
	for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var m: Mesh = null
		var times: int = 1
		if n is MultiMeshInstance3D:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			m = mm.mesh
			times = (
				mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
			)
		elif n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		if m == null or not (n as Node3D).is_visible_in_tree():
			continue
		var tris: int = 0
		for i: int in m.get_surface_count():
			var a: Array = m.surface_get_arrays(i)
			var idx: Variant = a[Mesh.ARRAY_INDEX]
			tris += (
				(idx as PackedInt32Array).size() / 3
				if idx != null and not (idx as PackedInt32Array).is_empty()
				else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
			)
		most.append({"n": "%s/%s" % [n.get_parent().name, n.name], "t": tris * times, "k": times})
	most.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["t"] > b["t"])
	for i: int in mini(12, most.size()):
		print("[film]   %8d  ×%d  %s" % [most[i]["t"], most[i]["k"], most[i]["n"]])
