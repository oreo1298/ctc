# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Home, last castle of Skyreach and of the campaign (docs/DESIGN.md §4.7).

Hook: everybody whose castle you knocked down has moved into yours, and Mother
will not have anybody lying about.

After every shot whoever has been down longest gets up again and goes back to
his place, if there is a floor there. Nothing can be done about her. Something
can be done about the floors.
"""
from skyreach import crag

G = 1.5
c = crag("home", 78, 26.4, 50.6, G)
d = c.d
d["name"] = "Home"
d["subtitle"] = "In which the King comes home"
d["hook"] = "Everybody whose castle you knocked down has moved into yours, and Mother will not have anybody lying about."
d["grievance"] = [
    "That is my house, Pip.",
    "They are all in it. ALL of them. They say they had nowhere else to go.",
    "And who, I should like to know, is responsible for THAT?",
]
d["verdict"] = "There. I have won. Where do we sit?"
d["supply"] = {"boulder": -1, "iron": 2, "keg": 1, "chain": 1, "firepot": 1, "frost": 1, "void": 1, "scatter": 1}
d["par"] = {"gold": 7, "silver": 9, "bronze": 13}
S = {"style": "ashlar"}

# ---------------------------------------------------------- the tower on the left ---
L, y = [G], G
for i, (h, t) in enumerate(((2.9, 0.95), (2.7, 0.85), (2.6, 0.78))):
    y = c.storey((28.6, 32.2), y, h, t=t, course=h / 3, ids=f"l{i}", over=0.3, thick=0.32, wall=dict(tough=1.4, heavy=1.1, **S), slab=dict(tough=1.7))
    L.append(y)
c.merlons(27.9, 32.9, L[3], w=0.55, h=0.75, gap=0.62)
# ------------------------------------------------------------------ the great hall ---
XS = (34.0, 36.9, 39.8, 42.7)
for x in XS:
    c.wall(x, G, 0.95, 2.95, 0.98, tough=1.6, heavy=1.2, **S)
H1 = G + 2.95 + 0.34
for k in range(3):
    a = XS[k] - (0.7 if k == 0 else 0)
    b = XS[k + 1] + (0.7 if k == 2 else 0)
    c.on((a + b) / 2, G + 2.95, b - a - 0.01, 0.34, "wood", style="floor", id=f"h{k}", tough=1.8)
for x in (XS[0], XS[3]):
    c.wall(x, H1, 0.85, 3.3, 1.1, tough=1.4, heavy=1.1, **S)
for x in XS[1:3]:
    c.wall(x, H1, 0.42, 3.3, 1.65, "wood", style="post", tough=1.6)
c.on((XS[0] + XS[3]) / 2, H1 + 3.3, XS[3] - XS[0] + 1.6, 0.36, "wood", style="floor", id="hr", tough=2.2)
c.on((XS[0] + XS[3]) / 2, H1 + 3.66, XS[3] - XS[0] + 2.2, 3.6, "slate", shape="tri", style="roof", tough=2, heavy=0.45)
# --------------------------------------------------------- the tower on the right ---
R, y = [G], G
for i, (h, t) in enumerate(((2.9, 1.0), (2.8, 0.92), (2.7, 0.84), (2.6, 0.76))):
    y = c.storey((44.9, 48.5), y, h, t=t, course=h / 3, ids=f"r{i}", over=0.3, thick=0.32, wall=dict(tough=1.4, heavy=1.1, **S), slab=dict(tough=1.7))
    R.append(y)
c.roof(46.7, R[4], 5.2, 3.9, tough=1.6, heavy=0.5)

# ---------------------------------------------------------- everything he left here ---
c.on(38.35, H1, 1.2, 1.7, "wood", style="throne_old", tag="throne", tough=1.6)
c.on(35.0, H1, 0.8, 0.85, "wood", style="table")
c.on(41.6, H1, 0.8, 0.85, "wood", style="table")
c.on(35.5, G, 1.0, 1.0, "wood", style="barrel")
c.on(38.3, G, 1.7, 0.8, "wood", style="table")
c.on(41.2, G, 1.0, 1.0, "wood", style="barrel")
c.on(31.2, L[1], 0.8, 1.5, "wood", style="shelves")
c.on(29.6, L[2], 0.8, 1.5, "wood", style="wardrobe")
c.on(30.4, G, 1.7, 0.7, "wood", style="bed")
c.on(47.4, R[1], 0.9, 0.85, "wood", style="desk")
c.on(46.7, R[2], 1.8, 0.7, "wood", style="bed")
c.on(47.5, R[3], 0.8, 1.5, "wood", style="shelves")
c.on(46.7, G, 1.0, 1.0, "wood", style="crate")

people = (
    ("Great-Aunt Bronwen", 30.4, L[3], "l2", "bronwen", "stand", 1.6),
    ("Aunt Zenobia", 31.0, L[2], "l1", "zenobia", "stand", 1.6),
    ("Cousin Wendel", 29.9, L[1], "l0", "wendel", "stand", 1.6),
    ("Lady Wilhelmina", 35.9, H1, "h0", "wilhelmina", "sob", 1.6),
    ("Great-Uncle Leberecht", 40.7, H1, "h2", "leberecht", "stand", 1.55),
    ("Grandmother Thyra", 46.1, R[1], "r0", "thyra", "stand", 1.55),
    ("Cousin Adelbert", 46.2, R[3], "r2", "adelbert", "read", 1.6),
)
for name, x, y, _, look, role, high in people:
    c.actor(name, "royal", x, y, look=look, role=role, height=high)
c.actor("Mother", "mother", 37.45, H1, look="mother", role="stand", height=1.6)
c.actor("Sir Gottfried", "knight", 27.0, G, look="knight", role="guard", height=1.6)
d["heights"] = {"mother": {"by": "Mother", "floors": {p[0]: p[3] for p in people}}}
d["tells"] = [{"part": p[3]} for p in people]
for i, look in enumerate(("bedroom", "study", "hall")):
    c.room(29.1, L[i], 31.75, L[i] + 2.6, look, f"l{i}", windows=[30.4])
for k in range(3):
    c.room(XS[k] + 0.5, G, XS[k + 1] - 0.5, G + 2.95, "cellar", f"h{k}")
c.room(XS[0] + 0.45, H1, XS[3] - 0.45, H1 + 3.3, "hall", "hr", windows=[35.5, 41.3], banners=[37.35, 39.35])
for i, look in enumerate(("store", "study", "bedroom", "study")):
    c.room(45.4, R[i], 48.05, R[i] + 2.6, look, f"r{i}", windows=[46.7])

if __name__ == "__main__":
    c.write()
