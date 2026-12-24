# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Star Shaft, sixth castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: a solid pyramid with somebody already living in it, and one narrow shaft
to the open air, so that he can see the stars.

The core is rock and cannot be hurt. The shaft can be thrown into; the casing
stones round its mouth can be knocked off; and the golden cap can be sent down
the steps onto whoever is sunning himself there.
"""
from castle import Castle

c = Castle("star-shaft", seed=36)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Star Shaft"
d["subtitle"] = "In which there is one way in"
d["hook"] = "A solid pyramid with somebody already living in it, and one narrow shaft so that he can see the stars."
d["grievance"] = [
    "Great-Uncle Ignatius has moved into his tomb early.",
    "He wished to be sure of a good room.",
    "Post him something heavy.",
]
d["verdict"] = "He has asked for the shaft to be filled in. It has been."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 2
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "keg": 1, "void": 1, "firepot": 1}
d["par"] = {"gold": 2, "silver": 4, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
ROCK = {"static": True, "style": "core"}

# ---------------------------------------------------------------- the core ---
# Six steps, each 2.2 high. The room is in steps one and two; the shaft
# comes down to it from the left face of step four.
CX, STEP = 33.0, 2.1
HALVES = [12.0, 10.0, 8.0, 6.0, 4.0, 2.2]
ROOM = (30.6, 0.6, 36.4, 3.9)


def block(pts):
    xs, ys = [a for a, _ in pts], [b for _, b in pts]
    x, y = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    c.poly(x, y, [(a - x, b - y) for a, b in pts], "stone", **ROCK)


L = [CX - h for h in HALVES]
Rr = [CX + h for h in HALVES]
# Left of the room and under the shaft: the shaft's lower edge runs from the
# mouth down to the room's ceiling corner.
block([(L[0], 0), (ROOM[0], 0), (ROOM[0], STEP), (L[0], STEP)])
block([(L[1], STEP), (ROOM[0], STEP), (30.6, 2.35), (28.72, 2 * STEP), (L[1], 2 * STEP)])
block([(L[2], 2 * STEP), (28.72, 2 * STEP), (27.0, 3 * STEP), (L[2], 3 * STEP)])
# Floor, and everything to the right of the room.
block([(ROOM[0], 0), (ROOM[2], 0), (ROOM[2], ROOM[1]), (ROOM[0], ROOM[1])])
block([(ROOM[2], 0), (Rr[0], 0), (Rr[0], STEP), (ROOM[2], STEP)])
block([(ROOM[2], STEP), (Rr[1], STEP), (Rr[1], 2 * STEP), (ROOM[2], 2 * STEP)])
# Over the room; its left side is the upper edge of the shaft.
block([(31.45, ROOM[3]), (ROOM[2], ROOM[3]), (ROOM[2], 2 * STEP), (31.17, 2 * STEP)])
block([(31.17, 2 * STEP), (Rr[2], 2 * STEP), (Rr[2], 3 * STEP), (29.35, 3 * STEP)])
block([(29.35, 3 * STEP), (Rr[3], 3 * STEP), (Rr[3], 4 * STEP), (29.0, 4 * STEP)])
block([(L[4], 4 * STEP), (Rr[4], 4 * STEP), (Rr[4], 5 * STEP), (L[4], 5 * STEP)])
block([(L[5], 5 * STEP), (Rr[5], 5 * STEP), (Rr[5], 6 * STEP), (L[5], 6 * STEP)])
PEAK = 6 * STEP
# ------------------------------------------------------------- what is loose ---
# Casing stones along the steps, already missing here and there.
for k, (a, b) in enumerate(((L[0], L[1]), (L[1], L[2]), (Rr[1], Rr[0]), (Rr[2], Rr[1]), (Rr[3], Rr[2]), (Rr[4], Rr[3]))):
    lvl = [1, 2, 1, 2, 3, 4][k]
    n = int((b - a) // 0.95)
    for i in range(n):
        x = a + (i + 0.5) * (b - a) / n
        for j in range(2 if lvl < 4 else 1):
            if c.rng.random() < 0.2:
                break
            c.on(x, lvl * STEP + 0.6 * j, 0.9, 0.6, "stone", style="ashlar", brittle=True)
# The causeway: a row of patient stone rams, and the ones who brought them.
for k in range(4):
    c.on(13.4 + 1.75 * k, 0, 1.15, 0.45, "stone", style="plinth")
    c.on(13.4 + 1.75 * k, 0.45, 0.85, 0.85, "stone", style="ram")
# A kerb round the mouth of the shaft, which narrows it.
c.on(25.5, 3 * STEP, 0.9, 0.85, "stone", style="ashlar")
c.on(26.45, 3 * STEP, 0.9, 1.0, "stone", style="ashlar", id="kerb")
# The cap: gold, and only resting there.
c.on(CX, PEAK, 2.6, 0.5, "stone", style="cornice")
c.on(CX, PEAK + 0.5, 2.3, 1.9, "iron", shape="tri", style="gold_cap", tag="gold_cap", id="cap", tough=6, heavy=0.45)

# ---------------------------------------------------------------- the room ---
F = ROOM[1]
c.on(34.6, F, 2.1, 0.85, "stone", style="sarcophagus", tough=2)
c.on(35.95, F, 0.6, 1.5, "wood", style="shelves")
c.on(33.1, F, 0.6, 0.6, "wood", style="chest")
for x in (31.2, 35.95):
    c.on(x, F + (1.5 if x > 33 else 0), 0.4, 0.6, "wood", style="jar")

c.actor("Great-Uncle Ignatius", "royal", 32.1, F, look="ignatius", role="read", height=1.6)
c.actor("Cousin Delphine", "royal", CX + 3.0, 5 * STEP, look="delphine", role="sunbathe", height=1.6, flip=True)
c.actor("Sir Lambert", "knight", 20.3, 0, look="knight", role="guard", height=1.6)
c.room(ROOM[0], ROOM[1], ROOM[2], ROOM[3], "tomb", None, torch=[33.6])

if __name__ == "__main__":
    c.write()
