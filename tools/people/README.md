<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->
# People

The body, the clothes and the movements of everybody in the game are made
here, by scripts, from CC0 sources. You only need this to change them: the
results are in `game/art/people`.

| Script | Does |
|---|---|
| `base.py` | Reads two bodies with the same topology, finds their joints, and works out skin weights |
| `clips.py`, `decode.mjs` | Turn motion clips into one small library on that skeleton |
| `body.py` | One person: shape, face, expressions, painted skin |
| `wardrobe.py` | Cuts clothes, shapes folds and sleeves, drapes skirts and cloaks with Blender's cloth simulation, combs hair |
| `cast.py` | The King, his squire, the knights and the first castle's household, and what they are wearing |
| `relatives.py` | The rest of the King's relatives, and the masons |
| `saffron.py` | The King's father's side: turbans, straw hats, smoked glasses and dyes that have seen too much sun |
| `frost.py` | The King's grandmother's side: wool, fur, knitted zigzags and Grandmother |
| `slim.py` | Packs a finished file to about two thirds of its size, with no visible change |
| `goat.py` | Bernard: sculpted, combed and given a rug |
| `textures.py` | Draws chainmail and strands of hair |
| `rig.py` | The shared skeleton and a small glTF writer |

## What you need

* Blender 4.5 LTS.
* [Human Base Meshes](https://www.blender.org/download/demo-files/) v1.4.1 by
  Blender Studio (Dan Ulrich), CC0.
* A clone of [Mesh2Motion](https://github.com/scottpetrovic/mesh2motion-app)
  (artwork CC0) at `342da14`, and Node with `@gltf-transform/core`,
  `@gltf-transform/extensions`, `@gltf-transform/functions` and
  `meshoptimizer`.
* Pillow and OpenCV for Blender's own Python. They go in a folder of their
  own, so that Blender stays as it was:
  `pip install --no-deps --python-version 3.11 --only-binary=:all: --target LIB pillow opencv-python-headless`

## Making somebody

```bash
blender -b --factory-startup -P tools/people/base.py -- BUNDLE.blend base.npz

SKIN=2048 PYTHONPATH=LIB blender -b --factory-startup --python-use-system-env \
    --python tools/people/cast.py -- base.npz skeleton.json game/art/people wendel
```

That takes about 10 seconds a person. `SKIN` is the width of the skin's
picture; 1024 is enough for soldiers. Look at the result with

```bash
SCENE=res://tools/film/lineup.tscn scripts/film.sh OUT --look=gloom \
    --looks=wendel --mood=calm,panic,joy --close
```

A shape is a handful of numbers from about -1 to 1 (`fat`, `hook`, `sag`, …),
listed at the top of `Body.__init__`. Clothes are described by where they are:
a function that is above 0 inside the garment. An apron, a surcoat or the other
half of a two-coloured tunic is an `overlay`: a second piece laid on the first.

When somebody has changed, take their portrait again with `make icons`.

## Movements

`skeleton.json` and `game/art/people/moves.glb` come from

```bash
node tools/people/decode.mjs MESH2MOTION/static/assets/human/animations clips.json NAME …
python3 -I tools/people/clips.py nodes.json clips.json skeleton.json \
    game/art/people/moves.glb
```

`nodes.json` is the `nodes` list of any one of the clip files. The clips in
the game (some for castles still to come):

```text
idle-a idle-subtle idle-hurt idle-talking idle-listening idle-foldarms
idle-rail idle-rail-call idle-torch idle-lantern polearm-idle spear-throw
spear-thrust overhandthrow throw-ball angry insult reject confused yes
salute clapping cheer-one-arms cheer-two-arms victory victory-fist-pump
pray kneel tired-hunched shiver dizzy defend hit-chest hit-head
hit-knockback freefall sleeping sit-ground-idle sit-ground-crying
sitting-idle sitting-talking sitting-writing sprint jog walk walk-formal
walk-carry drunk-walk crouch-idle crawl hammering mining shovel-dig
chop-wood rope-pull push pick-up singing guitar-playing drumming
fishing-reel consume farm-watering climb-ladder bow-pull bow-release
bow-pull-hold dance-charleston dance-simple
```
