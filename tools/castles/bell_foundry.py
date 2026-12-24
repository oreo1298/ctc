# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Bell Foundry, sixth castle of Cinderreach (docs/DESIGN.md §4.6).

Hook: A cauldron of molten bronze hangs under the roof, and a wooden floor is
no more to it than a suggestion.

The floors lie on ledges, so the walls stay when a floor goes. Tip the
cauldron and tomorrow's bell runs down through the house storey by storey, and
is a lump in the cellar a quarter of a minute later.
"""
from castle import Castle

c = Castle("bell-foundry", seed=66)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Bell Foundry"
d["subtitle"] = "In which a bell is cast, widely"
d["hook"] = "A cauldron of molten bronze hangs under the roof, and a wooden floor is no more to it than a suggestion."
d["grievance"] = [
    "Uncle Emrys has cast a bell in my honour. It is flat.",
    "He says that it is a perfect likeness.",
    "He is pouring another one tomorrow. I should like to be in time for it.",
]
d["verdict"] = "It is the largest bell I own, and quite the lowest."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "chain": 2, "iron": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}

A = (28.4, 32.0, 36.2, 39.8)
H, T = (2.9, 2.9, 2.8), (1.0, 0.92, 0.84)
y, F = 0, [0]
for i in range(3):
    y = c.ledged(A, y, H[i], t=T[i], course=0.85, ids=[f"f{i}{k}" for k in range(3)], thick=0.26,
                 wall=dict(tough=1.7 - 0.2 * i, heavy=1.2, **BRICK), slab=dict(tough=1.5))
    F.append(y + 0.26)
# The casting loft: two piers and a beam, open to the yard.
for x in (A[1], A[2]):
    c.wall(x, y, 0.8, 3.4, 0.85, tough=1.5, heavy=1.1, **BRICK)
TOP = y + 3.4
c.on(34.1, TOP, 6.4, 0.5, "wood", style="great_beam", id="beam", tough=3.4, heavy=1.2)
c.on(34.1, TOP + 0.5, 6.0, 1.9, "slate", shape="tri", style="roof", tough=2, heavy=0.45)
c.merlons(28.9, 31.4, y + 0.26, w=0.55, h=0.75, gap=0.5, tough=1.2)
c.merlons(36.8, 39.3, y + 0.26, w=0.55, h=0.75, gap=0.5, tough=1.2)

# -------------------------------------------------------------- the cauldron ---
POT = (34.1, y + 1.55)
c.part(POT[0], POT[1], 1.7, 1.15, "iron", style="crucible", tag="crucible", id="pot", heavy=0.45, tough=1.2, stiff=0.6)
for sx in (-0.75, 0.75):
    c.link("rope", "pot", (POT[0] + sx, TOP), (POT[0] + sx, POT[1] + 0.5), a="beam", chain=True, tough=2)

c.on(29.5, F[0], 1.0, 1.0, "wood", style="barrel")
c.on(33.3, F[0], 1.5, 1.1, "stone", style="mould", id="mould_0", tough=1.3)
c.on(38.0, F[0], 1.1, 0.95, "wood", style="crate")
c.on(30.6, F[1], 1.6, 0.78, "wood", style="table")
c.on(33.1, F[1], 0.9, 1.5, "wood", style="shelves")
c.on(38.5, F[2], 1.6, 0.7, "wood", style="bed")
c.on(33.1, F[2], 1.1, 0.8, "wood", style="desk")

c.actor("Uncle Emrys", "royal", 35.0, F[2], look="emrys", role="read", height=1.65)
c.actor("Cousin Myfanwy", "royal", 34.8, F[1], look="myfanwy", role="polish", height=1.6)
c.actor("Uncle Gethin", "royal", 35.0, F[0], look="gethin", role="stand", height=1.65)
c.actor("Aunt Blodwen", "royal", 29.4, F[1], look="blodwen", role="feast", height=1.55)
c.actor("Aunt Dilys", "royal", 37.4, F[2], look="dilys", role="stand", height=1.65)
c.actor("Uncle Emlyn", "royal", 30.0, F[2], look="emlyn", role="stand", height=1.6)
c.actor("Sir Ieuan", "knight", 25.6, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"link": 0, "ammo": ["chain", "iron"]}, {"link": 1, "ammo": ["chain"]}, {"part": "pot"}]
d["cinder"] = {"crucible": {"part": "pot", "drops": 34}}
LOOKS = (("cellar", "forge", "store"), ("kitchen", "hall", "store"), ("study", "study", "bedroom"))
for i in range(3):
    for k in range(3):
        c.room(A[k] + T[i] / 2 + 0.03, F[i], A[k + 1] - T[i] / 2 - 0.03, F[i] + H[i] - (0.26 if i else 0), LOOKS[i][k],
               f"f{i}{k}", **({"windows": [(A[k] + A[k + 1]) / 2 + (0.4 if k != 1 else 0)]} if i else {}))

if __name__ == "__main__":
    c.write()
