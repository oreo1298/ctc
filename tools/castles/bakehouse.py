# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Bakehouse, second castle of Cinderreach (docs/DESIGN.md §4.6).

Hook: There is dough in the cellar, it has been rising since Monday, and
nobody has told the people upstairs.

After every shot the dough comes up half a metre, and the middle of the house
has to go somewhere. A firepot is an oven: it rises twice as much at once and
then it is bread. A heavy stone lets the air out, and whatever stood on it
comes down.
"""
from castle import Castle

c = Castle("bakehouse", seed=62)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Bakehouse"
d["subtitle"] = "In which something is rising"
d["hook"] = "There is dough in the cellar, it has been rising since Monday, and nobody has told the people upstairs."
d["grievance"] = [
    "Aunt Blodwen bakes the royal bread. She has always baked the royal bread.",
    "This week there was none, and she says I should come and see why.",
    "I am coming. I have brought something to see it with.",
]
d["verdict"] = "Well done on the outside. We shall need more butter."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 1, "iron": 2, "keg": 1, "frost": 1}
d["par"] = {"gold": 4, "silver": 6, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}

# ------------------------------------------------- the house, three rooms wide ---
A = (28.0, 31.9, 36.1, 40.0)
c.on(34.0, -5.0, 3.0, 6.0, "dough", style="dough", tag="dough", id="dough")
y = c.storey(A, 0, 2.7, t=1.0, course=0.9, ids=["a0", "a1", "a2"], over=0.3, thick=0.34,
             wall=dict(tough=1.7, heavy=1.25, **BRICK), slab=dict(tough=3.2))
A1 = y
y = c.storey(A, y, 2.7, t=0.86, course=0.9, ids=["b0", "b1", "b2"], over=0.35, wall=dict(tough=1.5, heavy=1.1, **BRICK),
             slab=dict(tough=2.8))
A2 = y
y = c.storey(A, y, 2.5, t=0.76, course=0.84, ids=["c0", "c1", "c2"], over=0.35, wall=dict(tough=1.3, **BRICK),
             slab=dict(tough=2.4))
A3 = y
for a, b in ((A[0], A[1]), (A[2], A[3])):
    c.on((a + b) / 2, y, 3.9, 2.4, "slate", shape="tri", style="roof", tough=2.2, heavy=0.5)
c.wall(32.9, y, 0.7, 2.2, 1.1, tough=1.4, **BRICK)
c.wall(35.1, y, 0.7, 2.2, 1.1, tough=1.4, **BRICK)
c.on(34.0, y + 2.2, 3.5, 0.3, "wood", style="floor", id="d1", tough=2)
c.on(34.0, y + 2.5, 3.7, 1.9, "slate", shape="tri", style="roof", tough=2, heavy=0.5)

# ----------------------------------------------------------------- the ovens ---
c.on(29.4, 0, 1.6, 1.3, "stone", style="oven", id="oven_0", tough=1.4)
c.on(38.7, 0, 1.6, 1.3, "stone", style="oven", id="oven_1", tough=1.4)
c.on(30.7, 0, 0.8, 1.0, "flour", style="sack", id="sack_0")
c.on(37.3, 0, 0.8, 1.0, "flour", style="sack", id="sack_1")
c.on(29.6, A1, 1.8, 0.78, "wood", style="table", id="table")
c.on(38.9, A1, 0.9, 1.6, "wood", style="shelves")
c.on(38.4, A2, 1.7, 0.7, "wood", style="bed")
c.on(29.1, A2, 0.9, 1.5, "wood", style="shelves")
c.on(33.1, A2, 1.1, 0.8, "wood", style="desk")

# ------------------------------------------------------- the shop, across the yard ---
B = (43.6, 47.2)
y = c.storey(B, 0, 2.6, t=0.8, course=0.87, ids="s0", over=0.4, wall=dict(tough=1.2), slab=dict(tough=2))
B1 = y
y = c.storey(B, y, 2.4, t=0.7, course=0.8, ids="s1", over=0.4, wall=dict(tough=1.1), slab=dict(tough=2))
c.on(45.4, y, 5.0, 2.5, "slate", shape="tri", style="roof", tough=2, heavy=0.5)
c.on(46.0, 0, 1.6, 0.9, "wood", style="counter", id="counter")

c.actor("Aunt Blodwen", "royal", 34.4, A1, look="blodwen", role="knead", height=1.55)
c.actor("Uncle Emrys", "royal", 30.85, A1, look="emrys", role="feast", height=1.65)
c.actor("Cousin Myfanwy", "royal", 34.7, A2, look="myfanwy", role="read", height=1.6)
c.actor("Uncle Idris", "royal", 34.0, A3, look="idris", role="stand", height=1.65)
c.actor("Aunt Angharad", "royal", 37.15, A2, look="angharad", role="stand", height=1.6)
c.actor("Cousin Ifor", "royal", 45.2, B1, look="ifor", role="stand", height=1.5)
c.actor("Sir Ieuan", "knight", 42.0, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "dough", "ammo": ["firepot"]}, {"part": "dough", "ammo": ["iron", "keg"]}, {"part": "a1", "ammo": ["firepot"]}]
d["cinder"] = {"dough": {"part": "dough", "by": 0.55, "steps": 7, "low": 0.7}}
c.room(A[0] + 0.5, 0, A[1] - 0.5, 2.7, "bakery", "a0")
c.room(A[1] + 0.5, 0, A[2] - 0.5, 2.7, "cellar", "a1")
c.room(A[2] + 0.5, 0, A[3] - 0.5, 2.7, "bakery", "a2")
c.room(A[0] + 0.45, A1, A[1] - 0.45, A1 + 2.7, "hall", "b0", windows=[29.9])
c.room(A[1] + 0.45, A1, A[2] - 0.45, A1 + 2.7, "kitchen", "b1", windows=[33.2])
c.room(A[2] + 0.45, A1, A[3] - 0.45, A1 + 2.7, "store", "b2", windows=[37.8])
c.room(A[0] + 0.4, A2, A[1] - 0.4, A2 + 2.5, "store", "c0", windows=[30.6])
c.room(A[1] + 0.4, A2, A[2] - 0.4, A2 + 2.5, "study", "c1", windows=[34.0])
c.room(A[2] + 0.4, A2, A[3] - 0.4, A2 + 2.5, "bedroom", "c2", windows=[39.0])
c.room(33.3, A3, 34.7, A3 + 2.2, "store", "d1")
c.room(B[0] + 0.4, 0, B[1] - 0.4, 2.6, "bakery", "s0", windows=[44.8])
c.room(B[0] + 0.35, B1, B[1] - 0.35, B1 + 2.4, "bedroom", "s1", windows=[46.2])

if __name__ == "__main__":
    c.write()
