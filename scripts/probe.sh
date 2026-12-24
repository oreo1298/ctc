#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Run a castle headless and print what happens (game/tools/probe/probe.gd).
#   scripts/probe.sh CASTLE [--shots=ammo:stones:phase,...] [--ticks=N]
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
castle="${1:?usage: scripts/probe.sh CASTLE [options]}"
shift
exec scripts/godot.sh --headless --fixed-fps 60 --path game res://tools/probe/probe.tscn \
	-- "--castle=${castle}" "$@"
