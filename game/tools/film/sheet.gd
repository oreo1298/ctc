# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends SceneTree
## Puts pictures of one size side by side (scripts/strip.sh):
##   godot --headless -s res://tools/film/sheet.gd -- OUT COLUMNS PICTURE...


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var cols: int = maxi(1, args[1].to_int())
	var out: Image = null
	for i: int in range(2, args.size()):
		var img: Image = Image.load_from_file(args[i])
		img.convert(Image.FORMAT_RGB8)
		var s: Vector2i = img.get_size()
		if out == null:
			var rows: int = ceili((args.size() - 2) / float(cols))
			out = Image.create_empty(s.x * cols, s.y * rows, false, Image.FORMAT_RGB8)
		var n: int = i - 2
		out.blit_rect(img, Rect2i(Vector2i.ZERO, s), Vector2i(n % cols, n / cols) * s)
	quit(0 if out != null and out.save_png(args[0]) == OK else 1)
