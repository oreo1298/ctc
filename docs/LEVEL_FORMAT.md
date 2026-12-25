<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Level formats

There are three. **Levels** (v1, below) are the classic game's, and what
`SF1` codes contain. **Plans** are what players draw in the drawing office, and
what `SF2` codes contain. **Castles** are the 2.0 campaign's:
`game/data/castles/*.json`, written by the scripts in `tools/castles/` and
described by `game/data/schemas/castle.schema.json`, which `make lint-data`
checks. They share the units and axes in §1. What castles add: named parts
with a drawing style and a strength relative to their size, links (ropes,
chains, hinges), rooms with doors and furniture, actors with roles and
refuges, water, a supply per ammo, and the weather. A plan is turned into a
castle before anything else sees it, so a drawn castle and one of the
campaign's are the same thing to the simulation and to the stage.

Most castles need nothing beyond that. A realm's own rules are optional
blocks, and a castle without the block never runs their code:

| Entry | What it does | Code |
|---|---|---|
| `gusts` | wind that comes and goes | `game/sim/simulation.gd` |
| `winter` | the cold: ice that melts, icicles, thin ice, `quiet` (how much noise the slope puts up with), `snow` (where rolling things grow), `slick` ground, the `bear`, and `reply` (an engine that throws back) | `game/sim/winter.gd` |
| `marsh` | the fen, see below | `game/sim/marsh.gd`, `carrier.gd` |
| `cinder` | what people with a trade do, see below | `game/sim/cinder.gd` |
| `heights` | what living at the top does, see below | `game/sim/heights.gd` |
| `tells` | which parts, links and ammo the hook is about; the bot that measures par tries these every other shot | `game/tools/bot/` |

`water` is a list of `{x: [left, right], y, bottom, kind}`. `kind` is `water`
(the default) or `bog`, which holds nothing up and lets nothing go. A part with
`comes_off` is knocked off whatever holds it instead of to pieces. A painted
relative is a part tagged `decoy`, and `of` says whose likeness it is.

`marsh` can hold:

* `decks`: parts that carry a house. `raft` leans with its load, `ark` floats
  once the water is deep enough, `sail` goes up and down between `from` and
  `to`, `sink` goes down `by` metres after every shot, `walk` goes `by` metres
  sideways after every shot. All of them follow a plan, never the solver.
* `flood`: the `gate` parts, the `pool` (index into `water`) that fills to the
  level `to` in `time` seconds when one of them goes.
* `gas`: where it gathers (`at`), how big it is at `first`, how much it `grow`s
  after every shot and the `most` it can be, in metres.
* `vents`: hot springs that blow `high` metres `every` so many seconds. `plug`
  names the part that holds the lid down.
* `decoys`: true when some of the family are such boards.

`cinder` can hold:

* `throws`: who throws a stone back after every shot (`by`), and how far from
  our engine each one lands (`aim`; the last one repeats).
* `dough`: a `part` that rises `by` metres after every shot, up to `steps`
  times. Heat bakes it hard, frost stops it.
* `magnet`: a `part` that pulls anything made of iron within `reach` metres,
  shot included. Parts it holds from the start have it in `held`.
* `hammer`: a `part` that comes down `every` so many seconds on the first of
  its `beds` that is still there.
* `pump`: the `parts` and the people (`by`) that keep the `burning` parts from
  doing worse. `lag` is how long after losing either the house notices.
* `crucible`: a `part` that pours so many `drops` of bronze when it falls.
* `sheds`: true when powder stores blow out through their weakest side.
* `dragon`: its `head`, its `bellows` and who works them (`by`), where its
  `mouth` is, how far it `reach`es and how many seconds a `breath` takes to
  come back.

`heights` can hold:

* `lightning`: strikes the highest thing standing after every shot. It does no
  harm while that is the `rod` and the chain that earths it holds (`earth`, an
  index into `links`).
* `cards`: true when parts tagged `card` are counted as they come down.
* `pruning`: true when parts tagged `limb` are branches of a family.
* `ceiling`: how many metres up somebody counts as having left.
* `post`: pipes. `in` lists funnels (`mouth`), the `pipe` from each to the
  sorting `drum` as a list of points, and the `parts` that are its legs. `out`
  lists the addresses in the same way, with the speed things come out at
  (`spit`); `ours: true` is the one that sends them back. `speed` is how fast
  they travel.
* `roost`: something large that catches what flies within `reach` metres of
  where it sits (`at`) and higher than `above`, and puts it on the `nest`. The
  `beams` under it hold so many kilograms (`bears`).
* `clock`: strikes `every` so many seconds, for the `first` time after so many,
  and stays `open` for so many. The `pendulum` swings from `pivot`; stop it and
  everything stays as it is. Every one of the `trays` is a `part` that comes out
  `by` metres, and its `door`.
* `mother`: who stands people up again (`by`), and which part is whose floor
  (`floors`). Whoever is down gets up as long as that part is there.

