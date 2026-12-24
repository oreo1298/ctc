# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Lodger, sixth castle of Frostfang (docs/DESIGN.md §4.4).

Hook: a bear is asleep in the cellar, and the third knock will wake it.

It sleeps through two. Then it goes round the ground floor to find out who
that was, and the ground floor is what the rest of the house stands on.
"""
from castle import Castle

c = Castle("the-lodger", seed=46)
d = c.d
d["realm"] = "frostfang"
d["name"] = "The Lodger"
d["subtitle"] = "In which someone gets up on the wrong side"
d["hook"] = "A bear is asleep in the cellar, and the third knock will wake it."
d["grievance"] = [
    "Cousin Bjarne lets the cellar to a bear.",
    "It pays nothing, and nobody has raised the matter.",
    "He says it is no trouble until about March.",
]
d["verdict"] = "The lodger has given notice. The house has taken it."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 2, "frost": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
d["winter"] = {"bear": {"pos": [36.0, 0], "size": [2.6, 1.45], "patience": 2}}
STONE = {"style": "ashlar"}

# ------------------------------------------------------------- the ground floor ---
# Open from end to end, on timber posts, because the lodger likes to turn round.
H = 3.0
XS = (24.2, 27.8, 31.4, 35.0 - 0.9, 38.6)
for i, x in enumerate(XS):
    end = i in (0, len(XS) - 1)
    if end:
        c.wall(x, 0, 0.9, H, 0.75, tough=1.4, **STONE)
    else:
        c.on(x, 0, 0.42, H / 2, "wood", style="post", id=f"post_{i}", tough=2.2, tag="post")
        c.on(x, H / 2, 0.42, H / 2, "wood", style="post", tough=2.2, tag="post")
BEAMS = ((XS[0] - 0.45, XS[2]), (XS[2], XS[4] + 0.45))
for i, (x0, x1) in enumerate(BEAMS):
    c.on((x0 + x1) / 2, H, x1 - x0 - 0.02, 0.36, "wood", style="floor", id=f"first_{i}", tough=2.6, heavy=1.2)
F1 = H + 0.36

# --------------------------------------------------------- above the lodger ---
for x, w in ((XS[0], 0.8), (XS[2], 0.6), (XS[4], 0.8)):
    c.wall(x, F1, w, 2.8, 0.7, tough=1.3, **STONE)
for i, (x0, x1) in enumerate(BEAMS):
    c.on((x0 + x1) / 2, F1 + 2.8, x1 - x0 - 0.02, 0.3, "wood", style="floor", id=f"second_{i}", tough=1.8)
F2 = F1 + 3.1
for x, w in ((XS[2], 0.6), (XS[4] - 0.1, 0.7)):
    c.wall(x, F2, w, 2.7, 0.675, tough=1.3, **STONE)
c.on((XS[2] + XS[4]) / 2, F2 + 2.7, XS[4] - XS[2] + 1.1, 0.3, "wood", style="floor", id="attic", tough=1.8)
c.on((XS[2] + XS[4]) / 2, F2 + 3.0, XS[4] - XS[2] + 1.9, 3.0, "slate", shape="tri", style="roof", tough=2, heavy=0.4)
c.merlons(XS[0] - 0.4, XS[2] - 0.5, F2, w=0.55, h=0.7, gap=0.5)

# The woodshed, against the end wall.
for x in (41.1, 43.6):
    c.on(x, 0, 0.35, 2.3, "wood", style="post", tough=1.8)
c.on(42.0, 2.3, 4.2, 0.26, "wood", style="floor", id="shed", tough=1.8)
c.on(42.2, 2.56, 4.0, 1.2, "thatch", shape="tri", style="snow_roof", tough=2.4)
for i, (x, y) in enumerate(((41.9, 0), (42.75, 0), (42.3, 0.6))):
    c.on(x, y, 0.8, 0.59, "wood", style="firewood", tag="firewood", tough=2)
c.on(25.6, 0, 1.0, 1.0, "wood", style="barrel", tag="honey", id="honey")
c.on(29.6, 0, 1.3, 0.75, "wood", style="table", id="cards")
c.on(33.0, F1, 1.4, 0.75, "wood", style="table")
c.on(37.2, F1, 1.0, 1.6, "wood", style="shelves")
c.on(37.1, F2, 1.6, 0.7, "wood", style="bed")
c.actor("Cousin Bjarne", "royal", 26.7, 0, look="bjarne", role="stand", height=1.65)
c.actor("Uncle Torsten", "royal", 27.4, F1, look="torsten", role="stand", height=1.65)
c.actor("Aunt Solveig", "royal", 34.6, F2, look="solveig", role="stand", height=1.6)
c.actor("Sir Halvard", "knight", 22.4, 0, look="knight", role="guard", height=1.6)
c.room(XS[0] + 0.45, 0, XS[2], H, "cellar", "first_0", torch=[29.6])
c.room(XS[2], 0, XS[4] - 0.45, H, "cellar", "first_1", window=False)
del d["rooms"][-1]["window"]
c.room(41.3, 0, 43.4, 2.3, "store", "shed")
c.room(XS[0] + 0.4, F1, XS[2] - 0.3, F1 + 2.8, "hall", "second_0", windows=[26.0], portrait={"of": "thyra", "x": 29.7})
c.room(XS[2] + 0.3, F1, XS[4] - 0.4, F1 + 2.8, "store", "second_1", windows=[35.0])
c.room(XS[2] + 0.3, F2, XS[4] - 0.45, F2 + 2.7, "bedroom", "attic", windows=[35.4])

if __name__ == "__main__":
    c.write()
