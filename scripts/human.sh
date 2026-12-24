#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Let a human-like bot play a castle many times and report how it goes.
#   scripts/human.sh CASTLE [--runs=24] [--first=0] [--error=20] [--ammo=boulder,...] [--codes]
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
castle="${1:?usage: scripts/human.sh CASTLE [options]}"
shift
runs=24
start=0
rest=()
codes=()
for a in "$@"; do
	case "${a}" in
		--runs=*) runs="${a#*=}" ;;
		--first=*) start="${a#*=}" ;;
		--codes) codes=(--codes) ;;
		*) rest+=("${a}") ;;
	esac
done
jobs="$(nproc)"
((jobs > runs)) && jobs="${runs}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
for ((j = 0; j < jobs; j++)); do
	n=$((runs / jobs + (j < runs % jobs ? 1 : 0)))
	# Every worker plays its own games: the seeds must not overlap.
	first=$((start + j * (runs / jobs) + (j < runs % jobs ? j : runs % jobs)))
	scripts/godot.sh --headless --fixed-fps 60 --path game res://tools/bot/human.tscn -- \
		"--castle=${castle}" "--runs=${n}" "--first=${first}" "${rest[@]}" >"${tmp}/${j}" 2>&1 &
done
wait
grep -hE "ERROR|error:|  shot" "${tmp}"/* | head -80 || true
grep -h "^\[run\]" "${tmp}"/* | sed 's/^\[run\] //' | python3 tools/human_report.py "${castle}" "${codes[@]}"
