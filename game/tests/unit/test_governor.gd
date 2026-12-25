# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
extends GutTest
## The sharpness governor, tried on graphics cards that do not exist.

## Milliseconds that do not depend on the resolution.
const FIXED_MS: float = 2.0


## Plays `seconds` on a card that needs `full_ms` for the pixels of a full
## picture, on a screen with vertical sync. Returns how often the scale moved.
func _play(g: Governor, full_ms: float, seconds: float, cpu_ms: float = 3.0) -> int:
	var moved: int = 0
	var t: float = 0.0
	var due: float = 1000.0 / g.target
	while t < seconds * 1000.0:
		var gpu: float = FIXED_MS + full_ms * g.scale * g.scale
		# The screen waits for the next refresh.
		var frame: float = ceilf(maxf(gpu, cpu_ms) / due - 0.001) * due
		moved += int(g.feed(frame, gpu))
		t += frame
	return moved


func test_a_fast_card_is_left_alone() -> void:
	var g := Governor.new()
	assert_eq(_play(g, 8.0, 60.0), 0)
	assert_eq(g.scale, 1.0)


func test_a_slow_card_gets_there_quickly_and_stays() -> void:
	for full: float in [16.0, 22.0, 30.0, 40.0]:
		var g := Governor.new()
		_play(g, full, 6.0)
		var ms: float = FIXED_MS + full * g.scale * g.scale
		assert_lt(ms, 1000.0 / 60.0, "%s ms: in time at %s" % [full, g.scale])
		assert_lt(_play(g, full, 120.0), 5, "%s ms: no to and fro" % full)
		assert_false(g.beaten)


func test_it_comes_back_when_things_calm_down() -> void:
	var g := Governor.new()
	_play(g, 40.0, 5.0)
	assert_lt(g.scale, 0.8)
	g.forget()
	_play(g, 6.0, 60.0)
	assert_eq(g.scale, 1.0)


func test_a_hopeless_card_says_so() -> void:
	var g := Governor.new()
	_play(g, 90.0, 20.0)
	assert_eq(g.scale, 0.5)
	assert_true(g.beaten)


func test_a_slow_processor_is_not_the_pictures_fault() -> void:
	var g := Governor.new()
	assert_eq(_play(g, 6.0, 30.0, 25.0), 0)
	assert_eq(g.scale, 1.0)


func test_no_measurements_no_opinions() -> void:
	var g := Governor.new()
	var moved: int = 0
	for i: int in 500:
		moved += int(g.feed(40.0, 0.0))
	assert_eq(moved, 0)
	assert_eq(g.scale, 1.0)


func test_what_was_too_much_is_remembered() -> void:
	var was: Array = [Settings.quality, Settings.learned, Settings.path_override]
	Settings.path_override = "user://test_settings.cfg"
	Settings.quality = "auto"
	Settings.learned = "Somebody else's card=0"
	var before: StageLight.Tier = Quality.tier()
	Quality.too_much()
	if before == StageLight.Tier.LOW:
		assert_eq(Quality.tier(), before, "there is nothing below")
	else:
		assert_eq(int(Quality.tier()), before - 1)
	Settings.quality = "high"
	assert_eq(Quality.tier(), StageLight.Tier.HIGH, "but what somebody chose is chosen")
	Settings.quality = was[0]
	Settings.learned = was[1]
	Settings.path_override = was[2]
	DirAccess.remove_absolute("user://test_settings.cfg")
