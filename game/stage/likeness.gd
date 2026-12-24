# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Likeness
extends RefCounted
## Cousin Maarten's family, life size, in oils on lime board, cut out with a
## fretsaw. From where the King stands you would not know.

## Coat, face and hat of whoever has not sat for him properly yet.
const ROUGH: Array[Color] = [
	Color(0.2, 0.22, 0.32), Color(0.74, 0.52, 0.42), Color(0.12, 0.11, 0.14)
]


static func board(b: Bundle, s: Vector2, _of: String) -> void:
	var h: float = s.y * 0.5
	var w: float = s.x * 0.5
	b.on("wax", ROUGH[0], 0.0).slab(
		PackedVector2Array(
			[
				Vector2(-w * 0.95, -h),
				Vector2(w * 0.95, -h),
				Vector2(w * 0.7, h * 0.35),
				Vector2(w * 0.4, h * 0.52),
				Vector2(-w * 0.4, h * 0.52),
				Vector2(-w * 0.7, h * 0.35)
			]
		),
		0.0,
		0.05,
		0.01,
		true
	)
	b.on("wax", ROUGH[1], 0.0).lump(Vector3(0, h * 0.68, 0.03), Vector3(0.12, 0.15, 0.03), 12)
	b.on("wax", ROUGH[2], 0.0).lump(Vector3(0, h * 0.88, 0.03), Vector3(0.15, 0.08, 0.035), 12)
	b.on("wood").tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, -h, -0.45)]), 0.025, 5)
