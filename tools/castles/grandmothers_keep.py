# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Grandmother's Keep, last castle of Frostfang (docs/DESIGN.md §4.4).

Hook: Grandmother has a trebuchet too, and after every shot of yours she
takes hers.

She ranges in like anybody else: long, short, a little long, and then on the
engine. A hit buries the crew in snow, and digging takes time. It stops when
her engine is down or she is. The engine's counterweight hangs on one chain
above her own dining table.
"""
from castle import Castle

c = Castle("grandmothers-keep", seed=48)
d = c.d
d["realm"] = "frostfang"
d["name"] = "Grandmother's Keep"
d["subtitle"] = "In which the King is answered"
d["hook"] = "Grandmother has a trebuchet too, and after every shot of yours she takes hers."
d["grievance"] = [
    "Grandmother taught me everything I know about siege engines.",
    "She has kept one. She says it is for the garden.",
    "She has never missed twice.",
]
d["verdict"] = "Grandmother has been beaten. She says he let go too late, and that he gets it from his father."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "chain": 1, "keg": 1, "firepot": 1, "void": 1}
d["par"] = {"gold": 4, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}

# ------------------------------------------------------------ the gatehouse ---
A0, A1 = 22.4, 26.6
for x in (A0, A1):
    c.wall(x, 0, 0.9, 3.0, 1.0, tough=1.6, heavy=1.2, **STONE)
c.on((A0 + A1) / 2, 3.0, A1 - A0 + 1.1, 0.34, "stone", style="cornice", id="gate_1", tough=2.2)
for x in (A0, A1):
    c.wall(x, 3.34, 0.8, 2.8, 0.93, tough=1.15, heavy=1.2, **STONE)
c.on((A0 + A1) / 2, 6.14, A1 - A0 + 1.3, 0.34, "stone", style="cornice", id="gate_2", tough=2)
c.merlons(A0 - 0.55, A1 + 0.55, 6.48, w=0.55, h=0.75, gap=0.5)
c.on(25.4, 0, 1.0, 1.0, "wood", style="barrel")
c.on(25.4, 3.34, 1.1, 0.95, "wood", style="desk")

# --------------------------------------------------- the hall and her engine ---
B0, B1 = 28.6, 36.6
HALL = 4.5
for x in (B0, B1):
    c.wall(x, 0, 1.0, HALL, 0.9, tough=1.9, heavy=1.3, **STONE)
c.on(31.0, 0, 0.6, HALL, "stone", style="pillar", id="pillar", tag="pillar", tough=2.6, heavy=1.2)
c.on((B0 + 31.0) / 2 - 0.25, HALL, 2.9, 0.4, "stone", style="cornice", id="deck_w", tough=2.6)
c.on((31.0 + B1) / 2 + 0.25, HALL, 6.1, 0.4, "wood", style="floor", id="deck_e", tough=2.4)
DECK = HALL + 0.4
# Two trestles, an axle, and a great deal of iron on one chain.
c.on(31.6, DECK, 2.5, 3.9, "wood", style="her_engine", tag="her_engine", id="frame", tough=2.4, heavy=1.4)
c.on(33.3, DECK + 3.9, 6.4, 0.42, "wood", style="her_beam", tag="her_engine", id="beam", tough=3, heavy=1.2)
c.on(36.0, DECK, 0.5, 3.9, "wood", style="post", id="prop", tough=2.4)
c.part(34.1, DECK + 2.35, 1.5, 1.3, "iron", style="counterweight", tag="counterweight", id="weight", stiff=2, heavy=0.55, tough=3)
c.link("rope", "weight", (34.1, DECK + 3.9), (34.1, DECK + 3.0), a="beam", chain=True, tough=1.8)
c.on(33.8, 0, 2.6, 0.8, "wood", style="table", id="table", tough=1.4)

# ------------------------------------------------------------ the great tower ---
C0, C1 = 39.0, 43.6
y = 0.0
for i, (h, tough) in enumerate(((3.1, 1.9), (2.9, 1.5), (2.9, 1.2))):
    for x in (C0, C1):
        c.wall(x, y, 0.95 - 0.08 * i, h, h / 3, tough=tough, heavy=1.25, **STONE)
    c.on((C0 + C1) / 2, y + h, C1 - C0 + 1.2, 0.34, "stone", style="cornice", id=f"keep_{i}", tough=2.4)
    y += h + 0.34
K1, K2, K3 = 3.44, 6.68, 9.92
for x in (C0 + 0.1, C1 - 0.1):
    c.wall(x, K3, 0.6, 2.7, 0.9, tough=1.4, heavy=1.1, **STONE)
c.on((C0 + C1) / 2, K3 + 2.7, C1 - C0 + 1.0, 0.3, "wood", style="floor", id="keep_top", tough=2.6)
c.on((C0 + C1) / 2, K3 + 3.0, C1 - C0 + 1.6, 3.0, "slate", shape="tri", style="roof", id="spire", tough=3, heavy=0.4)
c.on(42.3, 0, 1.2, 1.2, "wood", style="crate")
c.on(40.2, K1, 1.0, 1.7, "wood", style="shelves")
c.on(42.2, K2, 1.6, 0.75, "wood", style="bed")

c.actor("Grandmother Thyra", "royal", 41.0, K3, look="thyra", role="stand", height=1.6)
c.actor("Uncle Frode", "royal", 35.6, 0, look="frode", role="stand", height=1.65)
c.actor("Aunt Sigrun", "royal", 32.0, 0, look="sigrun", role="stand", height=1.6)
c.actor("Aunt Solveig", "royal", 40.6, K2, look="solveig", role="stand", height=1.6)
c.actor("Cousin Linnea", "royal", 24.0, 3.34, look="linnea", role="stand", height=1.6)
c.actor("Sir Halvard", "knight", 20.9, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "frame"}, {"part": "beam"}, {"link": 0, "ammo": ["chain", "iron"]}]
d["winter"] = {"reply": {"frame": "frame", "by": "Grandmother Thyra", "from": [30.6, DECK + 6.2], "after": 150,
                         "aim": [13.0, -7.0, 0.6], "radius": 0.75}}
c.room(A0 + 0.45, 0, A1 - 0.45, 3.0, "store", "gate_1")
c.room(A0 + 0.4, 3.34, A1 - 0.4, 6.14, "study", "gate_2", windows=[24.0])
c.room(B0 + 0.5, 0, 30.7, HALL, "hall", "deck_w")
c.room(31.3, 0, B1 - 0.5, HALL, "hall", "deck_e", torch=[32.6, 35.4],
       portrait={"of": "thyra", "x": 34.0, "tall": 1.7})
c.room(C0 + 0.48, 0, C1 - 0.48, 3.1, "store", "keep_0")
c.room(C0 + 0.44, K1, C1 - 0.44, K1 + 2.9, "study", "keep_1", windows=[41.3])
c.room(C0 + 0.4, K2, C1 - 0.4, K2 + 2.9, "bedroom", "keep_2", windows=[41.0],
       portrait={"of": "king_smug", "x": 42.45, "tall": 0.6})
c.room(C0 + 0.4, K3, C1 - 0.4, K3 + 2.7, "hall", "keep_top", windows=[41.3])

if __name__ == "__main__":
    c.write()
