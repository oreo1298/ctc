# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Wedding, seventh castle and spectacle of Greenmantle (docs/DESIGN.md §4.1).

Hook: everybody you have beaten so far is in one tall church, to which you
were not invited, and only the flying buttresses keep its roof from opening
like a book.

A cut through the nave. The two halves of the roof lean on each other and
push the walls apart; a flyer on either side pushes back. Inside: an organ
loft on the left, a gallery on the right, the couple under a chandelier.
"""
from castle import Castle

c = Castle("the-wedding", seed=31)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "The Wedding"
d["subtitle"] = "In which there has been some mistake with the invitations"
d["hook"] = ("Everybody you have beaten so far is in one tall church, to which you were not invited, "
             "and only the flying buttresses keep its roof from opening like a book.")
d["grievance"] = [
    "There is a wedding today. Everybody was invited.",
    "I was told so by the squire. He was invited.",
    "Send a present. Something heavy.",
]
d["verdict"] = "It was a lovely service. Short."
d["look"] = "gloom"
d["wind"] = 0
d["firm"] = 6
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "keg": 1, "chain": 1, "firepot": 1}
d["par"] = {"gold": 2, "silver": 3, "bronze": 5}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}

CX, HALF, WALL = 31.5, 5.5, 9.6

for s, side in ((-1, "l"), (1, "r")):
    at = lambda x: CX + s * x          # x metres out from the middle
    turn = lambda pts: [(s * (x - 0), y) for x, y in pts][::s]
    # The nave wall.
    c.wall(at(HALF), 0, 0.9, WALL, 0.96, tough=1.4, **STONE)
    # The pier: wide below, narrower above, with a pinnacle to hold it down.
    c.wall(at(9.0), 0, 1.9, 5.2, 1.04, tough=1.4, **STONE)
    c.wall(at(9.42), 5.2, 1.06, 1.3, 1.3, tough=1.4, heavy=1.6, **STONE)
    c.on(at(9.42), 6.5, 0.8, 1.2, shape="tri", style="pinnacle")
    # The flyer. Its foot stands on the ledge and its head against the wall.
    pts = [(8.86, 5.2), (8.1, 5.2), (HALF + 0.456, 8.1), (HALF + 0.456, 9.0), (8.86, 6.1)]
    mx, my = sum(p[0] for p in pts) / 5, sum(p[1] for p in pts) / 5
    c.poly(at(mx), my, [(s * (x - mx), y - my) for x, y in pts][:: -s], style="flyer", id=f"flyer_{side}",
           tag="flyer", tough=0.3, brittle=True)
    # Half a roof.
    pts = [(HALF + 0.45, WALL), (HALF - 0.5, WALL), (0.002, 14.3), (0.002, 15.2), (HALF + 0.45, WALL + 0.45)]
    mx, my = sum(p[0] for p in pts) / 5, sum(p[1] for p in pts) / 5
    c.poly(at(mx), my, [(s * (x - mx), y - my) for x, y in pts][:: -s], "slate", style="nave_roof", id=f"roof_{side}",
           tag="roof", tough=1.6)

# ------------------------------------------------------------- the inside ---
# The organ loft, on two posts, and the gallery opposite.
LOFT = 4.1
for s, side in ((-1, "l"), (1, "r")):
    c.on(CX + s * 4.8, 0, 0.36, LOFT - 0.3, "wood", style="post")
    c.on(CX + s * 2.6, 0, 0.36, LOFT - 0.3, "wood", style="post")
    c.part(CX + s * 3.7, LOFT - 0.15, 2.66, 0.3, "wood", style="floor", id=f"loft_{side}", tough=1.5)
c.on(CX - 4.2, LOFT, 1.2, 2.6, "wood", style="organ", tag="organ")
c.on(CX + 2.6, 0.0 + LOFT, 0.2, 0.75, "wood", style="rail")
c.on(CX - 2.6, 0.0 + LOFT, 0.2, 0.75, "wood", style="rail")
c.on(CX + 1.96, 0, 0.86, 1.0, "stone", style="altar")
c.on(CX - 3.7, 0, 0.7, 1.25, "cloth", style="cake", tag="cake", heavy=3)
c.part(CX + 0.35, 7.0, 2.3, 0.5, "iron", style="chandelier", id="chandelier", tag="chandelier", heavy=0.35, tough=2)
c.link("hang", "chandelier", [CX + 0.35, 13.2], [CX + 0.35, 7.25], a="roof_r", chain=True, tough=1.6)

# ----------------------------------------------------------- the congregation ---
c.actor("Cousin Ermintrude", "royal", CX + 0.35, 0, look="ermintrude", role="wed", height=1.6)
c.actor("Sir Osric", "royal", CX - 0.35, 0, look="knight", role="wed", height=1.6)
c.actor("Bishop Theobald", "royal", CX + 1.15, 0, look="theobald", role="preach", height=1.6, flip=True)
c.actor("Cousin Odo", "royal", CX - 1.25, 0, look="odo", role="attend", height=1.6)
c.actor("Aunt Griselda", "royal", CX - 1.95, 0, look="griselda", role="attend", height=1.6)
c.actor("Uncle Barnaby", "royal", CX + 3.7, 0, look="barnaby", role="attend", height=1.6, width=0.8, flip=True)
c.actor("Cousin Wilf", "royal", CX - 3.15, LOFT, look="wilf", role="play", height=1.6, flip=True)
c.actor("Dame Agnes", "royal", CX + 3.2, LOFT, look="agnes", role="attend", height=1.6, flip=True)
c.actor("Great-Uncle Edwin", "royal", CX + 3.95, LOFT, look="edwin", role="attend", height=1.6, flip=True)
c.room(CX - 5.05, 0.0, CX + 5.05, WALL, "nave", None, windows=[CX - 1.6, CX + 1.6], torch=[CX - 2.6, CX + 2.6])

if __name__ == "__main__":
    c.write()
