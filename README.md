<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Siegefall

*Working title, see [docs/classic/DESIGN.md §10](docs/classic/DESIGN.md#10-naming).*

> **This is the 2.0 rebuild (branch `siegefall-2.0`).** The whole campaign is
> there, *Greenmantle*, *Saffron Reach*, *Frostfang*, *Mirefen*, *Cinderreach* and
> *Skyreach*: forty-eight castles in 3D, more than eighty relatives, a war table,
> trophies, a band, replays, an ending, and a drawing office for castles of your
> own. Packages and iOS still have to catch up with it. The title screen starts it, and the classic game (below) is still in the menu.
> It is not on the repository's default branch yet, so name the branch when
> you clone:
>
> ```bash
> git clone -b siegefall-2.0 https://github.com/oreo1298/ctc.git siegefall-2.0
> cd siegefall-2.0
> make dev && make run
> ```
>
> There are no packages of 2.0 yet. See
> [docs/DESIGN.md](docs/DESIGN.md) and [docs/ART_REVIEW.md](docs/ART_REVIEW.md).

![Siegefall 2.0: the title screen, with Greenmantle Keep](docs/screenshots/2.0/title.webp)

![The drawing office, where players draw castles of their own](docs/screenshots/2.0/drawing-office.webp)

A free and open-source 2D physics game. A petty king wants his rivals'
castles flattened, and you have a trebuchet. Tap once to start the swing and
tap again to let go. The moment of release is your aim.

* Unlimited shots, with gold/silver/bronze medals for doing it in fewer
* 8 kinds of ammo (boulders, iron balls, powder kegs, frost flasks, a tiny
  black hole…) and 8 materials that each break their own way
* 6 realms × 12 levels (72 castles), plus a castle builder with shareable
  level codes
* Made for Linux first, also on Windows and iOS
* No ads, no in-app purchases, no tracking, no network. Ever.

> **The classic game: release candidate 1.0.0-rc.1.** Milestones 0–7 are done: the
> full campaign (6 realms × 12 levels, each proven beatable by a bot that
> also sets par), wind, powder stores that chain-react,
> eight ammo types, seven materials that crack and break into real pieces,
> fire and frost, procedural sound, level select, settings and accessibility
> options, a castle editor with offline share codes, and packages for
> Linux, Windows and iOS. Nothing has been published yet.
> See [docs/ROADMAP.md](docs/ROADMAP.md).

| | |
|---|---|
| ![Aiming](docs/screenshots/aim.png) | ![The swing](docs/screenshots/swing.png) |
| ![Impact](docs/screenshots/impact.png) | ![Gold medal](docs/screenshots/win.png) |
| ![Seven materials, cracked](docs/screenshots/materials.png) | ![Each material breaks its own way](docs/screenshots/shatter.png) |
| ![Saffron Reach at night](docs/screenshots/saffron.png) | ![The Frostfang Citadel under the aurora](docs/screenshots/frostfang.png) |
| ![Level select](docs/screenshots/levels.png) | ![The void flask](docs/screenshots/void.png) |

<sub>Rendered by `make screenshots` (software OpenGL, the low-quality tier).</sub>

## How to play

* **Tap / click / Space / gamepad A** once to start the swing and again to let
  go. Let go early for a high lob, later for a flat fast shot, and too late
  sends it into the dirt.
* Knock out every royal and knight. Fewer shots earn better medals.
* **R** restarts instantly, **Esc** pauses, and **Q / E** (or the shoulder
  buttons, or the mouse wheel) switch ammo once you have more than one.
* Some ammo has a mid-air action. Tap again in flight to burst scatter-stones,
  light a powder keg early, snap a chain shot or open a void flask.
* Settings → Access has one-button mode, a slower swing, reduced shake and
  flashing, material patterns that don't rely on colour, and text size.
  Every control can be remapped.

## Install

**Nothing has been released yet, so there is nothing to download. The AUR
packages don't exist yet either, and the Nix command points at the classic
branch.** For now, [build from source](#build-from-source). The table shows what `make build &&
make package` is set up to produce in `dist/`. The packages have been tested
with the classic game, not with 2.0.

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

From a clone, `make build && make install` installs your own build into `~/.local` (or
`make install ARGS=--system` for `/usr/local`). Remove it with
`make uninstall`, or `~/.local/lib/siegefall/uninstall.sh`. Saves are kept
unless you add `--purge`. Packaging details are in
[docs/PACKAGING.md](docs/PACKAGING.md).

## Build from source

You need `git`, `bash` and `make`. Everything else is installed by the
bootstrap script, which detects your distro:

```bash
git clone -b siegefall-2.0 https://github.com/oreo1298/ctc.git siegefall-2.0
cd siegefall-2.0
make dev      # = scripts/bootstrap.sh: packages (sudo), pinned Godot (no root)
make run      # play
make test     # unit tests + smoke test
make lint     # shellcheck, gdlint/gdformat, data schemas, REUSE
```

Without `-b siegefall-2.0` you get the classic game, whose `make dev` stops
with "godot-rapier zip does not match the pinned SHA-256". The fix is only on
this branch.

`scripts/bootstrap.sh --help` lists every option. Useful ones are
`--dry-run`, `--skip-packages` (no sudo at all) and `--editor-only` (skips
the 1.3 GB export templates).

### Per-distro notes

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

### Where your data lives

* Linux: saves and your castles in `~/.local/share/siegefall/`, settings in
  `~/.config/siegefall/` (Flatpak: under `~/.var/app/io.github.oreo1298.Siegefall/`)
* Windows: `%APPDATA%\siegefall\`

## Contributing

Contributions are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md). Design
decisions are explained in [docs/DESIGN.md](docs/DESIGN.md), and the level
file format in [docs/LEVEL_FORMAT.md](docs/LEVEL_FORMAT.md).

## Licence

Code is [MIT](LICENSES/MIT.txt). Original art, audio, levels and docs are
[CC BY-SA 4.0](LICENSES/CC-BY-SA-4.0.txt). Third-party assets keep their own
licences, which are listed in [CREDITS.md](CREDITS.md). The repository is
[REUSE](https://reuse.software)-compliant.

Siegefall is an original game inspired by the genre that *Castle Clout* and
*Crush the Castle* started. It uses none of their names, art, sounds, or
levels.
