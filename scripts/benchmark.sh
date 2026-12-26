#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# How fast does Siegefall draw on this machine? Plays one recorded siege on
# every quality tier, full screen and uncapped, and saves a report to
# build/benchmark.md. Takes about three minutes; leave the machine alone.
#   scripts/benchmark.sh [--size=3840x2160] [--tiers=high,medium,low]
# High is drawn at 4K, medium at 1440p and low at 1080p, whatever the size of the
# screen. --size draws them all at one size instead.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
case "${1:-}" in
-h | --help)
	sed -n '5,11s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
	exit 0
	;;
*) ;;
esac
mkdir -p build
rm -f build/benchmark.md
scripts/godot.sh --path game --fullscreen --disable-vsync res://tools/benchmark/benchmark.tscn -- \
	--no-save "--out=${PWD}/build/benchmark.md" "$@" | grep -v "^Godot\|^Vulkan\|^Initialize\|PHYSICS ENGINE\|^$" || true
[[ -s build/benchmark.md ]] || {
	echo "benchmark.sh: no report was written" >&2
	exit 1
}
if grep -q "nothing measured" build/benchmark.md; then
	echo "benchmark.sh: the measurement failed, please report it with build/benchmark.md" >&2
	exit 1
fi
