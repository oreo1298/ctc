<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Roadmap

## 2.0 (branch `siegefall-2.0`)

| # | Step | Status |
|---|---|---|
| 1 | Build fix and engine upgrade; simulation/presentation split; art direction | **done** |
| 2 | One castle, completely finished: Greenmantle Keep | **done** |
| 3 | Stop and show it; a darker, more realistic direction chosen | **done** |
| 4a | The rest of Greenmantle; war table, trophies and the yard | **done** |
| 4b | Saffron Reach (castles 9 to 16) | **done** |
| 4c | Frostfang (castles 17 to 24) | **done** |
| 4d | Mirefen (castles 25 to 32) | **done** |
| 4e | Cinderreach (castles 33 to 40) | **done** |
| 4f | Skyreach (castles 41 to 48) and the end of the campaign | **done** |
| 5a | The drawing office: castles of your own, with the new look and parts | **done** |
| 5b | Performance tiers | built; High at 4K on a 4090 holds 149 fps on average, but not yet 120 in its slowest moments; Low not measured on integrated graphics |
| 5c | Packages for Linux and Windows | **done**, nothing published |
| 5d | iOS | **done**, not run on a device |

## 1.0 (classic)

Milestones are worked in order. Each ends with a commit and a short summary.

| # | Milestone | Status |
|---|---|---|
| 0 | Research, DESIGN.md, repo, pinned Godot, Makefile, CI skeleton, licences | **done** |
| 1 | Physics benchmark → engine choice. Vertical slice: one level, two-tap trebuchet, boulder, wood + stone, king + knight, win screen with medals, `make run`, screenshots | **done** |
| 2 | Destruction + juice: damage/cracks/fracture (Voronoi vs. pre-broken benchmark), all materials, particles, camera, slow-mo, audio | **done** |
| 3 | Content + accessibility: all ammo & enemies, 3 realms × 12 levels, progression, saves (versioned, migrations), settings, one-button mode, reduced shake/flash, non-colour material cues, text scaling; validator bot + auto par | **done** |
| 4 | Castle editor + share codes | **done** |
| 5 | Linux packaging (AppImage, Flatpak, deb, rpm, AUR ×2, Nix), install/uninstall, container CI; Windows zip + NSIS | **done** |
| 6 | iOS CI (unsigned archive), docs/IOS.md, touch polish, haptics, safe areas | **done** |
| 7 | Performance, polish, release candidate | **done**: 1.0.0-rc.1 (not published yet) |
| + | Expansion: 3 more realms × 12 harder levels, powder stores, wind, music | **done** |

## After 1.0 (ideas, not promises)

* More realms through community level packs (the realm format is already
  pluggable).
* More languages.
