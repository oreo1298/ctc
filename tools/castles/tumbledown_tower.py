# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Tumbledown Tower, second castle of the campaign (docs/DESIGN.md §4.1).

Hook: the tower has been falling over for thirty years. Hit it low and it falls
towards you, on a cottage and a goat; hit it high and it falls away from you,
on the smallest room in the castle.

Its weight rests almost exactly over the stump on the right; a prop on the left
does the rest. `balance` prints how near a thing it is.
"""
import math

from castle import Castle

c = Castle("tumbledown-tower", seed=5)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "Tumbledown Tower"
d["subtitle"] = "In which gravity is owed thirty years"
d["hook"] = ("The tower has been falling over for thirty years: hit it low and it falls "
             "towards you, hit it high and it falls away.")
d["grievance"] = [
    "Great-Uncle Edwin looks at my castle through a tube.",
    "At night. In my nightshirt.",
    "Bring down his tower. My goat is grazing there, so think first.",
]
d["verdict"] = "It would have fallen anyway. It just needed company."
d["look"] = "gloom"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["ground"] = [[-60, 0], [90, 0]]
d["supply"] = {"boulder": -1, "iron": 1, "keg": 1}
d["par"] = {"gold": 2, "silver": 4, "bronze": 7}
STONE = {"style": "ashlar"}

# ------------------------------------------------------------- the cottage ---
# x 18.6 to 22.8. Agnes moved out of the tower the year it started.
for x in (18.85, 22.55):
    c.wall(x, 0, 0.42, 2.3, 1.15, "wood", style="timber")
c.part(20.7, 2.44, 4.3, 0.28, "wood", style="beam", id="cottage_beam", tough=1.2)
c.poly(19.7, 3.28, [(-1.45, -0.7), (1.0, -0.7), (1.0, 0.7), (0.1, 0.7)], "thatch", style="thatch")
c.poly(21.7, 3.28, [(-1.0, -0.7), (1.45, -0.7), (-0.1, 0.7), (-1.0, 0.7)], "thatch", style="thatch")
c.on(21.55, 0, 1.0, 0.75, "wood", style="table_small")

# --------------------------------------------------------------- the tower ---
# A stump, a prop, and everything on them leaning to the right.
CX, FOOT = 30.6, 2.1
LEAN = -4.0
STUMP, HALF = 31.72, 0.32
under = lambda x: FOOT + (x - CX) * math.tan(math.radians(LEAN))
for x in (28.45, 29.1):
    c.on(x, 0, 0.34, under(x) - 0.01, "wood", style="prop", id=f"prop_{x}", tag="prop", tough=0.7)
c.on(STUMP, 0, 1.0, 0.95, style="ashlar", tough=2)
q = [(-HALF, 0.95), (HALF, 0.95), (HALF, under(STUMP + HALF) - 0.01), (-HALF, under(STUMP - HALF) - 0.01)]
c.poly(STUMP, 1.5, [(a, b - 1.5) for a, b in q], style="ashlar", tough=2)
m = c.mark()
c.on(CX, FOOT, 5.6, 0.5, style="flags", id="slab", tough=2.5)
y = FOOT + 0.5
W = 2.0
for i, (h, half) in enumerate(((2.7, 2.0), (2.6, 1.95), (2.6, 1.9), (2.5, 1.85))):
    c.wall(CX - half, y, 0.78, h, 0.9, **STONE)
    c.wall(CX + half, y, 0.78, h, 0.9, **STONE)
    y += h
    if i < 3:
        c.part(CX, y + 0.16, 2 * half + 0.86, 0.32, "wood", style="floor", id=f"tower_{i + 1}", tough=1.5)
        y += 0.32
c.part(CX, y + 0.19, 2 * 1.85 + 1.2, 0.38, "stone", style="cornice", id="tower_top", tough=1.3)
y += 0.38
TOP = y
c.merlons(CX - 2.4, CX - 0.1, y)
c.merlons(CX + 0.95, CX + 2.4, y)
# His life's work, and the books that prop it up.
c.on(CX + 1.0, 5.62, 0.8, 1.7, "wood", style="shelves")
c.on(CX - 0.95, 5.62, 0.7, 0.62, "wood", style="crate")
c.on(CX - 0.7, 8.54, 1.3, 0.62, "wood", style="cot")
c.on(CX + 0.9, 11.4 + 0.06, 0.62, 0.6, "wood", style="crate")
c.room(CX - 1.6, FOOT + 0.5, CX + 1.6, FOOT + 3.2, "store", "slab", door=CX, torch=[CX - 1.0])
c.room(CX - 1.55, 5.62, CX + 1.55, 8.22, "ledger", "tower_1", windows=[CX])
c.room(CX - 1.5, 8.54, CX + 1.5, 11.14, "bedchamber", "tower_2", windows=[CX + 0.4], torch=[CX - 0.9])
c.room(CX - 1.45, 11.46, CX + 1.45, 13.96, "store", "tower_3", windows=[CX])
turn = c.lean(m, (CX, FOOT), LEAN)

# ------------------------------------------------------------ the outhouse ---
# x 38.6 to 40.6, at a respectful distance.
for x in (38.8, 40.5):
    c.wall(x, 0, 0.26, 2.2, 2.2, "wood", style="planking")
c.part(39.65, 2.3, 2.3, 0.2, "wood", style="planks", id="outhouse_lid")
c.roof(39.65, 2.4, 2.6, 0.9, "thatch", style="thatch")

# ------------------------------------------------------------ the household ---
ex, ey = turn(CX + 0.4, TOP)
c.actor("Great-Uncle Edwin", "royal", ex, ey, look="edwin", role="stargaze", height=1.6)
c.actor("Dame Agnes", "royal", 20.2, 0, look="agnes", role="stand", height=1.6)
c.actor("Cousin Tobias", "royal", 39.65, 0, look="tobias", role="throne", height=1.2, width=0.7)
c.actor("Bernard", "goat", 25.0, 0.0, look="goat", role="graze", id="goat", height=1.0, width=1.25, mass=80, hp=22,
        impact_speed=2.2)
c.room(19.06, 0.0, 22.34, 2.3, "cottage", None, windows=[19.7], hearth=20.95)
c.room(38.93, 0.0, 40.37, 2.2, "outhouse", None)

if __name__ == "__main__":
    print("  weight over", c.balance(m), "stump to", STUMP - HALF, STUMP + HALF)
    c.write()
