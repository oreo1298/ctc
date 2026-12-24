# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The House on Fire, fourth castle of Cinderreach (docs/DESIGN.md §4.6).

Hook: The house has been on fire since the spring, and one pump is all that
keeps it to a single room.

Everything is soaked, and powder is only a nuisance. Then the pump stops, everything dries, and the house remembers what it has
been meaning to do.
"""
from castle import Castle

c = Castle("house-on-fire", seed=64)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The House on Fire"
d["subtitle"] = "In which nobody is alarmed"
d["hook"] = "The house has been on fire since the spring, and one pump is all that keeps it to a single room."
d["grievance"] = [
    "Uncle Gethin keeps the fire brigade. He also keeps the fire.",
    "It is only the one room, he says, and they have stopped using it.",
    "He sends me a bill for the water, because it is the King's river.",
]
d["verdict"] = "It is out. So is everybody else."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "chain": 1, "keg": 1, "frost": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}

# --------------------------------------------------------------- the house ---
A = (27.2, 31.0, 34.8, 38.6)
F, y = [], 0
for i, (h, t) in enumerate(((2.8, 1.05), (2.8, 0.95), (2.7, 0.85), (2.5, 0.76))):
    F.append(y)
    y = c.storey(A, y, h, t=t, course=h / 3, ids=[f"h{i}{k}" for k in range(3)], over=0.3, thick=0.32,
                 wall=dict(tough=2.5 - 0.25 * i, heavy=1.25, **BRICK), slab=dict(tough=2.6))
for k in range(3):
    c.on((A[k] + A[k + 1]) / 2, y, 3.7, 2.3, "slate", shape="tri", style="roof", tough=2.2, heavy=0.5)
# The room they have stopped using.
c.on(32.35, F[1], 1.5, 0.75, "wood", style="table", id="fuel_0", tough=2)
c.on(33.6, F[1], 0.9, 1.6, "wood", style="shelves", id="fuel_1", tough=2)
c.on(28.7, F[0], 1.0, 1.0, "wood", style="barrel")
c.on(37.2, F[0], 1.6, 0.8, "wood", style="table")
c.on(28.6, F[1], 1.7, 0.7, "wood", style="bed")
c.on(37.4, F[1], 0.9, 1.5, "wood", style="shelves")
c.on(32.0, F[2], 1.1, 0.8, "wood", style="desk")
c.on(36.2, F[3], 1.7, 0.7, "wood", style="bed")
c.on(28.2, F[3], 0.9, 1.5, "wood", style="shelves")

# ----------------------------------------- the pump, in the yard behind the house ---
c.on(45.0, 0, 4.4, 0.5, "stone", style="plinth", id="pad", tough=3, heavy=1.4)
c.on(45.2, 0.5, 1.5, 1.35, "iron", style="fire_pump", tag="pump", id="pump", heavy=0.3, tough=0.55)
for x in (48.8, 51.2):
    c.wall(x, 0, 0.7, 4.6, 1.15, tough=1.5, heavy=1.2)
c.on(50.0, 4.6, 3.8, 0.35, "wood", style="floor", id="stand", tough=2.6)
c.on(50.0, 4.95, 2.3, 1.9, "wood", style="water_tank", tag="tank", id="tank", tough=2.4, heavy=1.6)

c.actor("Uncle Gethin", "royal", 43.8, 0.5, look="gethin", role="pump", height=1.65)
c.actor("Aunt Angharad", "royal", 46.6, 0.5, look="angharad", role="pump", height=1.6, flip=True)
c.actor("Aunt Dilys", "royal", 30.0, F[1], look="dilys", role="sweep", height=1.65)
c.actor("Uncle Emrys", "royal", 33.4, F[2], look="emrys", role="read", height=1.65)
c.actor("Cousin Myfanwy", "royal", 37.4, F[2], look="myfanwy", role="stand", height=1.6)
c.actor("Uncle Emlyn", "royal", 30.2, F[3], look="emlyn", role="stand", height=1.6)
c.actor("Aunt Blodwen", "royal", 36.0, F[0], look="blodwen", role="feast", height=1.55)
c.actor("Sir Ieuan", "knight", 40.8, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "pump"}, {"part": "tank"}, {"part": "pump", "ammo": ["keg", "boulder"]}]
d["cinder"] = {"pump": {"parts": ["pump", "tank"], "by": ["Uncle Gethin", "Aunt Angharad"],
                        "burning": ["fuel_0", "fuel_1"], "lag": 2.5}}
LOOKS = (("cellar", "store", "kitchen"), ("bedroom", "burnt", "study"), ("study", "hall", "store"), ("store", "bedroom", "bedroom"))
for i, row in enumerate(LOOKS):
    for k, look in enumerate(row):
        c.room(A[k] + 0.5, F[i], A[k + 1] - 0.5, F[i] + (2.8, 2.8, 2.7, 2.5)[i], look, f"h{i}{k}",
               **({"windows": [(A[k] + A[k + 1]) / 2 + (0.5 if k else -0.4)]} if i else {}))

if __name__ == "__main__":
    c.write()
