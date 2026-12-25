# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Nest, fifth castle of Skyreach (docs/DESIGN.md §4.7).

Hook: something very large is sitting on the roof, catches whatever flies too
high, and adds it to the nest.

The front of the house is a yard and a half of stone, so the way in is over the
top, and over the top there is a beak. She has room for about three and a half
tonnes. The beam underneath her was put in for snow.
"""
from skyreach import crag

G = 1.5
c = crag("the-nest", 75, 26.8, 48.4, G)
d = c.d
d["name"] = "The Nest"
d["subtitle"] = "In which something is sat upon"
d["hook"] = "Something very large is sitting on the roof, catches whatever flies too high, and adds it to the nest."
d["grievance"] = [
    "Cousin Roswitha says it followed her home.",
    "It is the size of a barn, Pip. It is sitting on what used to be a barn.",
    "She would like us to keep our voices down.",
]
d["verdict"] = "She has gone to find somewhere quieter. The bird, I mean."
d["supply"] = {"boulder": -1, "iron": 3, "keg": 1, "scatter": 1}
d["par"] = {"gold": 5, "silver": 7, "bronze": 10}
S = {"style": "ashlar"}
XS = (30.6, 35.0, 39.6, 44.0)

# ------------------------------------------------------------------ the house ---
F, y = [G], G
for i, (h, t) in enumerate(((2.9, (1.9, 0.9, 0.9, 1.3)), (2.8, (1.75, 0.8, 0.8, 1.2)), (2.7, (1.6, 0.75, 0.75, 1.1)))):
    for x, w in zip(XS, t):
        c.wall(x, y, w, h, h / 3, tough=2.0 if w > 1 else 1.4, heavy=1.3, **S)
    y += h
    for k in range(3):
        a = XS[k] - (t[0] / 2 + 0.25 if k == 0 else 0)
        b = XS[k + 1] + (t[3] / 2 + 0.25 if k == 2 else 0)
        c.on((a + b) / 2, y, b - a - 0.01, 0.36, "wood", style="floor", id=f"n{i}{k}", tough=(1.0, 1.0, 4.0)[i] if k == 1 else 2.6)
    y += 0.36
    F.append(y)
TOP = F[3]
for k in (0, 2):
    x = XS[0] + 1.0 if k == 0 else XS[3] - 1.0
    c.on(x, TOP, 4.2, 2.0, "slate", shape="tri", style="roof", tough=1.9, heavy=0.7)
# ------------------------------------------------------------------- the nest ---
N = (XS[1] + XS[2]) / 2
c.on(N, TOP, 3.5, 0.75, "wood", style="nest", id="nest", tag="nest", tough=2.4, heavy=0.4)
for s in (-1, 1):
    c.on(N + s * 1.45, TOP + 0.75, 0.55, 0.5, "wood", style="nest_rim", tough=1.6, heavy=0.4)
d["heights"] = {"roost": {"at": [N, TOP + 1.7], "reach": 7.0, "above": TOP + 1.2, "nest": "nest", "beams": ["n21"], "bears": 3500}}

# ------------------------------------------------------------------- what else ---
c.on(33.2, F[0], 1.0, 1.0, "wood", style="barrel")
c.on(42.0, F[0], 1.0, 1.0, "wood", style="crate")
c.on(38.3, F[0], 1.6, 0.8, "wood", style="table")
c.on(33.6, F[1], 1.0, 1.5, "wood", style="shelves")
c.on(38.6, F[1], 0.9, 1.5, "wood", style="shelves")
c.on(42.2, F[2], 1.6, 0.7, "wood", style="bed")
c.on(38.6, F[2], 0.9, 0.85, "wood", style="desk")

c.actor("Cousin Roswitha", "royal", 37.0, F[2], look="roswitha", role="spy", height=1.6)
c.actor("Uncle Ruprecht", "royal", 36.6, F[1], look="ruprecht", role="proud", height=1.8)
c.actor("Cousin Adelbert", "royal", 36.4, F[0], look="adelbert", role="stand", height=1.6)
c.actor("Aunt Walburga", "royal", 32.9, F[2], look="walburga", role="stand", height=1.6)
c.actor("Uncle Eberhard", "royal", 41.6, F[1], look="eberhard", role="read", height=1.6)
c.actor("Sir Gottfried", "knight", 28.4, G, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "nest", "ammo": ["iron", "boulder"]}, {"part": "nest", "ammo": ["iron", "boulder"]}, {"part": "nest", "ammo": ["keg"]}]
for i, row in enumerate((("store", "hall", "store"), ("study", "study", "study"), ("bedroom", "study", "bedroom"))):
    for k, look in enumerate(row):
        a = XS[k] + (0.95 if k == 0 else 0.45)
        b = XS[k + 1] - (0.65 if k == 2 else 0.45)
        c.room(a, F[i], b, F[i] + 2.7, look, f"n{i}{k}", **({"windows": [(a + b) / 2]} if i else {}))

if __name__ == "__main__":
    c.write()
