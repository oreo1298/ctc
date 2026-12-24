# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Likeness, seventh castle of Frostfang (docs/DESIGN.md §4.4).

Hook: a forty-foot snowman of the King stands at the top of a hill, and
whatever rolls down that hill grows.

Three balls of packed snow on one stone wedge, a crown on top. The head comes
off whole when it is hit hard enough. So does everything else, once the wedge
is gone. A boulder that lands on the hill gathers snow as well.
"""
from castle import Castle

c = Castle("the-likeness", seed=47)
d = c.d
d["realm"] = "frostfang"
d["name"] = "The Likeness"
d["subtitle"] = "In which the King loses his head"
d["hook"] = "A forty-foot snowman of the King stands on top of a hill, and whatever rolls down that hill grows."
d["grievance"] = [
    "Dame Philippa has made a snowman of me.",
    "It is forty feet high. It is mostly stomach.",
    "They have built a stand, to look at it from.",
]
d["verdict"] = "The likeness was found in four rooms at once. The King calls it his best side."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
TOP, X0, X1 = 5.0, 27.4, 38.4
d["ground"] = [[-60, 0], [11.0, 0], [15.4, 1.6], [19.2, TOP], [22.4, TOP], [X0, TOP - 0.55], [X1, 0.2], [39.0, 0], [90, 0]]
d["tells"] = [{"part": "head"}, {"part": "chest"}, {"part": "wedge"}]
d["winter"] = {"snow": [11.0, 39.0]}

# ----------------------------------------------------------- the likeness ---
X = 24.6
c.on(X + 2.2, TOP - 0.4, 0.9, 0.8, "stone", style="wedge", tag="chock", id="wedge", tough=1.1)
R1, R2, R3 = 2.3, 1.75, 1.25
y = TOP - 0.24 + R1 + 0.02
c.part(X, y, shape="circle", radius=R1, mat="packed", style="snow_belly", tag="snowball", id="belly", held=["wedge"], tough=3)
y += R1 + R2 - 0.005
c.part(X, y, shape="circle", radius=R2, mat="packed", style="snow_chest", tag="snowball", id="chest", held=["belly"], comes_off=True, tough=0.33)
y += R2 + R3 - 0.005
c.part(X, y, shape="circle", radius=R3, mat="packed", style="snow_head", tag="snowball", id="head", held=["chest"], comes_off=True, tough=0.28)
c.on(X, y + R3 - 0.005, 1.7, 0.85, "wood", style="snow_crown", id="crown", held=["head"], tough=2)

# Dame Philippa's scaffold. She is never quite finished with the chin.
SX = 19.1
for lv in range(3):
    b = TOP + lv * 2.7 if lv else TOP
    for x in (SX + 0.95, SX + 2.35):
        c.on(x, b, 0.2, 1.25, "wood", style="scaffold", tough=2.4, heavy=1.4)
        c.on(x, b + 1.25, 0.2, 1.25, "wood", style="scaffold", tough=2.4, heavy=1.4)
    c.on(SX + 1.65, b + 2.5, 1.9, 0.2, "wood", style="planks", id=f"planks_{lv}", tough=2.4)
STAGE = TOP + 2 * 2.7 + 2.7

# --------------------------------------------------------------- the stand ---
# Three floors of timber seating with a very good view of the hill.
L, M, Q = 39.8, 41.9, 44.0
H = 2.7
POST = {"mat": "wood", "style": "post", "heavy": 1.5}
floors = [0.0]
for i, (h, thick) in enumerate(((H, 0.34), (2.5, 0.32), (2.5, 0.3))):
    y = floors[-1]
    for x in (L, M, Q):
        if i == 2 and x == M:
            continue
        # Each post is two lengths, scarfed.
        c.on(x, y, 0.4 - 0.02 * i, h / 2, tough=2.4, **POST)
        c.on(x, y + h / 2, 0.4 - 0.02 * i, h / 2, tough=2.4, **POST)
    c.on((L + Q) / 2, y + h, Q - L + 1.0 + 0.2 * (i == 2), thick, "wood", style="floor", id=("first", "second", "awning")[i], tough=3.2, heavy=1.3)
    floors.append(y + h + thick)
F1, F2, F3 = floors[1:]
c.on((L + Q) / 2, F3, Q - L + 1.6, 1.5, "thatch", shape="tri", style="snow_roof", id="roof", tough=4)
for x, y in ((L + 1.05, F1), (Q - 0.85, F1), (L + 1.1, F2)):
    c.on(x, y, 1.0, 0.45, "wood", style="bench")
c.on(43.0, 0, 0.9, 0.95, "wood", style="barrel")

# The judges sit apart, in stone, so that nobody can say they were influenced.
J0, J1 = 46.4, 49.2
for i, h in enumerate((2.8, 2.6)):
    y = i * 3.12
    for x in (J0, J1):
        c.wall(x, y, 0.8 - 0.1 * i, h, h / 3, tough=1.5, heavy=1.1, style="ashlar")
    c.on((J0 + J1) / 2, y + h, J1 - J0 + 1.1, 0.32, "stone", style="cornice", id=f"box_{i}", tough=1.8)
BOX = 3.12
c.merlons(J0 - 0.5, J1 + 0.5, BOX + 2.92, w=0.5, h=0.65, gap=0.42)
c.on(47.8, 0, 1.2, 0.9, "wood", style="crate")
c.on(47.4, BOX, 0.9, 0.75, "wood", style="desk")

c.actor("Dame Philippa", "royal", SX + 1.6, STAGE, look="philippa", role="stand", height=1.6)
c.actor("Cousin Bjarne", "royal", 42.6, F2, look="bjarne", role="stand", height=1.65, flip=True)
c.actor("Dame Hedvig", "royal", 40.9, 0, look="hedvig", role="stand", height=1.6, flip=True)
c.actor("Uncle Torsten", "royal", 48.3, BOX, look="torsten", role="stand", height=1.65, flip=True)
c.actor("Sir Halvard", "knight", 9.8, 0, look="knight", role="guard", height=1.6)
c.room(L + 0.2, 0, Q - 0.2, H, "stand", "first")
c.room(L + 0.2, F1, Q - 0.2, F1 + 2.5, "stand", "second")
c.room(L + 0.2, F2, Q - 0.2, F2 + 2.5, "stand", "awning", portrait={"of": "thyra", "x": 42.8})
c.room(J0 + 0.4, 0, J1 - 0.4, 2.8, "store", "box_0")
c.room(J0 + 0.35, BOX, J1 - 0.35, BOX + 2.6, "study", "box_1", windows=[47.8])

if __name__ == "__main__":
    c.write()
