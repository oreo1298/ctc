# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The map on the table: where everything stands and what can be picked.

const TABLE: PackedScene = preload("res://siege/war_table.tscn")

var _was: SaveGame
var _was_castle: String


func before_each() -> void:
	_was = Game.save
	_was_castle = Game.castle_id
	Game.save = SaveGame.new()
	Game.castle_id = ""
	Game.first_win = ""


func after_each() -> void:
	Game.save = _was
	Game.castle_id = _was_castle
	Game.first_win = ""


func _win(n: int) -> void:
	for id: String in Campaign.order().slice(0, n):
		Game.save.record_castle(id, {"medal": "gold", "shots": 2, "score": 100})


func _table() -> WarTable:
	var t: WarTable = TABLE.instantiate()
	add_child_autofree(t)
	return t


func test_every_castle_is_on_the_map_and_no_two_touch() -> void:
	var t := _table()
	assert_eq(t._models.size(), Campaign.order().size())
	var ids: Array = t._models.keys()
	for i: int in ids.size():
		var p: Vector3 = t._models[ids[i]].position
		assert_between(p.x, -Tent.MAP.x * 0.5, Tent.MAP.x * 0.5)
		assert_between(p.z, -Tent.MAP.y * 0.5, Tent.MAP.y * 0.5)
		for j: int in i:
			assert_gt(p.distance_to(t._models[ids[j]].position), 0.2, "%s, %s" % [ids[i], ids[j]])


func test_it_opens_on_the_next_castle() -> void:
	_win(2)
	assert_eq(_table().selected, Campaign.order()[2])


func test_beaten_castles_carry_a_flag_and_a_seal() -> void:
	_win(2)
	var t := _table()
	for i: int in Campaign.order().size():
		var m: Node3D = t._models[Campaign.order()[i]]
		assert_eq(m.has_node("Flag"), i < 2)
		assert_eq(m.has_node("Seal"), i < 2)
		assert_eq(m.has_node("Pawns"), i >= 2)


func test_every_castle_can_be_looked_at_but_not_besieged() -> void:
	var t := _table()
	t._busy = false
	t.select(Campaign.order()[0])
	assert_false(t._card._go.disabled)
	for i: int in range(1, Campaign.order().size()):
		t.step(1)
		assert_eq(t.selected, Campaign.order()[i])
		assert_true(t._card._go.disabled, t.selected)
	t.step(1)
	assert_eq(t.selected, Campaign.order()[0], "round again")


func test_a_first_win_moves_the_war_on() -> void:
	_win(1)
	Game.first_win = Campaign.order()[0]
	Game.castle_id = Campaign.order()[0]
	var t := _table()
	assert_true(t._models[Campaign.order()[0]].has_node("Pawns"), "it has not fallen yet")
	t._hurry = true
	for i: int in 40:
		await get_tree().process_frame
	assert_eq(t.selected, Campaign.order()[1])
	assert_true(t._models[Campaign.order()[0]].has_node("Flag"))
	assert_true(t._card.visible)
	assert_false(t._busy)
	assert_eq(Game.first_win, "", "only once")
