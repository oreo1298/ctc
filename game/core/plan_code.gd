# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name PlanCode
extends RefCounted
## Castles as text (docs/LEVEL_FORMAT.md, "Plans").
##
##   SF2.<payload>.<check>
##
## The same envelope as the classic SF1 codes, which still open here: they are
## built again with today's materials. The payload is base64url of deflated
## JSON: numbers in centimetres, and every name once, in a table of its own,
## so that later versions may add things without renumbering anything.
## Whatever comes out goes through CastlePlan.clean.

const TAG: String = "SF2"


static func encode(plan: Dictionary) -> String:
	var bytes: PackedByteArray = JSON.stringify(_pack(plan)).to_utf8_buffer()
	var payload: String = ShareCode._b64url(bytes.compress(FileAccess.COMPRESSION_DEFLATE))
	return "%s.%s.%s" % [TAG, payload, ShareCode._check(payload)]


## {"plan": Dictionary, "error": String, "old": bool}
static func decode(code: String) -> Dictionary:
	var text: String = ""
	for c: String in code.strip_edges():
		if not c in [" ", "\n", "\r", "\t"]:
			text += c
	if text.begins_with(ShareCode.TAG + "."):
		var was: Dictionary = ShareCode.decode(text)
		if not bool(was["ok"]):
			return _no(str(was["error"]))
		return {"plan": OldPlan.convert(was["level"]), "error": "", "old": true}
	if text.length() > ShareCode.MAX_CODE_CHARS:
		return _no(I18n.tr_noop("That code is too long."))
	var parts: PackedStringArray = text.split(".")
	if parts.size() != 3 or parts[0] != TAG:
		return _no(I18n.tr_noop("That is not a castle code. They start with SF2."))
	var broken: String = I18n.tr_noop("The code is damaged or incomplete. Copy it again?")
	if (
		parts[1].length() < 8
		or not ShareCode._is_b64url(parts[1])
		or not ShareCode._is_b64url(parts[2])
	):
		return _no(broken)
	if ShareCode._check(parts[1]) != parts[2]:
		return _no(broken)
	var raw: PackedByteArray = ShareCode._unb64url(parts[1])
	if raw.is_empty():
		return _no(broken)
	var json: PackedByteArray = raw.decompress_dynamic(
		ShareCode.MAX_JSON_BYTES, FileAccess.COMPRESSION_DEFLATE
	)
	if json.is_empty():
		return _no(broken)
	var parsed: Variant = JSON.parse_string(json.get_string_from_utf8())
	var plan: Dictionary = _unpack(parsed) if parsed is Dictionary else {}
	if plan.is_empty():
		return _no(I18n.tr_noop("The code uses a newer format than this version of the game."))
	return {"plan": plan, "error": "", "old": false}


static func _no(why: String) -> Dictionary:
	return {"plan": {}, "error": why, "old": false}


static func _cm(v: Variant) -> int:
	return roundi(float(v) * 100.0)


static func _pack(p: Dictionary) -> Dictionary:
	var names: Array = []
	var word := func(s: Variant) -> int:
		if not s in names:
			names.append(s)
		return names.find(s)
	var rooms: Array = []
	for r: Dictionary in p["rooms"]:
		var b: Array = r["box"]
		(
			rooms
			. append(
				[
					_cm(b[0]),
					_cm(b[1]),
					_cm(b[2]),
					_cm(b[3]),
					_cm(r["thick"]),
					word.call(r["wall"]),
					word.call(r["look"]),
					word.call(r["top"]),
					1 if r.has("dark") else 0,
				]
			)
		)
	var pieces: Array = []
	for q: Dictionary in p["pieces"]:
		var row: Array = [
			word.call(q["kind"]),
			_cm(q["at"][0]),
			_cm(q["at"][1]),
			_cm(q["size"][0]),
			_cm(q["size"][1]),
			roundi(float(q.get("rot", 0.0)) * 10.0),
			1 if q.has("nailed") else 0,
		]
		if q["kind"] == CastlePlan.OLD:
			row.append_array([word.call(q["of"]), word.call(q["shape"])])
			for v: Array in q.get("points", []):
				row.append_array([_cm(v[0]), _cm(v[1])])
		pieces.append(row)
	var people: Array = []
	for q: Dictionary in p["people"]:
		people.append(
			[
				word.call(q["who"]),
				_cm(q["at"][0]),
				_cm(q["at"][1]),
				word.call(q["role"]),
				1 if q.has("flip") else 0
			]
		)
	var ground: Array = []
	for v: Array in p["ground"]:
		ground.append_array([_cm(v[0]), _cm(v[1])])
	var supply: Array = []
	for id: String in p["supply"]:
		if id != "boulder":
			supply.append_array([word.call(id), int(p["supply"][id])])
	var out: Dictionary = {
		"v": CastlePlan.VERSION,
		"n": p["name"],
		"k": word.call(p["look"]),
		"g": ground,
		"s": supply,
		"r": rooms,
		"i": pieces,
		"f": people,
		"t": names,
	}
	if not (p["lines"] as Array).is_empty():
		out["l"] = p["lines"]
	if str(p["verdict"]) != "":
		out["e"] = p["verdict"]
	if float(p["wind"]) != 0.0:
		out["w"] = roundi(float(p["wind"]) * 10.0)
	if bool(p["water"]):
		out["a"] = 1
	if p.has("par"):
		out["p"] = int(p["par"]["gold"])
	return out


