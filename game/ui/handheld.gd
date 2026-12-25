# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Handheld
extends RefCounted
## Phones and tablets: how large to draw things that are read at arm's length
## and pressed with a thumb, and which edges to keep clear of.
##
## `--phone=844x390` makes a window behave like one of that many points, notch
## included, so that it can be looked at without the phone.

## How large one unit of the interface should at least be, in points. The
## smallest text is 17 units, which makes 11 points: Apple's own smallest.
const UNIT: float = 0.65
## No more than this, or the cards no longer fit.
const MOST: float = 1.3
const CANVAS := Vector2(1280.0, 720.0)


static func yes() -> bool:
	return OS.has_feature("mobile") or Game.cli.has("phone")


static func touch() -> bool:
	return Game.cli.has("phone") or DisplayServer.is_touchscreen_available()


## The screen in points, which are the same size to the eye on every phone.
static func points() -> Vector2:
	if Game.cli.has("phone"):
		var wh: PackedStringArray = str(Game.cli["phone"]).split("x")
		return Vector2(wh[0].to_float(), wh[1].to_float()) if wh.size() == 2 else Vector2(844, 390)
	return Vector2(DisplayServer.window_get_size()) / maxf(1.0, DisplayServer.screen_get_scale())


## How much larger than on a desk everything is drawn.
static func enlarge(screen: Vector2) -> float:
	var unit: float = minf(screen.x / CANVAS.x, screen.y / CANVAS.y)
	return clampf(UNIT / maxf(unit, 0.01), 1.0, MOST)


static func fit(w: Window) -> void:
	if not yes():
		return
	var k: float = enlarge(points())
	if not is_equal_approx(w.content_scale_factor, k):
		w.content_scale_factor = k


## Insets (x = left, y = top, z = right, w = bottom) in canvas units that keep
## the interface clear of notches, rounded corners and the home indicator.
static func insets(canvas: Vector2) -> Vector4:
	if not yes():
		return Vector4.ZERO
	var screen: Vector2 = points()
	var clear := Vector4.ZERO
	if Game.cli.has("phone"):
		# Every phone with a long screen has a notch in one of its short sides.
		clear = Vector4(47, 0, 47, 21) if screen.x > screen.y * 1.9 else Vector4.ZERO
	else:
		var px: Vector2 = Vector2(DisplayServer.screen_get_size())
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		if px.x <= 0.0 or px.y <= 0.0 or safe.size.x <= 0:
			return Vector4.ZERO
		screen = px
		clear = Vector4(safe.position.x, safe.position.y, px.x - safe.end.x, px.y - safe.end.y)
	var k: Vector2 = canvas / screen
	return Vector4(clear.x * k.x, clear.y * k.y, clear.z * k.x, clear.w * k.y)


## How much of the canvas the keyboard covers. The one of `--phone` is there
## whenever there is something to write in.
static func keyboard(field: Control, canvas: Vector2) -> float:
	if Game.cli.has("phone"):
		var writes: bool = field is LineEdit or (field is TextEdit and (field as TextEdit).editable)
		return canvas.y * 209.0 / points().y if writes else 0.0
	return (
		canvas.y
		* DisplayServer.virtual_keyboard_get_height()
		/ maxf(1.0, DisplayServer.window_get_size().y)
	)


## Shade that belongs to the picture reaches the edges of the glass, under an
## interface that does not.
static func behind(shade: Control, ui: Control) -> void:
	ui.get_parent().add_child(shade)
	ui.get_parent().move_child(shade, ui.get_index())


## How much a card has to shrink to stay on the screen. Large text on a small
## phone asks for it; nothing else should.
## `edge` is what stays free of it, both sides together.
static func squeeze(card: Vector2, area: Vector2, edge: float = 8.0) -> float:
	var k: Vector2 = (area - Vector2(edge, edge)) / card.max(Vector2.ONE)
	return minf(1.0, minf(k.x, k.y))


## Do so by itself from now on. `hold` is the point of the card, from 0 to 1,
## that stays where it is.
static func keep(card: Control, hold: Vector2 = Vector2(0.5, 0.5), edge: float = 8.0) -> void:
	var fit_it := func() -> void:
		card.pivot_offset = card.size * hold
		card.scale = Vector2.ONE * squeeze(card.size, card.get_parent_control().size, edge)
	card.resized.connect(fit_it)
	card.get_parent_control().resized.connect(fit_it)
	fit_it.call()
