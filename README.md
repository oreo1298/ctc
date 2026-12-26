<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Siegefall

*Working title, see [docs/classic/DESIGN.md §10](docs/classic/DESIGN.md#10-naming).*

King Grumbold the Petty has grievances, nearly all of them about his own
family. You have a trebuchet. Tap once to start the swing and tap again to let
go: the moment of release is your aim.

![Aiming: the whole castle is in view](docs/screenshots/store/aiming.jpg)

* **48 castles in six realms**, each with an idea of its own: a house on a
  single arch, a family that is half painted boards, a cellar full of rising
  dough, the King's own funeral going by in boats
* **Stone, timber, glass and ice that crack and fall for real**, in rooms with
  furniture and people in them. Fire spreads, frost makes brittle, powder does
  what powder does
* **More than eighty relatives**, and every one of them has an opinion
* **Eight kinds of ammunition**, a counterweight to choose, and a window of at
  least 50 ms to hit what you aimed at
* **A war table, trophies and a yard** where the trebuchet is dressed up.
  Nothing is for sale and nothing has to be played twice
* **A drawing office** for castles of your own, sent to friends as a short code
* One-button mode, slower swing, less shake and flash, bigger text, every
  control remappable
* Made for Linux first, also for Windows and iOS
* No ads, no in-app purchases, no tracking, no network. Ever.

| | |
|---|---|
| ![A powder keg reaches the tower](docs/screenshots/store/collapse.jpg) | ![The war table](docs/screenshots/store/war-table.jpg) |
| ![Skyreach, in a thunderstorm](docs/screenshots/store/skyreach.jpg) | ![The drawing office](docs/screenshots/store/drawing-office.jpg) |

<sub>Drawn by the game itself at the High setting, on a software renderer.</sub>

> **Where it stands: 2.0.0-alpha.1.** The campaign is complete, with an ending.
> Nothing has been released yet, so there is nothing to download: build it from
> source, as below. It has been checked by tests, by a bot that plays like a
> person, and by looking at pictures. An RTX 4090 draws it at 4K with 149 fps on
> average. Speed on integrated graphics, how it sounds, and iOS devices still
> need a person. See
> [docs/ROADMAP.md](docs/ROADMAP.md).

## Play it now

You need `git`, `bash`, `make` and about 6 GB of disk. Everything else is
installed by the bootstrap script, which detects your distro:

```bash
git clone https://github.com/oreo1298/ctc.git siegefall
cd siegefall
make dev      # packages (sudo), pinned Godot (no root), once
make run      # play
```

`git pull && make run` brings it up to date later on.

To have it in your menu, `make build && make install` puts it into `~/.local`
(or `make install ARGS=--system` for `/usr/local`). `make uninstall` takes it
out again and keeps your saves unless you add `ARGS=--purge`.

How fast is it on your machine? `make benchmark` plays one siege on each
quality setting, High at 4K, Medium at 1440p and Low at 1080p whatever the size
of your screen, and writes `build/benchmark.md`. It takes about three minutes.

## How to play

* **Tap, click, Space or gamepad A** starts the swing, and again lets go. Early
  is a high lob, late is flat and fast, too late is the dirt. A short chalk arc
  shows where a release *now* would land.
* **W / S** (or the D-pad, or tap the stones) add and remove counterweight.
  More stones throw further and hit harder.
* **Q / E** (or the shoulder buttons, or the wheel) choose the ammunition.
  Boulders never run out. Everything else is counted.
* Some ammunition does one more thing on a tap **in flight**: scatter-stones
  burst, a keg goes off early.
* Once it has landed, a tap brings you straight back to the trebuchet.
* **Z** or Tab looks closer, **R** starts again, **Esc** pauses.

Everybody pictured at the top left has to go. Fewer shots win better
medals, and a medal never decides what you may play next.

## The classic game

The 72 levels of 1.0 are still in the menu, with their medals and their own
drawn look. Their castle editor has gone, and castles and `SF1…` codes made
with it still open in the drawing office.

<details>
<summary>Pictures of the classic game</summary>

| | |
|---|---|
| ![Aiming](docs/screenshots/aim.png) | ![The swing](docs/screenshots/swing.png) |
| ![Impact](docs/screenshots/impact.png) | ![Gold medal](docs/screenshots/win.png) |
| ![Seven materials, cracked](docs/screenshots/materials.png) | ![Each material breaks its own way](docs/screenshots/shatter.png) |
| ![Saffron Reach at night](docs/screenshots/saffron.png) | ![The Frostfang Citadel under the aurora](docs/screenshots/frostfang.png) |
| ![Level select](docs/screenshots/levels.png) | ![The void flask](docs/screenshots/void.png) |

</details>

## Packages

`make build ARGS="--target all" && make package` makes all of these in `dist/`.
None is published yet, and the AUR packages do not exist yet either.

| System | Package | Install |
|---|---|---|
| Any Linux (x86_64, arm64) | `Siegefall-<ver>-<arch>.AppImage` | `chmod +x` it and run it |
| Any Linux | `siegefall-<ver>-linux-<arch>.tar.gz` | unpack, then `./install.sh` (to `~/.local`, no root) |
| Arch, CachyOS, Manjaro | AUR `siegefall-bin` or `siegefall` (from source) | `paru -S siegefall-bin` |
| Debian, Ubuntu, Mint | `siegefall_<ver>-1_<arch>.deb` | `sudo apt install ./siegefall_*.deb` |
| Fedora, openSUSE | `siegefall-<ver>-1.<arch>.rpm` | `sudo dnf install ./siegefall-*.rpm` / `sudo zypper install ./siegefall-*.rpm` |
| Flatpak | `Siegefall-<ver>.flatpak` | `flatpak install ./Siegefall-*.flatpak` |
| NixOS / Nix | `flake.nix` | `nix run github:oreo1298/ctc` |
| Windows 10/11 | `siegefall-<ver>-windows-x86_64-setup.exe` or `.zip` | run the installer (no admin rights), or unzip and play |
| iPhone, iPad | Xcode project / unsigned `.ipa` | build and sign it yourself: [docs/IOS.md](docs/IOS.md) |

Details are in [docs/PACKAGING.md](docs/PACKAGING.md).

## Working on it

```bash
make test     # unit tests, determinism, smoke test
make lint     # shellcheck, gdlint/gdformat, data schemas, REUSE
make help     # everything else
```

`scripts/bootstrap.sh --help` lists every option. Useful ones are
`--dry-run`, `--skip-packages` (no sudo at all) and `--editor-only` (skips
the 1.3 GB export templates, which only packages need).

| Distro family | What `make dev` does |
|---|---|
| Arch, CachyOS, Manjaro, EndeavourOS | `pacman -S --needed …` |
| Debian, Ubuntu, Mint, Pop!_OS | `apt-get install …` |
| Fedora, Nobara | `dnf install …` |
| openSUSE Leap / Tumbleweed | `zypper install …` |
| Void | `xbps-install …` |
| Gentoo | `emerge --noreplace …` (Xvfb needs `USE=xvfb` on xorg-server) |
| NixOS | run `nix develop` first, then `make dev` inside the shell |
| Silverblue, Kinoite, Bazzite, SteamOS | no package layering: use distrobox (the script prints the exact commands) |
| anything else | prints the list of what's needed and exits |

The Godot editor (4.8-stable, pinned in [`toolchain.lock`](toolchain.lock)) is
downloaded into `~/.cache/siegefall-dev/` and checked against its official
SHA-512. Export templates go into `~/.local/share/godot/export_templates/`.

Saves and your castles live in `~/.local/share/siegefall/`, settings in
`~/.config/siegefall/` (Flatpak: under
`~/.var/app/io.github.oreo1298.Siegefall/`; Windows: `%APPDATA%\siegefall\`).

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). Design
decisions are explained in [docs/DESIGN.md](docs/DESIGN.md), what we thought
of our own pictures in [docs/ART_REVIEW.md](docs/ART_REVIEW.md), and the castle
file format in [docs/LEVEL_FORMAT.md](docs/LEVEL_FORMAT.md).

## Licence

Code is [MIT](LICENSES/MIT.txt). Original art, audio, levels and docs are
[CC BY-SA 4.0](LICENSES/CC-BY-SA-4.0.txt). Third-party assets keep their own
licences, which are listed in [CREDITS.md](CREDITS.md) and in the game under
Settings → Thanks. The repository is [REUSE](https://reuse.software)-compliant.

Siegefall is an original game inspired by the genre that *Castle Clout* and
*Crush the Castle* started. It uses none of their names, art, sounds, or
levels.
