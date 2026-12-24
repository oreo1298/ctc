<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Siegefall 2.0: design document

This describes the game being built on the `siegefall-2.0` branch. The
finished 2D game it replaces is described in
[`classic/DESIGN.md`](classic/DESIGN.md) and preserved at commit `84a36bb`.

Every rule here is a decision, not a wish. Things that are planned but not
built yet are marked *(planned)*, and [`ROADMAP.md`](ROADMAP.md) tracks them.

## 1. What the game is

You are the engineer of **King Grumbold the Petty**. Somebody has slighted
him. You load the trebuchet, you tap to swing, you tap to let go, and a
castle comes down on the people responsible.

**Pillars**

1. **The release is the game.** Two taps. The second one is your aim, and it
   is a skill you can feel yourself getting better at.
2. **Castles are puzzles with royals inside.** Royals are fragile. Reaching
   them is the problem.
3. **Every action gets a full answer** from camera, animation, sound,
   particles and characters together.
4. **Dry, petty, kind.** Slapstick without gore. The joke is always on
   somebody's dignity.
5. **Finished or absent.** When time is short we cut quantity, never quality.

## 2. Art direction: the King's model theatre

**One sentence:** everything on screen is a hand-made miniature on a table in
Grumbold's war room: painted plaster stone, carved limewood, felt hills and
puppets with big noses, lit like a late afternoon.

That idea answers the questions a style guide exists to answer:

| Question | Answer |
|---|---|
| Why is the front of the castle open? | It is a cutaway model. Rooms are built to be looked into. |
| Why does it break so nicely? | It is plaster and limewood. Things snap, crumble and splinter in chunks you can see. |
| Why no blood? | They are puppets. They go *clonk*, see stars, and lose their hats. |
| How detailed is a stone? | As detailed as a careful person with a brush would paint it at that size, and no more. |
| What is the level select? | The same table, further back *(planned)*. |

**Shape.** Chunky, slightly crooked, wider at the bottom. Everything has a
bevel you could feel with a thumb, 2 to 5 cm. No perfectly straight long edge
and no perfectly repeated element: every stone, plank and merlon has its own
offset, tilt and tint. Roofs are too tall. Doors are too small. Noses are too
big.

**Colour.** A warm key against cool shadow, always. Castles are light and
warm, landscape is mid-value and olive, and **the only saturated red and gold
in the frame belong to royals and what they own**, so your eye finds the
target first. Greenmantle:

| Role | Colour |
|---|---|
| Sunlight | `#ffd9a0` low sun, 28° up, from the front left |
| Shadow fill | `#6f86a8` |
| Limestone | `#cdbb98`, weathered to `#9a8d78`, damp at the foot |
| Limewood and oak | `#b07c48`, `#6b4528` |
| Grass | `#8a9a48` in light, `#4f6238` in shade; never pure green |
| Slate and tile | `#5b6270`, `#a4553a` |
| Royals only | crimson `#b3202a`, gold `#e6b23c` |
| Grumbold only | plum `#5b2a55` and a very large orange beard |

**Surface.** Brush marks. Photographic CC0 textures are put through a painterly
filter and re-coloured to this palette, so nothing on screen is a photo and
nothing is flat. Edges are worn lighter, joints are darker, and damp and moss
collect where they would.

**Light.** One low sun with soft shadows; sky fill; ambient occlusion so that
things sit on each other; and small warm practical lights (candles, hearths)
that make rooms glow. Air has depth: haze, dust in the beams, pollen.

**Lens.** A long lens (24° field of view) from slightly above, with shallow
focus, so it reads as a miniature. The physics plane is always in focus.
Foreground and background are allowed to go soft. While aiming, the camera
does not roll, sway or move by itself.

**Characters.** Carved puppets about 1.7 m tall in a world of 3 m rooms: large
heads, large hands, simple bodies, painted faces with movable brows, eyelids
and mouths. Readable as a silhouette at 60 pixels high. Everybody has idle,
alert, panic, hit and defeat animations and something to be doing when the
siege interrupts them.

**Interface.** Things from the king's desk: laid paper, iron-gall ink, wax
seals, a wooden rack. *Fraunces* for anything the king would say, *Nunito* for
anything the player must read quickly. No gradients, no glass, no floating
rounded rectangles.

