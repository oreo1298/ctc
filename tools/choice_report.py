#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Reads what scripts/choice.sh measured and says who is best where.

A siege so far is worth the share of the targets that are down, plus a tenth of
the share of the castle that is wrecked, which decides between equals. A thumb
is not a machine: a release counts half, its two neighbours a quarter each.

  choice_report.py --best FILE        the best shot in there, as the sweep takes it
  choice_report.py DIR CASTLE …       the table
"""

import collections
import pathlib
import re
import sys

LINE = re.compile(
    r"^\[sweep\] (\w+:(\d):([\d.]+)(?:@\d+)?) down (\d+)/(\d+) wrecked ([\d.]+)"
)
# Closer than this is as good as equal.
EQUAL = 0.02


def best(path: pathlib.Path) -> tuple[float, str]:
    """What the best release is worth, and which it is."""
    loads: dict[str, dict[float, tuple[float, str]]] = collections.defaultdict(dict)
    if path.exists():
        for line in path.read_text(errors="replace").splitlines():
            if m := LINE.match(line):
                worth = int(m[4]) / max(1, int(m[5])) + 0.1 * float(m[6])
                # With the third tap or without it, whichever is better.
                was = loads[m[2]].get(float(m[3]), (-1.0, ""))
                loads[m[2]][float(m[3])] = max(was, (worth, m[1]), key=lambda x: x[0])
    top = (0.0, "")
    for by_phase in loads.values():
        v = [by_phase[k] for k in sorted(by_phase)]
        for i, (mid, shot) in enumerate(v):
            left, right = v[max(i - 1, 0)][0], v[min(i + 1, len(v) - 1)][0]
            top = max(top, (0.25 * left + 0.5 * mid + 0.25 * right, shot))
    return top


def table(out: pathlib.Path, castles: list[str]) -> None:
    wins: dict[str, list[str]] = collections.defaultdict(list)
    seen: collections.Counter[str] = collections.Counter()
    print("share of the targets down after one of these and a boulder (after it alone)\n")
    for castle in castles:
        worth = {}
        for p in out.glob(f"{castle}.*.first"):
            alone = best(p)[0]
            worth[p.name.split(".")[1]] = (max(alone, best(p.with_suffix(".then"))[0]), alone)
        if not worth:
            continue
        rank = sorted(worth.items(), key=lambda kv: kv[1], reverse=True)
        print(f"{castle:22}", "  ".join(f"{a} {v:.2f} ({w:.2f})" for a, (v, w) in rank))
        for a, (v, _) in rank:
            seen[a] += 1
            if v >= rank[0][1][0] - EQUAL and v > 0.0:
                wins[a].append(castle)
    print()
    for a, n in seen.most_common():
        print(f"{a:8} best at {len(wins[a]):2} of {n:2}: {', '.join(wins[a])}")
    few = [a for a in seen if len(wins[a]) < 3]
    if few:
        print("best at fewer than three:", ", ".join(few))


if __name__ == "__main__":
    if sys.argv[1] == "--best":
        print(best(pathlib.Path(sys.argv[2]))[1] or "boulder:3:0.6")
    else:
        table(pathlib.Path(sys.argv[1]), sys.argv[2:])
