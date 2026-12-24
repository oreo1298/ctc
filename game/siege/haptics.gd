# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Haptics
extends RefCounted
## A thump in the hand, where the hardware has one.


static func thump(strength: float) -> void:
	if not Settings.haptics:
		return
	for pad: int in Input.get_connected_joypads():
		Input.start_joy_vibration(pad, strength * 0.5, strength, 0.12 + 0.2 * strength)
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(int(20 + 45 * strength), clampf(strength, 0.1, 1.0))
