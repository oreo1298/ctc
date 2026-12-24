#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Photograph the game's own models for the interface (game/art/icons).
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export SCENE=res://tools/film/icons.tscn SIZE=320x200
for part in ammo,stone,seal king,goat wendel,hortensia,pumble,knight; do
	scripts/film.sh "${1:-game/art/icons}" "--only=${part}" &
done
wait
