#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# How fast does Siegefall draw on this machine? Plays one recorded siege on
# every quality tier, full screen and uncapped, and saves a report to
# build/benchmark.md. The same siege comes round six times, twice for every tier,
# in about three minutes. Leave the machine alone until it ends by itself.
#   scripts/benchmark.sh [--size=3840x2160] [--tiers=high,medium,low] [--deep]
# High is drawn at 4K, medium at 1440p and low at 1080p, whatever the size of the
# screen. --size draws them all at one size instead.
# --deep looks at High only, and at what each part of the picture costs. That
# takes about five minutes, and the picture stands still twice for a minute.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
deep=0
args=()
for a in "$@"; do
	case "${a}" in
	-h | --help)
		sed -n '5,14s/^# \{0,1\}//p' "${BASH_SOURCE[0]}"
		exit 0
		;;
	--deep) deep=1 ;;
	*) args+=("${a}") ;;
	esac
done
report="${PWD}/build/benchmark.md"
mkdir -p build
rm -f "${report}"

play() {
	local engine=()
	[[ "$1" == --gpu-profile ]] && engine=(--gpu-profile) && shift
	scripts/godot.sh --path game --fullscreen --disable-vsync "${engine[@]}" \
		res://tools/benchmark/benchmark.tscn -- --no-save "--out=${report}" "$@" |
		grep -v "^Godot\|^Vulkan\|^Initialize\|PHYSICS ENGINE\|GPU PROFILE\|^	-\|^$" || true
}

if ((deep)); then
	play --tiers=high "${args[@]}"
	play --gpu-profile --tiers=high "${args[@]}" --inside
	play --tiers=high "${args[@]}" --knobs
else
	play "${args[@]}"
fi
[[ -s "${report}" ]] || {
	echo "benchmark.sh: no report was written" >&2
	exit 1
}
if grep -qi "nothing measured" "${report}"; then
	echo "benchmark.sh: the measurement failed, please report it with build/benchmark.md" >&2
	exit 1
fi
echo "The report is in build/benchmark.md."