**Sound.** The king can afford one small village band and it is trying its
best: lute, recorder, bass viol, bassoon, frame drum, two brass players. All
recorded instruments. Destruction is heavier than it has any right to be:
every big impact has a crack, a body and a tail, with real low end, and a
beat of near silence just before it.

**What we refuse.** Recognisable asset packs. Untextured primitives. Text
where a picture would do. Effects that hide the target. Camera moves the
player did not cause while they are aiming. Gore.

## 3. The shot

1. **Load.** Choose what to throw from the rack, and how many stones go in
   the counterweight: one to five. More stones throw further and hit harder.
2. **Tap.** The arm swings. Wood creaks, the band drops out.
3. **The held breath.** As the sling whips over, time stretches. A short,
   fading arc shows where a release *now* would send the shot.
4. **Tap.** Crack. The camera goes with it.
5. **In the air**, some ammo has one more trick, on a third tap.

### 3.1 Why the window is as wide as it is

The classic game's launch angle swept so fast that landing within 1 m of a
point 30 m away meant a 6 to 10 ms window, under one frame. That is luck.

The arm's *path* is still the same pure function of the swing phase, so the
rig and the launch agree. What changed is how fast the phase advances
(`SwingCurve`). While the shot could reach something, the phase moves just
fast enough that the landing point sweeps along the ground at a fixed speed,
set per counterweight load, and never faster. One metre either side of any
point therefore always takes the same, human amount of time.

`make aim-table` prints the measured window for every load, and
`test_aim_window` fails if any of them drops under 50 ms.

### 3.2 Ammo is a supply

Boulders never run out, so nobody is ever stuck. Everything else is counted
per castle and shown on the rack.

| Ammo | It is the answer to |
|---|---|
| Boulder | anything, eventually |
| Scatter-stones | several soft things at once |
| Iron ball | timber, doors, and getting *through* |
| Powder keg | thick masonry |
| Firepot | rope, thatch, timber, powder |
| Chain shot | ropes, pillars, anything tall and thin |
| Frost flask | putting out fire, making stone brittle |
| Void flask | pulling people out of holes |

## 4. Castles

A castle is a cutaway building with rooms, a reason to exist and **one
sentence that no other castle could have**. No sentence, no castle.

* 60 to 150 pieces for a normal castle.
* At least one weak point that a careful look finds, and at least two
  different ways to win.
* Royals are doing something. Knights are obstacles, not targets.
* Everything that matters is in view while aiming; `test_castle_in_view`
  checks each one.

**Moving parts:** hinges, ropes and chains (cut, burnt or overloaded), falling
gates, bells, chandeliers, hanging cages, water.

**Systems that combine:** fire climbs rope and thatch and leans with the wind.
Water puts it out. Frozen things slip and shatter. Powder chains.

### 4.1 Greenmantle

| Castle | Hook |
|---|---|
| **Greenmantle Keep** (boss) | *Cousin Wendel will not stay put: whenever a shot lands too close he bolts through a door and pops up in another room, so you have to run him out of rooms.* |

The other seven are *(planned)* and get their hooks before their walls.

### 4.2 Greenmantle Keep

> "Cousin Wendel is wearing my crown. He also has my goat."

* **Cousin Wendel** starts at his feast. When a shot lands within about three
  metres to the side of him, or six above or below, he shouts, runs for the
  next door that still stands and turns up in another room: the hall, the
  bell tower, the gatehouse, the cellar. A shot that misses by more than that
  leaves him where he is, so you can correct your aim. He never goes back to
  a room he fled.
* **Great-Aunt Hortensia** is in the bath on the roof of the keep and
  sees no reason to leave it.
* **Lord Pumble** is asleep in the keep, in a four-poster whose canopy catches
  the first load of rubble. He sleeps through nearly everything.
* **Bernard**, a goat, hangs in a cage from a crane. He is Grumbold's. If his
  cage falls it opens and he trots off, which earns a ribbon. If you hit him
  yourself, that costs one.
* **Weak points:** the great bell hangs over everything in its tower; the
  chandelier hangs on one rope over the feast; the powder cellar has a grate;
  one pillar in the hall is visibly cracked. The bell falls through the plank
  floors of its tower, and the tower is where Wendel runs to first.

## 5. After the shot

