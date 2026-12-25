# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Notices
extends RefCounted
## The licences of everything the game is built on, in full. They have to
## travel with it: packages carry them as a file (tools/dump_licenses.gd), and
## the settings show them, for phones.

const RULE: int = 72
const FILES: Dictionary = {
	"godot-rapier (physics, https://github.com/appsinacup/godot-rapier-physics)":
	["res://addons/godot-rapier2d/LICENSE", "res://addons/godot-rapier2d/THIRDPARTY.txt"],
	"Fraunces and Nunito (lettering)":
	["res://fonts/Fraunces-OFL.txt", "res://fonts/Nunito-OFL.txt"],
}


static func text() -> String:
	var out: PackedStringArray = []
	_head(out, "Godot Engine %s (https://godotengine.org)" % Engine.get_version_info()["string"])
	out.append(Engine.get_license_text())
	_head(out, "Third-party components compiled into the Godot Engine")
	for c: Dictionary in Engine.get_copyright_info():
		out.append("")
		out.append("%s" % c.get("name", ""))
		for part: Dictionary in c.get("parts", []):
			for line: String in part.get("copyright", PackedStringArray()):
				out.append("  Copyright %s" % line)
			out.append("  License: %s" % part.get("license", ""))
	_head(out, "Licence texts")
	var licenses: Dictionary = Engine.get_license_info()
	var names: Array = licenses.keys()
	names.sort()
	for n: Variant in names:
		out.append("")
		out.append("----- %s -----" % n)
		out.append(str(licenses[n]))
	for what: String in FILES:
		_head(out, what)
		for path: String in FILES[what]:
			if FileAccess.file_exists(path):
				out.append(FileAccess.get_file_as_string(path))
	return "\n".join(out) + "\n"


static func _head(out: PackedStringArray, what: String) -> void:
	if not out.is_empty():
		out.append("")
	out.append(what)
	out.append("=".repeat(RULE))