static func _unpack(d: Dictionary) -> Dictionary:
	if CastlePlan._i(d.get("v")) != CastlePlan.VERSION:
		return {}
	var names: Array = CastlePlan._list(d.get("t"))
	var word := func(i: Variant) -> String:
		var n: int = CastlePlan._i(i)
		return str(names[n]) if n >= 0 and n < names.size() else ""
	var rooms: Array = []
	for v: Variant in CastlePlan._list(d.get("r")):
		var r: Array = CastlePlan._list(v)
		if r.size() < 9:
			continue
		var room: Dictionary = {
			"box": [_m(r[0]), _m(r[1]), _m(r[2]), _m(r[3])],
			"thick": _m(r[4]),
			"wall": word.call(r[5]),
			"look": word.call(r[6]),
			"top": word.call(r[7]),
		}
		if CastlePlan._i(r[8]) == 1:
			room["dark"] = true
		rooms.append(room)
	var pieces: Array = []
	for v: Variant in CastlePlan._list(d.get("i")):
		var r: Array = CastlePlan._list(v)
		if r.size() < 7:
			continue
		var p: Dictionary = {
			"kind": word.call(r[0]),
			"at": [_m(r[1]), _m(r[2])],
			"size": [_m(r[3]), _m(r[4])],
			"rot": CastlePlan._f(r[5]) / 10.0,
			"nailed": CastlePlan._i(r[6]) == 1,
		}
		if p["kind"] == CastlePlan.OLD and r.size() >= 9:
			p["of"] = word.call(r[7])
			p["shape"] = word.call(r[8])
			p["points"] = _pairs(r.slice(9))
		pieces.append(p)
	var people: Array = []
	for v: Variant in CastlePlan._list(d.get("f")):
		var r: Array = CastlePlan._list(v)
		if r.size() >= 5:
			people.append(
				{
					"who": word.call(r[0]),
					"at": [_m(r[1]), _m(r[2])],
					"role": word.call(r[3]),
					"flip": CastlePlan._i(r[4]) == 1
				}
			)
	var supply: Dictionary = {}
	var s: Array = CastlePlan._list(d.get("s"))
	for i: int in range(0, s.size() - 1, 2):
		supply[word.call(s[i])] = s[i + 1]
	return (
		CastlePlan
		. clean(
			{
				"format": CastlePlan.FORMAT,
				"version": CastlePlan.VERSION,
				"id": "shared-" + CastlePlan.slug(str(d.get("n", ""))),
				"name": d.get("n"),
				"lines": d.get("l"),
				"verdict": d.get("e"),
				"look": word.call(d.get("k")),
				"wind": CastlePlan._f(d.get("w")) / 10.0,
				"water": CastlePlan._i(d.get("a")) == 1,
				"ground": _pairs(CastlePlan._list(d.get("g"))),
				"rooms": rooms,
				"pieces": pieces,
				"people": people,
				"supply": supply,
				"par": {"gold": d.get("p")},
			}
		)
	)


static func _m(v: Variant) -> float:
	return CastlePlan._f(v) / 100.0


static func _pairs(flat: Array) -> Array:
	var out: Array = []
	for i: int in range(0, flat.size() - 1, 2):
		out.append([_m(flat[i]), _m(flat[i + 1])])
	return out
