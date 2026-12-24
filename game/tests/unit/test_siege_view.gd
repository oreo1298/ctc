# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## Nobody aims blind: the whole castle, everyone in it and the whole swing are
## on screen while aiming, clear of the interface, on any shape of screen.

const SCREENS: Dictionary = {
	"4:3": 4.0 / 3.0,
	"16:10": 1.6,
	"16:9": 16.0 / 9.0,
	"phone": 19.5 / 9.0,
	"21:9": 21.0 / 9.0,
}


static func castles() -> Array[CastleData]:
	var out: Array[CastleData] = []
	for f: String in DirAccess.get_files_at("res://data/castles"):
		if f.ends_with(".json"):
			out.append(CastleData.load_file("res://data/castles/" + f))
	return out


## Screen position, 0..1 from the top left, for the view while aiming.
static func seen_at(p: Vector3, view: Dictionary, aspect: float) -> Vector2:
	var b := Basis.from_euler(
		Vector3(deg_to_rad(StageCamera.PITCH), deg_to_rad(StageCamera.YAW), 0.0)
	)
	var eye: Vector3 = view["at"] + b.z * float(view["dist"])
	var q: Vector3 = (p - eye) * b
	var ty: float = tan(deg_to_rad(StageCamera.LENS * 0.5))
	return Vector2(q.x / (-q.z * ty * aspect) * 0.5 + 0.5, 0.5 - q.y / (-q.z * ty) * 0.5)


func test_every_target_is_visible_while_aiming() -> void:
	var m: Vector4 = StageCamera.MARGIN
	var room := Rect2(m.x, m.y, 1.0 - m.x - m.z, 1.0 - m.y - m.w).grow(0.002)
	assert_gt(castles().size(), 0)
	for c: CastleData in castles():
		for screen: String in SCREENS:
			var aspect: float = SCREENS[screen]
			var view: Dictionary = StageCamera.fit(
				StageCamera.home_points(c),
				StageCamera.YAW,
				StageCamera.PITCH,
				StageCamera.LENS,
				aspect,
				m
			)
			for a: Dictionary in c.actors:
				var spots: Array = [a.get("pos")]
				for h: Dictionary in a.get("hideouts", []):
					spots.append(h["pos"])
				for s: Variant in spots:
					if s == null:
						continue
					for up: float in [0.1, 1.5]:
						var p := Vector3(float(s[0]), float(s[1]) + up, 0.0)
						assert_true(
							room.has_point(seen_at(p, view, aspect)),
							"%s: %s at %s on %s" % [c.id, a["name"], s, screen]
						)
			for q: Vector2 in [Vector2(0.0, 0.0), Vector2(-1.0, 12.0), Vector2(2.0, 10.0)]:
				var e := Vector3(c.trebuchet.x + q.x, c.trebuchet.y + q.y, 0.0)
				assert_true(
					room.has_point(seen_at(e, view, aspect)), "%s: engine on %s" % [c.id, screen]
				)


func test_the_picture_is_not_wasted() -> void:
	for c: CastleData in castles():
		var view: Dictionary = StageCamera.fit(
			StageCamera.home_points(c),
			StageCamera.YAW,
			StageCamera.PITCH,
			StageCamera.LENS,
			SCREENS["16:9"],
			StageCamera.MARGIN
		)
		var l: Vector2 = seen_at(Vector3(c.trebuchet.x - 7.0, 0.0, 0.0), view, SCREENS["16:9"])
		var r: Vector2 = seen_at(Vector3(c.bounds.end.x, 0.0, 0.0), view, SCREENS["16:9"])
		assert_gt(r.x - l.x, 0.75, "%s fills the width" % c.id)
