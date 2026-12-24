#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# How fast does Siegefall draw on this machine? Plays one recorded siege on
# every quality tier, full screen and uncapped, and saves a report to
# build/benchmark.md. Takes about four minutes; leave the machine alone.
#   scripts/benchmark.sh [--size=3840x2160] [--tiers=high,medium,low]
# --size sets the 3D resolution whatever the size of the screen.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
case "${1:-}" in
-h | --help)
	sed -n '5,10s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
	exit 0
	;;
*) ;;
esac
mkdir -p build
scripts/godot.sh --path game --fullscreen --disable-vsync res://tools/benchmark/benchmark.tscn -- \
	--no-save "--out=${PWD}/build/benchmark.md" "$@" | grep -v "^Godot\|^Vulkan\|^Initialize\|PHYSICS ENGINE\|^$" || true
[[ -s build/benchmark.md ]] || {
	echo "benchmark.sh: no report was written" >&2
	exit 1
}
