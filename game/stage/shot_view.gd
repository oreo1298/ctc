# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ShotView
extends Node3D
## Something thrown.

var eid: int = -1
var ammo: String = ""
var radius: float = 0.4
var lead: bool = true


func setup(e: Dictionary) -> void:
	eid = int(e["id"])
	ammo = str(e["ammo"])
	radius = float(e["r"])
	lead = bool(e["lead"])
	var p: Vector2 = e["p"]
	position = Vector3(p.x, p.y, 0.0)
	add_child(model(ammo, radius))


static func model(kind: String, r: float) -> Node3D:
	var b := Bundle.new()
	b.rng.seed = hash(kind)
	match kind:
		"scatter":
			_ball(b, "rubble", r, Color(1.05, 1.0, 0.95), 9)
		"iron":
			_ball(b, "iron", r, Color.WHITE, 16)
			for a: float in [0.0, PI * 0.5]:
				b.place("iron", Transform3D(Basis(Vector3(0, 1, 0), a), Vector3.ZERO), Color(1.3, 1.3, 1.3)).lathe(Props.ring(r + 0.002, -0.05, 0.1, 0.012), Vector3.ZERO, 18)
			b.move(Transform3D.IDENTITY)
		"keg":
			var k: ArrayMesh = Props.build("cask", {"size": Vector2(r * 1.8, r * 2.2)}, 5)
			var mi := MeshInstance3D.new()
			mi.mesh = k
			mi.rotation.x = 0.5
			return mi
		"firepot":
			b.on("glaze", Color(0.62, 0.27, 0.15)).lathe(
				PackedVector2Array([Vector2(0.0, -r), Vector2(r * 0.6, -r * 0.9), Vector2(r, -r * 0.1), Vector2(r * 0.75, r * 0.6), Vector2(r * 0.4, r * 0.8), Vector2(r * 0.5, r), Vector2(r * 0.35, r * 0.95)]), Vector3.ZERO, 14
			)
			b.on("rope").lathe(Props.ring(r * 0.95, -r * 0.2, r * 0.18, 0.015), Vector3.ZERO, 14)
			Props.flame(b, Vector3(0, r * 0.8, 0), 4.0)
		"frost":
			b.on("glaze", Color(0.55, 0.85, 1.0)).lathe(
				PackedVector2Array([Vector2(0.0, -r), Vector2(r * 0.9, -r * 0.6), Vector2(r, 0.0), Vector2(r * 0.4, r * 0.7), Vector2(r * 0.3, r * 1.3), Vector2(0.0, r * 1.3)]), Vector3.ZERO, 14
			)
		_:
			_ball(b, "rubble", r, Color(1.2, 1.16, 1.08), 14)
	return b.instance()


static func _ball(b: Bundle, surface: String, r: float, tint: Color, sides: int) -> void:
	var prof := PackedVector2Array()
	for i: int in 10:
		var a: float = PI * i / 9.0
		prof.append(Vector2(sin(a) * r * b.rng.randf_range(0.97, 1.03), -cos(a) * r))
	b.on(surface, tint).lathe(prof, Vector3.ZERO, sides)
