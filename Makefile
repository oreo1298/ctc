# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
#
# Developer entry points. `make help` lists them. Every target is a thin
# wrapper around a script in scripts/ so CI and humans run the same thing.

SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c
.DEFAULT_GOAL := help
MAKEFLAGS += --no-print-directory

GODOT_SH := scripts/godot.sh
VENV := .venv
PY := $(VENV)/bin/python
GAME := game
# Extra arguments for `make run`, e.g. make run ARGS="--level greenmantle-01"
ARGS ?=

SHELL_SCRIPTS := $(shell find scripts tests packaging benchmarks tools -name '*.sh' -type f 2>/dev/null | sort)
GD_SOURCES = $(shell find $(GAME) -name '*.gd' -not -path '$(GAME)/addons/*' -not -path '$(GAME)/.godot/*' | sort)

.PHONY: help
help: ## Show this help
	@grep -hE '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-18s\033[0m %s\n", $$1, $$2}'

# ----------------------------------------------------------------- setup ---
.PHONY: dev
dev: ## Install deps, pinned Godot + templates, linters, GUT (re-runnable)
	scripts/bootstrap.sh

.PHONY: import
import: ## (Re)import game assets headlessly
	$(GODOT_SH) --headless --path $(GAME) --import

# ------------------------------------------------------------------- run ---
.PHONY: run
run: import ## Run the game
	$(GODOT_SH) --path $(GAME) $(ARGS)

.PHONY: editor
editor: ## Open the Godot editor on the project
	$(GODOT_SH) --path $(GAME) --editor

# ------------------------------------------------------------------ test ---
.PHONY: test
test: import test-scripts test-unit test-sim smoke ## Run all tests

.PHONY: test-sim
test-sim: import ## Simulation determinism (repeat runs, slow motion), and the benchmark
	tests/sim/test_slowmo_determinism.sh
	tests/sim/test_benchmark.sh

.PHONY: test-unit
test-unit: import ## GDScript unit tests (GUT, headless)
	$(GODOT_SH) --throwaway --headless --fixed-fps 60 --path $(GAME) -s addons/gut/gut_cmdln.gd \
		-gdir=res://tests/unit -ginclude_subdirs -gexit -glog=1

.PHONY: test-scripts
test-scripts: ## Tests for the shell scripts
	tests/scripts/test_bootstrap_detect.sh
	tests/scripts/test_bootstrap_dryrun.sh

.PHONY: smoke
smoke: import ## Boot the game headlessly for a few frames
	$(GODOT_SH) --throwaway --headless --path $(GAME) -- --smoke-test

# ------------------------------------------------------------------ lint ---
.PHONY: lint
lint: lint-shell lint-gd lint-data lint-reuse lint-identity lint-pot ## Run every linter

.PHONY: lint-shell
lint-shell: ## shellcheck all bash scripts
	$(VENV)/bin/shellcheck $(SHELL_SCRIPTS)

.PHONY: lint-gd
lint-gd: ## gdlint + gdformat --check
	@if [ -n "$(GD_SOURCES)" ]; then \
		$(VENV)/bin/gdlint $(GD_SOURCES) && \
		$(VENV)/bin/gdformat --check $(GD_SOURCES); \
	fi

.PHONY: lint-data
lint-data: ## Validate game data against JSON schemas
	$(PY) -I tools/validate_data.py $(GAME)/data

.PHONY: lint-reuse
lint-reuse: ## REUSE licensing compliance
	$(VENV)/bin/reuse lint

.PHONY: lint-identity
lint-identity: ## Check name/ID/version agree with app.env
	scripts/sync-identity.sh --check

.PHONY: lint-pot
lint-pot: ## Check translation catalogues are up to date
	$(PY) -I tools/extract_pot.py $(GAME) --check

.PHONY: pot
pot: ## Regenerate locale/messages.pot and en.po from code and data
	$(PY) -I tools/extract_pot.py $(GAME)

