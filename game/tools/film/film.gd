# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node
## Film strips for reviewing the look of the game without playing it
## (docs/ART_REVIEW.md). Runs a siege, then shows chosen moments and saves
## them:
##   scripts/film.sh CASTLE [--shots=…] [--at=tick,tick,…] [--cam=x,y,width]
##                   [--out=dir] [--tier=0..2]

var out_dir: String = ""
var at: PackedInt32Array = PackedInt32Array()
var shots: Array[Dictionary] = []
var castle_id: String = "greenmantle-keep"
var tier: int = 2
var cam: PackedFloat32Array = PackedFloat32Array()
var yaw: float = -7.0
var pitch: float = -5.5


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
			"cam":
				for s: String in v.split(","):
					cam.append(s.to_float())
			"angle":
				yaw = v.get_slice(",", 0).to_float()
				pitch = v.get_slice(",", 1).to_float()
			"out":
				out_dir = v
			"tier":
				tier = int(v)
	_run.call_deferred()


func _run() -> void:
	var data: CastleData = CastleData.load_file("res://data/castles/%s.json" % castle_id)
	var last: int = 0
	for t: int in at:
		last = maxi(last, t)
	var t0: int = Time.get_ticks_msec()
	var line: Timeline = await SiegeRecorder.record(self, data, shots, last + 2)
	print("[film] simulated %d ticks in %d ms" % [line.tick, Time.get_ticks_msec() - t0])
	for e: Dictionary in line.events:
		if (
			e["k"] in [&"fired", &"impact", &"blast", &"won"]
			or (e["k"] == &"actor" and e["s"] == &"out")
		):
			print("[film] tick %d %s" % [e["t"], e["k"]])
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
	if cam.is_empty():
		cam = PackedFloat32Array([21.5, 6.6, 52.0])
	var aspect: float = get_viewport().get_visible_rect().size.aspect()
	var dist: float = cam[2] * 0.5 / (tan(deg_to_rad(12.0)) * aspect)
	c.rotation_degrees = Vector3(pitch, yaw, 0.0)
	c.position = Vector3(cam[0], cam[1], 0.0) + c.basis.z * dist
	c.attributes = stage.light.attributes
	c.make_current()
	for t: int in at:
		while stage.cursor < float(t):
			stage.advance(stage.cursor + 1.0, 1.0 / 60.0)
		t0 = Time.get_ticks_msec()
		for i: int in 4:
			await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var path: String = out_dir.path_join("%05d.png" % t)
		img.save_png(path)
		print("[film] %s (%d ms)" % [path, Time.get_ticks_msec() - t0])
	get_tree().quit()
