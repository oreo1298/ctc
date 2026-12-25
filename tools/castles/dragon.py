# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Dragon, eighth castle and boss of Cinderreach (docs/DESIGN.md §4.6).

Hook: There is a dragon. It is made of tin, six relatives and a pair of
bellows, and whatever flies at its face comes out of the other side on fire.

Powder goes off in front of its nose and flasks burst. A stone comes through
red hot, and behind the tin it is all wood. Lob one over its head and it never
sees it coming; stop the bellows and it can only glare.
"""
from castle import Castle

c = Castle("the-dragon", seed=68)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Dragon"
d["subtitle"] = "In which the bill is presented"
d["hook"] = "There is a dragon, made of tin, six relatives and a pair of bellows, and whatever flies at its face comes out of the other side on fire."
d["grievance"] = [
    "Great-Aunt Bronwen made my crown. It has never fitted.",
    "She says that is because I have never paid for it, and she has let it out a little every year.",
    "Now she has come to collect, Pip. In a dragon.",
]
d["verdict"] = "It fits. Look, Pip, it FITS. Do not breathe."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 2, "scatter": 1, "chain": 1, "frost": 1}
d["par"] = {"gold": 4, "silver": 7, "bronze": 10}
d["ground"] = [[-60, 0], [90, 0]]
TIN = {"style": "scale"}

# --------------------------------------------------------- what it stands on ---
L = (31.6, 35.8, 40.0, 44.2)
for i, x in enumerate(L):
    c.on(x, 0, 1.9, 0.6, "stone", style="claw", tough=2.4, heavy=1.4, id=f"claw_{i}")
    c.on(x, 0.6, 1.05, 1.5, "stone", style="dragon_leg", tough=1.7, heavy=1.2)
    c.on(x, 2.1, 1.05, 1.5, "stone", style="dragon_leg", tough=1.7, heavy=1.2)
B0 = 3.6
for k in range(3):
    c.on((L[k] + L[k + 1]) / 2, B0, 4.19, 0.4, "wood", style="floor", id=f"b{k}", tough=3)
F0 = B0 + 0.4

# ------------------------------------------------------- ribs, and tin over them ---
def ribs(xs, y, h, t, tough):
    for x in xs:
        c.on(x, y, t, h * 0.55, "wood", style="rib", tough=tough, heavy=1.4)
        c.on(x, y + h * 0.55, t, h * 0.45, "wood", style="rib", tough=tough, heavy=1.4)


ribs(L, F0, 2.9, 0.7, 2.6)
y1 = F0 + 2.9
for k in range(3):
    c.on((L[k] + L[k + 1]) / 2, y1, 4.19, 0.3, "iron", id=f"s{k}", heavy=0.3, tough=1.1, **TIN)
F1 = y1 + 0.3
ribs(L[1:], F1, 2.6, 0.6, 2.2)
y2 = F1 + 2.6
for k in (1, 2):
    c.on((L[k] + L[k + 1]) / 2, y2, 4.19, 0.28, "iron", id=f"t{k}", heavy=0.3, tough=1.0, **TIN)
for k, x in enumerate((36.4, 38.2, 40.0, 41.8, 43.5)):
    c.on(x, y2 + 0.28, 1.1, 1.5 - 0.12 * abs(k - 1), "iron", shape="tri", style="spike", heavy=0.15, tough=0.6)
for x in (32.6, 34.2):
    c.on(x, F1, 1.0, 1.2, "iron", shape="tri", style="spike", heavy=0.15, tough=0.6)

# --------------------------------------------------------------- neck and head ---
c.part(30.1, 6.9, 1.5, 1.9, "iron", style="neck", id="neck_0", held=["s0"], heavy=0.2, tough=1.0, rot=18)
c.part(28.9, 8.7, 1.4, 1.9, "iron", style="neck", id="neck_1", held=["neck_0"], heavy=0.2, tough=0.9, rot=22)
c.part(28.2, 9.95, 2.4, 0.36, "wood", style="howdah", id="saddle", held=["neck_1"], tough=2.6)
c.part(25.9, 10.35, 2.2, 1.7, "iron", style="dragon_head", tag="head", id="head", held=["saddle"], heavy=0.25, tough=1.1)
# --------------------------------------------------------------------- the tail ---
for i, (w, h) in enumerate(((1.7, 1.5), (1.6, 1.15), (1.5, 0.8), (1.4, 0.5))):
    c.on(46.2 + i * 1.7, 0, w, h, "iron", style="tail", heavy=0.2, tough=0.8)

# --------------------------------------------------------------------- insides ---
c.on(33.7, F0, 1.7, 1.5, "wood", style="bellows", tag="bellows", id="bellows", tough=1.7)
c.on(37.0, F0, 1.4, 1.2, "iron", style="stove", heavy=0.25)
c.on(41.0, F0, 1.0, 1.0, "wood", style="barrel")
c.on(43.0, F0, 1.0, 1.0, "wood", style="barrel")
c.on(37.1, F1, 1.6, 0.78, "wood", style="table")
c.on(43.2, F1, 0.9, 1.5, "wood", style="shelves")

c.actor("Great-Aunt Bronwen", "royal", 28.5, 10.13, look="bronwen", role="throne", height=1.65)
c.actor("Uncle Idris", "royal", 32.4, F0, look="idris", role="pump", height=1.65)
c.actor("Uncle Gethin", "royal", 34.95, F0, look="gethin", role="pump", height=1.65, flip=True)
c.actor("Aunt Blodwen", "royal", 38.6, F0, look="blodwen", role="knead", height=1.55)
c.actor("Uncle Emrys", "royal", 38.5, F1, look="emrys", role="stand", height=1.65)
c.actor("Aunt Angharad", "royal", 41.6, F1, look="angharad", role="stand", height=1.6)
c.actor("Sir Ieuan", "knight", 37.9, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "bellows"}, {"part": "head"}, {"part": "neck_0"}]
d["cinder"] = {"dragon": {"head": "head", "bellows": "bellows", "mouth": [24.7, 10.1], "by": ["Uncle Idris", "Uncle Gethin"],
                          "reach": 10.0, "breath": 5.0}}
for k, look in enumerate(("bellows_room", "kitchen", "store")):
    c.room(L[k] + 0.35, F0, L[k + 1] - 0.35, F0 + 2.9, look, f"b{k}", wall="tin")
c.room(L[1] + 0.3, F1, L[2] - 0.3, F1 + 2.6, "hall", "s1", wall="tin")
c.room(L[2] + 0.3, F1, L[3] - 0.3, F1 + 2.6, "store", "s2", wall="tin")

if __name__ == "__main__":
    c.write()
