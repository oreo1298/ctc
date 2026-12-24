# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Toll Bridge, first castle of the campaign (docs/DESIGN.md §4.1).

Hook: the whole house stands on one arch over the river, and an arch stands on
its keystone. The arch is a real one: eleven wedges, nothing but friction.

From left to right: the toll bar with its hut, the open road over the crown,
the counting house on the far half of the bridge, and a stair turret that is
the only thing here built on solid ground.
"""
import math

from castle import Castle

c = Castle("toll-bridge", seed=3)
d = c.d
d["realm"] = "greenmantle"
d["name"] = "The Toll Bridge"
d["subtitle"] = "In which a king is asked for exact change"
d["hook"] = "The whole house stands on one arch over the river, and an arch stands on its keystone."
d["grievance"] = [
    "Cousin Odo charges a toll on this bridge.",
    "Two pennies. Three for kings.",
    "I shall not be using the bridge. Nobody shall.",
]
d["verdict"] = "The river may now be crossed free of charge, by swimming."
d["look"] = "gloom"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
CX, RISE, SPAN, THICK, DECK = 28.0, 3.4, 9.6, 0.95, 0.4
R = ((SPAN / 2) ** 2 + RISE ** 2) / (2 * RISE)
CROWN = -DECK                       # top of the keystone
CY = CROWN - THICK - R
HALF = math.asin(SPAN / 2 / R)
N = 11


def arc(r, k):
    a = math.pi / 2 + HALF - 2 * HALF * k / N
    return CX + r * math.cos(a), CY + r * math.sin(a)


inn, out = [arc(R, k) for k in range(N + 1)], [arc(R + THICK, k) for k in range(N + 1)]
L0, R0 = out[0][0] - 2.0, out[-1][0] + 2.0
BED, WATER = -7.4, -5.6
d["ground"] = [
    [-60, 0], [L0 - 0.002, 0], [L0, out[0][1]], [out[0][0], out[0][1]], list(inn[0]), [inn[0][0] + 0.05, BED],
    [inn[-1][0] - 0.05, BED], list(inn[-1]), [out[-1][0], out[-1][1]], [R0, out[-1][1]], [R0 + 0.002, 0], [90, 0],
]
d["ground"] = [[round(x, 3), round(y, 3)] for x, y in d["ground"]]
d["water"] = [{"x": [round(inn[0][0], 3), round(inn[-1][0], 3)], "y": WATER, "bottom": BED}]
d["supply"] = {"boulder": -1}
d["par"] = {"gold": 2, "silver": 3, "bronze": 5}
STONE = {"style": "ashlar"}

# ------------------------------------------------------------- the bridge ---
for k in range(N):
    q = [inn[k], out[k], out[k + 1], inn[k + 1]]
    x, y = sum(p[0] for p in q) / 4, sum(p[1] for p in q) / 4
    key = k == N // 2
    c.poly(x, y, [(p[0] - x, p[1] - y) for p in q[::-1]], style="keystone" if key else "voussoir",
           **({"id": "keystone", "tag": "keystone", "tough": 0.32, "brittle": True} if key else {"tough": 2.4}))
# Fill above the arch, each block cut to the wedge it lies on.
for k in range(N):
    a, b = out[k], out[k + 1]
    if min(CROWN - a[1], CROWN - b[1]) < 0.05 and max(CROWN - a[1], CROWN - b[1]) < 0.5:
        continue
    q = [(a[0], a[1]), (b[0], b[1]), (b[0], CROWN), (a[0], CROWN)]
    x, y = sum(p[0] for p in q) / 4, sum(p[1] for p in q) / 4
    c.poly(x, y, [(p[0] - x, p[1] - y) for p in q], style="ashlar", tough=1.6)
for x0, x1 in ((L0, out[0][0]), (out[-1][0], R0)):
    c.wall((x0 + x1) / 2, out[0][1], x1 - x0, CROWN - out[0][1], course=1.0, tough=1.8, **STONE)
# The road over it.
step = (R0 - L0) / 7
for i in range(7):
    c.part(L0 + step * (i + 0.5), CROWN + DECK / 2, step - 0.002, DECK, style="flags",
           tough=0.22 if i == 3 else 1.5)

# ------------------------------------------------------------ the toll bar ---
for x in (20.75, 22.55):
    c.wall(x, 0, 0.3, 2.3, 2.3, "wood", style="post")
c.part(21.65, 2.42, 2.5, 0.24, "wood", style="planks", tough=1.2)
c.roof(21.65, 2.54, 2.9, 1.25, "slate", style="gable")
c.on(21.98, 0, 0.5, 0.6, "wood", style="chest")

# ------------------------------------------------------ the counting house ---
# x 29.3 to 35.7: stone legs astride the road, and two floors of timber,
# plaster and other people's pennies, each a little wider than the last.
XS = (29.62, 32.5, 35.3)
for x in XS:
    c.wall(x, 0, 0.6, 2.7, 0.9, style="pillar" if x == XS[1] else "ashlar", tough=1.2)
floor = 2.7
for n, (left, right) in enumerate(((29.12, 35.72), (28.92, 35.72))):
    mid = 32.5
    c.part((left + mid) / 2, floor + 0.17, mid - left - 0.01, 0.34, "wood", style="floor", id=f"floor_{n}_l", tough=1.6)
    c.part((mid + right) / 2, floor + 0.17, right - mid - 0.01, 0.34, "wood", style="floor", id=f"floor_{n}_r", tough=1.6)
    floor += 0.34
    for x in (left + 0.24, mid, right - 0.24):
        c.wall(x, floor, 0.4, 2.6, 1.3, "wood", style="timber", tough=1.2)
    floor += 2.6
TOP = floor
c.part(30.66, TOP + 0.16, 3.6, 0.32, "wood", style="beam", id="attic_l", tough=1.4)
c.part(34.1, TOP + 0.16, 3.26, 0.32, "wood", style="beam", id="attic_r", tough=1.4)
T = TOP + 0.32
c.poly(30.6, T + 0.8, [(-1.95, -0.8), (1.8, -0.8), (1.8, 0.8), (-0.45, 0.8)], "thatch", style="thatch")
c.poly(34.1, T + 0.8, [(-1.7, -0.8), (1.6, -0.8), (0.4, 0.8), (-1.7, 0.8)], "thatch", style="thatch")
c.poly(32.33, T + 2.3, [(-2.1, -0.7), (2.05, -0.7), (0.75, 0.7), (-0.8, 0.7)], "thatch", style="thatch")
# The counting house, and the money.
c.on(31.35, 3.04, 1.3, 0.8, "wood", style="counter")
for x, y in ((33.1, 0), (33.62, 0), (34.14, 0), (33.36, 0.55), (33.88, 0.55), (33.62, 1.1)):
    c.on(x, 3.04 + y, 0.5, 0.55, "wood", style="chest", heavy=2.0)
c.on(34.75, 3.04, 0.5, 1.7, "wood", style="wardrobe")
# Sybil's: one desk, and every ledger since the bridge was built.
c.on(33.9, 5.98, 0.95, 0.95, "wood", style="desk")
c.on(29.85, 5.98, 0.75, 1.9, "wood", style="shelves")
c.on(35.0, 5.98, 0.55, 1.5, "wood", style="shelves")
# The takings hang under the arch, where thieves would have to swim for them.
c.part(26.0, -3.5, 0.8, 0.7, "iron", style="strongbox", id="takings", tag="takings", heavy=0.4)
c.link("hang", "takings", [26.0, -1.2], [26.0, -3.18], chain=True, tough=2)

# ------------------------------------------------------- the stair turret ---
# x 35.8 to 38.4, on the bank.
y = 0.0
for i, h in enumerate([2.9, 2.8, 2.7]):
    c.wall(36.12, y, 0.6, h, 0.93, **STONE)
    c.wall(38.02, y, 0.6, h, 0.93, **STONE)
    y += h
    c.part(37.07, y + 0.14, 2.5, 0.28, "wood", style="planks", id=f"stair_{i + 1}", tough=1.0)
    y += 0.28
c.wall(36.12, y, 0.55, 1.8, 0.9, **STONE)
c.wall(38.02, y, 0.55, 1.8, 0.9, **STONE)
c.part(37.07, y + 1.97, 2.7, 0.34, "stone", style="cornice", id="turret_top")
c.roof(37.07, y + 2.14, 2.9, 3.2, "slate")

# ------------------------------------------------------------ the household ---
c.actor("Cousin Odo", "royal", 21.3, 0, look="odo", role="collect", height=1.6)
c.actor("Cousin Sybil", "royal", 33.05, 5.98, look="sybil", role="read", height=1.6)
c.actor("Sir Tancred", "knight", 37.07, y, look="knight", role="guard", height=1.6, flip=True)
c.actor("Sir Cuthbert", "knight", 24.6, 0.0, look="knight", role="fish", height=1.6, flip=True)

# ----------------------------------------------------------------- rooms ---
c.room(29.92, 0.0, 32.2, 2.7, "passage", None, torch=[30.4])
c.room(32.8, 0.0, 35.0, 2.7, "passage", None, door=34.0)
c.room(29.56, 3.04, 32.3, 5.64, "counting", "floor_0_l", windows=[31.0], torch=[32.0])
c.room(32.7, 3.04, 35.28, 5.64, "counting", "floor_0_r", door=33.3, torch=[34.5])
c.room(29.36, 5.98, 32.3, 8.58, "ledger", "floor_1_l", windows=[31.3])
c.room(32.7, 5.98, 35.28, 8.58, "ledger", "floor_1_r", windows=[34.2], torch=[33.0])
c.room(36.42, 0.0, 37.72, 2.9, "belfry", None, door=37.07)
c.room(36.42, 3.18, 37.72, 5.98, "belfry", "stair_1", windows=[37.07])
c.room(36.42, 6.26, 37.72, 8.96, "belfry", "stair_2", windows=[37.07])

if __name__ == "__main__":
    c.write()
