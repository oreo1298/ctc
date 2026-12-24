# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Icicle Gallery, second castle of Frostfang (docs/DESIGN.md §4.4).

Hook: icicles as long as lances hang over every room, and every knock shakes
some of them loose.

They hang from the beams until something is struck nearby. Then they come
down point first, one after the other, the nearest first, and they go through
planks. Cousin Linnea collects them. She has them all numbered.
"""
from castle import Castle

c = Castle("icicle-gallery", seed=42)
d = c.d
d["realm"] = "frostfang"
d["name"] = "The Icicle Gallery"
d["subtitle"] = "In which the ceiling has a point"
d["hook"] = "Icicles as long as lances hang over every room, and every knock shakes a few of them loose."
d["grievance"] = [
    "Cousin Linnea collects icicles.",
    "Nobody may cough in there. Nobody may close a door.",
    "She hung one over my chair. She said it was an honour.",
]
d["verdict"] = "The collection has been moved, all at once, to a lower shelf."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
d["winter"] = {"cold": True}
STONE = {"style": "ashlar"}


def icicle(x, y, n, beam, w=0.34):
    """n metres of ice under a beam whose underside is at height y."""
    c.poly(x, y - n / 2, [(-w / 2, n / 2), (w / 2, n / 2), (w * 0.2, -n * 0.2), (0, -n / 2), (-w * 0.2, -n * 0.2)],
           "ice", style="icicle", tag="icicle", held=[beam], tough=5, heavy=2.6, stiff=1)


# ------------------------------------------------------------- the cellar ---
L, M, R = 23.4, 27.9, 32.4
H0 = 2.7
for x, w in ((L, 1.0), (M, 0.8), (R, 1.0)):
    c.wall(x, 0, w, H0, 0.9, tough=1.4, **STONE)
F1 = H0 + 0.28
c.on((L - 0.5 + M) / 2, H0, M - L + 0.47, 0.28, "wood", style="floor", id="floor_w", tough=1.6)
c.on((M + R + 0.5) / 2, H0, R - M + 0.47, 0.28, "wood", style="floor", id="floor_e", tough=2.0)

# ------------------------------------------------------------ the gallery ---
# One long room, two storeys high, with the collection hanging in it.
HG = 5.4
for x in (L, R):
    c.wall(x, F1, 1.0, HG, 0.9, tough=1.7, heavy=1.4, **STONE)
BEAM = F1 + HG
c.on((L + R) / 2, BEAM, R - L + 1.1, 0.42, "wood", style="beam", id="beam_w", tough=8)
for x, n in ((24.5, 1.5), (25.5, 2.3), (26.6, 1.8), (27.7, 2.7), (28.7, 2.1), (29.95, 2.5), (31.7, 1.6)):
    icicle(x, BEAM, n, "beam_w")
ROOF = BEAM + 0.42
c.on((L + R) / 2, ROOF, R - L + 2.4, 2.6, "slate", shape="tri", style="roof", id="roof_w", tough=5, heavy=0.3)
# More of them along the eaves, for the public.
c.on(L - 1.42, BEAM - 0.02, 1.68, 0.28, "wood", style="beam", id="eaves", tough=3, held=["beam_w"])
for x, n in ((21.5, 1.6), (22.3, 2.2)):
    icicle(x, BEAM - 0.02, n, "eaves", w=0.3)

# ---------------------------------------------------------------- the tower ---
# Aunt Sigrun has the good ones, on a porch of their own.
T0, T1 = 36.3, 40.3
for x in (T0, T1):
    c.wall(x, 0, 0.9, 4.5, 0.9, tough=1.3, **STONE)
c.on((T0 + T1) / 2, 4.5, T1 - T0 + 1.3, 0.32, "stone", style="cornice", id="porch", tough=2.2)
F2 = 4.82
for x in (T0 - 0.1, T1 + 0.1):
    c.wall(x, F2, 0.6, 4.4, 1.1, tough=1.5, heavy=1.3, **STONE)
c.on((T0 + T1) / 2, F2 + 4.4, T1 - T0 + 1.4, 0.36, "wood", style="beam", id="beam_e", tough=7)
for x, n in ((37.2, 2.1), (39.4, 1.7)):
    icicle(x, F2 + 4.4, n, "beam_e")
c.on((T0 + T1) / 2, F2 + 4.76, T1 - T0 + 1.8, 3.4, "slate", shape="tri", style="roof", id="roof_e", tough=5, heavy=0.3)
c.on(37.4, 0, 0.9, 0.9, "wood", style="crate")
c.on(39.0, 0, 1.0, 1.1, "wood", style="barrel")

# ------------------------------------------------------------- the people ---
c.on(29.8, F1, 1.3, 0.35, "wood", style="dais", id="dais")
c.on(24.4, F1, 0.7, 1.2, "wood", style="cabinet", tag="cabinet")
c.on(27.0, F1, 0.7, 1.2, "wood", style="cabinet", tag="cabinet")
c.on(24.5, 0, 0.9, 0.9, "wood", style="crate")
c.on(30.4, 0, 1.3, 0.75, "wood", style="table", id="cards")
c.actor("Cousin Linnea", "royal", 29.8, F1 + 0.35, look="linnea", role="stand", height=1.6)
c.actor("Great-Uncle Ragnar", "royal", 26.1, 0, look="ragnar", role="stand", height=1.65)
c.actor("Aunt Sigrun", "royal", 38.3, F2, look="sigrun", role="stand", height=1.6)
c.actor("Sir Halvard", "knight", 21.7, 0, look="knight", role="guard", height=1.6)
c.room(L + 0.5, F1, R - 0.5, BEAM, "gallery", "beam_w", windows=[25.4, 28.3, 31.0])
c.room(L + 0.5, 0, M - 0.4, H0, "store", "floor_w")
c.room(M + 0.4, 0, R - 0.5, H0, "hall", "floor_e", torch=[29.2], portrait={"of": "thyra", "x": 30.9})
c.room(T0 + 0.45, 0, T1 - 0.45, 4.5, "store", "porch", windows=[38.3])
c.room(T0 + 0.2, F2, T1 - 0.2, F2 + 4.4, "gallery", "beam_e", windows=[38.3])

if __name__ == "__main__":
    c.write()