# Plans

A plan says what somebody wants: this room here, that roof on it, a keg under
the stairs. `PlanBuilder` (`game/core/plan_builder.gd`) works out the stones,
floors, lintels, footings, torches and windows. Plans are small JSON files in
`user://castles/` (on Linux `~/.local/share/siegefall/castles/`).

```jsonc
{
  "format": "plan", "version": 1,
  "id": "castle-overdraft",
  "name": "Castle Overdraft",
  "lines": ["He charged ME for the wedding."],   // up to three, said by the King
  "verdict": "Much better.",                     // and when it is down
  "look": "gloom",                               // a sky from the catalogue
  "wind": 0,                                     // m/s, against the shot is negative
  "ground": [[24, 0], [52, 0]],                  // the top of the land, left to right
  "water": false,                                // fills whatever lies below 0
  "rooms": [
    { "box": [30, 0, 4, 2.9], "thick": 0.8, "wall": "stone",
      "look": "cellar", "top": "slate", "dark": false }
  ],
  "pieces": [{ "kind": "barrel", "at": [31.4, 0.5], "size": [0.9, 1.0], "rot": 0 }],
  "people": [{ "who": "odo", "at": [35.3, 0], "role": "feast", "flip": false }],
  "supply": { "boulder": -1, "iron": 2, "keg": 1 },
  "par": { "gold": 3, "silver": 4, "bronze": 6 } // only once its author has won
}
```

* Metres, y up. A room's `box` is `[x, y, w, h]`: `x` is the *middle* of its
  left wall and `w` runs to the middle of the right one, so two rooms side by
  side share the wall between them. `y` is where one stands.
* A piece's `at` is its middle, a person's is where their feet are.
* `nailed: true` keeps a piece where it is, whatever hits it.
* Every name comes from `game/data/catalogue.json`: walls, tops, rooms, pieces,
  people, roles, sites and skies. A piece of kind `old` is a block of the
  classic game (`of`, `shape`, `points`).
* At most 40 rooms, 160 pieces, 24 people and 40 points of land.
* `par` disappears when the castle is changed, and comes back when its author
  wins against it again. Changing only the words keeps it.

## SF2 codes

`SF2.<payload>.<check>`: the same envelope as [SF1](#5-share-codes). The payload
is the plan as compact JSON (centimetres, tenths of a degree, and every name once
in a table of its own), compressed with DEFLATE, in base64url. Names travel as
names and not as numbers, so the catalogue may grow without breaking old codes.

Codes and files come from strangers. Everything in them passes through
`CastlePlan.clean`, which keeps what a plan may contain, in sensible amounts,
and drops the rest. A castle that is opened gets a new id and never replaces one
of your own.

`SF1` codes and old saved levels open in the drawing office too. `OldPlan`
builds them again with today's materials.

# Levels (v1)

> The machine-readable source of truth is
> `game/data/schemas/level.schema.json`, and CI validates every level against it.

Levels are plain JSON. The same format is used by the campaign, the castle
editor's local saves, exported `.json` files and share codes (which are just
compressed JSON, see §5).

## 1. Coordinates and units

* Units are **metres**. 1 m is drawn as 100 px.
* **x** grows to the right and **y** grows **up**. The origin is the base of
  the trebuchet at ground level.
* `pos` is the centre of an object. `rot` is in **degrees,
  counter-clockwise**.
* Gravity is 9.8 m/s² downward.

## 2. Top level

```jsonc
{
  "$schema": "../../schemas/level.schema.json",
  "format": "level",
  "version": 1,                       // bump + add a migration when breaking
  "id": "greenmantle-01",             // unique; [a-z0-9-]+
  "name": "The Wider Moat",           // English; extracted for translation
  "grievance": "Baron Fennick's moat is wider than mine. Fix that.",
  "time_of_day": "morning",           // dawn|morning|noon|afternoon|golden|dusk|night
  "realm": "greenmantle",             // palette/backdrop set; editor levels pick one
  "world": { "right": 48, "kill_y": -12 },
  "wind": 3.5,                        // optional, m/s, -12..12; + blows towards the castle
  "trebuchet": { "x": 0, "y": 0 },
  "terrain": [ /* §3 */ ],
  "blocks":  [ /* §4 */ ],
  "enemies": [ /* §4 */ ],
  "par": { "gold": 1, "silver": 2, "bronze": 4 },   // written by the validator bot
  "par_override": null,                              // or {gold,silver,bronze}
  "solution":       [ { "ammo": "iron", "phase": 0.6475, "tap": -1 } ],  // fewest shots, any ammo
  "solution_basic": [ { "ammo": "boulder", "phase": 0.65, "tap": -1 } ]  // first-visit ammo only
}
```

`wind` pushes every shot sideways while it flies, until its first impact
(0.35 m/s² per m/s, times the ammo's `wind_factor`: iron 0.5, scatter 1.5,
flasks 1.3). Blocks and people are not affected. Leave it out for calm air.

