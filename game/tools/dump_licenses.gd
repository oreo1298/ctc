# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends SceneTree
## Writes the engine's own licence and every third-party notice compiled
## into this Godot build to a text file shipped with each package.
##   godot --headless -s res://tools/dump_licenses.gd -- OUT.txt

const NOTICES = preload("res://core/notices.gd")


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("usage: -- OUT.txt")
		quit(2)
		return
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	if f == null:
		printerr("cannot write %s" % args[0])
		quit(1)
		return
	f.store_string(NOTICES.text())
	quit(0)
