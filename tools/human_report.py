# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Sum up runs of the human-like bot (one JSON object per line on stdin)."""
import collections
import json
import pathlib
import statistics
import sys

runs = [json.loads(line) for line in sys.stdin if line.strip()]
if not runs:
    sys.exit("no runs finished")
seeds = [r["seed"] for r in runs]
if len(set(seeds)) != len(seeds):
    sys.exit(f"the same games were played twice: {len(seeds)} runs, {len(set(seeds))} seeds")
won = [r for r in runs if r["won"]]
shots = sorted(r["shots"] for r in won)
print(f"{sys.argv[1]}: {len(won)}/{len(runs)} won", end="")
if shots:
    q = lambda f: shots[min(len(shots) - 1, int(len(shots) * f))]
    print(f"; shots to win: median {statistics.median(shots):g}, best {shots[0]}, "
          f"quarter {q(.25)}, three quarters {q(.75)}, worst {shots[-1]}")
    print(f"  won with the first shot: {sum(s == 1 for s in shots)}; suggested par: "
          f"gold {max(1, q(.25))}, silver {q(.5) + 1}, bronze {q(.75) + 3}")
castle = pathlib.Path(__file__).parent.parent / f"game/data/castles/{sys.argv[1]}.json"
par = json.loads(castle.read_text(encoding="utf-8")).get("par", {})
if shots and par:
    share = lambda m: sum(s <= par[m] for s in shots) / len(runs)
    print("  medals at today's par:", ", ".join(
        f"{m} ({par[m]}) {share(m):.0%}" for m in ("gold", "silver", "bronze")))
print(f"  castle wrecked: median {statistics.median(r['wrecked'] for r in runs):.0%}")
used = collections.Counter()
for r in runs:
    used.update(r["ammo"])
print("  ammo fired:", ", ".join(f"{k} {v}" for k, v in used.most_common()))
tricks = collections.Counter(s for r in runs for s in set(r.get("styles", [])))
if tricks:
    print("  how it happened:", ", ".join(f"{k} {v / len(runs):.0%}" for k, v in tricks.most_common()))
if won and "--codes" in sys.argv:
    for r in sorted(won, key=lambda r: r["shots"])[:4]:
        print(f"  {r['shots']} shots: {r['code']}")
