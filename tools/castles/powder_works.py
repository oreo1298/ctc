# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Powder Works, seventh castle and spectacle of Cinderreach
(docs/DESIGN.md §4.6).

Hook: Every shed has thick walls and a thin roof, so that it blows up
politely, and one of them was built the wrong way round.

Real powder mills were built like that. Two of these go off straight up and
bother nobody but the cousin inside. The third has a roof a yard thick and a
wall of planks, and the wall faces the house. The way in is from behind,
between the shed and the front door, where they have parked the wagon.
"""
from castle import Castle

c = Castle("powder-works", seed=67)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Powder Works"
d["subtitle"] = "In which felt slippers are worn"
d["hook"] = "Every shed has thick walls and a thin roof, so that it blows up politely, and one of them was built the wrong way round."
d["grievance"] = [
    "Cousin Myfanwy makes my powder. She has not got eyebrows, so one cannot tell what she thinks.",
    "I asked for a tour. She said to take my boots off and not to rustle.",
    "A king does not take off his boots.",
]
d["verdict"] = "They will have heard that at home. They will have SEEN it at home."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 2, "iron": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}
THICK = dict(tag="thick", style="blast_wall", tough=5, heavy=1.8)


def casks(x, n, charge=None, **kw):
    for i in range(n):
        c.on(x + (i % 2) * 0.92, 0.3 + 0.86 * (i // 2), 0.84, 0.84, "powder", style="keg", **({"charge": charge} if charge else {}), **kw)


# ------------------------------------------------------- two sheds, built as they should be ---
for k, x in enumerate((22.6, 28.6)):
    c.on(x, 0, 4.0, 0.3, "stone", style="plinth", static=True, id=f"base_{k}")
    for sx in (-1.55, 1.55):
        c.wall(x + sx, 0.3, 0.95, 2.7, 1.35, **THICK)
    c.on(x, 3.0, 4.3, 0.22, "wood", style="planks", id=f"lid_{k}", tough=0.8)
    c.on(x, 3.22, 4.4, 1.5, "slate", shape="tri", style="roof", tough=0.7, heavy=0.4)
    casks(x - 0.55, 3)

# ----------------------------------------------------------- and one that was not ---
S = 34.6
BIG = {"radius": 8.6, "impulse": 9500, "damage": 215, "show": 1.9}
c.on(S, 0, 4.0, 0.3, "stone", style="plinth", static=True, id="base_2")
c.wall(S - 1.55, 0.3, 0.95, 2.7, 1.35, **THICK)
for i in range(2):
    c.on(S + 1.75, 0.3 + 1.35 * i, 0.22, 1.34, "wood", style="planks", tag="wrong_way", id=f"thin_{i}", tough=0.8)
c.on(S, 3.0, 4.4, 0.9, "stone", id="thick_lid", **THICK)
c.on(S - 0.5, 0.3, 0.95, 0.95, "powder", style="keg", charge=BIG, id="big_0")
c.on(S + 0.6, 0.3, 0.95, 0.95, "powder", style="keg", charge=BIG, id="big_1")
c.on(S + 0.1, 1.25, 0.95, 0.95, "powder", style="keg", charge=BIG, id="big_2")
# The wagon, where the wagon should not be.
c.on(38.0, 0, 1.7, 0.55, "wood", style="cart", id="wagon", tough=0.8)
c.on(37.6, 0.55, 0.8, 0.8, "powder", style="keg", id="load_0")
c.on(38.45, 0.55, 0.8, 0.8, "powder", style="keg", id="load_1")

# --------------------------------------------------------------- the house ---
A = (40.6, 44.4, 48.2)
F, y = [], 0
for i, (h, t) in enumerate(((2.9, 1.0), (2.8, 0.9), (2.7, 0.82), (2.5, 0.74))):
    F.append(y)
    y = c.storey(A, y, h, t=t, course=h / 3, ids=[f"h{i}{k}" for k in range(2)], over=0.3, thick=0.34,
                 wall=dict(tough=1.9 - 0.2 * i, heavy=1.2, **BRICK), slab=dict(tough=2.4))
for k in range(2):
    c.on((A[k] + A[k + 1]) / 2, y, 3.7, 2.4, "slate", shape="tri", style="roof", tough=2, heavy=0.5)
c.on(43.3, F[0], 1.0, 1.0, "wood", style="crate")
c.on(46.6, F[0], 1.7, 0.8, "wood", style="table")
c.on(42.0, F[1], 0.9, 1.5, "wood", style="shelves")
c.on(47.0, F[2], 1.6, 0.7, "wood", style="bed")
c.on(41.9, F[3], 1.0, 0.8, "wood", style="desk")

c.actor("Cousin Myfanwy", "royal", 23.2, 0.3 + 0.84, look="myfanwy", role="stand", height=1.6)
c.actor("Cousin Ifor", "royal", 29.2, 0.3 + 0.84, look="ifor", role="sweep", height=1.5)
c.actor("Uncle Idris", "royal", 43.2, F[1], look="idris", role="feast", height=1.65)
c.actor("Aunt Dilys", "royal", 46.0, F[1], look="dilys", role="polish", height=1.65)
c.actor("Uncle Emlyn", "royal", 42.6, F[2], look="emlyn", role="stand", height=1.6)
c.actor("Aunt Blodwen", "royal", 45.6, F[0], look="blodwen", role="feast", height=1.55)
c.actor("Uncle Emrys", "royal", 43.2, F[3], look="emrys", role="read", height=1.65)
c.actor("Sir Ieuan", "knight", 25.7, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "load_0", "ammo": ["firepot", "keg", "boulder"]}, {"part": "load_1"}, {"part": "thin_1", "ammo": ["firepot", "iron"]}]
d["cinder"] = {"sheds": True}
for k, x in enumerate((22.6, 28.6, S)):
    c.room(x - 1.05, 0.3, x + (1.05 if k < 2 else 1.6), 3.0, "magazine", f"lid_{k}" if k < 2 else "thick_lid")
for i, row in enumerate((("cellar", "kitchen"), ("hall", "study"), ("store", "bedroom"), ("study", "store"))):
    for k, look in enumerate(row):
        c.room(A[k] + 0.5, F[i], A[k + 1] - 0.5, F[i] + (2.9, 2.8, 2.7, 2.5)[i], look, f"h{i}{k}",
               **({"windows": [(A[k] + A[k + 1]) / 2 + (0.4 if k else -0.3)]} if i else {}))

if __name__ == "__main__":
    c.write()
