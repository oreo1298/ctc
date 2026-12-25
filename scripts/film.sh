#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Render chosen moments of a siege to PNG files, with the real renderer. On a
# machine without a screen or GPU it uses Xvfb and software Vulkan (slow:
# seconds per frame).
#   scripts/film.sh OUT_DIR [--castle=ID] [--shots=...] [--at=90,300] [...]
# SIZE=1280x720, METHOD=forward_plus|mobile|gl_compatibility and FPS=60 (pictures
# per second of play) set the rest.
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
out="${1:?usage: scripts/film.sh OUT_DIR [options]}"
shift
mkdir -p "${out}"
out="$(cd "${out}" && pwd)"
size="${SIZE:-1280x720}"
if [[ -z ${DISPLAY:-} && -z ${WAYLAND_DISPLAY:-} ]]; then
	command -v Xvfb >/dev/null || {
		echo "film.sh: no display, and Xvfb is not installed" >&2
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
method="${METHOD:-forward_plus}"
driver=()
# Mesa's software Vulkan optimises the lights out of some Mobile shaders.
[[ ${method} == mobile ]] && export GALLIVM_PERF="${GALLIVM_PERF:-nopt}"
[[ ${method} == gl_compatibility ]] && driver=(--rendering-driver opengl3)
scripts/godot.sh --display-driver x11 --audio-driver Dummy --rendering-method "${method}" \
	"${driver[@]}" --resolution "${size}" --fixed-fps "${FPS:-60}" --path game \
	"${SCENE:-res://tools/film/film.tscn}" -- "--out=${out}" "$@" || {
	# 137: the film scene ends itself once its last picture is saved.
	code=$?
	((code == 137)) || exit "${code}"
}
