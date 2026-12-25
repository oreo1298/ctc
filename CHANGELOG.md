<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Changelog

All notable changes are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### 2.0, the rebuild (branch `siegefall-2.0`, all six realms)
- **A new look.** The physics stays flat, the picture is real 3D: a grim,
  muddy little war with real-looking people, stone-by-stone masonry, firelight
  and six kinds of weather, over reasons that stay as petty as ever.
- **Greenmantle Keep**, a castle of 128 pieces with rooms, furniture, a powder
  cellar, a drawbridge, a chandelier, a bell and seven characters.
- **Seven more castles in Greenmantle**, each with an idea of its own: a house
  on a single arch, a tower that already leans, a mill full of flour, casks
  behind one chock, brothers on a pair of scales, a castle still being built
  and a wedding held up by its own buttresses. Twenty new relatives.
- **Saffron Reach**, eight castles in a dust storm: a wind that comes and goes,
  awnings that throw your shot back, a house that hangs from its own attic, a
  row of falling ancestors, a house on a heap of sand, a pyramid with one way
  in, a festival's worth of rockets and a mirror that sets things alight,
  including your patience. Twenty-four more relatives, and the King's tune in
  the minor.
- **Frostfang**, eight castles in the snow: a house of ice that only heat can
  hurt, icicles waiting for a knock, a hall on a frozen lake, a house on a
  sledge, a slope that is listening, a bear in the cellar, a snowman of the
  King forty feet tall, and Grandmother, who has kept a trebuchet of her own
  and answers every shot. Ten more relatives.
- **Mirefen**, eight castles in the fog after dark: a house on a raft, a family
  that is half painted boards, a house below the level of the lake, cellars
  full of bad air, a house that sinks a step after every shot, hot springs
  that go off like a clock, the King's own funeral going by in boats, and an
  island that turns out to be a turtle. Ten more relatives, all of them by a
  marriage the King knows nothing about.
- **Cinderreach**, eight castles among the slag heaps at sunset: a glass house
  that throws stones, a cellar full of rising dough, a lodestone that bends
  your iron shot, a hammer the size of a cow, a house that has been on fire
  since the spring, a cauldron of bronze, a powder works built the wrong way
  round, and a tin dragon that sets fire to whatever flies at it. Ten more
  relatives, who made the King's crown and would like to be paid.
- **Skyreach**, eight castles above the clouds in a thunderstorm: lightning that
  strikes the highest thing after every shot, a house of cards, a castle hanging
  from five balloons, a post office where a powder keg goes first class, a stork
  that catches your stones, a clock with people in it, the family tree with the
  family in it, and the King's own house, where everybody you made homeless is
  staying and his mother picks up whoever you knock down. Ten more relatives,
  all with his nose.
- **An ending.** It involves soup.
- **Fire worth the name**: powder goes off in billows, white inside and sooty
  in the folds, and the smoke no longer hides what it did.
- **A war table** instead of a level list: the King's map, with every castle as
  a carved model that ends up lying exactly as you left it. Each realm has its
  own map, unrolled when the one before is finished.
- **A yard** where the trebuchet is dressed up. Every castle gives up a trophy
  to nail onto it, and groats from your best results buy paint, a portrait of
  the King, a faster windlass and longer chalk. Nothing changes how it throws,
  and playing a castle again for money never pays.
- **A drawing office** instead of the castle editor. Rooms come out of a drawer,
  furnished, and are pulled about in the real landscape with the real weather.
  Every room, wall, roof, piece of mischief and relative of the campaign can be
  used. "Will it stand?" takes the scaffolding away and shows what moves. Send
  a castle as an `SF2…` code or a file; old `SF1…` codes and castles still open.
- **Aiming is a skill.** The whole castle is in view. Choose the counterweight,
  tap to swing, and a short chalk arc shows where a release now would land.
  At least 50 ms to hit within a metre at 30 m, checked by a test.
- **Special ammo is a supply** per castle. Boulders stay unlimited.
- **King Grumbold is on screen**, with a squire, and everybody has something
  to say, in gibberish of their own, with speech bubbles.
- **The last blow is replayed** from a better angle, and any siege can be
  shared as a replay code (`SR1…`).
- **A shot tears the air behind it**: a faint wisp after a stone, flame that
  turns to smoke after a firepot, cold vapour after a frost flask.
- **It keeps up.** Three quality tiers picked by the graphics chip, and when a
  siege gets too much, the 3D picture gets a little coarser instead of
  stuttering. The interface stays sharp. Machines without Vulkan draw it all in
  OpenGL.
- **Fixed: `make test` wrote into the player's own folder** and could replace a
  campaign in progress with a test's save. Tests now run in a folder that is
  thrown away.
