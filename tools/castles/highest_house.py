# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Highest House, first castle of Skyreach (docs/DESIGN.md §4.7).

Hook: after every shot the lightning strikes the highest thing standing, and
so far that is an iron rod.

The rod has a chain, and the chain takes everything down into the rock. Knock
the rod off and the next highest thing is Uncle Ruprecht, who is standing next
to it to be the tallest man in the family. After him it is the roof on the
right, with Aunt Irmgard under it. Or cut the chain and leave the rod: then it
hands everything it gets to the tower it stands on, once for every shot.
"""
from skyreach import crag

G = 1.5
c = crag("highest-house", 71, 27.4, 49.0, G)
d = c.d
d["name"] = "The Highest House"
d["subtitle"] = "In which somebody has to be the tallest"
d["hook"] = "After every shot the lightning strikes the highest thing standing, and so far that is an iron rod."
d["grievance"] = [
    "Uncle Ruprecht's house is taller than mine.",
    "He had it measured. He had MINE measured. He sent me both numbers, framed.",
    "Look at him, Pip. Up there. In this weather.",
]
d["verdict"] = "We measured it again. It came out rather shorter."
d["supply"] = {"boulder": -1, "chain": 1, "iron": 2}
d["par"] = {"gold": 4, "silver": 6, "bronze": 9}
S = {"style": "ashlar"}


def tower(xs, y, storeys, name, t, course=0.92, over=0.32, tough=1.15):
    floors = [y]
    for i, h in enumerate(storeys):
        y = c.storey(xs, y, h, t=t[i], course=h / 3, ids=[f"{name}{i}"], over=over, thick=0.32,
                     wall=dict(tough=tough, **S), slab=dict(tough=1.7))
        floors.append(y)
    return floors


# --------------------------------------------------------------- three of them ---
L = tower((29.0, 32.2), G, (2.7, 2.5), "l", (0.85, 0.75))
c.roof(30.6, L[2], 4.8, 2.6, tough=1.6, heavy=0.6)
M = tower((35.6, 39.0), G, (2.9, 2.8, 2.7, 2.6), "m", (1.0, 0.92, 0.84, 0.76), tough=1.7)
c.merlons(35.0, 38.4, M[4], w=0.5, h=0.62, gap=0.62)
R = tower((42.6, 45.8), G, (2.8, 2.7, 2.5), "r", (0.95, 0.85, 0.75), tough=1.4)
c.roof(44.2, R[3], 4.8, 4.35, tough=1.5, heavy=0.5)
# ------------------------------------------------------------- the rod, and its chain ---
c.on(39.05, M[4], 0.7, 0.8, "stone", style="plinth", id="plinth", tough=1.5)
c.on(39.05, M[4] + 0.8, 0.2, 3.5, "iron", style="rod", tag="rod", id="rod", held=["plinth"], tough=0.55)
c.link("rope", "rod", [40.6, G + 0.1], [39.05, M[4] + 1.0], chain=True, tough=1.6)
# ---------------------------------------------------------------- bridges between ---
for x0, x1, y, n in ((32.95, 34.78, L[1], "bw"), (39.86, 41.8, R[1], "be")):
    c.on((x0 + x1) / 2, y - 0.3, x1 - x0 - 0.04, 0.3, "wood", style="floor", id=n, tough=1.4,
         held=["l0", "m0"] if n == "bw" else ["m0", "r0"])
# ---------------------------------------------------------------------- insides ---
c.on(31.2, G, 1.0, 1.0, "wood", style="barrel")
c.on(29.9, L[1], 0.9, 1.5, "wood", style="shelves")
c.on(37.6, G, 1.6, 0.8, "wood", style="table")
c.on(38.0, M[1], 0.9, 1.5, "wood", style="shelves")
c.on(38.1, M[3], 0.9, 0.85, "wood", style="desk")
c.on(37.7, M[2], 1.7, 0.7, "wood", style="bed")
c.on(43.6, R[1], 1.0, 1.0, "wood", style="barrel")
c.on(44.9, R[2], 1.0, 0.85, "wood", style="desk")

c.actor("Uncle Ruprecht", "royal", 37.6, M[4], look="ruprecht", role="proud", height=1.95)
c.actor("Aunt Irmgard", "royal", 43.9, R[2], look="irmgard", role="stand", height=1.6)
c.actor("Cousin Adelbert", "royal", 31.0, L[1], look="adelbert", role="read", height=1.6)
c.actor("Aunt Walburga", "royal", 36.75, M[1], look="walburga", role="stand", height=1.6)
c.actor("Uncle Eberhard", "royal", 44.9, G, look="eberhard", role="stand", height=1.6, flip=True)
c.actor("Sir Gottfried", "knight", 34.0, G, look="knight", role="guard", height=1.6)
d["heights"] = {"lightning": {"rod": "rod", "earth": 0}}
d["tells"] = [{"part": "rod"}, {"part": "rod"}, {"link": 0, "ammo": ["chain", "iron"]}]
for i, look in enumerate(("store", "study")):
    c.room(29.45, L[i], 31.75, L[i] + 2.5, look, f"l{i}", windows=[30.6])
for i, look in enumerate(("hall", "study", "bedroom", "study")):
    c.room(36.05, M[i], 38.55, M[i] + 2.6, look, f"m{i}", windows=[37.3])
for i, look in enumerate(("cellar", "store", "study")):
    c.room(43.0, R[i], 45.35, R[i] + 2.5, look, f"r{i}", windows=[44.2])

if __name__ == "__main__":
    print("rod", M[4] + 4.3, "ruprecht", M[4] + 1.95, "right roof", R[3] + 4.35, "left", L[2] + 2.6)
    c.write()
