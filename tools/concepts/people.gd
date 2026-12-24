# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends RefCounted
const D := "res://../build/people/"  # where people.py and mail.py wrote
static func tex(f: String) -> ImageTexture:
	var i := Image.load_from_file(D + f); i.generate_mipmaps(); return ImageTexture.create_from_image(i)
static func dress(stage: Stage) -> void:
	for id: int in stage.actors:
		var p: Puppet = stage.actors[id].puppet
		if p == null: continue
		print("[people] ", p.look, " ", p.scale, " ", Puppet.TALL)
		var f: String = {"wendel": "king.glb", "knight": "knight.glb"}.get(p.look, "")
		if f == "": continue
		for m: Node in p.find_children("*", "VisualInstance3D", true, false): (m as Node3D).visible = false
		var doc := GLTFDocument.new(); var st := GLTFState.new()
		doc.append_from_file(D + f, st)
		var g: Node3D = doc.generate_scene(st); p.add_child(g); g.scale = Vector3.ONE * (Puppet.TALL / 1.72)
		for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			for s: int in mi.mesh.get_surface_count(): mi.set_surface_override_material(s, mat(str(mi.mesh.surface_get_material(s).resource_name)))
static func mat(n: String) -> Material:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = 0.75
	match n:
		"skin": m.roughness = 0.5; m.subsurf_scatter_enabled = true; m.subsurf_scatter_strength = 0.25; m.albedo_color = Color(0.86, 0.8, 0.78)
		"hair": m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.95; m.metallic_specular = 0.1; m.albedo_color = Color(0.5, 0.47, 0.44)
		"glaze": m.roughness = 0.08
		"mail": m.metallic = 0.75; m.roughness = 0.42; m.albedo_texture = tex("mail.png"); m.albedo_color = Color(1.5, 1.5, 1.55); m.normal_enabled = true; m.normal_texture = tex("mail_n.png"); m.uv1_scale = Vector3(9, 9, 1); m.cull_mode = BaseMaterial3D.CULL_DISABLED
		"steel": m.metallic = 0.9; m.roughness = 0.38; m.albedo_color = Color(0.5, 0.5, 0.52)
		"bronze", "gold": m.metallic = 0.95; m.roughness = 0.33; m.albedo_color = Color(0.85, 0.6, 0.25) if n == "gold" else Color(0.45, 0.33, 0.17)
		"gem": m.roughness = 0.1
		_:
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			var c: Dictionary = {"cloth": Color(0.42, 0.075, 0.07), "linen": Color(0.5, 0.46, 0.4), "leather": Color(0.3, 0.2, 0.13), "wood": Color(0.35, 0.26, 0.18)}
			m.albedo_color = c.get(n, Color.WHITE)
			var nn := FastNoiseLite.new(); nn.frequency = 0.02; nn.fractal_octaves = 5
			var t := NoiseTexture2D.new(); t.noise = nn; t.seamless = true; t.as_normal_map = true; t.bump_strength = 5.0
			m.normal_enabled = true; m.normal_texture = t; m.uv1_scale = Vector3(5, 5, 1)
	return m
