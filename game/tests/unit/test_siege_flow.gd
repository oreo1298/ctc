# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## A real siege on the real stage: two taps fire, a third brings the camera
## home, and the tea break can always be ended.

const SIEGE: PackedScene = preload("res://siege/siege.tscn")

var siege: Siege


func before_each() -> void:
	Game.cli["no-save"] = "true"
	Game.seen_intro = "greenmantle-keep"
	Game.replay = {}
	Game.castle_id = "greenmantle-keep"
	siege = SIEGE.instantiate()
	add_child_autofree(siege)
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.READY, 6.0)


func after_each() -> void:
	get_tree().paused = false
	Game.cli.erase("no-save")
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60


func test_two_taps_fire_and_a_third_goes_home() -> void:
	assert_eq(siege.phase, Siege.Phase.READY)
	assert_eq(siege.camera.mode, StageCamera.Mode.HOME)
	siege.tap()
	assert_eq(siege.phase, Siege.Phase.SWING, "the first tap swings")
	await wait_seconds(1.0)
	siege.tap()
	await wait_until(func() -> bool: return siege.sim.shots_fired == 1, 2.0)
	assert_eq(siege.sim.shots_fired, 1, "the second lets go")
	await wait_until(func() -> bool: return siege.camera.mode != StageCamera.Mode.HOME, 2.0)
	assert_ne(siege.camera.mode, StageCamera.Mode.HOME, "the camera goes after the shot")
	await wait_seconds(0.6)
	siege.tap()
	assert_eq(siege.phase, Siege.Phase.READY, "a tap skips the wait")
	assert_eq(siege.camera.mode, StageCamera.Mode.HOME)


func test_a_slow_machine_keeps_its_camera() -> void:
	siege.camera.shaky = true
	siege.camera.punch(9.0)
	for i: int in 40:
		siege.camera.show_frame(1.0 / 8.0)
	assert_true(siege.camera.position.is_finite())
	assert_lt(siege.camera.distance_to_go(), 1.0)
	var at: Vector3 = siege.camera.position
	siege.camera.show_frame(1.0 / 8.0)
	assert_lt(at.distance_to(siege.camera.position), 0.05, "eight frames a second, and calm")


func test_the_camera_comes_home_by_itself() -> void:
	siege.tap()
	await wait_seconds(0.9)
	siege.tap()
	await wait_until(func() -> bool: return siege.sim.shots_fired == 1, 2.0)
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.READY, 12.0)
	assert_eq(siege.phase, Siege.Phase.READY)
	assert_eq(siege.camera.mode, StageCamera.Mode.HOME)


func test_the_tea_break_ends() -> void:
	siege.pause()
	assert_true(get_tree().paused)
	var card: PauseCard = siege.hud.find_children("*", "PauseCard", true, false)[0]
	assert_true(card.can_process())
	card.open_settings()
	assert_true(card.back(), "Esc first closes the settings")
	card.resume.emit()
	assert_false(get_tree().paused, "Carry on carries on")
	siege.pause()
	var esc := InputEventAction.new()
	esc.action = "pause"
	esc.pressed = true
	siege.hud._unhandled_input(esc)
	assert_false(get_tree().paused, "so does Esc")
	siege.tap()
	assert_eq(siege.phase, Siege.Phase.SWING, "and the siege goes on")


func test_a_win_can_be_hurried_along() -> void:
	for a: SimActor in siege.sim.actors:
		if a.is_target:
			a.go_out(&"boulder")
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.WON, 2.0)
	assert_eq(siege.phase, Siege.Phase.WON)
	await wait_seconds(0.8)
	siege.tap()
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.REPLAY, 0.5)
	assert_eq(siege.phase, Siege.Phase.REPLAY, "a tap goes on to the replay")
	await wait_seconds(1.2)
	siege.tap()
	await wait_until(func() -> bool: return siege.phase == Siege.Phase.RESULT, 4.0)
	assert_eq(siege.phase, Siege.Phase.RESULT, "and another to the dispatch")


## Somebody who leaves the game while the castle is still settling must not
## come back to a curtain that never opens.
func test_a_pause_waits_for_the_curtain() -> void:
	siege.free()
	siege = SIEGE.instantiate()
	add_child_autofree(siege)
	siege.pause()
	assert_false(get_tree().paused, "the castle goes on settling")
	# Not GUT's own waits: those stand still while the game is paused.
	var frames: int = 0
	while frames < 600 and not (get_tree().paused and siege.hud._curtain.amount == 0.0):
		frames += 1
		await get_tree().process_frame
	assert_true(get_tree().paused, "then it pauses")
	assert_eq(siege.hud._curtain.amount, 0.0, "with the curtain open")
	siege.hud.close_pause()
	assert_false(get_tree().paused)
	get_tree().paused = false
