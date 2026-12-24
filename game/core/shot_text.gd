# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ShotText
extends RefCounted
## A shot as a developer types it: "ammo:stones:phase[@trick ticks]",
## e.g. "boulder:3:0.552" or "keg:4:0.6@70".


static func parse(s: String) -> Dictionary:
	var out: Dictionary = {"ammo": "boulder", "load": 3, "phase": 0.0, "trick": -1}
	var body: String = s.get_slice("@", 0)
	if s.contains("@"):
		out["trick"] = s.get_slice("@", 1).to_int()
	var f: PackedStringArray = body.split(":")
	if f.size() == 3:
		out["ammo"] = f[0]
		out["load"] = f[1].to_int()
	out["phase"] = f[f.size() - 1].to_float()
	return out


static func write(shot: Dictionary) -> String:
	var s: String = "%s:%d:%.4f" % [shot["ammo"], shot["load"], shot["phase"]]
	return s if int(shot["trick"]) < 0 else "%s@%d" % [s, shot["trick"]]
