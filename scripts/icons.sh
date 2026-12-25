#!/usr/bin/env bash
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Photograph the game's own models for the interface (game/art/icons).
set -Eeuo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
export SCENE=res://tools/film/icons.tscn SIZE=320x200
parts="${ONLY:-ammo,stone,seal king,goat,wendel,hortensia,pumble,knight odo,sybil,edwin,agnes,tobias,griselda,hob
	wilf,barnaby,prudence,osbert,osgar,constance,humphrey matilda,mason,ermintrude,theobald
	frode,sigrun,arvid linnea,ragnar,hedvig torsten,solveig bjarne,thyra
	joost,griet,maarten,fenna pieter,cornelis,lotte saskia,huib,wilhelmina dilys,emlyn,blodwen idris,gethin angharad,emrys myfanwy,ifor,bronwen
	mother,ruprecht,walburga,balduin kunigunde,eberhard,roswitha leberecht,adelbert,irmgard board
	build/piece build/wall,build/top build/room build/site build/sky}"
xargs -n 1 <<<"${parts}" | xargs -P 3 -I{} scripts/film.sh "${1:-game/art/icons}" --only={}