- **Fixed: pausing in the first second of a siege** (or leaving the app on a
  phone) left the curtain shut over the menu. The pause now waits for the
  curtain.
- **Phones and tablets**: everything is drawn larger on a small screen, fits
  even the smallest iPhone that iOS 15 runs on, stays above the home bar and
  rises above the keyboard. This goes for the classic game's menus too.
- **Thanks**: who made what the game is made of, in the settings, with every
  licence in full.
- **Music in layers** that follow the shot, and layered, recorded effects.
- Medals from 1.0 saves are kept as a "classic" record; unlocks carry over.
- Tools: `make strip`, `make human`, `make benchmark`, `make icons`,
  `scripts/record.sh`.
- Godot 4.8 and godot-rapier v0.36.2.

### Fixed (classic)
- `make check-levels` could fail on a busy machine: the bot let go of the sling
  by the clock instead of by the frame, and sometimes reported a loss while the
  win was still being counted. Players were not affected.

### Added (content)
- Three new realms with 12 levels each, harder than the first three: the
  campaign is now 6 realms × 12 levels. **Mirefen Marsh** (stilt houses,
  bog pits, powder cellars), **Cinderreach** (lava gorges, stone and iron,
  powder magazines) and **Skyreach** (peaks over bottomless gorges, shelves
  bolted to cliffs, strong wind). Each has its own music loop and backdrop
  (reeds, ash spires, bare peaks). Every level is proven beatable by the
  bot, which also set its par: gold takes 2 shots on most of them and 3
  on the finales. The performance check now covers all six finales.
- Powder stores: a new castle material. Casks don't break; they are lit,
  and go off a moment later, setting off their neighbours and anything
  flammable. Fire lights them too. In the editor as the "Powder" material
  and a "Cask" block.
- Wind: a level can have a steady crosswind (`"wind"` in m/s, +x is a
  tailwind). It pushes shots in flight until they first hit something;
  light ammo drifts more, the iron ball less. A pennant in the HUD shows
  it. Editor: Settings → Wind; share codes keep it.
- Level select: the realm tabs now have their own row and wrap on narrow
  screens.

### Added (music)
- Music: a theme for the menus and a loop for each realm (pastoral
  Greenmantle, a drone-and-frame-drum Saffron, bells and wind for
  Frostfang), composed by `tools/music/compose.py` (`make music`). The
  `Music` player crossfades between them, dims while paused and dips under
  the win jingle; Settings → Sound → Music volume controls it.
- The win card now plays its jingle, a thump when the seal lands and a
  chime for gold (the sounds existed but were never played). UI sounds
  can overlap.

### Changed
- iOS: the minimum is now iOS 15 (was 16). Every library the app links
  (Godot, MoltenVK, godot-rapier) is built for iOS 14 or older.

