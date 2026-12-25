<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Credits

## People

* Siegefall contributors (see `git log`).

## Inspiration

* *Castle Clout* by Liam Bowmers (2008) and *Crush the Castle* by Armor
  Games (2009) started the genre. Siegefall uses **none** of their names,
  characters, art, audio or level layouts.

## Engine and tools

| Component | Licence | Source |
|---|---|---|
| Godot Engine 4.8 | MIT | <https://godotengine.org> |
| godot-rapier 2D v0.36.2 (physics, shipped) | MIT | <https://github.com/appsinacup/godot-rapier-physics> |
| Rapier physics engine (inside godot-rapier) | Apache-2.0 | <https://rapier.rs> |
| godot-rust (inside godot-rapier) | MPL-2.0 | <https://godot-rust.github.io> |
| AppImage type2 runtime 20251108 (inside the AppImage) | MIT | <https://github.com/AppImage/type2-runtime> |
| NSIS (stub inside the Windows installer) | zlib/libpng | <https://nsis.sourceforge.io> |
| GUT 9.7.1 (dev only, not shipped) | MIT | <https://github.com/bitwes/Gut> |
| gdtoolkit (dev only) | MIT | <https://github.com/Scony/godot-gdscript-toolkit> |
| reuse (dev only) | Apache-2.0 / GPL-3.0+ | <https://reuse.software> |
| ShellCheck (dev only) | GPL-3.0 | <https://www.shellcheck.net> |

## Assets

All assets are listed here, including our own. Every file's exact licence is
also machine-readable through REUSE.

