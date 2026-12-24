# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends Node3D
## Renders the cast side by side:
##   SCENE=res://tools/film/lineup.tscn scripts/film.sh OUT --looks=wendel \
##       --clip=idle-a --time=0.6 --mood=calm,panic --close
## With several moods or clips, one figure is shown per entry.


func _ready() -> void:
	var o: Dictionary = {
		"out": ".",
		"looks": "grumbold,wendel,hortensia,pumble,knight,squire",
		"clip": "idle-a",
		"mood": "calm",
		"turn": "-0.35",
		"time": "0.6",
		"name": "",
		"hold": "",
		"apart": "",
		"gaze": "",
	}
	for a: String in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var close: bool = o.has("close")
	if o.has("look"):
		Data.set_look(o["look"])
	var looks: PackedStringArray = str(o["looks"]).split(",")
	var clips: PackedStringArray = str(o["clip"]).split(",")
	var moods: PackedStringArray = str(o["mood"]).split(",")
	var turns: PackedStringArray = str(o["turn"]).split(",")
	var n: int = maxi(maxi(looks.size(), clips.size()), maxi(moods.size(), turns.size()))
	var light := StageLight.new()
	add_child(light)
	light.setup(StageLight.Tier.HIGH)
	light.env.volumetric_fog_enabled = false
	if o.has("sun"):
		var q: PackedStringArray = str(o["sun"]).split(",")
		light.sun.light_angular_distance = q[0].to_float()
		light.sun.shadow_bias = q[1].to_float()
		light.sun.shadow_normal_bias = q[2].to_float()
	get_viewport().msaa_3d = Viewport.MSAA_4X
	light.sun.directional_shadow_max_distance = 16.0
	light.sun.light_angular_distance = 0.0
	light.sun.shadow_bias = 0.1
	light.sun.shadow_normal_bias = 2.5
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.3, 0.28, 0.25)
	ground.material_override = m
	add_child(ground)
	var apart: float = 0.42 if close else 1.35
	if o["apart"] != "":
		apart = float(o["apart"])
	var top: float = 0.0
	for i: int in n:
		if looks[i % looks.size()] == "goat":
			_goat((i - (n - 1) * 0.5) * apart, turns[i % turns.size()].to_float())
			top = maxf(top, 1.1)
			continue
		var p := Person.new()
		add_child(p)
		var which: String = looks[i % looks.size()]
		p.setup(which.get_slice(":", 0), int(which.get_slice(":", 1)) if ":" in which else i)
		p.position.x = (i - (n - 1) * 0.5) * apart
		p.rotation.y = turns[i % turns.size()].to_float()
		if o["gaze"] != "":
			var g: PackedStringArray = str(o["gaze"]).split(",")
			p.gaze = p.position + Vector3(g[0].to_float(), g[1].to_float(), g[2].to_float())
		for side: String in str(o["hold"]).split(",", false):
			var b := Bundle.new()
			b.on("wood").tube(
				PackedVector3Array([Vector3(0, -0.9, 0), Vector3(0, 0.9, 0)]), 0.016, 8
			)
			p.hold(side, b)
		p.play(clips[i % clips.size()], 1.0, 0.0, true)
		p.set_mood(StringName(moods[i % moods.size()]))
		for k: int in int(str(o["time"]).to_float() * 60.0):
			p.show_frame(1.0 / 60.0)
		top = maxf(top, p.tall)
	var wide: float = apart * n
	var aspect: float = get_viewport().get_visible_rect().size.aspect()
	var tall: float = maxf(0.42 if close else 2.1, wide / aspect)
	var c := Camera3D.new()
	c.fov = 16.0
	c.position = Vector3(0, top - 0.14 if close else 0.95, 0.5 * tall / tan(deg_to_rad(8.0)))
	c.attributes = light.attributes
	add_child(c)
	for i: int in 4:
		await RenderingServer.frame_post_draw
	var id: String = o["name"] if o["name"] != "" else "lineup"
	get_viewport().get_texture().get_image().save_png(str(o["out"]).path_join(id + ".png"))
	visible = false
	await get_tree().create_timer(1.5).timeout
	get_tree().quit()


func _goat(x: float, turn: float) -> void:
	var g := GoatView.new()
	add_child(g)
	g.setup(Vector2(1.25, 1.3))
	g.free_from_cage()
	g.position.x = x
	g.rotation.y = turn
	g.show_frame(0.4)
