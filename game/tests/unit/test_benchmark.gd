# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## What the benchmark says about a machine has to be true.

const Benchmark: GDScript = preload("res://tools/benchmark/benchmark.gd")
const FOUR_K := Vector2i(3840, 2160)


func _run(frames: int, p99: float, size: Vector2i = FOUR_K, whole: bool = true) -> Dictionary:
	return {"frames": frames, "p99": p99, "size": size, "whole": whole}


func test_no_frames_are_no_success() -> void:
	var said: String = Benchmark.verdict("high", _run(0, 0.0), true)
	assert_string_contains(said, "nothing measured")
	assert_false(said.contains("**met**"))
	assert_false(Benchmark.is_sound(_run(5000, 4.0, FOUR_K, false)), "stopped half way")


func test_a_goal_is_met_or_not() -> void:
	assert_string_contains(Benchmark.verdict("high", _run(5000, 6.0), true), "**met**")
	assert_string_contains(Benchmark.verdict("high", _run(5000, 9.0), true), "**not met**")


func test_a_smaller_picture_proves_nothing() -> void:
	var said: String = Benchmark.verdict("high", _run(5000, 4.0, Vector2i(2560, 1440)), true)
	assert_string_contains(said, "cannot be said")


func test_a_big_card_does_not_speak_for_small_ones() -> void:
	var r: Dictionary = _run(5000, 4.0, Vector2i(1920, 1080))
	assert_string_contains(Benchmark.verdict("low", r, true), "still open")
	assert_string_contains(Benchmark.verdict("low", r, false), "**met**")


func test_the_pace_of_the_screen_is_noticed() -> void:
	assert_true(Benchmark.is_capped(6.95, 144.0))
	assert_false(Benchmark.is_capped(4.0, 144.0))
	assert_false(Benchmark.is_capped(4.0, -1.0), "nobody knows how fast the screen is")


func test_no_clock_makes_no_table() -> void:
	var zeros: Dictionary = {"whole": 0.0, "wobble": 0.0, "no blur": 0.0}
	var some: Dictionary = {"whole": 7.0, "wobble": 0.1, "no blur": 0.5}
	assert_string_contains(Benchmark.knob_table("high", zeros, zeros), "Nothing measured")
	assert_string_contains(Benchmark.knob_table("high", some, {}), "Nothing measured")
	assert_string_contains(Benchmark.knob_table("high", some, some), "| no blur | 0.50 | 0.50 |")
	assert_string_contains(
		Benchmark.step_table("high", [] as Array[Dictionary]), "Nothing measured"
	)
