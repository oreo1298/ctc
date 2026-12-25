#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Which ammunition is the best choice at which castle? Fires every kind on the
# rack at a fresh castle, with every counterweight, across the whole swing, with
# and without the third tap, and takes the best that a human thumb would get out
# of it. Then it sends the best boulder after it, because some kinds only prepare
# the way. What is still standing then decides.
#   scripts/choice.sh [--steps=8] [--out=build/choice] [CASTLE …]
# All 48 castles are some 17000 sieges: about an hour and a half on four cores.
# What was measured before is not measured again.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

steps=8
out=build/choice
castles=()
for a in "$@"; do
	case "${a}" in
		--steps=*) steps="${a#*=}" ;;
		--out=*) out="${a#*=}" ;;
		-*)
			sed -n '5,14s/^# \{0,1\}//p' "$0"
			exit 2
			;;
		*) castles+=("${a}") ;;
	esac
done
if ((${#castles[@]} == 0)); then
	mapfile -t castles < <(find game/data/castles -name '*.json' -exec basename {} .json \; | sort)
fi
mkdir -p "${out}"

sweep() {
	local file="$1"
	shift
	[[ -e "${file}" ]] && return
	scripts/godot.sh --headless --fixed-fps 60 --path game res://tools/bot/sweep.tscn -- "$@" 2>&1 |
		grep -a '^\[sweep\]' >"${file}.part" || true
	mv "${file}.part" "${file}"
}
one() {
	local first="$3/$1.$2.first" best
	sweep "${first}" "--castle=$1" "--ammo=$2" "--steps=$4" --tricks
	best="$(python3 -I tools/choice_report.py --best "${first}")"
	sweep "$3/$1.$2.then" "--castle=$1" --ammo=boulder "--steps=$4" "--after=${best}"
}
export -f sweep one

# shellcheck disable=SC2016
for c in "${castles[@]}"; do
	python3 -I -c 'import json, sys
print(*json.load(open(sys.argv[1]))["supply"], sep="\n")' "game/data/castles/${c}.json" |
		sed "s/^/${c} /"
done | xargs -P "$(nproc)" -L1 bash -c 'one "$2" "$3" "$0" "$1"' "${out}" "${steps}"

python3 -I tools/choice_report.py "${out}" "${castles[@]}"
