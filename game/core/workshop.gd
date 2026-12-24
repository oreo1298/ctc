# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Workshop
extends RefCounted
## What the trebuchet can wear and how it is paid for (docs/DESIGN.md §5.2).
## Trophies come with the castle they stood in. Everything else costs groats,
## and groats are counted from the best result in every castle: playing one
## again earns the difference and never more, so there is nothing to grind.

const PATH: String = "res://data/workshop.json"
## Things in this slot work as soon as they are owned.
const CREW: String = "crew"

static var _data: Dictionary = {}


static func _book() -> Dictionary:
	if _data.is_empty():
		_data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	return _data


static func slots() -> Array:
	return _book()["slots"]


static func items(slot: String = "") -> Array:
	return (_book()["items"] as Array).filter(
		func(i: Dictionary) -> bool: return slot == "" or i["slot"] == slot
	)


## Empty if there is no such thing.
static func item(id: String) -> Dictionary:
	for i: Dictionary in _book()["items"]:
		if i["id"] == id:
			return i
	return {}


## What the owner of a castle has to hand over.
static func trophy_of(castle_id: String) -> Dictionary:
	for i: Dictionary in _book()["items"]:
		if str(i.get("from", "")) == castle_id:
			return i
	return {}


# ------------------------------------------------------------------- money ---
static func pay_for(record: Dictionary) -> int:
	var pay: Dictionary = _book()["pay"]
	var n: int = mini((record.get("styles", []) as Array).size(), int(pay["styles_most"]))
	return (
		int(pay["win"]) + int(pay.get(str(record.get("medal", "none")), 0)) + n * int(pay["style"])
	)


static func earned(save: SaveGame) -> int:
	var sum: int = 0
	for id: String in save.castles:
		sum += pay_for(save.castles[id])
	return sum


static func spent(save: SaveGame) -> int:
	var sum: int = 0
	for id: String in save.bought:
		sum += int(item(id).get("price", 0))
	return sum


static func purse(save: SaveGame) -> int:
	return maxi(0, earned(save) - spent(save))


# --------------------------------------------------------------- ownership ---
static func owns(save: SaveGame, id: String) -> bool:
	var i: Dictionary = item(id)
	if i.is_empty():
		return false
	if i.has("from"):
		return save.castles.has(str(i["from"]))
	return id in save.bought


static func can_buy(save: SaveGame, id: String) -> bool:
	var i: Dictionary = item(id)
	return i.has("price") and not owns(save, id) and purse(save) >= int(i["price"])


## Pays for it and fits it. False if that is not possible.
static func buy(save: SaveGame, id: String) -> bool:
	if not can_buy(save, id):
		return false
	save.bought.append(id)
	fit(save, id)
	return true


static func fit(save: SaveGame, id: String) -> void:
	if owns(save, id) and item(id)["slot"] != CREW:
		save.fitted[str(item(id)["slot"])] = id


static func take_off(save: SaveGame, slot: String) -> void:
	save.fitted.erase(slot)


## slot -> id, of things that exist, are owned and belong there.
static func fitted(save: SaveGame) -> Dictionary:
	var out: Dictionary = {}
	for slot: String in save.fitted:
		var id: String = str(save.fitted[slot])
		if owns(save, id) and str(item(id)["slot"]) == slot:
			out[slot] = id
	return out


## What all the crew's improvements add up to for one figure.
static func effect(save: SaveGame, what: String, plain: float) -> float:
	var v: float = plain
	for i: Dictionary in items(CREW):
		var does: Dictionary = i.get("does", {})
		if does.has(what) and owns(save, str(i["id"])):
			v = v * float(does[what]) if what == "rewind" else v + float(does[what])
	return v
