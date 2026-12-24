# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Greenmantle Keep, the first castle of 2.0 (docs/DESIGN.md §4.2).

Hook: Cousin Wendel will not stay put. When a shot lands near him he bolts
through a door and pops up in another room, and he never goes back to one he
fled, so you have to run him out of rooms.

From left to right: moat, gatehouse, great hall over the powder cellar, the
keep with the bath on top, and the bell tower.
"""
from castle import Castle

c = Castle("greenmantle-keep", seed=12)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "Greenmantle Keep"
d["subtitle"] = "In which Cousin Wendel refuses to stay put"
d["hook"] = ("Cousin Wendel will not stay put: when a shot lands near him he bolts "
             "through a door into another room, until he runs out of rooms.")
d["grievance"] = [
    "Cousin Wendel is wearing my crown.",
    "He also has my goat.",
    "Flatten his keep. Mind the goat.",
]
d["verdict"] = "The crown was always too big for him."
d["light"] = "golden"
d["wind"] = 0
# From 32 sieges by the human-like bot (make human): it wins in 3 to 7.
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["trebuchet"] = [0, 0]
d["ground"] = [
    [-60, 0], [16.9, 0], [17.3, -2.6], [21.4, -2.6], [21.8, 0], [27.0, 0],
    [27.05, -3.2], [33.1, -3.2], [33.15, 0], [90, 0],
]
d["water"] = [{"x": [17.0, 21.7], "y": -0.75, "bottom": -2.6}]
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 2, "keg": 1, "firepot": 1}

STONE = {"style": "ashlar"}

# ---------------------------------------------------------------- gatehouse ---
# x 22.0 to 26.0. The gate arch carries the loft.
c.on(22.55, 0, 1.0, 1.45, style="gate", part="lower", tough=1.6)
c.on(22.55, 1.45, 1.0, 1.35, style="gate", part="upper", tough=1.6)
c.wall(25.5, 0, 1.0, 2.8, 0.93, **STONE)
c.part(24.02, 2.98, 4.1, 0.36, "wood", style="floor", id="loft_floor", tough=1.6)
c.wall(22.55, 3.16, 0.95, 2.9, 0.97, **STONE)
c.wall(25.5, 3.16, 1.0, 2.9, 0.97, **STONE)
c.part(24.02, 6.24, 4.4, 0.36, "stone", style="cornice", id="gate_roof")
c.merlons(21.85, 26.2, 6.42)
# The drawbridge leans out over the moat on two chains.
c.part(21.29, 2.62, 0.3, 5.1, "wood", rot=11, style="drawbridge", id="bridge",
       tag="drawbridge", tough=2.2)
c.on(21.92, 0, 0.24, 0.3, "iron", static=True, style="bracket", id="hinge")
c.link("hinge", "bridge", [21.8, 0.12], a="hinge")
c.link("rope", "bridge", [22.1, 5.75], [20.88, 4.85], a="gate_roof", chain=True, tough=3)

# --------------------------------------------------- great hall and cellar ---
# Cellar: x 27.1 to 33.1, floor at -3.2.
c.wall(27.45, -3.2, 0.7, 2.82, 0.94, style="rubble")
c.wall(32.75, -3.2, 0.7, 2.82, 0.94, style="rubble")
c.wall(29.0, -3.2, 0.5, 2.82, 0.94, style="pillar")
c.wall(30.95, -3.2, 0.6, 2.82, 0.94, style="pillar")
c.part(28.04, -0.19, 1.88, 0.38, "stone", style="flags", id="hall_floor_l")
c.part(29.97, -0.19, 1.93, 0.34, "iron", style="grate", id="grate", tough=0.13, heavy=0.35)
c.part(32.02, -0.19, 2.12, 0.38, "stone", style="flags", id="hall_floor_r")
for x, y in [(31.55, -3.2), (32.04, -3.2), (31.8, -2.46)]:
    c.on(x, y, 0.46, 0.74, "powder", style="cask", tag="powder")
c.on(28.2, -3.2, 0.62, 0.62, "wood", style="crate")

# Hall: x 26.0 to 34.0, open to the roof timbers at 5.1.
c.wall(26.35, 0, 0.55, 5.1, 1.7, style="pillar")
c.wall(33.72, 0, 0.55, 5.1, 1.7, style="pillar")
c.wall(31.5, 0, 0.5, 5.1, 1.7, style="pillar", hp=0.42)
c.part(28.8, 5.29, 5.6, 0.38, "wood", style="beam", id="hall_beam_l", tough=1.5)
c.part(32.72, 5.29, 2.4, 0.38, "wood", style="beam", id="hall_beam_r", tough=1.5)
# Thatch, laid in three pieces and a ridge.
c.poly(27.55, 6.18, [(-1.65, -0.7), (1.4, -0.7), (1.4, 0.7), (0.25, 0.7)], "thatch", style="thatch")
c.part(30.1, 6.18, 2.24, 1.4, "thatch", style="thatch")
c.poly(32.65, 6.18, [(-1.4, -0.7), (1.35, -0.7), (-0.25, 0.7), (-1.4, 0.7)], "thatch", style="thatch")
c.poly(30.1, 7.55, [(-2.35, -0.65), (2.35, -0.65), (0.95, 0.65), (-0.95, 0.65)], "thatch", style="thatch")
# The chandelier hangs over the head of the table on one rope.
c.part(28.4, 3.55, 1.9, 0.5, "iron", style="chandelier", id="chandelier",
       tag="chandelier", heavy=0.3, tough=1.0)
c.link("hang", "chandelier", [28.4, 5.1], [28.4, 3.8], a="hall_beam_l")
# The feast.
c.on(29.95, 0, 1.6, 0.82, "wood", style="table")
c.on(27.3, 0, 0.62, 1.15, "wood", style="bench", hp=0.7)

# --------------------------------------------------------------- the keep ---
# x 34.1 to 39.1: store, bedchamber, armoury, and the bath on the roof.
L, R = 34.62, 38.62
y = 0.0
for i, h in enumerate([3.0, 3.0, 2.9]):
    if i == 2:
        # The crane's beam is built into this wall; the stones on top hold it.
        c.wall(L, y, 1.0, 2.4, 0.8, **STONE)
        c.part(33.95, y + 2.53, 4.5, 0.26, "wood", style="beam", id="crane", tough=2.0)
        c.on(L, y + 2.66, 1.0, 0.24, **STONE)
    else:
        c.wall(L, y, 1.0, h, 1.0, split=(i == 0), **STONE)
    c.wall(R, y, 1.0, h, 1.0, split=(i == 0), **STONE)
    y += h
    if i < 2:
        c.part(36.62, y + 0.17, 5.0, 0.34, "wood", style="floor", id=f"keep_floor_{i + 1}",
               tough=1.8)
        y += 0.34
    else:
        c.part(35.35, y + 0.19, 2.62, 0.38, "stone", style="cornice", id="terrace_l")
        c.part(37.95, y + 0.19, 2.58, 0.38, "stone", style="cornice", id="terrace_r")
        y += 0.38
TERRACE = y
# Something has to hold the terrace joint up.
c.wall(36.62, 6.68, 0.42, 2.9, 0.97, style="pillar")
c.on(34.42, TERRACE, 0.6, 1.0, style="merlon")
c.on(38.82, TERRACE, 0.6, 1.0, style="merlon")
# Bed, wardrobe, armour.
# A four-poster: whatever comes through the ceiling, the canopy catches it.
c.on(36.11, 3.34, 1.62, 0.62, "wood", style="bed", tag="bed")
for x in (35.215, 37.005):
    c.on(x, 3.34, 0.15, 1.86, "wood", style="post", tag="canopy", tough=4, heavy=1.5)
c.part(36.11, 3.34 + 1.86 + 0.09, 1.95, 0.18, "wood", style="tester", id="canopy", tag="canopy", tough=6, heavy=0.2)
c.on(37.72, 3.34, 0.62, 1.7, "wood", style="wardrobe")
c.on(35.6, 0, 0.8, 0.8, "wood", style="crate")
c.on(35.55, 0.8, 0.6, 0.6, "wood", style="crate")
c.on(37.55, 0, 0.62, 0.9, "wood", style="cask_wine")
c.on(35.75, 6.68, 0.55, 1.1, "wood", style="rack")
# A striped awning for the bather's modesty.
c.on(35.12, TERRACE, 0.3, 2.5, "wood", style="post")
c.on(38.12, TERRACE, 0.3, 2.5, "wood", style="post")
c.part(36.62, TERRACE + 2.59, 3.7, 0.18, "cloth", style="awning", heavy=0.6)
c.on(36.5, TERRACE, 1.7, 0.72, "wood", style="bathtub", id="bathtub", tag="bathtub", heavy=2.2)

# ------------------------------------------------------------ bell tower ---
# x 39.9 to 43.1. Its floors are only planks: the bell can go all the way down.
BL, BR = 40.35, 42.85
y = 0.0
for i, h in enumerate([2.8, 2.6, 2.6]):
    c.wall(BL, y, 0.7, h, 0.93, **STONE)
    c.wall(BR, y, 0.7, h, 0.93, **STONE)
    y += h
    c.part(41.6, y + 0.09, 3.2, 0.18, "wood", style="planks", id=f"bell_floor_{i + 1}", tough=0.28)
    y += 0.18
c.wall(BL, y, 0.55, 2.3, 1.15, style="pillar")
c.wall(BR, y, 0.55, 2.3, 1.15, style="pillar")
c.part(41.6, y + 2.5, 3.5, 0.4, "wood", style="beam", id="yoke", tough=0.6)
c.part(41.6, y + 1.25, 1.35, 1.3, "iron", style="bell", id="bell", tag="bell", heavy=0.6)
c.link("hang", "bell", [41.6, y + 2.3], [41.6, y + 1.9], a="yoke")
c.roof(41.6, y + 2.7, 3.7, 3.4, "slate")

# ------------------------------------------------------------ the household ---
c.actor("Cousin Wendel", "royal", look="wendel", role="feast", height=1.6, hideouts=[
    {"pos": [28.4, 0.0], "floor": "hall_floor_l", "room": "the hall"},
    {"pos": [41.6, 0.0], "room": "the bell tower"},
    {"pos": [24.0, 3.16], "floor": "loft_floor", "room": "the gatehouse"},
    {"pos": [29.95, -3.2], "room": "the cellar"},
])
c.actor("Great-Aunt Hortensia", "royal", 36.5, TERRACE + 0.72, look="hortensia", role="bathe",
        height=0.85, width=0.6)
c.actor("Lord Pumble", "royal", 36.06, 3.97, look="pumble", role="sleep", height=0.62, width=1.35)
c.actor("Sir Cuthbert", "knight", 16.2, 0.0, look="knight", role="fish", height=1.6)
c.actor("Sir Dunstan", "knight", 24.0, 6.42, look="knight", role="guard", height=1.6, flip=True)
c.actor("Sir Osric", "knight", 37.55, 6.68, look="knight", role="guard", height=1.6, flip=True)
# Bernard hangs from the crane, out over the thatch. His cage is his body.
c.actor("Bernard", "goat", 32.1, 7.1, look="goat", role="cage", id="cage", height=1.3,
        width=1.25, mass=160, hp=26, impact_speed=2.6)
c.link("hang", "cage", [32.1, 9.08], [32.1, 8.4], a="crane", chain=True, tough=3)

# ----------------------------------------------------------------- rooms ---
c.room(23.02, 3.16, 25.0, 6.06, "loft", "loft_floor", door=24.0, window=None, torch=[23.35])
c.room(26.62, 0.0, 33.45, 5.1, "hall", None, door=28.4, windows=[30.1, 32.6],
       banners=[27.35, 33.0], hearth=30.35)
c.room(27.8, -3.2, 32.4, -0.38, "cellar", None, door=29.95, torch=[28.35, 30.45])
c.room(35.12, 0.0, 38.12, 3.0, "store", None, torch=[36.6])
c.room(35.12, 3.34, 38.12, 6.34, "bedchamber", "keep_floor_1", windows=[36.6])
c.room(35.12, 6.68, 38.12, 9.58, "armoury", "keep_floor_2", torch=[37.5])
c.room(40.7, 0.0, 42.5, 2.8, "belfry", None, door=41.6)
c.room(40.7, 2.98, 42.5, 5.58, "belfry", "bell_floor_1", windows=[41.6])
c.room(40.7, 5.76, 42.5, 8.36, "belfry", "bell_floor_2", windows=[41.6])

if __name__ == "__main__":
    c.write()
