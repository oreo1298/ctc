#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
# Records the real game, picture and sound, to an .avi file:
#   scripts/record.sh OUT.avi [game options]
#   scripts/record.sh siege.avi --demo=boulder:3:0.55,keg:4:0.61 --quit-after=20
# With --sound-only the 3D picture is skipped, which is quick even without a
# graphics card. Environment: SIZE (1280x720), FPS (60).
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:?usage: scripts/record.sh OUT.avi [game options]}"
shift
mkdir -p "$(dirname "${out}")"
out="$(cd "$(dirname "${out}")" && pwd)/$(basename "${out}")"
size="${SIZE:-1280x720}"
if [[ -z ${DISPLAY:-} && -z ${WAYLAND_DISPLAY:-} ]]; then
	command -v Xvfb >/dev/null || {
		echo "record.sh: no display, and Xvfb is not installed" >&2
		exit 1
	}
	exec {fd}<> <(:)
	Xvfb -displayfd "${fd}" -screen 0 "${size}x24" >/dev/null 2>&1 &
	xvfb=$!
	trap 'kill "$xvfb" 2>/dev/null || true' EXIT
	read -r number <&"${fd}"
	export DISPLAY=":${number}"
	lvp="/usr/share/vulkan/icd.d/lvp_icd.json"
	[[ -e ${lvp} && -z ${VK_ICD_FILENAMES:-} && ! -e /dev/dri ]] && export VK_ICD_FILENAMES="${lvp}"
fi
scripts/godot.sh --write-movie "${out}" --fixed-fps "${FPS:-60}" --resolution "${size}" --path game -- --no-save "$@"
