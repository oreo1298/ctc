# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Quiet House, fifth castle of Frostfang (docs/DESIGN.md §4.4).

Hook: everybody whispers, because the snow on the slope above is waiting for
one loud noise.

Thatch, carpet and snow swallow a blow; stone rings, iron rings louder, and a
dinner gong that has not been struck since 1187 rings loudest of all.
"""
import math

from castle import Castle

c = Castle("quiet-house", seed=45)
d = c.d
d["realm"] = "frostfang"
d["name"] = "The Quiet House"
d["subtitle"] = "In which somebody speaks up"
d["hook"] = "Everybody whispers, because the snow on the slope above is waiting for one loud noise."
d["grievance"] = [
    "In Aunt Solveig's house nobody has spoken up since 1187.",
    "They pass notes. I sneezed there once.",
    "I was sent a bill for the village.",
]
d["verdict"] = "The snow has come indoors. Aunt Solveig is heard to say a word."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
A, B = (38.4, 2.2), (49.4, 14.6)
d["ground"] = [[-60, 0], [37.9, 0], list(A), list(B), [90, B[1]]]
d["tells"] = [{"part": "gong", "ammo": ["boulder"]}]
d["winter"] = {"quiet": 1.8}
STONE = {"style": "ashlar"}

# ---------------------------------------------------------------- the snow ---
# Two and a half metres of it, all leaning on one lip.
n = math.hypot(B[0] - A[0], B[1] - A[1])
ux, uy = (B[0] - A[0]) / n, (B[1] - A[1]) / n
vx, vy = -uy, ux


def slope(along, up):
    return A[0] + ux * along + vx * up, A[1] + uy * along + vy * up


sx, sy = slope(2.2, -0.35)
c.part(sx, sy, 0.8, 0.5, "stone", style="ledge", id="ledge", static=True, tough=9)
lx, ly = slope(2.3, 1.25)
c.part(lx, ly, 0.8, 2.3, "packed", style="cornice_snow", tag="cornice", id="lip", held=["ledge"], tough=4, rot=math.degrees(math.atan2(uy, ux)))
R, STEP = 0.42, 0.86
for row in range(4):
    up = R + 0.04 + row * STEP * 0.87
    k = 0
    while True:
        along = 3.2 + R + (row % 2) * STEP / 2 + k * STEP
        if along > n - 0.3:
            break
        x, y = slope(along, up)
        c.part(x, y, shape="circle", radius=R, mat="snow", style="snow", stiff=1, held=["lip"])
        k += 1

# --------------------------------------------------------------- the house ---
L, M, Q = 24.0, 29.4, 34.8
H = 2.8
for x, w in ((L, 0.9), (M, 0.7)):
    c.wall(x, 0, w, H, 0.93, tough=2.4, heavy=1.3, **STONE)
# The side towards the hill is only panelled. It is quieter.
LOG = {"style": "logs", "mat": "wood"}
c.wall(Q, 0, 0.5, H, 0.93, tough=1.6, **LOG)
for i, (x0, x1) in enumerate(((L - 0.45, M), (M, Q + 0.45))):
    c.on((x0 + x1) / 2, H, x1 - x0 - 0.02, 0.28, "wood", style="floor", id=f"first_{i}", tough=5)
F2 = H + 0.28
for x, w in ((L + 0.05, 0.8), (M, 0.6)):
    c.wall(x, F2, w, 2.8, 0.93, tough=2.2, heavy=1.2, **STONE)
c.wall(Q, F2, 0.45, 2.8, 0.93, tough=1.4, **LOG)
for i, (x0, x1) in enumerate(((L - 0.4, M), (M, Q + 0.4))):
    c.on((x0 + x1) / 2, F2 + 2.8, x1 - x0 - 0.02, 0.28, "wood", style="floor", id=f"second_{i}", tough=5)
F3 = F2 + 3.08
c.wall(M + 0.1, F3, 0.7, 2.7, 0.9, tough=2.2, heavy=1.2, **STONE)
c.wall(Q, F3, 0.45, 2.7, 0.9, tough=1.4, **LOG)
c.on((M + Q) / 2, F3 + 2.7, Q - M + 1.2, 0.28, "wood", style="floor", id="attic", tough=5)
# Thatch, a good thick one, against the noise of falling snow.
c.on((M + Q) / 2, F3 + 2.98, Q - M + 1.8, 2.6, "thatch", shape="tri", style="snow_roof", tough=4)

# The gong, on the terrace, under a blanket.
for x in (25.2, 27.6):
    c.on(x, F3, 0.28, 2.3, "wood", style="post", tough=1.6, id=f"gong_{'a' if x < 26 else 'b'}")
c.on(26.4, F3 + 2.3, 3.0, 0.26, "wood", style="beam", id="gong_beam", tough=1.8)
c.part(26.4, F3 + 1.3, shape="circle", radius=0.62, mat="iron", style="gong", tag="gong", id="gong", heavy=0.12, stiff=1)
c.link("rope", "gong", (26.4, F3 + 2.3), (26.4, F3 + 1.85), a="gong_beam", chain=True, tough=6)

c.on(25.4, 0, 1.0, 0.9, "wood", style="crate")
c.on(33.6, 0, 1.1, 1.0, "cloth", style="sack")
c.on(33.2, F2, 2.0, 0.6, "wood", style="bed", id="bed", tough=2)
c.on(25.8, F2, 1.2, 0.75, "wood", style="desk")
c.actor("Aunt Solveig", "royal", 32.0, F3, look="solveig", role="stand", height=1.6)
c.actor("Lord Pumble", "royal", 33.2, F2 + 0.6, look="pumble", role="sleep", height=0.9, width=1.7)
c.actor("Cousin Linnea", "royal", 27.6, 0, look="linnea", role="stand", height=1.6)
c.actor("Sir Halvard", "knight", 22.4, 0, look="knight", role="guard", height=1.6)
c.room(L + 0.45, 0, M - 0.35, H, "study", "first_0", windows=[27.0])
c.room(M + 0.35, 0, Q - 0.45, H, "store", "first_1")
c.room(L + 0.45, F2, M - 0.3, F2 + 2.8, "study", "second_0", windows=[27.6], portrait={"of": "thyra", "x": 25.7})
c.room(M + 0.3, F2, Q - 0.45, F2 + 2.8, "bedroom", "second_1", windows=[31.0])
c.room(M + 0.45, F3, Q - 0.45, F3 + 2.7, "hall", "attic", windows=[32.1])

if __name__ == "__main__":
    c.write()
