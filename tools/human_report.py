# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Sum up runs of the human-like bot (one JSON object per line on stdin)."""
import collections
import json
import statistics
import sys

runs = [json.loads(line) for line in sys.stdin if line.strip()]
if not runs:
    sys.exit("no runs finished")
won = [r for r in runs if r["won"]]
shots = sorted(r["shots"] for r in won)
print(f"{sys.argv[1]}: {len(won)}/{len(runs)} won", end="")
if shots:
    q = lambda f: shots[min(len(shots) - 1, int(len(shots) * f))]
    print(f"; shots to win: median {statistics.median(shots):g}, best {shots[0]}, "
          f"quarter {q(.25)}, three quarters {q(.75)}, worst {shots[-1]}")
    print(f"  won with the first shot: {sum(s == 1 for s in shots)}; suggested par: "
          f"gold {max(1, q(.25))}, silver {q(.5) + 1}, bronze {q(.75) + 3}")
print(f"  castle wrecked: median {statistics.median(r['wrecked'] for r in runs):.0%}")
used = collections.Counter()
for r in runs:
    used.update(r["ammo"])
print("  ammo fired:", ", ".join(f"{k} {v}" for k, v in used.most_common()))
if won and "--codes" in sys.argv:
    for r in sorted(won, key=lambda r: r["shots"])[:4]:
        print(f"  {r['shots']} shots: {r['code']}")
