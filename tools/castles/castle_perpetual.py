# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Castle Perpetual, sixth castle of the campaign (docs/DESIGN.md §4.1).

Hook: it is still being built. After every shot the masons put stones back,
and when nothing needs mending they carry on with the plans, until you do
something about the masons.

From left to right: the scaffold with one mason, the finished half (two rooms
under two stone roofs), and the unfinished half with the other mason and the
crane, which has left a large stone hanging over the finished half.
"""
from castle import Castle

c = Castle("castle-perpetual", seed=21)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "Castle Perpetual"
d["subtitle"] = "In which completion is expected shortly"
d["hook"] = ("It is still being built: after every shot the masons put stones back, until you do "
             "something about the masons.")
d["grievance"] = [
    "Lord Humphrey began his castle before I was born.",
    "It has spoiled my view in eleven different ways.",
    "Help him finish.",
]
d["verdict"] = "Finished at last. The masons have sent a bill."
d["look"] = "gloom"
d["wind"] = 0
d["firm"] = 4
d["masons_lay"] = 2
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "keg": 1, "chain": 1}
d["par"] = {"gold": 3, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}
MEND = {"style": "ashlar", "mend": True}

# ------------------------------------------------------------ the scaffold ---
# x 19.6 to 22.6: poles, putlogs, and Mason Wat.
y = 0.0
for i, h in enumerate((2.5, 2.4)):
    for x in (19.85, 22.35):
        c.on(x, y, 0.2, h, "wood", style="pole", tough=0.9)
    y += h
    c.part(21.1, y + 0.1, 3.0, 0.2, "wood", style="planks", id=f"scaffold_{i + 1}", tough=1.0)
    y += 0.2
WAT = y
c.on(20.1, WAT, 0.55, 0.4, "stone", style="ashlar")

# -------------------------------------------------------- the finished half ---
# x 23.6 to 29.4: every ceiling is a slab with a course of stone on it.
CX, HALF = 26.5, 2.5
y = 0.0
floors = [0.0]
for i in range(2):
    for s in (-1, 1):
        c.wall(CX + s * HALF, y, 0.8, 2.7, 0.9, **MEND)
    y += 2.7
    c.part(CX, y + 0.21, 5.8, 0.42, "stone", style="slab", id=f"slab_{i + 1}", tough=1.6 - i)
    y += 0.42
    for k in range(5):
        c.on(CX + (k - 2) * 1.16, y, 1.15, 0.5, **MEND)
    y += 0.5
    floors.append(y)
# What the drawings say comes next.
for k in range(5):
    c.on(CX + (k - 2) * 1.16, y + 0.004, 1.15, 0.5, style="ashlar", planned=True)
for k in range(4):
    c.on(CX + (k - 1.5) * 1.6, y + 0.508, 0.6, 0.55, style="merlon", planned=True)
c.on(24.95, floors[0], 0.9, 0.95, "wood", style="throne_old")
c.on(28.0, floors[0], 0.8, 0.8, "wood", style="crate")
c.on(25.3, floors[1], 1.3, 0.95, "wood", style="desk")
c.on(28.15, floors[1], 0.7, 1.8, "wood", style="shelves")

# ------------------------------------------------------ the unfinished half ---
# x 31.2 to 35.4: tall, open, and holding up the crane.
TX, TH = 33.3, 1.7
y = 0.0
upper = [0.0]
for i, h in enumerate((3.5, 3.4, 3.6)):
    for s in (-1, 1):
        c.wall(TX + s * TH, y, 0.8, h, 0.88, heavy=1.2, **STONE)
    y += h
    if i < 2:
        c.part(TX, y + 0.15, 2 * TH + 0.85, 0.3, "wood", style="planks", id=f"tower_{i + 1}", tough=1.4)
        y += 0.3
        upper.append(y)
c.on(TX - 0.6, upper[1], 1.2, 0.5, "stone", style="ashlar")
c.on(TX + 0.7, 0, 0.9, 0.9, "wood", style="crate")
# The crane: a beam across the tower, a weight on its tail, and a stone that
# has been about to be lowered since Tuesday.
c.part(30.55, y + 0.21, 10.3, 0.42, "wood", style="crane", id="jib", tag="crane", tough=3)
c.on(34.75, y + 0.42, 1.7, 1.5, "stone", style="counterweight", id="tail", heavy=2.2)
c.part(26.2, y - 1.15, 1.5, 1.5, "stone", style="ashlar", id="hung", tag="hung_stone", tough=6, heavy=1.1)
c.link("hang", "hung", [26.2, y], [26.2, y - 0.4], a="jib", tough=1.0)

# ------------------------------------------------------------ the household ---
c.actor("Lord Humphrey", "royal", 26.6, floors[0], look="humphrey", role="wait", height=1.6)
c.actor("Dame Matilda", "royal", 26.7, floors[1], look="matilda", role="read", height=1.6, flip=True)
c.actor("Mason Wat", "mason", 21.4, WAT, look="mason_a", role="build", height=1.6)
c.actor("Mason Jory", "mason", TX + 0.55, upper[2], look="mason_b", role="build", height=1.6, flip=True)
c.actor("Sir Cuthbert", "knight", 30.4, 0, look="knight", role="guard", height=1.6)
c.room(CX - 2.1, 0.0, CX + 2.1, 2.7, "hall", None, torch=[CX + 0.6])
c.room(CX - 2.1, floors[1], CX + 2.1, floors[1] + 2.7, "ledger", "slab_1", windows=[CX - 0.4])
c.room(TX - 1.3, 0.0, TX + 1.3, 3.5, "rough", None)
c.room(TX - 1.3, upper[1], TX + 1.3, upper[1] + 3.4, "rough", "tower_1", windows=[TX])

if __name__ == "__main__":
    c.write()
