# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Bad Air, fourth castle of Mirefen (docs/DESIGN.md §4.5).

Hook: The bog breathes into the cellars, a little more after every shot, and
is waiting for somebody to bring a light.

The walls are thick and the cellars are full. The first firepot is a cough;
the same firepot three shots later is the end of the house. The family keeps
its one lamp on a pole in the yard, as far from the cellar steps as the rope
would reach, which was not far.
"""
from castle import Castle

c = Castle("bad-air", seed=54)
d = c.d
d["realm"] = "mirefen"
d["name"] = "Bad Air"
d["subtitle"] = "In which nobody is to light anything"
d["hook"] = "The bog breathes into the cellars, a little more after every shot, and is waiting for somebody to bring a light."
d["grievance"] = [
    "The house stands on a bog, and the bog has indigestion.",
    "They have not had a candle lit since Michaelmas, nor a hot dinner.",
    "I am bringing both.",
]
d["verdict"] = "It is much fresher in there now. One can see right through."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 2, "keg": 1, "iron": 1}
d["par"] = {"gold": 4, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}

# ------------------------------------------------ the lamp, on its pole, in the yard ---
for x in (22.7, 24.7):
    c.on(x, 0, 0.4, 5.2, "wood", style="post", id=f"pole_{round(x)}", tough=1.8, heavy=1.6)
c.on(24.5, 5.2, 4.2, 0.3, "wood", style="beam", id="arm", tough=2, heavy=1.2)
c.part(26.0, 3.9, 0.5, 0.7, "glass", style="lantern", tag="lantern", id="lamp", stiff=2, heavy=0.15)
c.link("rope", "lamp", (26.0, 5.2), (26.0, 4.25), a="arm", tough=1)

# ------------------------------------------------------------- the old house ---
A = (28.0, 32.2, 36.4)
y = c.storey(A, 0, 2.2, t=1.05, course=1.1, ids=["vault_0", "vault_1"], over=0.25, thick=0.36,
             wall=dict(tough=2.0, heavy=1.3, style="ashlar"), slab=dict(tough=3))
A1 = y
y = c.storey(A, y, 2.8, t=0.86, course=0.94, ids=["a0", "a1"], over=0.35, wall=dict(tough=2.0, heavy=1.2, **BRICK), slab=dict(tough=2.4))
A2 = y
y = c.storey(A, y, 2.6, t=0.76, course=0.87, ids=["b0", "b1"], over=0.35, wall=dict(tough=1.7, heavy=1.1, **BRICK), slab=dict(tough=2.4))
for a, b in ((A[0], A[1]), (A[1], A[2])):
    c.on((a + b) / 2, y, 4.0, 2.7, "slate", shape="tri", style="roof", tough=2.4, heavy=0.5)
c.on(33.6, 0, 1.0, 1.0, "wood", style="barrel")
c.on(35.0, 0, 1.0, 1.0, "wood", style="barrel")
c.on(29.4, 0, 1.0, 0.95, "wood", style="crate")
c.on(34.9, A1, 1.8, 0.8, "wood", style="table", id="table", tough=1.4)
c.on(29.5, A2, 1.6, 0.7, "wood", style="bed")
c.on(35.3, A2, 0.9, 1.6, "wood", style="shelves")

# -------------------------------------------- the new house, over the other cellar ---
B = (39.6, 44.0)
y = c.storey(B, 0, 2.2, t=1.05, course=1.1, ids="vault_2", over=0.25, thick=0.36,
             wall=dict(tough=2.0, heavy=1.3, style="ashlar"), slab=dict(tough=3))
B1 = y
y = c.storey(B, y, 2.7, t=0.86, course=0.9, ids="c0", over=0.35, wall=dict(tough=2.0, heavy=1.2, **BRICK), slab=dict(tough=2.4))
B2 = y
y = c.storey(B, y, 2.6, t=0.78, course=0.87, ids="c1", over=0.35, wall=dict(tough=1.7, heavy=1.1, **BRICK), slab=dict(tough=2.4))
B3 = y
y = c.storey(B, y, 2.4, t=0.7, course=0.8, ids="c2", over=0.35, wall=dict(tough=1.5, **BRICK), slab=dict(tough=2.4))
c.on(41.8, y, 5.4, 2.9, "slate", shape="tri", style="roof", tough=2.4, heavy=0.5)
c.on(42.9, B1, 1.0, 0.8, "wood", style="desk")
c.on(40.7, B2, 0.9, 1.5, "wood", style="shelves")
c.on(41.0, 0, 1.0, 0.95, "wood", style="crate")

c.actor("Uncle Huib", "royal", 31.0, A1, look="huib", role="stand", height=1.6)
c.actor("Aunt Griet", "royal", 33.6, A1, look="griet", role="feast", height=1.6)
c.actor("Cousin Pieter", "royal", 31.0, A2, look="pieter", role="read", height=1.6)
c.actor("Cousin Lotte", "royal", 41.6, B1, look="lotte", role="stand", height=1.55)
c.actor("Uncle Cornelis", "royal", 42.4, B3, look="cornelis", role="stand", height=1.7)
c.actor("Sir Diederik", "knight", 38.0, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "vault_0", "ammo": ["firepot"]}, {"part": "vault_0", "ammo": ["firepot", "keg"]}, {"link": 0}]
d["marsh"] = {"gas": [
    {"at": [31.0, 1.0], "first": 0.9, "grow": 0.75, "most": 3.9},
    {"at": [41.8, 1.0], "first": 0.6, "grow": 0.65, "most": 3.5},
]}
c.room(A[0] + 0.55, 0, A[1] - 0.55, 2.2, "cellar", "vault_0")
c.room(A[1] + 0.55, 0, A[2] - 0.55, 2.2, "cellar", "vault_1")
c.room(B[0] + 0.55, 0, B[1] - 0.55, 2.2, "cellar", "vault_2")
c.room(A[0] + 0.45, A1, A[1] - 0.45, A1 + 2.8, "study", "a0", windows=[30.1])
c.room(A[1] + 0.45, A1, A[2] - 0.45, A1 + 2.8, "hall", "a1", windows=[33.6])
c.room(A[0] + 0.4, A2, A[1] - 0.4, A2 + 2.6, "bedroom", "b0", windows=[30.6])
c.room(A[1] + 0.4, A2, A[2] - 0.4, A2 + 2.6, "store", "b1")
c.room(B[0] + 0.45, B1, B[1] - 0.45, B1 + 2.7, "study", "c0", windows=[41.6])
c.room(B[0] + 0.4, B2, B[1] - 0.4, B2 + 2.6, "store", "c1", windows=[42.6])
c.room(B[0] + 0.35, B3, B[1] - 0.35, B3 + 2.4, "bedroom", "c2", windows=[41.4])

if __name__ == "__main__":
    c.write()
