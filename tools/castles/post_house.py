# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Post House, fourth castle of Skyreach (docs/DESIGN.md §4.7).

Hook: everything goes by pipe, and what you get in at a funnel comes out on
somebody's desk.

Three funnels, a sorting drum and four addresses, one of which is ours. The
walls are a yard thick and the pipes go straight through all of it. The drum
turns by one after every delivery.
"""
from skyreach import crag

G = 1.5
c = crag("post-house", 74, 26.2, 49.6, G)
d = c.d
d["name"] = "The Post House"
d["subtitle"] = "In which the King sends a parcel"
d["hook"] = "Everything goes by pipe, and what you get in at a funnel comes out on somebody's desk."
d["grievance"] = [
    "I have written to Aunt Kunigunde every week for nine years.",
    "Every letter came back. 'Not known at this address.' It is MY address she wrote that on.",
    "This time I shall send something heavier.",
]
d["verdict"] = "Signed for."
d["supply"] = {"boulder": -1, "keg": 2, "iron": 1}
d["par"] = {"gold": 5, "silver": 7, "bronze": 10}
S = {"style": "ashlar"}
XS = (30.0, 34.4, 38.8, 43.2)

# ----------------------------------------------------------------- the office ---
F, y = [G], G
for i, (h, t) in enumerate(((2.9, 1.05), (2.75, 0.95), (2.6, 0.85))):
    y = c.storey(XS, y, h, t=t, course=h / 3, ids=[f"o{i}{k}" for k in range(3)], over=0.25, thick=0.36,
                 wall=dict(tough=1.8 - 0.25 * i, heavy=1.25, **S), slab=dict(tough=2.4))
    F.append(y)
TOP = F[3]
for k in (0, 2):
    c.on((XS[k] + XS[k + 1]) / 2, TOP, 4.9, 2.1, "slate", shape="tri", style="roof", tough=1.6, heavy=0.6)
DX, DY = 36.6, TOP + 2.45
c.on(DX, TOP, 1.9, 0.95, "stone", style="plinth", id="stand", tough=2)

# ------------------------------------------------------------ the drum and its pipes ---
AIR = dict(aloof=True, held=["stand"])
c.part(DX, DY, 2.6, 2.6, "iron", shape="circle", radius=1.3, style="drum", tag="drum", id="drum", heavy=0.2, tough=0.9, z=1.0, **AIR)
n_pipe = 0


def pipe(name, way, z, tone):
    """One part for each leg."""
    import math
    out = []
    for i in range(len(way) - 1):
        (x0, y0), (x1, y1) = way[i], way[i + 1]
        n = f"{name}{i}"
        long = math.hypot(x1 - x0, y1 - y0)
        c.part((x0 + x1) / 2, (y0 + y1) / 2, long + 0.1, 0.86, "iron", style="pipe", tag="pipe", id=n, rot=round(math.degrees(math.atan2(y1 - y0, x1 - x0)), 2),
               heavy=0.15, tough=0.3, z=z, tone=tone, **{**AIR, "held": ["drum"]})
        out.append(n)
    return out


posts = {"in": [], "out": [], "drum": "drum", "speed": 17}
MOUTHS = (((30.7, 16.2), (30.7, 14.0), (DX - 1.15, DY + 0.45)), ((DX, 19.4), (DX, DY + 1.25)), ((42.7, 17.0), (42.7, 14.0), (DX + 1.15, DY + 0.45)))
for i, way in enumerate(MOUTHS):
    x, top = way[0]
    parts = pipe(f"in{i}_", ((x, top - 0.85), *way[1:]), 1.0, 0.9 + 0.1 * i)
    # The funnel is the first bit of the first leg.
    c.poly(x, top - 0.42, [(-1.15, 0.42), (1.15, 0.42), (0.45, -0.42), (-0.45, -0.42)], "iron", style="funnel", tag="funnel", id=f"mouth{i}",
           heavy=0.15, tough=0.6, z=1.0, tone=i, aloof=True, held=[parts[0]])
    posts["in"].append({"mouth": f"mouth{i}", "pipe": [list(q) for q in way], "parts": parts})
DESK = (32.2, 41.0, 36.6)
OUTS = (
    ((DX - 0.9, DY - 0.9), (DESK[0], TOP + 0.4), (DESK[0], F[1] + 2.7)),
    ((DX + 0.9, DY - 0.9), (DESK[1], TOP + 0.4), (DESK[1], F[2] + 2.55)),
    ((DX, DY - 1.25), (DESK[2], F[0] + 2.8)),
    ((DX - 1.3, DY), (29.4, DY - 0.35), (27.5, DY + 0.75)),
)
for i, way in enumerate(OUTS):
    e = {"pipe": [list(q) for q in way], "parts": pipe(f"out{i}_", way, 1.05, 0.9 + 0.1 * i), "spit": 13 if i < 3 else 15.5}
    if i == 3:
        e["ours"] = True
    posts["out"].append(e)
d["heights"] = {"post": posts}

# -------------------------------------------------------------- desks, and so on ---
c.on(33.25, F[1], 0.9, 0.85, "wood", style="desk")
c.on(42.0, F[2], 0.8, 0.85, "wood", style="desk")
c.on(37.7, F[0], 0.9, 0.85, "wood", style="desk")
c.on(31.3, F[0], 1.0, 1.0, "wood", style="crate")
c.on(32.4, F[0], 1.0, 1.0, "wood", style="crate")
c.on(31.85, F[0] + 1.0, 1.0, 0.9, "wood", style="crate")
c.on(40.2, F[0], 1.0, 1.0, "wood", style="barrel")
c.on(35.6, F[1], 1.0, 1.6, "wood", style="shelves")
c.on(37.6, F[2], 1.0, 1.6, "wood", style="shelves")
c.on(40.3, F[1], 1.0, 1.6, "wood", style="shelves")
# The stable for the horse that used to do it.
y = c.storey((45.4, 48.4), G, 2.3, t=0.6, course=0.77, ids="stable", over=0.25, wall=dict(tough=1.2, **S), slab=dict(tough=1.6))
c.on(46.9, y, 4.1, 1.6, "slate", shape="tri", style="roof", tough=1.4, heavy=0.6)

c.actor("Cousin Adelbert", "royal", DESK[0], F[1], look="adelbert", role="read", height=1.6)
c.actor("Aunt Kunigunde", "royal", DESK[1], F[2], look="kunigunde", role="stand", height=1.6, flip=True)
c.actor("Great-Uncle Leberecht", "royal", DESK[2], F[0], look="leberecht", role="stand", height=1.55)
c.actor("Aunt Irmgard", "royal", 35.7, F[2], look="irmgard", role="stand", height=1.6)
c.actor("Cousin Balduin", "royal", 38.2, TOP, look="balduin", role="polish", height=1.6, flip=True)
c.actor("Sir Gottfried", "knight", 27.6, G, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": f"mouth{i}", "ammo": ["keg", "boulder", "iron"]} for i in range(3)]
for i, row in enumerate((("store", "study", "cellar"), ("study", "store", "store"), ("bedroom", "study", "study"))):
    for k, look in enumerate(row):
        c.room(XS[k] + 0.55, F[i], XS[k + 1] - 0.55, F[i] + 2.6, look, f"o{i}{k}", **({"windows": [(XS[k] + XS[k + 1]) / 2 - 0.9]} if i else {}))
c.room(45.7, G, 48.1, G + 2.3, "stable", "stable")

if __name__ == "__main__":
    c.write()