* The camera always comes home, and a tap brings it home at once.
* The last blow gets a replay from a better angle, in slow motion where it
  matters. Any tap skips it.
* **Nobody is besieged for ever.** After ten shots, a royal who is rattled by a
  near miss gives up and walks out.
* Style is called out as it happens: chain reactions, several royals with one
  shot, things dropped on people, a goat unharmed.
* Every win unlocks the next castle. Medals and style are for pride and for
  decorating the trebuchet *(planned)*, never a gate.
* A **replay code** (`SR1…`) holds the castle and your shots in a line of
  text. Anyone can watch it.

## 6. How it is built

### 6.1 Two halves that do not mix

```
          input ──► siege/ ──► sim/ ──► Timeline (frames + events)
                      │                    │
                      └──► ui/      stage/ ◄┘  camera, meshes, effects, sound
```

* **`game/sim/`** is the simulation: 2D rigid bodies (Rapier), joints, damage,
  fracture, fire, water, ammo, actors, scoring. It draws nothing, plays
  nothing and never asks what time it is. It runs headless for tests and the
  bot. Every tick it writes what moved and what happened to a `Timeline`.
* **`game/stage/`** is the presentation: 3D nodes, camera, effects, audio. It
  reads a `Timeline` and cannot reach the simulation. It does not know whether
  that timeline is being written right now or was recorded a minute ago, which
  is why the replay costs nothing extra and always matches.
* **`game/siege/`** turns input into shots and decides what happens next.
* **`game/ui/`** is paper and ink.

`test_architecture` fails if `sim/` mentions anything from the other three, or
if `stage/` mentions a simulation class.

### 6.2 Determinism

Fixed 60 Hz step. Slow motion changes how fast ticks are played, never their
size. All randomness that touches a body comes from generators seeded by the
castle. Shots are stored as ammo, load, release phase, tick and tap tick.

### 6.3 Geometry

Collision shapes are flat polygons. The stage extrudes them into things worth
looking at: masonry is built stone by stone, timber plank by plank, and roofs
become real cones. When a block fractures, its pieces are cut from the same
pattern, so a broken wall is made of the stones it was built from.

Characters, furniture, the trebuchet and vegetation are built by code when a
siege loads (`puppet_looks.gd`, `props.gd`, `engine_view.gd`, `greenery.gd`),
out of the same small kit of lathes, slabs and lumps, so everything shares one
hand. Only the puppets' skeleton and movements are a file (`moves.glb`, from
KayKit). Surfaces are CC0 photographs repainted by `tools/textures/paint.py`.

### 6.4 Quality tiers

| Tier | For | What it has |
|---|---|---|
| High | a graphics card | everything: volumetric light, indirect light, soft shadows, depth of field, 4× MSAA |
| Medium | laptops, small cards | cheaper light and shadows, 2× MSAA, 70 % of the grass |
| Low | integrated graphics, iOS | one shadow map, two lamps, FXAA, a third of the grass |

The game picks one from the kind of graphics chip, and Settings overrides it.
**The goals are 4K at 120 fps on an RTX 4090 for High and 1080p at 60 fps on
integrated graphics or an M1 for Low. Neither has been measured yet:** the
build environment has no graphics card. `make benchmark` measures them on the
machine it runs on and writes `build/benchmark.md`.

The simulation costs the same on every tier. Greenmantle Keep under fire:
median 1.5 ms per tick, 99 % under 4.3 ms, worst 9.1 ms, on one 2.3 GHz server
core, out of the 16.7 ms a tick may take
(`game/tools/bot/sweep.tscn -- --perf`).

### 6.5 Looking at our own work

`make strip CODE=SR1…` plays a siege in Forward+ (on a software Vulkan driver
where there is no graphics card) and puts its key moments side by side: swing,
flight, impact, collapse, win, replay and dispatch. No visual change is
finished until someone has looked at that strip. What they said is in
[ART_REVIEW.md](ART_REVIEW.md). `scripts/record.sh` records a clip with sound.

### 6.6 While the rebuild is going on

The classic scenes live in `game/classic/` so that the old campaign and the
editor keep working until their replacements land. Nothing new depends on
them. They are deleted when the last realm and the editor have moved.

### 6.7 Sound

Everything is sampled or recorded, rendered to files by Python scripts in
`tools/audio/`, and mixed live.

