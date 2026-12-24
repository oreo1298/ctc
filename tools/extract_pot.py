#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Extract translatable strings into game/locale/messages.pot and keep
game/locale/en.po complete (English msgids, identity translations).

Sources:
  * tr("...") and tr_n("...", "...") literals in game/**/*.gd, and
    I18n.tr_noop("...") for messages built in static code
  * every string value in a constant marked with a "# translated" comment
  * translatable fields of game/data/**/*.json (names, descriptions,
    grievances, subtitles, verdicts, taglines) and all dialogue

Usage: extract_pot.py GAME_DIR [--check]
  --check   exit 1 if messages.pot or en.po would change (for CI)
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

TR_RE = re.compile(r'\b(?:tr|tr_noop)\(\s*"((?:[^"\\]|\\.)*)"\s*[),]')
TRN_RE = re.compile(r'\btr_n\(\s*"((?:[^"\\]|\\.)*)"\s*,\s*"((?:[^"\\]|\\.)*)"')
TR_BLOCK_RE = re.compile(r'^# translated\nconst .*?^\}', re.M | re.S)
VALUE_RE = re.compile(r':\s*"((?:[^"\\]|\\.)*)"')
DATA_KEYS = {"name", "short_name", "description", "grievance", "tagline", "subtitle", "verdict", "lines", "blurb"}
HEADER = '''# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: CC-BY-SA-4.0
#
# {title}
# Regenerate with `make pot`; do not edit messages.pot by hand.
msgid ""
msgstr ""
"Project-Id-Version: {project}\\n"
{lang}"MIME-Version: 1.0\\n"
"Content-Type: text/plain; charset=UTF-8\\n"
"Content-Transfer-Encoding: 8bit\\n"
"Plural-Forms: nplurals=2; plural=(n != 1);\\n"
'''


def esc(s: str) -> str:
    return s.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n")


def unesc(s: str) -> str:
    return s.encode("utf-8").decode("unicode_escape").encode("latin-1").decode("utf-8")


def collect(game: Path) -> tuple[dict[str, set[str]], dict[str, tuple[str, set[str]]]]:
    singles: dict[str, set[str]] = {}
    plurals: dict[str, tuple[str, set[str]]] = {}
    for gd in sorted(game.rglob("*.gd")):
        rel = gd.relative_to(game)
        if rel.parts[0] in ("addons", ".godot"):
            continue
        text = gd.read_text(encoding="utf-8")
        # File-only references: line numbers would make every code edit
        # invalidate the catalogue. The whole file is scanned at once so a
        # call split over lines (tr(\n "...")) is still found.
        ref = str(rel)
        for m in TRN_RE.finditer(text):
            one, many = unesc(m.group(1)), unesc(m.group(2))
            plurals.setdefault(one, (many, set()))[1].add(ref)
        for m in TR_RE.finditer(text):
            singles.setdefault(unesc(m.group(1)), set()).add(ref)
        for block in TR_BLOCK_RE.findall(text):
            for m in VALUE_RE.finditer(block):
                singles.setdefault(unesc(m.group(1)), set()).add(ref)
    for js in sorted((game / "data").rglob("*.json")):
        rel = js.relative_to(game)
        # Schemas and developer test levels are not player-facing text.
        if "schemas" in rel.parts or "dev" in rel.parts:
            continue

        def walk(node: object, wanted: bool) -> None:
            if isinstance(node, dict):
                for k, v in node.items():
                    walk(v, k in DATA_KEYS or (wanted and not isinstance(v, str)))
            elif isinstance(node, list):
                for v in node:
                    walk(v, wanted)
            elif wanted and isinstance(node, str) and node.strip():
                singles.setdefault(node, set()).add(str(rel))

        walk(json.loads(js.read_text(encoding="utf-8")), False)
    for k in plurals:
        singles.pop(k, None)
    return singles, plurals


def render(singles: dict[str, set[str]], plurals: dict[str, tuple[str, set[str]]], project: str, lang: str | None) -> str:
    title = "Translation template." if lang is None else f"{lang} catalogue (English msgids)."
    out = [HEADER.format(title=title, project=project, lang=f'"Language: {lang}\\n"\n' if lang else "")]
    for msgid in sorted(singles):
        out.append("")
        for ref in sorted(singles[msgid])[:4]:
            out.append(f"#: {ref}")
        if "%" in msgid:
            out.append("#, c-format")
        out.append(f'msgid "{esc(msgid)}"')
        out.append(f'msgstr "{esc(msgid) if lang == "en" else ""}"')
    for one in sorted(plurals):
        many, refs = plurals[one]
        out.append("")
        for ref in sorted(refs)[:4]:
            out.append(f"#: {ref}")
        out.append("#, c-format")
        out.append(f'msgid "{esc(one)}"')
        out.append(f'msgid_plural "{esc(many)}"')
        out.append(f'msgstr[0] "{esc(one) if lang == "en" else ""}"')
        out.append(f'msgstr[1] "{esc(many) if lang == "en" else ""}"')
    return "\n".join(out) + "\n"


def main(argv: list[str]) -> int:
    if len(argv) < 2 or argv[1] in ("-h", "--help"):
        print(__doc__)
        return 0 if len(argv) >= 2 else 2
    game = Path(argv[1])
    check = "--check" in argv[2:]
    project = "game"
    m = re.search(r'^config/name="([^"]*)"', (game / "project.godot").read_text(), re.M)
    if m:
        project = m.group(1)
    singles, plurals = collect(game)
    outputs = {
        game / "locale" / "messages.pot": render(singles, plurals, project, None),
        game / "locale" / "en.po": render(singles, plurals, project, "en"),
    }
    changed = []
    for path, text in outputs.items():
        old = path.read_text(encoding="utf-8") if path.exists() else ""
        if old != text:
            changed.append(path)
            if not check:
                path.write_text(text, encoding="utf-8")
    n = len(singles) + len(plurals)
    if check and changed:
        print(f"translation catalogues out of date: {', '.join(str(c) for c in changed)}; run `make pot`")
        return 1
    print(f"{n} strings; {'checked' if check else 'wrote'} {len(outputs)} catalogue(s)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
