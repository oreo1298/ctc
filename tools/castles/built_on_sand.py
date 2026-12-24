# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Built on Sand, fourth castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: the whole house stands on a heap of sand, and one old wall holds the
heap together.

The sand is sand: a few hundred kilos to the grain. Let it out at the bottom
and the house comes down with it, in its own time. Cousin Thaddeus has built
on the rock next door, and mentions it.
"""
import math

from castle import Castle

c = Castle("built-on-sand", seed=34)
d = c.d
d["realm"] = "saffron"
d["name"] = "Built on Sand"
d["subtitle"] = "In which the ground gives notice"
d["hook"] = "The whole house stands on a heap of sand, and one old wall is all that holds the heap together."
d["grievance"] = [
    "Uncle Rufus was warned about sand.",
    "I warned him. It was a very good letter.",
    "He used it to stop a draught.",
]
d["verdict"] = "The house has moved to a more sheltered position, below the road."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "keg": 1, "iron": 1}
d["par"] = {"gold": 2, "silver": 4, "bronze": 7}
# The hill it leans against.
d["ground"] = [[-60, 0], [23.4, 0], [34.4, 2.1], [35.6, 4.9], [90, 4.9]]
STONE = {"style": "ashlar"}

# ----------------------------------------------------------- the old wall ---
WALL, H = 23.4, 4.5
for i in range(5):
    c.on(WALL, i * 0.9, 1.1 - 0.05 * i, 0.9, "stone", style="rubble", heavy=2.2, brittle=True, tough=0.62, id=f"wall_{i}",
         held=[f"wall_{i - 1}" if i else "wall_1"])
# Two buttresses, because somebody did read the letter.
c.poly(22.32, 1.1, [(-0.55, -1.1), (0.52, -1.1), (0.52, 1.1)], "stone", style="buttress", heavy=2.3, brittle=True, tough=0.7, id="buttress")

# ----------------------------------------------------------------- the sand ---
# Dropped in one by one, the big ones and the small ones as they come, each
# into the lowest place it finds: a heap that is laid in rows does not run.
grains = []
LEFT = WALL + 0.58


def bed(x):
    return 2.1 * max(0.0, x - WALL) / (34.4 - WALL)


def right(y):
    return 34.4 + max(0.0, y - 2.1) * 1.2 / 2.8


def rest(x, rad):
    y = bed(x) + rad * 1.01
    for gx, gy, gr in grains:
        d = abs(gx - x)
        if d < gr + rad:
            y = max(y, gy + math.sqrt((gr + rad) ** 2 - d * d))
    return y


TOP = 4.75
while True:
    rad = round(c.rng.uniform(0.27, 0.45), 3)
    best = min(((rest(x, rad), x) for x in [LEFT + rad + k * 0.05 for k in range(230)] if x + rad < right(rest(x, rad)) - 0.05), default=None)
    if best is None or best[0] + rad > TOP - 0.08:
        break
    grains.append((best[1], best[0] + 0.004, rad))
for x, y, rad in grains:
    c.part(x, y, shape="circle", radius=rad, mat="sand", style="sand", stiff=1)

# ---------------------------------------------------------------- the house ---
# A stone raft, two rooms on it, and a tower at the back end.
c.part(29.2, TOP + 0.2, 8.6, 0.4, "wood", style="floor", id="raft", tag="floor", tough=5, heavy=1.3)
y = TOP + 0.4
F1 = y
for x in (25.3, 29.4, 33.1):
    c.wall(x, y, 0.6, 2.7, 0.9, **STONE)
c.part(29.2, y + 2.85, 8.5, 0.3, "wood", style="floor", id="upper", tough=2)
F2 = y + 3.0
for x in (28.0, 33.1):
    c.wall(x, F2, 0.55, 2.5, 0.84, **STONE)
c.part(30.55, F2 + 2.65, 5.8, 0.3, "wood", style="floor", id="top", tough=1.6)
c.merlons(27.8, 33.3, F2 + 2.8, w=0.5, h=0.6, gap=0.5)
c.on(26.1, F2, 1.5, 0.7, "wood", style="bench")
c.on(28.3, F1, 1.0, 0.95, "wood", style="desk")
c.on(32.2, F1, 1.0, 1.7, "wood", style="shelves")
c.on(31.9, F2, 1.6, 0.75, "wood", style="bed")

# On the rock, two paces further on, somebody who listened.
ROCK = 4.9
for x in (37.6, 41.0):
    c.wall(x, ROCK, 0.6, 2.6, 0.87, tough=1.2, **STONE)
c.part(39.3, ROCK + 2.77, 4.3, 0.34, "stone", style="cornice", id="rock_roof", tough=1.4)
c.merlons(37.3, 41.3, ROCK + 2.94, w=0.5, h=0.55, gap=0.5)
c.on(40.1, ROCK, 0.9, 0.95, "wood", style="desk")

c.actor("Cousin Thaddeus", "royal", 38.8, ROCK, look="thaddeus", role="stand", height=1.6, flip=True)
c.actor("Uncle Rufus", "royal", 26.9, F1, look="rufus", role="read", height=1.6)
c.actor("Aunt Rosalind", "royal", 29.6, F2, look="rosalind", role="sweep", height=1.6)
c.actor("Sir Godfrey", "knight", 42.6, ROCK, look="knight", role="guard", height=1.6)
c.room(37.9, ROCK, 40.7, ROCK + 2.6, "study", None, windows=[39.6])
c.room(25.6, F1, 29.1, F1 + 2.7, "study", "raft", windows=[27.2])
c.room(29.7, F1, 32.8, F1 + 2.7, "store", "raft")
c.room(28.3, F2, 32.8, F2 + 2.5, "tiled", "upper", windows=[30.2], torch=[32.2])

if __name__ == "__main__":
    c.write()
