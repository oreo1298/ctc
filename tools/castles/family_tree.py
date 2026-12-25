# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Family Tree, seventh castle and spectacle of Skyreach (docs/DESIGN.md §4.7).

Hook: everybody sits on their own branch of the family tree, the oldest
nearest the trunk, and a branch takes its descendants with it.

A limb holds for as long as what it grows from does. Twigs go at a touch and
have one cousin on them; the two great limbs by the trunk take some doing, and
have half the family on them. Frost makes oak as brittle as glass.
"""
import math

from skyreach import crag

G = 1.5
c = crag("family-tree", 77, 27.2, 49.4, G)
d = c.d
d["name"] = "The Family Tree"
d["subtitle"] = "In which the King prunes"
d["hook"] = "Everybody sits on their own branch of the family tree, the oldest nearest the trunk, and a branch takes its descendants with it."
d["grievance"] = [
    "I am on it as well, Pip. There is a branch with my name on it.",
    "It is a twig. It is on the north side, and somebody has hung washing on it.",
    "I believe some of these have died out. I am nearly sure of it.",
]
d["verdict"] = "It always comes back stronger if you cut it hard. That is what worries me."
d["supply"] = {"boulder": -1, "iron": 2, "frost": 1, "void": 1, "chain": 1}
d["par"] = {"gold": 6, "silver": 8, "bronze": 11}

# ------------------------------------------------------------------- the trunk ---
X = 38.2
for i, (y0, y1, w0, w1) in enumerate(((G - 0.3, 5.6, 3.6, 2.5), (5.6, 9.8, 2.5, 2.1), (9.8, 13.6, 2.1, 1.5))):
    h = (y1 - y0) / 2
    c.poly(X, y0 + h, [(-w1 / 2, h), (w1 / 2, h), (w0 / 2, -h), (-w0 / 2, -h)], "wood", style="trunk", id=f"trunk{i}", tag="trunk", static=True)


def limb(name, a, b, thick, thin, tough, of, tag="limb"):
    """A branch from a to b, that holds while `of` does."""
    (x0, y0), (x1, y1) = a, b
    long = math.hypot(x1 - x0, y1 - y0)
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2
    ux, uy = (x1 - x0) / long, (y1 - y0) / long
    at = lambda s, t: (ux * s - uy * t, uy * s + ux * t)
    L = long / 2
    c.poly(mx, my, [at(-L, thick / 2), at(L, thin / 2), at(L, -thin / 2), at(-L, -thick / 2)], "wood", style="limb", tag=tag, id=name,
           held=[of], tough=tough)


def perch(name, x, y, of, wide=2.3, roof="thatch", tall=2.0):
    """A floor, two posts and something to keep the rain off."""
    c.part(x, y - 0.11, wide, 0.22, "wood", style="floor", id=name, held=[of], tough=1.2)
    for s in (-1, 1):
        c.on(x + s * (wide / 2 - 0.14), y, 0.18, tall, "wood", style="pole", tough=0.9)
    c.on(x, y + tall, wide + 0.35, 0.16, "wood", style="floor", tough=0.8)
    c.on(x, y + tall + 0.16, wide + 0.6, 0.95, roof, shape="tri", style="thatch" if roof == "thatch" else "roof", tough=1.1, heavy=0.6)
    return y


# --------------------------------------------------- grandfather's side, on the left ---
limb("l", (37.2, 6.6), (32.3, 8.5), 1.25, 0.85, 3.6, "trunk1")
p_l = perch("pl", 34.7, 8.55, "l", 2.1)
limb("l1", (32.7, 8.2), (28.0, 9.4), 0.7, 0.36, 2.2, "l")
p_l1 = perch("pl1", 29.4, 9.62, "l1", 2.2)
limb("l2", (32.6, 8.6), (31.6, 13.4), 0.66, 0.4, 2.2, "l")
p_l2 = perch("pl2", 31.7, 13.62, "l2", 2.3)
# ------------------------------------------------------------- and grandmother's ---
limb("r", (39.2, 7.6), (44.4, 9.2), 1.2, 0.8, 2.8, "trunk1")
p_r = perch("pr", 41.8, 9.3, "r", 2.1)
limb("r1", (44.0, 9.0), (48.8, 9.9), 0.7, 0.36, 2.0, "r")
p_r1 = perch("pr1", 47.4, 10.12, "r1", 2.2)
limb("r2", (44.0, 9.2), (45.2, 14.2), 0.62, 0.38, 2.0, "r")
p_r2 = perch("pr2", 45.0, 14.42, "r2", 2.3)
# ------------------------------------------------------------- the main line, on top ---
limb("t", (38.2, 13.2), (38.0, 16.4), 1.3, 0.95, 2.8, "trunk2")
limb("t1", (37.9, 15.9), (34.6, 17.6), 0.6, 0.34, 1.8, "t")
p_t1 = perch("pt1", 35.3, 17.72, "t1", 2.2)
limb("t2", (38.2, 15.9), (41.6, 17.3), 0.6, 0.34, 1.8, "t")
p_t2 = perch("pt2", 40.8, 17.42, "t2", 2.2)
# Nobody lives on these. One of them is the King's.
for name, a, b, of in (("w0", (36.9, 11.4), (34.0, 12.6), "trunk2"), ("w1", (39.0, 11.2), (41.6, 12.7), "trunk2"), ("w2", (38.0, 16.2), (38.6, 19.6), "t"),
                       ("w3", (29.6, 9.2), (27.0, 8.0), "l1"), ("w4", (47.6, 9.7), (50.2, 8.9), "r1")):
    limb(name, a, b, 0.4, 0.18, 0.9, of, "twig")
# ------------------------------------------------------------------- at the foot ---
c.on(33.2, G, 2.0, 0.8, "wood", style="table")
for x in (31.7, 34.7):
    c.on(x, G, 0.8, 0.5, "wood", style="stool")
for x, y in ((43.6, 0), (44.6, 0), (44.1, 0.9)):
    c.on(x, G + y, 0.95, 0.9, "wood", style="crate")

c.actor("Great-Uncle Leberecht", "royal", 34.7, p_l, look="leberecht", role="stand", height=1.55)
c.actor("Cousin Adelbert", "royal", 29.4, p_l1, look="adelbert", role="read", height=1.6)
c.actor("Uncle Eberhard", "royal", 31.7, p_l2, look="eberhard", role="stand", height=1.6)
c.actor("Aunt Irmgard", "royal", 41.8, p_r, look="irmgard", role="stand", height=1.6)
c.actor("Cousin Balduin", "royal", 47.4, p_r1, look="balduin", role="stand", height=1.6, flip=True)
c.actor("Aunt Kunigunde", "royal", 45.0, p_r2, look="kunigunde", role="stand", height=1.6)
c.actor("Cousin Roswitha", "royal", 35.3, p_t1, look="roswitha", role="spy", height=1.6)
c.actor("Uncle Ruprecht", "royal", 40.8, p_t2, look="ruprecht", role="proud", height=1.8)
c.actor("Sir Gottfried", "knight", 29.4, G, look="knight", role="guard", height=1.6)
d["heights"] = {"pruning": True}
d["tells"] = [{"part": "l", "ammo": ["iron", "frost", "boulder"]}, {"part": "l", "ammo": ["iron", "frost"]}, {"part": "r", "ammo": ["iron", "boulder"]},
              {"part": "t", "ammo": ["boulder", "iron"]}]

if __name__ == "__main__":
    c.write()
