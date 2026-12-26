#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# The benchmark plays its siege several times in a row. Every one of them has to
# be watched from beginning to end, not only the first.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
out="$(mktemp -d)"
trap 'rm -rf "${out}"' EXIT
scripts/godot.sh --throwaway --headless --fixed-fps 60 --path game \
	res://tools/benchmark/benchmark.tscn -- --no-save --tiers=low "--out=${out}/report.md" \
	>"${out}/log" 2>&1 || {
	cat "${out}/log" >&2
	exit 1
}
runs="$(sed -n 's/^\[benchmark\] low, .*: \([0-9]*\) frames.*/\1/p' "${out}/log")"
read -r first second <<<"$(tr '\n' ' ' <<<"${runs}")"
if ((first < 1000 || second < 1000)); then
	echo "FAIL: the benchmark saw ${first} and ${second} frames of the same siege" >&2
	exit 1
fi
echo "ok: the benchmark sees every siege it plays (${first} and ${second} frames)"