### Added
- Press again after a shot to go straight back to the trebuchet and load
  the next one (the ammo's mid-air trick still comes first). A quick double
  tap right after letting go is ignored, so a shot is never thrown away.
  The first shot of a level ends with a tip about it.
- A proper pause menu: Resume, Restart, Choose level (Edit castle in
  test-play), Main menu; Esc, P or Start resume; works with a gamepad and
  in one-button mode. In-world sounds pause with the game.
- A bigger powder keg: blast radius 4.3 m (was 3.6), more push and damage,
  and a louder show: brighter flash, shockwave ring, rolling fireball, a
  moment of orange light, a smoke column, more debris, a heavier rumble.
  Par was re-checked on every multi-shot level where the keg is available;
  none changed.

### Fixed
- The camera sometimes stayed on the castle after a shot: once a shot
  settled on its own, the collapse framing kept pulling the camera back
  to the castle while the trebuchet reloaded, and nothing re-aimed it when
  the trebuchet was ready. Now the camera always comes home (unless the
  castle falls to a win). The double-tap guard after letting go is 0.35 s.
- Pausing froze the game with no way back: the pause card faded in with a
  tween that stopped with the rest of the level, so it stayed invisible,
  and neither its buttons nor Esc received input while paused.

## [1.0.0-rc.1] - 2026-11-09

First release candidate: everything below, nothing published yet.

### Added
- Milestone 0 foundations: design document, single-source app identity
  (`app.env`), pinned Godot 4.7.2-stable with SHA-512 verification
  (`toolchain.lock`), `scripts/bootstrap.sh` for pacman/apt/dnf/zypper/xbps/
  emerge/NixOS with immutable-distro guidance, Makefile, CI skeleton,
  REUSE-compliant licensing (MIT code, CC BY-SA 4.0 assets).
- Boot scene with a `--smoke-test` mode, first GUT unit tests guarding
  engine settings.
- Milestone 1: physics benchmark (Godot Physics 2D vs godot-rapier 2D);
  Rapier chosen and pinned. Vertical slice: data-driven level loading
  (JSON + schemas), analytic two-tap trebuchet with swing gauge and ghost
  trail, boulder ammo, wood and stone blocks with impact damage and cracks,
  king and knight with slapstick eliminations and flying headgear, camera
  intro/follow/collapse framing, medals with a wax-seal win card, versioned
  atomic saves, storybook backdrop (painted sky, parallax hills and trees),
  normal-mapped procedural block shading, OFL fonts, screenshot harness,
  gettext catalogue extraction, unit tests for trebuchet determinism,
  scoring, level parsing, saves and geometry.
- Milestone 2: runtime Voronoi fracture (benchmarked against pre-broken
  shards) with a style per material, debris budget and cleanup, impact
  marks, iron sparks and dents, fire (burning, spreading, charring) and
  frost (brittle) states, material-specific particles, lingering dust,
  collapse-following camera, dotted ghost trail, deterministic slow motion,
  haptics, and 77 procedurally synthesised sound effects. Royals and
  knights are much easier to knock out and can be crushed.

- Milestone 3: eight ammo types with mid-air actions (scatter-stones,
  iron ball, powder keg, firepot, chain shot, frost flask, void flask);
  Saffron Reach and Frostfang Peaks realms (mesas, cacti, sand; peaks,
  snowy pines, snow, aurora); 36 campaign levels written with a level
  builder; validator bot (search, replay, stability) that proves every
  level beatable and sets par, with CI replay; level select with medals,
  sequential unlocks and realm unlocks; settings (gameplay, accessibility,
  sound, video, remappable controls); one-button mode; grievance banner;
  progression and rebinding tests.
- Milestone 4: castle editor. Palette of shapes, materials and people;
  settle-on-drop placement and stacking; select, drag, turn, resize, copy,
  delete, anchors; ground tool for terrain points; castle settings (name,
  grievance, sky, scenery, ground, width); undo/redo; overlap and
  world-edge warnings; mouse, touch, trackpad and keyboard controls.
  Test-play with *Edit castle* to return; beating your castle sets its
  par. Castles autosave to `user://levels`; share as an `SF1.` code
  (author's par included) or a `.json` file; imports never overwrite.
  Editor toolbar icons.
- Milestone 5: headless exports for Linux x86_64/arm64 and Windows
  (`make build`); packages from one staged layout (`make package`):
  portable tarball, AppImage (pinned type2 runtime), deb, rpm, Flatpak
  manifest and bundle, AUR `siegefall-bin` and `siegefall` (from source),
  Nix flake package (from source), Windows zip and per-user NSIS
  installer. `scripts/install.sh` / `uninstall.sh` (per-user or system,
  manifest-tracked, safe to re-run, `--purge` asks first), man page,
  icons rendered by Godot, third-party notices generated from the engine.
  Tested by installing and starting each package on Arch, Ubuntu, Debian,
  Fedora, Tumbleweed, Void, Linux arm64, Flatpak, Nix and Windows in CI.
- Milestone 6: iOS. The Xcode project exports on Linux (`make build
  ARGS=--target ios`); CI archives it on macOS without signing and keeps
  an unsigned `.ipa`. Landscape, iOS 16+, saves and castles visible in
  the Files app. Safe areas now apply to menus and the editor as well as
  the HUD; levels pause when the app goes to the background; the editor
  shows touch tips on touch screens. docs/IOS.md explains signing with a
  free Apple account.
- Milestone 7: performance harness (`make perf`: cost of a physics tick
  in the heaviest scenes; worst 8.5 ms, p95 at most 3.5 ms) with a CI
  budget; fire drawn as overlapping flame tongues with embers and a
  flickering light; one SemVer version in `app.env` mapped to what each
  format needs (deb/rpm `1.0.0~rc.1`, pacman `1.0.0rc1`, numeric for
  Windows and iOS, AppStream `type="development"`).

### Fixed
- Translatable strings split over several lines (or built from pieces)
  were missing from the catalogue; the extractor now reads whole files and
  the editor tips are one sentence per string.
- Installing godot-rapier into a fresh clone (the addons folder did not
  exist yet) now works, and any failure stops instead of reporting success.
- `make dev` exited silently on interactive runs (no `--yes`); optional
  packages are now filtered by availability and installed in one visible
  call.
- Simulation was not reproducible between runs (global RNG in headgear
  props); slow motion could shift body removal. Both fixed and tested.

[Unreleased]: https://github.com/oreo1298/ctc/compare/v1.0.0-rc.1...HEAD
[1.0.0-rc.1]: https://github.com/oreo1298/ctc/releases/tag/v1.0.0-rc.1
