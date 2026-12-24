# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The House on Runners, fourth castle of Frostfang (docs/DESIGN.md §4.4).

Hook: the house is a sledge at the top of a hill, and one rope is all that
keeps it there.

Uncle Torsten means to go south for the winter, and has meant to for eleven
years. The hill is polished, the runners are waxed and the crates are packed.
"""
from castle import Castle

c = Castle("house-on-runners", seed=44)
d = c.d
d["realm"] = "frostfang"
d["name"] = "The House on Runners"
d["subtitle"] = "In which Uncle Torsten goes south"
d["hook"] = "The house is a sledge at the top of a hill, and one rope is all that keeps it there."
d["grievance"] = [
    "Uncle Torsten is moving south. He has been moving for eleven years.",
    "The house is packed. The house is on runners.",
    "All he is waiting for is a push.",
]
d["verdict"] = "Uncle Torsten has moved. He wishes it to be known that he arrived."
d["look"] = "frost"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "chain": 1, "firepot": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
# The hill comes straight down to the back wall of the lodge.
X0, Y0, X1, Y1 = 26.05, 0.8, 45.4, 5.7
ICE1 = 42.6
d["ground"] = [[-60, 0], [26.0, 0], [X0, Y0], [ICE1, Y0 + (Y1 - Y0) * (ICE1 - X0) / (X1 - X0)], [X1, Y1], [90, Y1]]
d["tells"] = [{"link": 0}]
d["winter"] = {"slick": [X0, ICE1]}
STONE = {"style": "ashlar"}


def hill(x):
    return Y0 + (Y1 - Y0) * (x - X0) / (X1 - X0)


# --------------------------------------------------------------- the house ---
# The sledge is a wedge as long as the house: level on top, however steep it
# is underneath.
W0, W1 = 32.4, 40.4
S0, S1 = W0 - 0.7, W1 + 0.7
DECK = hill(S1) + 0.46
cx, cy = (S0 + S1) / 2, DECK - 0.8
LOG = {"style": "logs", "mat": "wood"}
c.poly(cx, cy, [(S0 - cx, hill(S0) + 0.01 - cy), (S1 - cx, hill(S1) + 0.01 - cy), (S1 - cx, DECK - cy), (S0 - cx, DECK - cy)],
       "wood", style="runners", id="sledge", tag="sledge", tough=9, heavy=0.8)
F1 = DECK
for x, w in ((W0 + 0.1, 0.6), (36.2, 0.4), (W1 - 0.1, 0.6)):
    c.wall(x, F1, w, 2.4, 0.6, tough=3.4, heavy=1.4, **LOG)
c.on((W0 + W1) / 2, F1 + 2.4, W1 - W0 + 0.9, 0.28, "wood", style="floor", id="upper", tough=4)
F2 = F1 + 2.68
for x, w in ((W0 + 0.2, 0.55), (W1 - 0.2, 0.55)):
    c.wall(x, F2, w, 2.3, 0.58, tough=3.2, heavy=1.3, **LOG)
c.on((W0 + W1) / 2, F2 + 2.3, W1 - W0 + 0.7, 0.26, "wood", style="floor", id="top", tough=4)
F3 = F2 + 2.56
c.on(38.3, F3, 4.8, 2.3, "thatch", shape="tri", style="snow_roof", id="roof", tough=5)
# What would not fit inside is strapped on top.
for x, y, w, h in ((32.8, 0, 1.2, 0.8), (34.05, 0, 1.0, 1.0), (35.2, 0, 1.1, 0.7), (32.9, 0.8, 0.9, 0.6), (34.1, 1.0, 0.8, 0.55)):
    c.on(x, F3 + y, w, h, "wood", style="crate", tag="luggage", tough=1.6)
c.on(38.9, F1, 1.0, 1.0, "wood", style="crate", tag="luggage")
c.on(37.7, F1, 1.0, 0.8, "wood", style="crate", tag="luggage")
c.on(33.9, F2, 1.1, 0.9, "wood", style="crate", tag="luggage")
c.on(38.8, F2, 0.9, 1.5, "wood", style="shelves")
c.room(W0 + 0.4, F1, 36.0, F1 + 2.4, "cabin", "upper", windows=[34.6])
c.room(36.4, F1, W1 - 0.4, F1 + 2.4, "store", "upper")
c.room(W0 + 0.5, F2, W1 - 0.5, F2 + 2.3, "cabin", "top", windows=[36.4], portrait={"of": "thyra", "x": 38.3})

# ------------------------------------------------------------- the one rope ---
POST = 46.8
c.part(POST, Y1 + 1.1, 0.7, 2.6, "stone", style="bollard", id="post", tag="post", static=True, tough=9)
c.link("rope", "sledge", (POST - 0.3, Y1 + 2.1), (S1 - 0.15, DECK - 0.2), a="post", tough=1.5)

# -------------------------------------------------------- where it would go ---
# Aunt Sigrun has the porter's lodge at the bottom. She was told it was quiet.
for x in (22.0, 25.6):
    c.wall(x, 0, 0.7, 2.75, 0.92, tough=1.4, **STONE)
c.on(23.8, 2.75, 4.7, 0.34, "stone", style="cornice", id="lodge_roof", tough=1.5)
for x in (22.1, 25.5):
    c.wall(x, 3.09, 0.6, 1.7, 0.85, tough=1.3, **STONE)
c.on(23.8, 4.79, 4.4, 0.28, "wood", style="floor", id="lodge_top", tough=1.8)
c.on(23.8, 5.07, 4.9, 1.6, "thatch", shape="tri", style="snow_roof", tough=3)
c.on(24.7, 0, 0.9, 0.95, "wood", style="desk")
c.on(24.6, 3.09, 0.9, 0.9, "wood", style="crate", tag="luggage")
c.on(23.0, 3.09, 1.0, 0.8, "wood", style="crate", tag="luggage")

c.actor("Uncle Torsten", "royal", 36.6, F2, look="torsten", role="stand", height=1.65)
c.actor("Cousin Arvid", "royal", 34.4, F1, look="arvid", role="stand", height=1.6)
c.actor("Aunt Sigrun", "royal", 23.3, 0, look="sigrun", role="stand", height=1.6)
c.actor("Sir Halvard", "knight", 45.6, Y1, look="knight", role="guard", height=1.6)
c.room(22.35, 0, 25.25, 2.75, "hall", "lodge_roof", windows=[23.6])
c.room(22.4, 3.09, 25.2, 4.79, "store", "lodge_top")

if __name__ == "__main__":
    c.write()