* **The band** (`band.py`, `game/sound/band.gd`): a village band of strings,
  recorder, bassoon, harp, hammered bells and hand drums at 112 bpm in D. One
  piece in five layers that always run in step, and a mood picks which are
  heard: *stroll* while looking, *swing* while the arm turns, *hush* in the
  held breath, *mayhem* while things fall, *parade* after a win. Six short
  stings answer a trick, a miss, a royal going out and so on.
* **Foley** (`foley.py`, `game/sound/foley.gd`): about 130 effects, each
  layered from real recordings: a crack, a body, a low thump and a tail of
  debris. They are panned and dulled by distance, and share an outdoor reverb.
* **Voices** (`voices.py`): gibberish spoken by open speech models, one voice
  per character, with the real words in a speech bubble.

## 7. Fairness, measured

The validator's **human mode** plays each castle many times with a 20 ms
standard deviation of timing error and without knowing the solution: it looks
at the castle, picks a target, aims as a person would and corrects from what
it saw (`make human CASTLE=greenmantle-keep`). It reports the median number of shots to win and how often gold is
reached. Par comes from that. A castle that falls to a lucky first shot, or
drags on, goes back to the drawing board. `game/tools/bot/sweep.tscn` fires
every sensible first shot instead, to see that the designed routes exist and
that no single one wins too easily.

| Castle | Games | Won | Median shots | Best / worst | Won with the first shot | Gold / silver / bronze at par |
|---|---|---|---|---|---|---|
| Greenmantle Keep (par 3 / 5 / 8) | 48 | 48 | 4 | 2 / 10 | 0 | 33 % / 73 % / 92 % |

## 8. Promises that outrank everything above

* Finishing a castle always unlocks the next.
* Free and open source, fully offline, no ads, tracking or purchases.
* `SF1` share codes and old saves keep loading.
* Linux first, then Windows and iOS.
* Nothing copied from *Crush the Castle* or *Castle Clout*.

## 9. Assumptions

1. **Units:** the simulation uses 1 m = 100 px, y down, gravity 9.8 m/s². The
   stage uses metres, y up, and the physics plane is z = 0.
2. **Knights are not targets in 2.0.** Royals are what the crowns on the HUD
   count. Knights are worth points and get in the way.
3. **Cross-platform replay codes** are expected to match because the physics
   library is built for it, but that is unverified until they have been
   compared on two kinds of machine.

## 10. Decision log

