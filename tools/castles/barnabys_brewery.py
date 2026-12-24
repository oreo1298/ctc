# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Barnaby's Brewery, fourth castle of the campaign (docs/DESIGN.md §4.1).

Hook: every cask of the vintage waits at the top of the hill behind one small
chock, and the brewery is at the bottom of the hill.

From left to right: the hill with its casks, the brewhouse with its open cart
bay, and the malt kiln, from the top of which Aunt Prudence disapproves.
"""
import math

from castle import Castle

c = Castle("barnabys-brewery", seed=11)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "Barnaby's Brewery"
d["subtitle"] = "In which the vintage is brought down"
d["hook"] = ("Every cask of the vintage waits at the top of the hill behind one small chock, "
             "and the brewery is at the bottom of the hill.")
d["grievance"] = [
    "Uncle Barnaby named a beer after me.",
    "It is flat. It says so on the label.",
    "I should like to return it. All of it.",
]
d["verdict"] = "Last orders."
d["look"] = "gloom"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1}
d["par"] = {"gold": 2, "silver": 3, "bronze": 5}
STONE = {"style": "ashlar"}

# --------------------------------------------------------------- the hill ---
R = 0.64  # of a cask
SHELF_R, TILT = 23.45, 0.15
SHELF_L = SHELF_R - 8.008 * R - 0.012
shelf = lambda x: 5.6 - (x - SHELF_L) * TILT
NOTCH = 0.24
d["ground"] = [
    [-60, 0], [13.6, 0], [15.0, 1.6], [16.7, 5.2], [17.5, 6.6], [SHELF_L - 0.12, 6.55], [SHELF_L, shelf(SHELF_L)],
    [SHELF_R, shelf(SHELF_R)], [SHELF_R + 0.01, shelf(SHELF_R) - 0.6],
    [SHELF_R + NOTCH, shelf(SHELF_R) - 0.6], [SHELF_R + NOTCH + 0.01, shelf(SHELF_R) - 0.02],
    [24.8, 4.2], [26.4, 3.2], [28.2, 2.05], [29.8, 1.15], [31.2, 0.55], [32.5, 0.18], [33.8, 0], [90, 0],
]
c.on(SHELF_R + 0.01 + NOTCH / 2, shelf(SHELF_R) - 0.6, NOTCH - 0.01, 1.75, "wood", style="chock", id="chock",
     tag="chock", tough=0.7)
# Four, three and two of them, on their sides.
n = 4
x0 = SHELF_R - R - 0.004
for row in range(3):
    for k in range(n - row):
        x = x0 - k * 2 * R * 1.001 - row * R
        c.part(x + row * 1.09 * math.sin(TILT), shelf(x) + R / math.cos(TILT) + row * R * math.sqrt(3) * 1.002, 2 * R, 2 * R, "wood", shape="circle", radius=R,
               style="cask_end", tag="cask", tough=4, heavy=1.8)

# ---------------------------------------------------------- the brewhouse ---
# x 35.0 to 41.6. The cart bay is open to the hill, which was convenient.
for x, tough in ((35.25, 0.45), (38.3, 0.8)):
    c.wall(x, 0, 0.36, 2.9, 2.9, "wood", style="post", tough=tough)
c.wall(41.3, 0, 0.7, 2.9, 0.97, **STONE)
c.part(36.6, 3.07, 3.38, 0.34, "wood", style="floor", id="malt_l", tough=1.6)
c.part(40.0, 3.07, 3.38, 0.34, "wood", style="floor", id="malt_r", tough=1.6)
for x in (35.15, 38.3, 41.45):
    c.wall(x, 3.24, 0.4, 2.6, 1.3, "wood", style="timber")
c.part(36.6, 6.0, 3.5, 0.32, "wood", style="beam", id="brew_beam_l", tough=1.4)
c.part(40.0, 6.0, 3.26, 0.32, "wood", style="beam", id="brew_beam_r", tough=1.4)
c.poly(36.55, 6.96, [(-1.9, -0.8), (1.75, -0.8), (1.75, 0.8), (-0.3, 0.8)], "thatch", style="thatch")
c.poly(39.9, 6.96, [(-1.6, -0.8), (1.7, -0.8), (0.3, 0.8), (-1.6, 0.8)], "thatch", style="thatch")
c.poly(38.25, 8.41, [(-2.0, -0.65), (1.95, -0.65), (0.6, 0.65), (-0.7, 0.65)], "thatch", style="thatch")
# The copper, the mash tun, and a bed where nobody will look for one.
c.on(39.85, 0, 1.5, 1.55, "iron", style="copper", heavy=0.25)
c.on(37.3, 0, 0.9, 1.0, "wood", style="cask")
c.on(36.6, 3.24, 1.6, 0.6, "wood", style="cot")
for x, y in ((39.2, 0), (39.85, 0), (40.5, 0), (39.52, 0.55), (40.18, 0.55)):
    c.on(x, 3.24 + y, 0.6, 0.54, "cloth", style="sack", heavy=4)

# ------------------------------------------------------------- the kiln ---
# x 42.0 to 44.6: malt below, morals above.
y = 0.0
for i, h in enumerate((2.9, 2.7)):
    c.wall(42.3, y, 0.6, h, 0.9, **STONE)
    c.wall(44.3, y, 0.6, h, 0.9, **STONE)
    y += h
    c.part(43.3, y + 0.15, 2.64, 0.3, "wood", style="planks", id=f"kiln_{i + 1}", tough=1.3)
    y += 0.3
PULPIT = y
c.wall(42.3, y, 0.5, 2.0, 1.0, **STONE)
c.wall(44.3, y, 0.5, 2.0, 1.0, **STONE)
c.part(43.3, y + 2.16, 2.8, 0.32, "stone", style="cornice", id="kiln_top")
c.roof(43.3, y + 2.32, 3.0, 2.4, "slate")

# ------------------------------------------------------------ the household ---
c.actor("Uncle Barnaby", "royal", 36.4, 0, look="barnaby", role="brew", height=1.6, width=0.8)
c.actor("Cousin Tobias", "royal", 36.6, 3.84, look="tobias", role="sleep", height=0.6, width=1.45)
c.actor("Aunt Prudence", "royal", 43.3, PULPIT, look="prudence", role="preach", height=1.6, flip=True)
c.actor("Sir Osric", "knight", 34.2, 0, look="knight", role="guard", height=1.6)
c.room(35.45, 0.0, 40.95, 2.9, "brewhouse", None, torch=[38.9], door=38.0)
c.room(35.35, 3.24, 41.25, 5.84, "granary", "malt_l", windows=[37.7])
c.room(42.6, 0.0, 44.0, 2.9, "store", None, hearth=43.3)
c.room(42.6, 3.2, 44.0, 5.9, "granary", "kiln_1")
c.room(42.55, PULPIT, 44.05, PULPIT + 2.0, "belfry", "kiln_2")

if __name__ == "__main__":
    c.write()