| Asset | Author | Licence | Source / how made |
|---|---|---|---|
| `game/icon.svg` | Siegefall contributors | CC-BY-SA-4.0 | hand-written SVG |
| `game/art/characters/*.svg` (king, queen, knight, hostage, crown, tiara, helmet) | Siegefall contributors | CC-BY-SA-4.0 | hand-written SVG |
| `game/art/ui/*.svg` (restart, pause, lock) | Siegefall contributors | CC-BY-SA-4.0 | hand-written SVG |
| `game/art/ui/editor/*.svg` (turn, resize, anchor, copy, delete, flip) | Siegefall contributors | CC-BY-SA-4.0 | hand-written SVG |
| `game/shaders/*` (blocks, terrain, sky, hills) | Siegefall contributors | MIT | procedural shaders |
| `game/fonts/Fraunces.ttf` (headings) | The Fraunces Project Authors | OFL-1.1 | [google/fonts `ofl/fraunces`](https://github.com/google/fonts/tree/main/ofl/fraunces) @ `5bb2873`, licence in `Fraunces-OFL.txt` |
| `game/fonts/Nunito.ttf` (body text) | The Nunito Project Authors | OFL-1.1 | [google/fonts `ofl/nunito`](https://github.com/google/fonts/tree/main/ofl/nunito) @ `5bb2873`, licence in `Nunito-OFL.txt` |

| `game/audio/sfx/*.wav` (89 files: impacts, breaks, trebuchet, royals, UI, jingles) | Siegefall contributors | CC-BY-SA-4.0 | synthesised by `tools/sfx/generate.py` (noise, filters, inharmonic partials, Karplus-Strong strings); regenerate with `make sfx` |
| `game/audio/music/*.wav` (menu theme and a loop for each of the six realms) | Siegefall contributors | CC-BY-SA-4.0 | composed and synthesised by `tools/music/compose.py` (seeded, standard-library Python); regenerate with `make music` |

### 2.0

| Asset | Author | Licence | Source / how made |
|---|---|---|---|
| `game/art/scans/{iron,cloth}*.webp` | [ambientCG](https://ambientcg.com), repainted by Siegefall contributors | CC0-1.0 | Metal021 and Fabric030, evened out |
| `game/art/scans/clouds_*.webp` (the sea of cloud) | Siegefall contributors | CC0-1.0 | marched through a volume of billows by `tools/textures/clouds.py` |
| `game/art/scans/*.webp` (other surfaces and skies) | [Poly Haven](https://polyhaven.com): Dimitrios Savva, Rico Cilliers, Rob Tuytel, Charlotte Baglioni, Jarod Guest, Sergej Majboroda, Greg Zaal, Sergey Rudavin, James Ray Cock, Jenelle van Heerden, Dario Barresi | CC0-1.0 | Rock Boulder Dry, Lichen Rock, Rough Wood, Thatch Roof Angled, Grey Plaster 03, Brown Mud 02 and 03, Withered Grass, Bark Brown 02, Snow 02, Rust Coarse 01, Sand 03, Coast Sand 01, Sandstone Cracks, Medieval Red Brick, Brown Mud Leaves 01, Cliff Side; skies Overcast Soil, The Sky Is On Fire, Kloppenheim 07, Mud Road, Kloofendal Misty Morning, Kloppenheim 02; packed by `tools/textures/scan.py` |
| `game/art/people/*.glb`, `*_skin*.webp` (everybody in the game) | Bodies by Blender Studio (Dan Ulrich); shapes, faces, clothes, hair and skin by Siegefall contributors | CC0-1.0 | [Human Base Meshes](https://www.blender.org/download/demo-files/) v1.4.1, dressed by `tools/people` |
| `game/art/people/goat.glb` (Bernard) | Siegefall contributors | CC0-1.0 | sculpted by `tools/people/goat.py` |
| `game/art/people/bear.glb` (the lodger) | Siegefall contributors | CC0-1.0 | sculpted by `tools/people/bear.py` |
| `game/art/people/turtle.glb` (the island) | Siegefall contributors | CC0-1.0 | sculpted by `tools/people/turtle.py` |
| `game/art/people/stork.glb` (the tenant) | Siegefall contributors | CC0-1.0 | sculpted by `tools/people/stork.py` |
| `game/art/people/moves.glb` (skeleton and movements) | [Mesh2Motion](https://github.com/scottpetrovic/mesh2motion-app) (Scott Petrovic and contributors) | CC0-1.0 | 69 clips at `342da14`, packed by `tools/people/clips.py` |
| `game/art/people/cloth/{linen,wool,velvet,leather}*.webp` | [Poly Haven](https://polyhaven.com) | CC0-1.0 | Rough Linen, Caban, Velour Velvet, Brown Leather, packed by `tools/textures/scan.py` |
| `game/art/people/cloth/{mail,hair}*.webp` | Siegefall contributors | CC0-1.0 | drawn by `tools/people/textures.py` |
| `game/art/icons/*.webp` | Siegefall contributors | CC-BY-SA-4.0 | photographs of the game's own models (`scripts/icons.sh`) |
| `game/art/ui/*.webp` (paper, planks, ribbon, toggles) | Siegefall contributors | CC-BY-SA-4.0 | computed by `tools/ui/paper.py` |
| `game/art/audio/music/**` (five layers per realm, and six stings) | Siegefall contributors | CC-BY-SA-4.0 | composed and arranged in `tools/audio/band.py`, `score_saffron.py`, `score_frostfang.py` and `score_mirefen.py`, played on the sampled instruments below |
| `game/art/audio/foley/*.ogg` (about 200 effects) | Siegefall contributors | CC-BY-SA-4.0 | layered by `tools/audio/foley.py` from the recordings below |
| `game/art/audio/voices/*.ogg` (everybody not named in the next rows) | Siegefall contributors | CC-BY-SA-4.0 | gibberish by `tools/audio/voices.py` with the [Piper](https://github.com/rhasspy/piper) voices `en_US-john`, `en_US-bryce` and `en_US-norman` (trained on public-domain LibriVox readings) |
| `game/art/audio/voices/{hortensia,sybil,agnes,griselda,wilf,prudence,constance,matilda,ermintrude,ottilie,cordelia,beatrix,sigrun,solveig,thyra,griet,wilhelmina,blodwen,myfanwy,bronwen,kunigunde,irmgard}_*.ogg` | Siegefall contributors; voice of Cori Samuel | CC-BY-4.0 | the same with the Piper voice `en_GB-cori`, trained on the [Hi-Fi Multi-Speaker English TTS Dataset](https://www.openslr.org/109/) (Bakhturina, Lavrukhin, Ginsburg and Zhang, NVIDIA; CC BY 4.0). Changed: words replaced by nonsense, pitch and speed altered |
| `game/art/audio/voices/{dinah,priscilla,philippa,rosalind,delphine,zenobia,linnea,hedvig,fenna,lotte,saskia,dilys,angharad,mother,walburga,roswitha}_*.ogg` | Siegefall contributors; the voice of the Alba speech corpus | CC-BY-4.0 | the same with the Piper voice `en_GB-alba` (itself begun from the one above), trained on the [Alba speech corpus](https://datashare.ed.ac.uk/handle/10283/3270) (Cassia Valentini-Botinhao and Junichi Yamagishi, Centre for Speech Technology Research, University of Edinburgh, 2019; CC BY 4.0). Changed: words replaced by nonsense, pitch and speed altered |
| `game/art/audio/voices/{leopold,valentine,thaddeus,rufus,hieronymus,crispin,casimir,ragnar,torsten,maarten,pieter,emlyn,emrys,ruprecht}_*.ogg` | Siegefall contributors; volunteers from the north of England | CC-BY-SA-4.0 | the same with the Piper voice `en_GB-northern_english_male`, trained on the [Crowdsourced high-quality UK and Ireland English Dialect speech data set](https://www.openslr.org/83/) (Demirsahin, Kjartansson, Gutkin and Rivera, Google, 2020; CC BY-SA 4.0). Changed: words replaced by nonsense, pitch and speed altered |

#### Instruments and recordings used in the 2.0 sound

None of these are shipped as they are; all are CC0, and all are named here
anyway because they deserve it.

| Recordings | By | Source |
|---|---|---|
| VSCO 2 Community Edition; Versilian Community Sample Library | Versilian Studios | <https://github.com/sgossner/VSCO-2-CE>, <https://github.com/sgossner/VCSL> |
| 75 breaking, falling and hit sounds; 100 sounds (two sets); 100 metal and wood sounds; 80 RPG sounds; 25 bangs and fireworks; 40 water splashes | rubberduck | [OpenGameArt](https://opengameart.org/users/rubberduck) |
| 35 wooden cracks, hits and destructions; 5 break, crunch impacts | qubodup, from the Independent NU ljudbank | OpenGameArt |
| Cave-in; Crowd shouting and speaking ambience | StarNinjas | OpenGameArt |
| Breaking rock | themightyglider | OpenGameArt |
| Chunky explosion | Joth | OpenGameArt |
| Applause in a large hall or church | eXpl0it3r | OpenGameArt |
| Park ambiences; Battle at sea | Thimras | OpenGameArt |
| Creaky door hinge | wforster1 | OpenGameArt |
| Sheep baa (who plays Bernard, and the bear) | AntumDeluge | OpenGameArt |
| Chain and winch sounds | bart | OpenGameArt |
| Swishes sound pack | artisticdude | OpenGameArt |
| Fireplace sound loop | PagDev | OpenGameArt |
| Opening and closing a map | Spring Spring | OpenGameArt |
| Air whoosh | Pyranostudios | OpenGameArt |