| Date | Decision |
|---|---|
| 2026-11-09 | Godot 4.7.2-stable pinned; project in `game/`; animated trebuchet rig (§8.3); GUT for tests; English-msgid gettext. |
| 2026-11-09 | Physics engine: **godot-rapier 2D v0.36.1** (benchmark: stable tall stacks, sleeps, ~8× faster at 300 bodies). |
| 2026-11-09 | Trebuchet tuned: 2.1 s swing, 22 m/s peak launch. The useful release window spans about 0.3 s, from high lobs to flat shots. Launch speed is decoupled from the animation length. |
| 2026-11-09 | Fracture: **runtime Voronoi** with impact-biased, spaced seeds; 3 fractures per tick, 320-body budget, settled debris retired. |
| 2026-11-09 | Slow motion: `time_scale` and `physics_ticks_per_second` scale together, so the physics step stays 1/60 s. |
| 2026-11-09 | Versioning: SemVer in `app.env` (`1.0.0-rc.1`); each format gets its own spelling so pre-releases sort before the release (deb/rpm `~`, pacman `rc1`), and numeric versions where required (Windows, iOS). |
| 2026-11-09 | Packaging: one staged layout for every format, rendered from `app.env`; executables are never stripped (the pck is appended); AppImage from the pinned type2 runtime + mksquashfs; Nix and the AUR source package build with the same pinned Godot; nothing is published automatically. |
| 2026-11-09 | Castle editor: settle-on-drop placement instead of a free grid (castles start at rest); par for custom castles comes from the author's own test-play win and travels in the share code. |
| 2026-11-15 | Expansion: three more realms (Mirefen, Cinderreach, Skyreach), powder stores as a castle material (lit, not broken; fuse counted in physics ticks so proofs replay exactly), and wind as a constant force on a shot until its first impact (scaled per ammo; the validator's arc filter includes it). |
| 2026-12-24 | **2.0 begins.** The classic game is preserved at commit `84a36bb` (`classic-1.0-rc1`). Work moves to the branch `siegefall-2.0`. |
| 2026-12-24 | **Why the Rapier pin broke:** upstream released v0.36.1 on 2026-11-08 (commit `c824e6c`), we pinned it on 11-09, and on 11-20 they moved the tag to `7bd25b6` and replaced the zip. Comparing the sources at the two commits shows a macOS signing fix in one CI workflow plus lint clean-ups in three Rust files, and no change in behaviour. So it was a re-release, not tampering. We did not re-pin it; see the next line. |
| 2026-12-24 | **Godot 4.8-stable and godot-rapier v0.36.2.** v0.36.2 is v0.36.1 rebuilt with the Godot 4.8 bindings, plus 3D-only changes. All 72 classic proofs replay unchanged on the new pair, slow motion stays bit-identical, and 94/94 unit tests pass. 4.8 also brings contact shadows and multi-bounce AO, which the 3D look uses. macOS editor archives are now split by CPU; bootstrap picks the right one. |
| 2026-12-24 | **Art direction:** a hand-made model theatre (§2). It explains the cutaway, the fracture and the slapstick, and it is nobody else's look. |
| 2026-12-24 | **Rebuild beside, not on top.** Old scenes move to `game/classic/` and keep working until replaced, so every commit is playable. |
| 2026-12-24 | **The stage reads a timeline**, not live bodies. Live play, the final-blow replay and replay codes are then the same code path. |
| 2026-12-24 | **Models are scripts.** Blender 4.5 LTS builds every mesh from Python, so assets are original, reviewable and rebuildable. Character *motion* comes from KayKit's CC0 animation set, played by our own puppets. |
| 2026-12-24 | The tag `classic-1.0-rc1` exists only in the working clone: the build environment may push branches but not tags. Pushing it is a one-line job for a maintainer. |
| 2026-12-24 | **Damage was tuned for masonry.** When a piece breaks, its neighbours lose part of their strength a tick later (stone 38 %, thatch 20 %, wood 18 %), so walls come down in cascades instead of leaving single stones hanging. |
| 2026-12-24 | **One physics world per siege.** A Rapier world that has been used hands out its internal slots in another order, and the same orders then ended differently in the second siege of a session. Each `Simulation` now owns a `World2D`. Found by the replay test. |
| 2026-12-24 | **Wendel runs from near misses only.** Running after every shot made aiming at him pointless: you were always correcting for a room he had left. |
| 2026-12-24 | **Par comes from the human bot.** An earlier batch of its games turned out to be the same eight games played four times, because a seed option reached every worker. The seeds no longer overlap, the report refuses duplicates, and the numbers in §7 are from 48 different games. |
| 2026-12-24 | **A shot is over when *its own* stones are.** A boulder still rolling from the shot before counted as a hit, so the next shot was declared over 1.3 seconds after release: the camera went home too early and Wendel reacted a shot late. Found on a film strip; each stone now knows its shot. |
| 2026-12-24 | **The first castle, rebalanced after sweeping 168 first shots:** six of them won outright, all with iron or powder. Lord Pumble got a canopy, the goat is freed by a fall rather than hurt by it, Wendel's second refuge became the bell tower, and a rattled royal surrenders after ten shots. Four of the 168 still win outright, all iron or powder, each a narrow window; the default boulder never does. |
| 2026-12-24 | **Puppets and furniture are built in code**, not in Blender as first planned: the same kit that builds the masonry builds them, they load as fast, and there is nothing to export. |
| 2026-12-24 | **Licences:** adapted CC0 photographs stay CC0. Hortensia's voice comes from a model trained on CC BY recordings, so her lines are CC BY 4.0. Everything is in `CREDITS.md` and `REUSE.toml`. |
| 2026-12-24 | **A darker, more realistic direction is being chosen.** Four *looks* can be laid over any castle: Mud and Mist, The Last Light, Storm Night, Black Winter (`game/data/looks/`, F6 in a siege or on the title, or `--look=`). They use photographed surfaces and skies, wet and dirty stone, bare trees, weather and firelight. They change pictures only, never the simulation. The storybook look stays the default, and §2 stays in force, until one is picked; then §2 is rewritten and the rest is deleted. |
