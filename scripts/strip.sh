#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Turns a siege into a film strip: the last shot's swing, flight, impact,
# collapse, the win, the replay and the dispatch, as the player sees them. If
# the castle still holds, the collapse in four pictures instead.
#   scripts/strip.sh OUT.png REPLAY_CODE
# SIZE=1280x720 is the size of each picture. Slow without a graphics card.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
out="${1:?usage: scripts/strip.sh OUT.png REPLAY_CODE}"
code="${2:?usage: scripts/strip.sh OUT.png REPLAY_CODE}"
mkdir -p "$(dirname "${out}")"
out="$(cd "$(dirname "${out}")" && pwd)/$(basename "${out}")"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

# When does everything happen? The same siege, without the picture.
scripts/godot.sh --headless --fixed-fps 60 --path game -- --no-save --verbose \
	"--replay=${code}" --quit-on=result "--quit-after=${LONGEST:-90}" >"${tmp}/log" 2>&1 || true
times="$(awk '
	$1 != "[siege]" { next }
	$3 == "fired" && !$4 { fired = $2; hit = 0 }
	$3 == "impact" && !$4 && !hit { hit = $2 }
	$3 == "won" && !$4 { won = $2 }
	$3 == "fired" && $4 { again = $2 }
	$3 == "won" && $4 { rewon = $2 }
	$3 == "result" { result = $2 }
	END {
		# Not before the curtain is open.
		first = fired - 0.4 < 2.35 ? 2.35 : fired - 0.4
		if (!fired) exit 1
		if (!result) {
			if (!hit) exit 1
			print first, fired + (hit - fired) * 0.55, hit + 0.08, hit + 0.5, hit + 1.0, hit + 1.7
			exit
		}
		if (!hit) hit = won - 0.1
		print first, fired + (hit - fired) * 0.55, hit + 0.08, hit + 0.75, \
			won + 0.5, again + 0.3, rewon + 0.4, result + 3.6
	}' "${tmp}/log")" || {
	echo "strip.sh: nothing happens in this siege" >&2
	exit 1
}
shots=""
last=0
n=0
for t in ${times}; do
	n=$((n + 1))
	shots+="${shots:+,}${t}:${tmp}/${n}.png"
	last="${t}"
done
SCENE=res://scenes/boot/boot.tscn scripts/film.sh "${tmp}" --no-save "--replay=${code}" \
	"--screenshots=${shots}" "--quit-after=$(awk -v t="${last}" 'BEGIN { print t + 0.2 }')" \
	>"${tmp}/film" 2>&1 || true
# shellcheck disable=SC2312
scripts/godot.sh --headless --path game -s res://tools/film/sheet.gd -- "${out}" 2 \
	$(seq -f "${tmp}/%g.png" 1 "${n}") >/dev/null 2>&1
echo "${out}"
