# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Hanging House, second castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: it was built from the top down. Four floors hang one under the other
from a single beam, so the ground floor is the last to arrive.

The beam sticks out over a cliff with a pile of stone on its tail. Every floor
hangs on two chains from the floor above it; the lowest one hangs on ropes,
because the money ran out.
"""
from castle import Castle

c = Castle("hanging-house", seed=33)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Hanging House"
d["subtitle"] = "In which the ground floor is still on its way"
d["hook"] = ("It was built from the top down: every floor hangs from the one above it, so whatever you "
             "cut takes everything below along.")
d["grievance"] = [
    "Cousin Valentine began with the roof.",
    "He says foundations are for people without vision.",
    "Show him the ground.",
]
d["verdict"] = "All four floors are now on the ground floor."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 8
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "chain": 2, "firepot": 1}
d["par"] = {"gold": 2, "silver": 3, "bronze": 6}
d["ground"] = [[-60, 0], [34.6, 0], [35.6, 13.6], [90, 13.6]]
STONE = {"style": "ashlar"}
CX = 29.3
EDGE, TOP = 35.6, 13.6

# ---------------------------------------------------------------- the beam ---
# It lies on the edge of the cliff, and a pile of stone sits on its tail.
c.part(35.4, TOP + 0.4, 19.4, 0.8, "wood", style="beam", id="beam", tag="beam", tough=5, heavy=1.2)
for x, y0, w, h in ((40.6, 0, 2.2, 1.1), (43.0, 0, 2.2, 1.1), (41.2, 1.1, 1.9, 1.0), (43.2, 1.1, 1.8, 1.0), (42.2, 2.1, 2.0, 0.9)):
    c.on(x, TOP + 0.8 + y0, w, h, "stone", style="counterweight", tag="tail_stone", heavy=1.5, tough=2.5)
# The gatehouse on the cliff: the only door in the house is up here.
for x in (37.0, 39.0):
    c.on(x, TOP + 0.8, 0.45, 2.4, "wood", style="pole")
c.on(38.0, TOP + 3.2, 3.2, 1.3, "thatch", style="thatch", shape="tri")

# -------------------------------------------------------------- the floors ---
FY = [11.0, 8.0, 5.0, 2.0]
WIDE = [7.4, 6.8, 6.2, 5.6]
above, ay = "beam", TOP
for i, (y, w) in enumerate(zip(FY, WIDE)):
    fid = f"floor_{i}"
    c.part(CX, y - 0.17, w, 0.34, "wood", style="floor", id=fid, tag="floor", tough=2.6, heavy=1.1)
    for s in (-1, 1):
        x = CX + s * (w / 2 - 0.25)
        c.link("rope", fid, [x + s * 0.12, ay if i == 0 else ay - 0.34], [x, y], a=above, chain=i < 3, tough=[4.0, 3.0, 2.0, 0.6][i])
    above, ay = fid, y
c.on(CX - 1.9, FY[0], 0.9, 1.7, "wood", style="wardrobe")
c.on(CX + 1.7, FY[0], 1.7, 0.75, "wood", style="bed")
c.on(CX + 1.5, FY[1], 1.6, 0.85, "wood", style="table")
c.on(CX - 2.0, FY[1], 0.5, 0.95, "wood", style="chair")
c.on(CX - 1.4, FY[2], 0.9, 1.6, "wood", style="shelves")
c.on(CX + 1.7, FY[2], 0.6, 0.6, "wood", style="crate")
c.on(CX + 1.4, FY[3], 0.6, 0.55, "wood", style="crate")
c.on(CX + 1.4, FY[3] + 0.55, 0.5, 0.5, "cloth", style="sack", heavy=2)
# Screens for walls: nobody wants to be reminded.
for i, (y, w) in enumerate(zip(FY, WIDE)):
    for s in (-1, 1):
        c.on(CX + s * (w / 2 - 0.62), y, 0.12, 2.0, "wood", style="screen", tough=0.8)
c.on(CX + 0.4, FY[2], 0.5, 0.9, "wood", style="jar")
c.on(CX - 1.7, FY[3], 0.5, 0.9, "wood", style="jar")
# Bits of the ground floor that have been delivered already.
for x, y0, w in ((21.4, 0, 0.9), (22.4, 0, 0.9), (23.4, 0, 0.9), (21.9, 0.5, 0.9), (22.9, 0.5, 0.9), (22.4, 1.0, 0.9), (33.3, 0, 0.9), (32.3, 0, 0.9), (32.8, 0.5, 0.9)):
    c.on(x, y0, w, 0.5, "stone", **STONE)

c.actor("Great-Uncle Balthazar", "royal", 38.0, TOP + 0.8, look="balthazar", role="stand", height=1.6)
c.actor("Cousin Valentine", "royal", CX - 0.6, FY[1], look="valentine", role="read", height=1.6)
c.actor("Cousin Ottilie", "royal", CX - 0.7, FY[3], look="ottilie", role="wait", height=1.6, flip=True)
c.actor("Sir Bartram", "knight", 19.6, 0, look="knight", role="guard", height=1.6)

if __name__ == "__main__":
    c.write()