.PHONY: sfx
sfx: ## Regenerate the procedural sound effects (game/audio/sfx)
	python3 -I tools/sfx/generate.py $(GAME)/audio/sfx

.PHONY: music
music: ## Recompose the music loops (game/audio/music), about 15 s
	python3 -I tools/music/compose.py $(GAME)/audio/music

.PHONY: fmt
fmt: ## Auto-format GDScript
	$(VENV)/bin/gdformat $(GD_SOURCES)

.PHONY: sync-identity
sync-identity: ## Propagate app.env into project files
	scripts/sync-identity.sh

# ------------------------------------------- build, package, install ---
# These dispatch to scripts/<target>.sh; targets whose script does not exist
# yet say which milestone adds them (docs/ROADMAP.md).
define dispatch
	@if [ -x scripts/$(1).sh ]; then scripts/$(1).sh $(ARGS); \
	else echo "make $(1): not implemented yet (see docs/ROADMAP.md)" >&2; exit 2; fi
endef

.PHONY: build
build: ## Headless exports: Linux x86_64/arm64, Windows (scripts/build.sh)
	$(call dispatch,build)

.PHONY: package
package: ## AppImage, Flatpak, deb, rpm, PKGBUILDs, Nix (scripts/package.sh)
	$(call dispatch,package)

.PHONY: install
install: ## Install for this user under ~/.local (ARGS=--system for /usr/local)
	$(call dispatch,install)

.PHONY: uninstall
uninstall: ## Remove what install added (ARGS=--purge also removes saves)
	$(call dispatch,uninstall)

.PHONY: perf
perf: import ## Physics/CPU cost of the heaviest scenes (ARGS="--write" updates docs/benchmarks/perf.md)
	scripts/perf.sh $(ARGS)

.PHONY: test-install
test-install: ## install.sh/uninstall.sh in a temporary HOME (after build/package)
	tests/packaging/test_install.sh

.PHONY: test-containers
test-containers: ## Install + smoke-test dist/ packages in distro containers (docker/podman)
	tests/packaging/containers.sh $(ARGS)

.PHONY: screenshots
screenshots: import ## Render key scenes to PNG (Xvfb + llvmpipe + Compatibility)
	$(call dispatch,screenshots)

.PHONY: strip
strip: import ## Film strip of a siege: make strip CODE=SR1... [OUT=build/strip.png]
	scripts/strip.sh "$(or $(OUT),build/strip.png)" "$(CODE)"

.PHONY: human
human: import ## How a human-like player fares: make human [CASTLE=greenmantle-keep] [ARGS=--runs=32]
	scripts/human.sh "$(or $(CASTLE),greenmantle-keep)" $(ARGS)

.PHONY: choice
choice: import ## Which ammunition is best at which castle (long): make choice [ARGS="--steps=8 home"]
	scripts/choice.sh $(ARGS)

.PHONY: benchmark
benchmark: import ## Frame times on this machine, full screen (ARGS=--size=3840x2160)
	scripts/benchmark.sh $(ARGS)

.PHONY: icons
icons: import ## Photograph the game's models for the interface (game/art/icons)
	scripts/icons.sh

.PHONY: validate-levels
validate-levels: import ## Search solutions + par for every level and write them
	scripts/validate-levels.sh --mode search --write $(ARGS)

.PHONY: check-levels
check-levels: import ## Every castle is stable and every stored proof still wins
	scripts/validate-levels.sh --mode stability
	scripts/validate-levels.sh --mode replay

.PHONY: levels
levels: ## Regenerate campaign level geometry from tools/levels/build_levels.py
	python3 -I tools/levels/build_levels.py $(GAME)

# ----------------------------------------------------------------- clean ---
.PHONY: clean
clean: ## Remove build outputs (keeps caches and saves)
	rm -rf build dist

# ------------------------------------------------------------ 2.0 tools ---
.PHONY: aim-table
aim-table: import ## Print the release window for every load and distance
	@$(GODOT_SH) --headless --path $(GAME) -s tools/aim_table.gd | tail -n +5
