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
			# Five stones in a net.
			for k: int in 6:
				var a: float = TAU * k / 5.0
				var at := (
					Vector3(cos(a) * r * 0.55, sin(a) * r * 0.55, 0.0)
					if k < 5
					else Vector3(0, 0, r * 0.45)
				)
				(
					b
					. place(
						"rubble",
						Transform3D(Basis(Vector3(1, 0, 0), a * 1.7), at),
						Color(1.25, 1.18, 1.05)
					)
					. lathe(_round(b, r * 0.5), Vector3.ZERO, 10)
				)
			b.move(Transform3D.IDENTITY)
			for k: int in 5:
				var turn := Basis(Vector3(0, 1, 0), PI * k / 5.0)
				var hoop := PackedVector3Array()
				for i: int in 17:
					var a: float = TAU * i / 16.0
					hoop.append(turn * Vector3(cos(a) * r * 1.02, sin(a) * r * 1.02, 0.0))
				b.on("rope").tube(hoop, r * 0.045, 5)
			for y: float in [-0.5, 0.05, 0.55]:
				b.on("rope").lathe(
					Props.ring(sqrt(1.0 - y * y) * r * 1.0, y * r, r * 0.07, r * 0.05),
					Vector3.ZERO,
					16
				)
			b.on("rope").lump(Vector3(0, r * 1.1, 0), Vector3(r * 0.16, r * 0.2, r * 0.16), 8)
		"iron":
			_ball(b, "iron", r, Color.WHITE, 16)
			for a: float in [0.0, PI * 0.5]:
				(
					b
					. place(
						"iron",
						Transform3D(Basis(Vector3(0, 1, 0), a), Vector3.ZERO),
						Color(1.3, 1.3, 1.3)
					)
					. lathe(Props.ring(r + 0.002, -0.05, 0.1, 0.012), Vector3.ZERO, 18)
				)
			b.move(Transform3D.IDENTITY)
		"keg":
			var k: ArrayMesh = Props.build("cask", {"size": Vector2(r * 1.8, r * 2.2)}, 5)
			var mi := MeshInstance3D.new()
			mi.mesh = k
			mi.rotation.x = 0.5
			return mi
		"firepot":
			b.on("glaze", Color(0.62, 0.27, 0.15)).lathe(
				PackedVector2Array(
					[
						Vector2(0.0, -r),
						Vector2(r * 0.6, -r * 0.9),
						Vector2(r, -r * 0.1),
						Vector2(r * 0.75, r * 0.6),
						Vector2(r * 0.4, r * 0.8),
						Vector2(r * 0.5, r),
						Vector2(r * 0.35, r * 0.95)
					]
				),
				Vector3.ZERO,
				14
			)
			b.on("rope").lathe(Props.ring(r * 0.95, -r * 0.2, r * 0.18, 0.015), Vector3.ZERO, 14)
			Props.flame(b, Vector3(0, r * 0.8, 0), 4.0)
		"frost":
			b.on("glaze", Color(0.55, 0.85, 1.0)).lathe(
				PackedVector2Array(
					[
						Vector2(0.0, -r),
						Vector2(r * 0.9, -r * 0.6),
						Vector2(r, 0.0),
						Vector2(r * 0.4, r * 0.7),
						Vector2(r * 0.3, r * 1.3),
						Vector2(0.0, r * 1.3)
					]
				),
				Vector3.ZERO,
				14
			)
		"void":
			b.on("glaze", Color(0.2, 0.1, 0.32)).lathe(
				PackedVector2Array(
					[
						Vector2(0.0, -r),
						Vector2(r * 0.7, -r * 0.8),
						Vector2(r, -r * 0.1),
						Vector2(r * 0.75, r * 0.5),
						Vector2(r * 0.32, r * 0.8),
						Vector2(r * 0.28, r * 1.2),
						Vector2(r * 0.4, r * 1.3),
						Vector2(0.0, r * 1.3)
					]
				),
				Vector3.ZERO,
				18
			)
			for k: int in 3:
				var tilt := Basis(Vector3(0.4, 0.2, 1.0).normalized(), k * 1.1)
				var swirl := PackedVector3Array()
				for i: int in 14:
					var a: float = PI * i / 13.0 - PI * 0.5
					swirl.append(
						(
							tilt
							* (
								Vector3(cos(a) * r * 1.0, sin(a) * r * 0.6, sin(a * 2.0) * r * 0.5)
								. normalized()
							)
							* r
							* 1.01
						)
					)
				b.on("gem", Color(1.5, 0.7, 2.4)).tube(swirl, r * 0.05, 5, 0.3)
			b.on("cask").lump(Vector3(0, r * 1.35, 0), Vector3(r * 0.26, r * 0.2, r * 0.26), 9)
		"chain":
			for sx: float in [-1.0, 1.0]:
				(
					b
					. place(
						"iron",
						Transform3D(Basis(), Vector3(sx * 0.65, 0, 0)),
						Color(1.1, 1.1, 1.15)
					)
					. lathe(_round(b, r), Vector3.ZERO, 16)
				)
			b.move(Transform3D.IDENTITY)
			for i: int in 7:
				var x: float = lerpf(-0.42, 0.42, i / 6.0)
				var loop := PackedVector3Array()
				for q: int in 11:
					var a: float = TAU * q / 10.0
					var side: float = sin(a) * 0.05
					loop.append(
						Vector3(
							x + cos(a) * 0.1,
							side if i % 2 == 0 else 0.0,
							0.0 if i % 2 == 0 else side
						)
					)
				b.on("steel").tube(loop, 0.02, 6)
		_:
			_ball(b, "rubble", r, Color(1.2, 1.16, 1.08), 14)
	return b.instance()


static func _round(b: Bundle, r: float) -> PackedVector2Array:
	var prof := PackedVector2Array()
	for i: int in 10:
		var a: float = PI * i / 9.0
		prof.append(Vector2(sin(a) * r * b.rng.randf_range(0.97, 1.03), -cos(a) * r))
	return prof


static func _ball(b: Bundle, surface: String, r: float, tint: Color, sides: int) -> void:
	b.on(surface, tint).lathe(_round(b, r), Vector3.ZERO, sides)
