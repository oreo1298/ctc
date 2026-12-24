# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Hammer Mill, fifth castle of Cinderreach (docs/DESIGN.md §4.6).

Hook: A hammer the size of a cow comes down every five seconds, and one anvil
is all that stops it.

Nobody has ever turned it off. Take the anvil away, or the floor it stands
on, and it goes on hammering: that floor, the next one, and then the cellar,
until there is no more house to hammer. Everybody in it is a little deaf.
"""
from castle import Castle

c = Castle("hammer-mill", seed=65)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Hammer Mill"
d["subtitle"] = "In which nobody can hear a word"
d["hook"] = "A hammer the size of a cow comes down every five seconds, and one anvil is all that stops it."
d["grievance"] = [
    "I wrote to Aunt Angharad to complain about the noise.",
    "She wrote back: WHAT?",
    "I wrote again. I shall now tell her in person, from here.",
]
d["verdict"] = "There. Now we can all hear ourselves think. I wish I had not."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "keg": 1, "firepot": 1, "chain": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}

# -------------------------------------------- the mill, with a shaft up the middle ---
A = (28.4, 32.2, 35.8, 39.6)
F, y = [], 0
for i, (h, t) in enumerate(((2.9, 1.0), (2.9, 0.92), (2.8, 0.84))):
    F.append(y)
    y = c.storey(A, y, h, t=t, course=h / 3, ids=[f"m{i}{k}" for k in range(3)], over=0.3, thick=0.34,
                 wall=dict(tough=1.7 - 0.2 * i, heavy=1.25, **BRICK),
                 slab=dict(tough=2.6 if i < 2 else 2.2)) if i < 2 else y
# The third floor is open in the middle: that is where the hammer goes up.
F3 = F[2]
for x in A:
    c.wall(x, F3, 0.84, 2.8, 0.94, tough=1.3, heavy=1.15, **BRICK)
for k, (a, b) in enumerate(((A[0], A[1]), (A[2], A[3]))):
    c.on((a + b) / 2, F3 + 2.8, b - a + 0.84, 0.32, "wood", style="floor", id=f"m2{k * 2}", tough=2.2)
    c.on((a + b) / 2, F3 + 3.12, 4.4, 2.0, "slate", shape="tri", style="roof", tough=2, heavy=0.5)

# ---------------------------------------------------------------- the hammer ---
MID = (A[1] + A[2]) / 2
c.on(MID, F3, 1.5, 0.85, "iron", style="great_anvil", tag="anvil", id="anvil", heavy=0.55, tough=3)
c.part(MID, F3 + 5.0, 1.75, 1.5, "iron", style="hammer", tag="hammer", id="hammer")

# ------------------------------------------------------------------ what else ---
c.on(29.8, F[0], 1.0, 1.0, "wood", style="barrel")
c.on(37.3, F[1], 1.0, 1.5, "wood", style="shelves")
c.on(30.0, F[1], 1.8, 0.78, "wood", style="table")
c.on(34.9, F[1], 0.9, 0.9, "wood", style="crate")
c.on(38.3, F3, 1.7, 0.7, "wood", style="bed")
c.on(33.6, F[0], 1.7, 0.8, "wood", style="table", id="dinner")

# ------------------------------------------------------------- the clerk's house ---
B = (43.4, 46.8)
y = c.storey(B, 0, 2.6, t=0.8, course=0.87, ids="k0", over=0.4, wall=dict(tough=1.2), slab=dict(tough=2))
B1 = y
y = c.storey(B, y, 2.4, t=0.7, course=0.8, ids="k1", over=0.4, wall=dict(tough=1.1), slab=dict(tough=2))
c.on(45.1, y, 4.8, 2.4, "slate", shape="tri", style="roof", tough=2, heavy=0.5)
c.on(45.9, B1, 1.0, 0.8, "wood", style="desk")

c.actor("Aunt Angharad", "royal", 31.2, F3, look="angharad", role="stand", height=1.6)
c.actor("Uncle Idris", "royal", 37.0, F3, look="idris", role="stand", height=1.65, flip=True)
c.actor("Uncle Emrys", "royal", 33.6, F[1], look="emrys", role="sweep", height=1.65)
c.actor("Aunt Dilys", "royal", 34.9, F[0], look="dilys", role="feast", height=1.65)
c.actor("Uncle Emlyn", "royal", 38.6, F[1], look="emlyn", role="stand", height=1.6)
c.actor("Cousin Ifor", "royal", 44.8, B1, look="ifor", role="read", height=1.5)
c.actor("Sir Ieuan", "knight", 41.5, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "anvil", "ammo": ["keg", "iron", "boulder"]}, {"part": "m11", "ammo": ["firepot"]}, {"part": "anvil"}]
d["cinder"] = {"hammer": {"part": "hammer", "every": 5.0, "beds": ["anvil", "m11", "m01"], "bottom": 0.0}}
for i, row in enumerate((("cellar", "hall", "store"), ("kitchen", "store", "study"))):
    for k, look in enumerate(row):
        c.room(A[k] + 0.5, F[i], A[k + 1] - 0.5, F[i] + 2.9, look, f"m{i}{k}", **({"windows": [(A[k] + A[k + 1]) / 2]} if i else {}))
c.room(A[0] + 0.42, F3, A[1] - 0.42, F3 + 2.8, "study", "m20", windows=[30.0])
c.room(A[1] + 0.42, F3, A[2] - 0.42, F3 + 2.8, "forge", "m11")
c.room(A[2] + 0.42, F3, A[3] - 0.42, F3 + 2.8, "bedroom", "m22", windows=[38.2])
c.room(B[0] + 0.4, 0, B[1] - 0.4, 2.6, "store", "k0")
c.room(B[0] + 0.35, B1, B[1] - 0.35, B1 + 2.4, "study", "k1", windows=[44.6])

if __name__ == "__main__":
    c.write()
