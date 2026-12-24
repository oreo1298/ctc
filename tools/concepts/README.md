<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: MIT
-->
# Concept: realistic people

A draft, kept only until the art direction is chosen (DESIGN.md §10,
2026-12-24). Nothing here is used by the game.

- `people.py` dresses the realistic man from Blender Studio's *Human Base
  Meshes* bundle v1.4.1 (Dan Ulrich, CC0) as a knight or a king, with cloth
  simulated in Blender 4.5:
  `blender -b --factory-startup -P people.py -- BUNDLE.blend OUT.glb king|knight PREVIEW.png`
- `mail.py` computes a tile of chainmail: `python3 -I mail.py OUT_DIR`
- `people.gd` puts both in a stage in place of the puppets: `dress(stage)`

The figures stand still: they still need a skeleton, the five animations,
faces that move and lighter meshes.