`phase` is the trebuchet release phase (0–1). `tap` is the delay in seconds
from release to the mid-air action (`-1` = none), applied on an exact
physics tick, so proofs replay identically.

## 2a. Par and proofs (the validator bot)

`make validate-levels` searches each campaign level headlessly:

* **gold** = the fewest shots that win with *any* ammo (players may come back
  with later ammo to chase gold), stored as `solution`;
* **silver** = max(gold + 1, fewest shots with the ammo available on the first
  visit), with that proof stored as `solution_basic`;
* **bronze** = silver + 2.

The bot prefers *robust* solutions, where releasing ±0.0025 earlier or later
still wins. `make check-levels` (run by CI) checks that every castle stands
still on its own and replays both proofs. If a proof stops winning, CI fails.

`world.right` is the playable extent in metres. Anything that falls below
`kill_y` or leaves `[-20, right + 20]` is removed (and an enemy counts as
eliminated).

## 3. Terrain

Each terrain piece is a polyline describing a **top surface**. It is filled
downward to `kill_y` and becomes static collision.

```json
{ "points": [[-20, 0], [22, 0], [25, 1.5], [60, 1.5]], "style": "grass" }
```

`style` picks the look (`grass`, `sand`, `snow`, `rock`) and is cosmetic.
Points must be ordered left to right.

## 4. Blocks and enemies

```jsonc
{ "shape": "rect",   "material": "wood",  "pos": [30, 1.0], "size": [0.25, 2.0], "rot": 0 }
{ "shape": "circle", "material": "stone", "pos": [31, 0.5], "radius": 0.5 }
{ "shape": "tri",    "material": "thatch","pos": [30, 3.2], "size": [2.4, 1.0] }  // isosceles roof
{ "shape": "wedge",  "material": "stone", "pos": [29, 0.4], "size": [1.0, 0.8] }  // right triangle
{ "shape": "poly",   "material": "iron",  "pos": [32, 2.0], "points": [[-0.5,0],[0.5,0],[0,0.7]] } // convex, local
{ "static": true, ... }   // optional: an immovable, unbreakable anchor
```

`material` is an id from `game/data/materials.json` (`wood`, `stone`, `glass`,
`ice`, `iron`, `thatch`, `cloth`, `powder`). Mass, HP and break behaviour come
from the material and the block's area. A `powder` block (a cask) does not
break: when its HP runs out, or fire reaches it, it is lit and explodes a few
ticks later (the material's `explosive` entry sets radius, push and damage),
which can set off the casks around it.

```json
{ "type": "king",    "pos": [31, 3.2] }
{ "type": "queen",   "pos": [33, 3.2] }
{ "type": "knight",  "pos": [35, 1.1] }
{ "type": "hostage", "pos": [36, 1.1] }
```

Kings, queens and knights must all be eliminated to win. Hostages cost
points if they are hit.

## 5. Share codes

`SF1.<payload>.<check>` (dots, because base64url uses `-` and `_`)

* *payload*: a compact JSON form of the level (integer arrays in
  centimetres and tenths of a degree, indices for shapes, materials and
  people), compressed with DEFLATE and encoded as base64url without padding.
  The author's `par` is shared; the solutions are not.
* *check*: the first 4 bytes of SHA-256(payload), in base64url. It catches
  typos and truncated pastes.
* `SF1` is the format version. Nothing writes these any more, but they still
  open (see [Plans](#plans)).

Castles built with the classic editor are level files in `user://levels/` (on
Linux `~/.local/share/siegefall/levels/`). They are listed beside the new ones,
and are left as they are: drawing on one saves a new plan.

## 5a. Campaign authoring

Campaign castles are written as short Python functions in
`tools/levels/build_levels.py`. The building primitives place blocks so they
touch exactly, which keeps castles from shifting on load. `L(..., wind=…)`
sets the wind, `ledge()` adds an anchored shelf and `casks()` a row of powder
casks. Run
`make levels && make validate-levels`. Regenerating keeps the existing par and
proofs until the bot replaces them. Levels in `game/data/levels/dev/` are
developer test scenes and never appear in the campaign.

## 6. Realms

`game/data/realms/<id>.json` lists the realm's levels in play order and sets
its palette and backdrop. Level files live in `game/data/levels/<realm>/`.
To add a realm, add a realm file and a level folder. No code changes are needed.

```jsonc
{
  "$schema": "../schemas/realm.schema.json",
  "id": "greenmantle",
  "name": "Greenmantle Hills",
  "order": 1,
  "levels": ["greenmantle-01", "greenmantle-02"],
  "palette": { "ink": "#3b2f26", "paper": "#f3ead5", "ground": "#6f9e4f" }
}
```

## 7. Versioning

`version` is an integer. The loader migrates old levels step by step
(v1→v2→…) before validating, so old share codes and saved files keep working.
