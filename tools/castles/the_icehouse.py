# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Icehouse, first castle of Frostfang (docs/DESIGN.md §4.4).

Hook: everything in it is built of ice.

A stone only pushes the blocks about. Fire goes straight through: whatever a
pot splashes melts, and so does whatever stands next to burning firewood,
which this family keeps indoors, unlit, to look at.
"""
from castle import Castle

c = Castle("the-icehouse", seed=41)
d = c.d
d["realm"] = "frostfang"
d["name"] = "The Icehouse"
d["subtitle"] = "In which nobody is to light the fire"
d["hook"] = "It is built of ice from the floor to the flagpole: a stone hardly scratches it, and anything warm goes straight through."
d["grievance"] = [
    "My grandmother's side. They do not care for company.",
    "Uncle Frode built this himself, with a saw.",
    "He says it keeps. So does fish.",
]
d["verdict"] = "The house has been drained. The family is asked to mop."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 4, "iron": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
d["tells"] = [{"part": "logs_west_1", "ammo": ["firepot"]}, {"part": "logs_east_1", "ammo": ["firepot"]}]
d["winter"] = {"cold": True}
ICE = {"style": "ice_block", "heavy": 2.0}


def ice(x, y, w, h, **kw):
    return c.on(x, y, w, h, "glacier", **{**ICE, **kw})


# --------------------------------------------------------------- the house ---
# Three rooms on the ground, two on those, and the throne room on top.
A, B, C, D = 24.2, 28.6, 33.2, 37.6
H1 = 2.9
for x in (A, B, C, D):
    c.wall(x, 0, 0.9, H1, 1.45, "glacier", **ICE)
for x0, x1, n in ((A, B, "a"), (B, C, "b"), (C, D, "c")):
    left = x0 - (0.55 if x0 == A else 0)
    right = x1 + (0.55 if x1 == D else 0)
    c.on((left + right) / 2, H1, right - left - 0.03, 0.42, "glacier", style="ice_slab", id=f"slab_{n}", heavy=1.4, tough=1.3)
F2 = H1 + 0.42
H2 = 2.7
for x in (B - 0.1, C, D - 0.1):
    c.wall(x, F2, 0.8, H2, 1.35, "glacier", **ICE)
for x0, x1, n in ((B - 0.6, C, "d"), (C, D + 0.4, "e")):
    c.on((x0 + x1) / 2, F2 + H2, x1 - x0 - 0.03, 0.4, "glacier", style="ice_slab", id=f"slab_{n}", heavy=1.4, tough=1.3)
F3 = F2 + H2 + 0.4
for x in (C + 0.45, D - 0.15):
    c.wall(x, F3, 0.7, 2.6, 1.3, "glacier", **ICE)
c.on((C + D) / 2 + 0.15, F3 + 2.6, D - C + 0.9, 0.36, "glacier", style="ice_slab", id="slab_f", heavy=1.3)
TOP = F3 + 2.96
c.merlons(C + 0.0, D + 0.35, TOP, w=0.55, h=0.7, gap=0.45, mat="glacier", heavy=1.4)
# A watch tower, cut from the same pond.
for x in (19.6, 21.8):
    c.wall(x, 0, 0.6, 3.0, 1.0, "glacier", **ICE)
c.on(20.7, 3.0, 3.2, 0.36, "glacier", style="ice_slab", id="slab_t", heavy=1.3)
for x in (19.42, 21.98):
    c.on(x, 3.36, 0.5, 0.7, "glacier", style="merlon", heavy=1.4)
# An onion of snow on the short end, and battlements in between.
c.merlons(A - 0.45, B - 0.75, F2, w=0.5, h=0.65, gap=0.4, mat="glacier", heavy=1.4)
c.on(B + 1.7, F3, 2.6, 0.5, "packed", style="snow_step", id="dome_base")
c.part(B + 1.7, F3 + 0.5 + 0.86, shape="circle", radius=0.86, mat="packed", style="snow_dome", tag="dome", stiff=1)

# ---------------------------------------------------------- what is in it ---
# The firewood is dry. It has been dry for thirty years.
# One stack leans on each of the walls that matter.
for name, x, high in (("west", 27.68, 4), ("east", 32.3, 4)):
    for i in range(high):
        c.on(x, i * 0.6, 0.8, 0.59, "wood", style="firewood", tag="firewood", tough=2.4, id=f"logs_{name}_{i}")
c.on(30.0, 0, 0.8, 1.6, "iron", style="stove", tag="stove", heavy=0.5)
c.room(19.9, 0, 21.5, 3.0, "ice", "slab_t")
c.on(34.8, 0, 1.0, 0.8, "glacier", style="ice_block", heavy=1.0)
c.on(35.9, 0, 1.1, 1.0, "wood", style="crate", tag="fish")
c.on(29.9, F2, 1.5, 0.75, "wood", style="table", id="cards")
c.on(36.3, F2, 1.2, 0.6, "glacier", style="ice_block", heavy=1.0)
c.on(36.3, F3, 1.1, 0.5, "glacier", style="ice_slab", id="step")

c.actor("Uncle Frode", "royal", 36.3, F3 + 0.5, look="frode", role="stand", height=1.65)
c.actor("Aunt Sigrun", "royal", 31.6, F2, look="sigrun", role="stand", height=1.6)
c.actor("Cousin Arvid", "royal", 26.3, 0, look="arvid", role="stand", height=1.6)
c.actor("Sir Halvard", "knight", 20.7, 3.36, look="knight", role="guard", height=1.6)
for box, look, on, kw in (
    ((A + 0.45, 0, B - 0.45, H1), "ice", "slab_a", {"windows": [25.6]}),
    ((B + 0.45, 0, C - 0.45, H1), "ice", "slab_b", {"portrait": {"of": "thyra", "x": 31.0}}),
    ((C + 0.45, 0, D - 0.45, H1), "ice", "slab_c", {"windows": [35.4]}),
    ((B + 0.3, F2, C - 0.4, F2 + H2), "ice", "slab_d", {"windows": [30.8]}),
    ((C + 0.4, F2, D - 0.5, F2 + H2), "ice", "slab_e", {"windows": [35.2]}),
    ((C + 0.8, F3, D - 0.5, F3 + 2.6), "ice", "slab_f", {"windows": [35.0]}),
):
    c.room(*box, look, on, **kw)

if __name__ == "__main__":
    c.write()
