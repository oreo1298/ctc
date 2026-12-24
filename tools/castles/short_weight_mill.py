# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Short Weight Mill, third castle of the campaign (docs/DESIGN.md §4.1).

Hook: the sails sweep across the front of the house, so when you shoot matters
as much as where, and the loft is full of flour that only fire can wake.

From left to right: the granary on its staddle stones, the windmill, and the
miller's house. The sails hang from the cap; if the cap goes, they go for a
walk.
"""
from castle import Castle

c = Castle("short-weight-mill", seed=8)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "Short Weight Mill"
d["subtitle"] = "In which a loaf is examined closely"
d["hook"] = ("The sails sweep across the front of the house, so when you shoot matters as much as "
             "where, and the loft is full of flour that only fire can wake.")
d["grievance"] = [
    "Aunt Griselda sells me flour by the pound.",
    "Her pounds are lighter than other people's.",
    "Grind her mill. Coarsely.",
]
d["verdict"] = "The flour has been redistributed. Mostly upwards."
d["look"] = "gloom"
d["wind"] = 1.5
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["ground"] = [[-60, 0], [90, 0]]
d["supply"] = {"boulder": -1, "firepot": 2, "iron": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
STONE = {"style": "ashlar"}

# ------------------------------------------------------------- the granary ---
# x 18.6 to 23.4: a timber box on stone mushrooms, because of the rats.
for x in (19.0, 21.0, 23.0):
    c.on(x, 0, 0.42, 0.95, style="staddle", tough=1.4)
c.part(21.0, 1.09, 5.0, 0.28, "wood", style="floor", id="granary_floor", tough=1.6)
for x in (18.75, 23.25):
    c.wall(x, 1.23, 0.36, 2.2, 1.1, "wood", style="planking")
c.part(21.0, 3.57, 5.1, 0.28, "wood", style="beam", id="granary_beam", tough=1.3)
c.poly(19.75, 4.36, [(-1.6, -0.65), (1.25, -0.65), (1.25, 0.65), (0.2, 0.65)], "thatch", style="thatch")
c.poly(22.25, 4.36, [(-1.25, -0.65), (1.6, -0.65), (-0.2, 0.65), (-1.25, 0.65)], "thatch", style="thatch")
# Four sacks make a bed, more or less.
for x, y in ((19.3, 0), (19.95, 0), (20.6, 0), (21.25, 0), (22.75, 0), (22.75, 0.55), (22.75, 1.1), (19.3, 0.55)):
    c.on(x, 1.23 + y, 0.6, 0.54, "flour", style="sack", tag="flour")

# ---------------------------------------------------------------- the mill ---
# A stone tower that narrows, x 26.6 to 32.6, with a timber cap that turns.
CX = 29.6
y, half = 0.0, 2.55
floors = []
for i, h in enumerate((3.0, 2.7, 2.7)):
    n = 3
    for k in range(n):
        ch = h / n
        for s in (-1, 1):
            a, b = half - 0.05 * k, half - 0.05 * (k + 1)
            c.poly(CX + s * (a + b) / 2, y + ch * (k + 0.5),
                   [(s * (a - (a + b) / 2) - 0.42, -ch / 2), (s * (a - (a + b) / 2) + 0.42, -ch / 2),
                    (s * (b - (a + b) / 2) + 0.42, ch / 2), (s * (b - (a + b) / 2) - 0.42, ch / 2)], style="ashlar")
    half -= 0.15
    y += h
    if i < 2:
        c.part(CX, y + 0.16, 2 * half + 0.8, 0.32, "wood", style="floor", id=f"mill_{i + 1}", tough=1.6)
        floors.append(y + 0.32)
        y += 0.32
c.part(CX, y + 0.17, 2 * half + 1.3, 0.34, "wood", style="beam", id="curb", tough=1.6)
y += 0.34
CAP = y
c.poly(CX, y + 0.8, [(-1.95, -0.8), (1.95, -0.8), (1.7, 0.8), (-1.7, 0.8)], "wood", style="cap", id="cap",
       tag="cap", tough=1.3)
c.roof(CX, y + 1.6, 3.9, 2.0, "slate")
# The sails, on the cap, in front of everything.
AXLE = y + 0.85
c.part(CX, AXLE, 9.6, 9.6, "wood", shape="sails", blade=1.0, style="sails", id="sails", tag="sails",
       aloof=True, tough=1.6, heavy=0.3)
c.link("axle", "sails", [CX, AXLE], a="cap", spin=0.75)
# Stones above, sacks below.
c.on(CX, floors[1], 1.7, 0.5, style="millstone", tag="millstone", id="millstone", tough=1.5)
c.on(CX - 0.1, floors[1] + 0.5, 0.9, 0.7, "wood", style="hopper")
for x, dy in ((-1.35, 0), (-0.72, 0), (0.95, 0), (-1.03, 0.55)):
    c.on(CX + x, floors[0] + dy, 0.6, 0.54, "flour", style="sack", tag="flour")
for x, dy in ((-1.6, 0), (-0.97, 0), (-1.28, 0.55), (1.6, 0)):
    c.on(CX + x, dy, 0.6, 0.54, "flour", style="sack", tag="flour")

# ----------------------------------------------------- the miller's house ---
# x 34.0 to 39.4.
for x in (34.4, 39.0):
    c.wall(x, 0, 0.6, 2.6, 0.87, **STONE)
c.part(36.7, 2.77, 5.3, 0.34, "wood", style="floor", id="house_floor", tough=1.6)
for x in (34.32, 39.08):
    c.wall(x, 2.94, 0.4, 2.3, 1.15, "wood", style="timber")
c.part(36.7, 5.39, 5.5, 0.3, "wood", style="beam", id="house_beam", tough=1.4)
c.poly(35.25, 6.29, [(-1.7, -0.75), (1.45, -0.75), (1.45, 0.75), (0.1, 0.75)], "thatch", style="thatch")
c.poly(38.15, 6.29, [(-1.45, -0.75), (1.7, -0.75), (-0.1, 0.75), (-1.45, 0.75)], "thatch", style="thatch")
c.on(36.3, 2.94, 1.5, 0.62, "wood", style="cot")
c.on(38.3, 2.94, 0.62, 1.6, "wood", style="wardrobe")
c.on(35.3, 0, 1.1, 0.8, "wood", style="table_small")
c.on(38.2, 0, 0.62, 0.9, "wood", style="cask_wine")

# ------------------------------------------------------------ the household ---
c.actor("Aunt Griselda", "royal", CX + 1.25, floors[1], look="griselda", role="mill", height=1.6)
c.actor("Uncle Hob", "royal", 36.7, 0, look="hob", role="stand", height=1.6)
c.actor("Cousin Wilf", "royal", 20.75, 1.78, look="wilf", role="sleep", height=0.6, width=1.5)
c.actor("Sir Osric", "knight", 25.0, 0.0, look="knight", role="guard", height=1.6)
c.room(18.93, 1.23, 23.07, 3.43, "granary", "granary_floor", door=21.9)
c.room(CX - 2.1, 0.0, CX + 2.1, 3.0, "store", None, door=CX + 0.6, torch=[CX - 0.6])
c.room(CX - 1.95, floors[0], CX + 1.95, floors[0] + 2.7, "granary", "mill_1", windows=[CX + 0.2])
c.room(CX - 1.8, floors[1], CX + 1.8, floors[1] + 2.7, "store", "mill_2", windows=[CX], torch=[CX - 1.2])
c.room(34.7, 0.0, 38.7, 2.6, "cottage", None, door=37.6, hearth=36.0)
c.room(34.52, 2.94, 38.88, 5.24, "bedchamber", "house_floor", windows=[37.4])

if __name__ == "__main__":
    c.write()
