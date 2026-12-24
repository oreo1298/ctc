# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Weigh House, fifth castle of the campaign (docs/DESIGN.md §4.1).

Hook: two brothers live on the two pans of one pair of scales. Whatever you
knock off one of them brings the other one down.

A tower with an aisle on either side carries the beam, which turns on a knife
edge. The pans hang from it on chains, over the yard: a long way to fall.
"""
from castle import Castle

c = Castle("weigh-house", seed=12)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "The Weigh House"
d["subtitle"] = "In which a fair balance is struck"
d["hook"] = ("Two brothers live on the two pans of one pair of scales: whatever you knock off "
             "one of them brings the other one down.")
d["grievance"] = [
    "The twins inherited everything equally.",
    "They have been checking it ever since.",
    "I inherited a saucepan. Tip them out.",
]
d["verdict"] = "Found wanting. Both of them, by exactly the same amount."
d["look"] = "gloom"
d["wind"] = 0
d["firm"] = 6
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "chain": 2}
d["par"] = {"gold": 2, "silver": 4, "bronze": 6}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}

CX = 31.0
ARM = 6.6

# --------------------------------------------------------------- the tower ---
# x 28.9 to 33.1, four floors, and a stone chair for the beam on top.
y = 0.0
floors = []
half = 1.75
for i, h in enumerate((3.0, 2.8, 2.7)):
    for s in (-1, 1):
        c.wall(CX + s * half, y, 0.8, h, 0.95, tough=1.7, heavy=1.3, **STONE)
    y += h
    c.part(CX, y + 0.17, 2 * half + 0.95, 0.34, "wood" if i < 2 else "stone", style="floor" if i < 2 else "cornice",
           id=f"weigh_{i + 1}", tough=1.7)
    y += 0.34
    floors.append(y)
TOP = y
c.poly(CX, TOP + 0.7, [(-1.15, -0.7), (1.15, -0.7), (0.5, 0.7), (-0.5, 0.7)], style="ashlar", id="chair", tag="chair", tough=1.6)
AXLE = TOP + 1.85
# The beam: oak and iron, with a pointer that keeps it honest.
c.part(CX, AXLE, 2 * ARM + 0.5, 0.42, "wood", style="scale_beam", id="beam", tag="beam", aloof=True, tough=5, stiff=0.7, heavy=0.7)
c.link("hinge", "beam", [CX, AXLE], a="chair")
c.on(CX - 1.75, TOP, 0.55, 0.8, style="merlon")
c.on(CX + 1.75, TOP, 0.55, 0.8, style="merlon")

# ---------------------------------------------------------------- the pans ---
PAN = 5.9
for s, side in ((-1, "l"), (1, "r")):
    x = CX + s * ARM
    c.part(x, PAN - 0.16, 3.0, 0.32, "wood", style="scale_pan", id=f"pan_{side}", tag="pan", tough=2.2, heavy=1.4)
    for k in (-1, 1):
        c.link("rope", f"pan_{side}", [x, AXLE - 0.2], [x + k * 1.35, PAN], a="beam", chain=True, tough=1.2)
    # What a gentleman needs, weighed to the ounce.
    c.on(x - s * 0.95, PAN, 0.62, 0.62, "wood", style="chest", heavy=2.5)
    c.on(x + s * 1.02, PAN, 0.5, 0.95, "wood", style="chair")

# -------------------------------------------------------------- the aisles ---
# Leaning on the tower, clear of the pans: a clerk's office and a lock-up.
for s in (-1, 1):
    c.wall(CX + s * 4.15, 0, 0.6, 2.7, 0.9, **STONE)
    c.wall(CX + s * 2.49, 0, 0.5, 2.7, 0.9, **STONE)
    m = CX + s * 3.36
    c.part(m, 2.86, 2.22, 0.32, "wood", style="beam", id=f"aisle_{'l' if s < 0 else 'r'}", tough=1.3)
    c.poly(m, 3.62, [(s * 1.15, -0.6), (s * -1.1, -0.6), (s * -1.1, 0.8), (s * -0.7, 0.8)][::s], "slate", style="gable")
# The yard, where everything waits to be weighed and one thing is about to be.
for x, y0 in ((22.95, 0), (23.6, 0), (24.25, 0), (24.9, 0), (23.27, 0.55), (23.92, 0.55), (24.58, 0.55)):
    c.on(x, y0, 0.6, 0.54, "cloth", style="sack", heavy=4)
for x, y0 in ((39.9, 0), (40.7, 0), (41.5, 0), (40.3, 0.8), (41.1, 0.8)):
    c.on(x, y0, 0.78, 0.8, "wood", style="crate")
c.on(27.55, 0, 0.7, 0.95, "wood", style="desk")
c.on(34.4, 0, 0.6, 0.6, "wood", style="chest", heavy=2)

# ------------------------------------------------------------ the household ---
for s, name, look in ((-1, "Cousin Osbert", "osbert"), (1, "Cousin Osgar", "osgar")):
    c.actor(name, "royal", CX + s * ARM + s * 0.15, PAN, look=look, role="weigh", height=1.6, flip=s > 0)
c.actor("Great-Aunt Constance", "royal", CX, floors[1], look="constance", role="stand", height=1.6)
c.actor("Sir Tancred", "knight", 20.6, 0, look="knight", role="guard", height=1.6)
c.room(CX - 1.38, 0.0, CX + 1.38, 3.0, "passage", None, torch=[CX])
c.room(CX - 1.38, floors[0], CX + 1.38, floors[0] + 2.8, "counting", "weigh_1", windows=[CX])
c.room(CX - 1.38, floors[1], CX + 1.38, floors[1] + 2.7, "ledger", "weigh_2", windows=[CX])
c.room(27.15, 0.0, 28.26, 2.7, "ledger", None)
c.room(33.74, 0.0, 34.85, 2.7, "store", None)

if __name__ == "__main__":
    c.write()
