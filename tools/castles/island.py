# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Island, last castle of Mirefen (docs/DESIGN.md §4.5).

Hook: The island is a very old turtle, and after every shot it takes a few
steps towards the cook's cabbages.

The King's widow lives on it. It wades nearer after each shot, rolling as it
goes, and what was cracked before the walk is rubble after it. No arc works
twice. A stone on the bare shell makes it sit down, all at once, with a castle
on its back.
"""
from castle import Castle

c = Castle("the-island", seed=58)
d = c.d
d["realm"] = "mirefen"
d["name"] = "The Island"
d["subtitle"] = "In which the King meets his widow"
d["hook"] = "The island is a very old turtle, and after every shot it takes a few steps towards the cook's cabbages."
d["grievance"] = [
    "Lady Wilhelmina has been my widow for eleven years. We have not met.",
    "She has had the insurance.",
    "The cook has asked whether anybody else thinks the island is nearer.",
]
d["verdict"] = "The marriage has been annulled. The turtle has had the cabbages."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "chain": 1, "scatter": 1, "void": 1}
d["par"] = {"gold": 4, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [12.4, 0], [14.6, -1.5], [66, -1.5], [68.5, 0], [90, 0]]
d["water"] = [{"x": [12.4, 68.5], "y": -0.35, "bottom": -1.5}]
BRICK, STONE = {"style": "brick"}, {"style": "ashlar"}
MID, TOP = 45.0, 2.6

# The shell: flat enough on top to have been built on, twice.
c.poly(MID, TOP - 1.35, [(-11.6, -1.2), (-10.4, 0.25), (-8.9, 1.08), (-8.2, 1.35), (8.2, 1.35), (9.2, 0.95), (10.8, 0.1), (11.8, -1.2)],
       "stone", id="shell", tag="shell", style="shell", static=True)

# --------------------------------------------------------------- the gatehouse ---
y = c.storey((37.7, 41.3), TOP, 2.6, t=0.78, course=0.87, floor="stone", ids="gate_1", over=0.12, thick=0.34,
             wall=dict(tough=2.3, heavy=1.1, **STONE), slab=dict(tough=2.2))
G1 = y
y = c.storey((37.7, 41.3), y, 2.4, t=0.68, course=0.8, ids="gate_2", over=0.25, wall=dict(tough=2.0, heavy=1.1, **STONE), slab=dict(tough=2))
c.merlons(37.2, 41.8, y, w=0.5, h=0.7, gap=0.45)

# -------------------------------------------------------------------- the hall ---
B = (43.3, 47.4)
y = c.storey(B, TOP, 2.9, t=0.85, course=0.97, floor="stone", ids="hall_1", over=0.15, thick=0.34,
             wall=dict(tough=2.5, heavy=1.15, **STONE), slab=dict(tough=2.4))
H1 = y
y = c.storey(B, y, 2.6, t=0.76, course=0.87, ids="hall_2", over=0.3, wall=dict(tough=2.1, heavy=1.1, **BRICK), slab=dict(tough=2.4))
c.on(45.35, y, 5.4, 2.6, "slate", shape="tri", style="roof", tough=2.4, heavy=0.45)
c.on(45.9, TOP, 2.0, 0.85, "wood", style="table", id="table", tough=1.4)
c.on(46.1, H1, 1.6, 0.7, "wood", style="bed")

# ------------------------------------------------------------ her ladyship's tower ---
C = (49.3, 52.4)
y, K = TOP, []
for i, h in enumerate((2.7, 2.6, 2.5, 2.5)):
    K.append(y)
    y = c.storey(C, y, h, t=0.8 - 0.05 * i, course=h / 3, floor="stone" if i < 2 else "wood", ids=f"keep_{i}", over=0.12 + 0.05 * i, thick=0.34,
                 wall=dict(tough=2.5 - 0.2 * i, heavy=1.15, **STONE), slab=dict(tough=2.4))
c.on(50.85, y, 4.2, 3.2, "slate", shape="tri", style="spire", id="spire", tough=2.6, heavy=0.4)
c.on(50.2, K[0], 0.9, 0.9, "wood", style="chest")
c.on(51.6, K[1], 0.8, 1.6, "wood", style="shelves")
c.on(50.1, K[2], 0.8, 0.8, "wood", style="desk")

c.actor("Lady Wilhelmina", "royal", 51.1, K[3], look="wilhelmina", role="throne", height=1.65)
c.actor("Uncle Joost", "royal", 39.2, G1, look="joost", role="stand", height=1.65)
c.actor("Cousin Maarten", "royal", 44.6, H1, look="maarten", role="stand", height=1.6)
c.actor("Aunt Saskia", "royal", 44.4, TOP, look="saskia", role="feast", height=1.6)
c.actor("Uncle Cornelis", "royal", 51.3, K[2], look="cornelis", role="stand", height=1.7)
c.actor("Sir Diederik", "knight", 39.6, TOP, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "shell"}]
d["marsh"] = {"decks": [{"part": "shell", "kind": "walk", "steps": 9, "by": -2.1, "time": 4.2, "strides": 3, "rock": 0.55, "duck": 0.35}]}
c.room(38.1, TOP, 40.9, TOP + 2.6, "passage", "gate_1")
c.room(38.05, G1, 40.95, G1 + 2.4, "study", "gate_2", windows=[39.9])
c.room(B[0] + 0.43, TOP, B[1] - 0.43, TOP + 2.9, "hall", "hall_1", torch=[44.0])
c.room(B[0] + 0.38, H1, B[1] - 0.38, H1 + 2.6, "bedroom", "hall_2", windows=[45.4])
for i, (h, look) in enumerate(((2.7, "store"), (2.6, "study"), (2.5, "study"), (2.5, "bedchamber"))):
    c.room(C[0] + 0.4, K[i], C[1] - 0.4, K[i] + h, look, f"keep_{i}", windows=[50.85] if i else [])

if __name__ == "__main__":
    c.write()
