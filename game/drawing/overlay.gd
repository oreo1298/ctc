# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name DrawingOverlay
extends Control
## Pencil and brass on top of the picture: what is chosen, what can be
## pulled, what is wrong, and the pins that hold the ground down.

const BRASS := Color(0.95, 0.74, 0.34)
const PENCIL := Color(0.98, 0.95, 0.86)
const WRONG := Color(0.93, 0.24, 0.17)
const GRIP: float = 11.0

var board: Board
var blueprint: Blueprint
## Elements outlined in red, by name ("room:3").
var wrong: Array = []
var pins: bool = false
var hover: Dictionary = {}
var busy: bool = false


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if board == null or board.castle == null or board.trying():
		return
	for el: String in wrong:
		var i: int = int(el.get_slice(":", 1))
		_ring({"kind": el.get_slice(":", 0), "i": i}, WRONG, 3.0)
	if pins:
		_ground()
	if not hover.is_empty() and hover != blueprint.sel:
		_ring(hover, Color(PENCIL, 0.55), 2.0)
	if not blueprint.sel.is_empty() and blueprint.sel["kind"] != "point":
		_ring(blueprint.sel, BRASS, 3.0)
		if not busy:
			for g: Dictionary in grips():
				_knob(g["at"], GRIP)


func _knob(at: Vector2, r: float) -> void:
	draw_circle(at + Vector2(0, 2), r + 1.5, Color(0, 0, 0, 0.45))
	draw_circle(at, r, Color(0.36, 0.23, 0.07))
	draw_circle(at, r - 2.0, BRASS)
	draw_circle(at - Vector2(r, r) * 0.25, r * 0.35, Color(1.0, 0.93, 0.72, 0.8))


func _loop(pts: PackedVector2Array, c: Color, w: float) -> void:
	var px := PackedVector2Array()
	for p: Vector2 in pts:
		px.append(board.to_px(p))
	px.append(px[0])
	draw_polyline(px, Color(0, 0, 0, 0.5 * c.a), w + 2.5, true)
	draw_polyline(px, c, w, true)


static func _rect(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array(
		[r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
	)


func _ring(s: Dictionary, c: Color, w: float) -> void:
	var e: Dictionary = blueprint.element(s)
	if e.is_empty():
		return
	match str(s["kind"]):
		"room":
			_loop(_rect(CastlePlan.shell(e)), c, w)
		"house":
			for i: int in blueprint.house(int(s["i"])):
				_loop(_rect(CastlePlan.shell(blueprint.doc["rooms"][i])), c, w)
		"piece":
			_loop(CastlePlan.outline(e), c, w)
		"person":
			_loop(_rect(CastlePlan.person_box(e).grow(0.06)), c, w)


func _ground() -> void:
	var px := PackedVector2Array()
	for p: Array in blueprint.doc["ground"]:
		px.append(board.to_px(Units.vec2(p)))
	if px.size() > 1:
		draw_polyline(px, Color(0, 0, 0, 0.45), 5.0, true)
		draw_polyline(px, Color(BRASS, 0.9), 2.0, true)
	for i: int in px.size():
		var on: bool = blueprint.sel == {"kind": "point", "i": i}
		_knob(px[i], GRIP + (4.0 if on else 0.0))


## What the chosen thing can be pulled by: [{"side", "at": pixels}].
func grips() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var e: Dictionary = blueprint.chosen()
	if e.is_empty():
		return out
	match str(blueprint.sel["kind"]):
		"room":
			var r: Rect2 = CastlePlan.box(e)
			var y: float = r.get_center().y
			out.append({"side": "left", "at": board.to_px(Vector2(r.position.x, y))})
			out.append({"side": "right", "at": board.to_px(Vector2(r.end.x, y))})
			out.append({"side": "top", "at": board.to_px(Vector2(r.get_center().x, r.end.y))})
		"piece":
			var lim: Rect2 = Blueprint.limits(e)
			var at: Vector2 = Units.vec2(e["at"])
			var half: Vector2 = Units.vec2(e["size"]) * 0.5
			var turn: float = deg_to_rad(float(e.get("rot", 0.0)))
			if lim.size.x > 0.0:
				for way: float in [-1.0, 1.0]:
					var p: Vector2 = at + Vector2(half.x * way, 0.0).rotated(turn)
					out.append({"side": "left" if way < 0.0 else "right", "at": board.to_px(p)})
			if lim.size.y > 0.0:
				var p: Vector2 = at + Vector2(0.0, half.y).rotated(turn)
				out.append({"side": "top", "at": board.to_px(p)})
	return out


func grip_at(px: Vector2, near: float) -> String:
	var best: String = ""
	for g: Dictionary in grips():
		var d: float = (g["at"] as Vector2).distance_to(px)
		if d < near:
			near = d
			best = str(g["side"])
	return best
