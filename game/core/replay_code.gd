# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name ReplayCode
extends RefCounted
## A whole siege in a line of text: "SR1.<castle>.<shots>.<check>". The
## simulation is deterministic, so the shots are the replay.
##
## A shot is the ticks since the shot before, the ammo, the stones on the
## counterweight and the release phase; a trick adds when it was used.

const TAG: String = "SR1"
const MAX_SHOTS: int = 200


static func encode(castle_id: String, journal: Array[Dictionary]) -> String:
	var out := PackedStringArray()
	var last: int = 0
	for j: Dictionary in journal:
		var dt: int = int(j["t"]) - last
		last = int(j["t"])
		if j["what"] == "trick":
			out.append("%d~" % dt)
		else:
			out.append(
				(
					"%d%s%d_%d"
					% [
						dt,
						str(j["ammo"]).left(3),
						int(j["load"]),
						roundi(float(j["phase"]) * 10000.0)
					]
				)
			)
	var body: String = "%s.%s.%s" % [TAG, castle_id, "-".join(out)]
	return body + "." + _check(body)


## {"castle", "journal", "error"}; error is "" when all is well.
static func decode(code: String) -> Dictionary:
	var bad: Dictionary = {
		"castle": "",
		"journal": [] as Array[Dictionary],
		"error": I18n.tr_noop("This is not a replay code."),
	}
	var f: PackedStringArray = code.strip_edges().split(".")
	if f.size() != 4 or f[0] != TAG or code.length() > 8000:
		return bad
	if _check("%s.%s.%s" % [f[0], f[1], f[2]]) != f[3]:
		bad["error"] = I18n.tr_noop("The replay code is incomplete or has a typo in it.")
		return bad
	if not f[1].is_valid_filename() or f[1].contains("/"):
		return bad
	var by_short: Dictionary = {}
	for a: Dictionary in Data.ammo:
		by_short[str(a["id"]).left(3)] = str(a["id"])
	var journal: Array[Dictionary] = []
	var t: int = 0
	var shot := RegEx.create_from_string("^(\\d+)([a-z]{3})([1-5])_(\\d{1,5})$")
	for s: String in f[2].split("-", false):
		if journal.size() > MAX_SHOTS * 2:
			return bad
		if s.ends_with("~"):
			t += s.to_int()
			journal.append({"t": t, "what": "trick"})
			continue
		var m: RegExMatch = shot.search(s)
		if m == null or not by_short.has(m.get_string(2)):
			return bad
		t += m.get_string(1).to_int()
		(
			journal
			. append(
				{
					"t": t,
					"what": "fire",
					"ammo": by_short[m.get_string(2)],
					"load": m.get_string(3).to_int(),
					"phase": clampf(m.get_string(4).to_int() / 10000.0, 0.0, 1.0),
				}
			)
		)
	return {"castle": f[1], "journal": journal, "error": ""}


static func _check(body: String) -> String:
	return body.sha256_text().left(6)
