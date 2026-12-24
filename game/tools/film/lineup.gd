# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node3D
## Renders the cast side by side: SCENE=res://tools/film/lineup.tscn scripts/film.sh OUT


func _ready() -> void:
	var out: String = "."
	var looks: PackedStringArray = ["grumbold", "wendel", "hortensia", "pumble", "knight", "squire"]
	var clip: String = "Idle"
	var turn: float = -0.35
	var time: float = 0.6
	var mood: StringName = &"calm"
	for a: String in OS.get_cmdline_user_args():
		var v: String = a.get_slice("=", 1)
		match a.get_slice("=", 0).trim_prefix("--"):
			"out":
				out = v
			"looks":
				looks = v.split(",")
			"clip":
				clip = v
			"time":
				time = v.to_float()
			"turn":
				turn = v.to_float()
			"mood":
				mood = StringName(v)
	var light := StageLight.new()
	add_child(light)
	light.setup("golden", StageLight.Tier.HIGH)
	light.env.volumetric_fog_enabled = false
	var boards := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	boards.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.62, 0.45)
	boards.material_override = m
	add_child(boards)
	for i: int in looks.size():
		var p := Puppet.new()
		add_child(p)
		p.setup(looks[i], i)
		p.position.x = (i - (looks.size() - 1) * 0.5) * 1.75
		p.rotation.y = turn
		p.play(clip, 1.0, 0.0)
		p.set_mood(mood)
		for k: int in int(time * 60.0):
			p.show_frame(1.0 / 60.0)
	var c := Camera3D.new()
	c.fov = 24.0
	c.position = Vector3(
		0,
		1.75,
		(
			0.5
			* 1.8
			* looks.size()
			/ tan(deg_to_rad(12.0))
			/ get_viewport().get_visible_rect().size.aspect()
		)
	)
	c.rotation_degrees.x = -3.0
	c.attributes = light.attributes
	add_child(c)
	for i: int in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(
		out.path_join("lineup_%s_%s.png" % [clip, mood])
	)
	get_tree().quit()
