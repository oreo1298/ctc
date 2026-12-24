# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Avenue of Ancestors, fourth castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: seven stone ancestors stand in line, each bigger than the last, and the
smallest one is not standing very well. There is a gap in the line, though.

The gap is Uncle Cosmo in person, who is saving on marble.
Behind the last and largest is the hall where the next one is being carved.
"""
from castle import Castle

c = Castle("avenue-of-ancestors", seed=32)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Avenue of Ancestors"
d["subtitle"] = "In which the family line comes down"
d["hook"] = "Stone ancestors stand in line, each bigger than the last, and every one of them can reach the next."
d["grievance"] = [
    "Six generations of Saffrons, in stone.",
    "There is a gap where I should be.",
    "It was measured, and then it was filled with a plant.",
]
d["verdict"] = "One hand to steady the first of them would have done it."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 5
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
# Slim, light and well apart: a domino needs room to gather speed.
BASE, HEAVY, STEP = 0.062, 0.8, 0.52
HALL = 2.4  # the hall stands this much further along than its drawing


def ancestor(x, h, n, **kw):
    """Robes to the ground, shoulders, a head: heavier above than below."""
    b, w = h * BASE, h * 0.115
    pts = [(-b, -h / 2), (b, -h / 2), (w, h * 0.12), (w, h * 0.3), (w * 0.5, h / 2), (-w * 0.5, h / 2), (-w, h * 0.3),
           (-w, h * 0.12)]
    return c.poly(x, 0.4 + h / 2, pts, "stone", style="ancestor", tag="ancestor", id=f"ancestor_{n}", tough=7, heavy=HEAVY, **kw)


x = 17.2
spots = []
for n, h in enumerate((2.7, 3.2, 3.8, 4.5, 0, 5.3, 6.3, 7.4)):
    # Low enough to fall off, too low to stop anybody.
    w = max(0.75, h * 0.25)
    c.on(x, 0, w, 0.4, "stone", style="plinth", static=True)
    spots.append(x)
    if h:
        ancestor(x, h, n)
        x += h * STEP + 0.2
    else:
        x += 3.1
SINCE = c.mark()

# ---------------------------------------------------------------- the hall ---
# x 34.6 to 43.2: a colonnade with a long stone lid, and a gallery on it
y = 0.0
floors = [0.0]
for i, h in enumerate((3.6, 3.0)):
    for k, cx in enumerate((35.4, 38.1, 40.8)):
        c.on(cx, y, 0.62, h, "stone", style="pillar", tough=0.42, id=f"col_{i}_{k}")
    c.wall(42.9, y, 0.8, h, 1.0, **{"style": "ashlar"})
    y += h
    for k, (a, b) in enumerate(((35.0, 38.1), (38.1, 40.8), (40.8, 43.35))):
        c.on((a + b) / 2, y, b - a - 0.01, 0.5, "stone", style="vault", id=f"lid_{i}_{k}", tough=1.5)
    y += 0.5
    floors.append(y)
c.merlons(35.1, 43.0, y, w=0.55, h=0.7, gap=0.6)
# The next one, still with its knees in the block.
c.on(39.3, 0, 1.1, 2.5, "stone", style="block_figure", tag="ancestor", tough=2)
c.on(41.9, 0, 0.8, 0.8, "wood", style="crate")
c.on(36.4, 0, 0.9, 0.5, "stone", style="ashlar")
c.on(41.8, floors[1], 1.2, 0.95, "wood", style="desk")
c.on(36.9, floors[1], 0.7, 0.95, "wood", style="chair")

for p in c.d["parts"][SINCE[0]:]:
    p["pos"][0] = round(p["pos"][0] + HALL, 4)

c.actor("Uncle Cosmo", "royal", spots[4], 0.4, look="cosmo", role="pose", height=1.6)
c.actor("Dame Philippa", "royal", 37.35 + HALL, 0, look="philippa", role="carve", height=1.6)
c.actor("Cousin Aurelio", "royal", 39.3 + HALL, floors[1], look="aurelio", role="pose", height=1.6, flip=True)
c.actor("Sir Roderick", "knight", 15.6, 0, look="knight", role="guard", height=1.6)
c.room(35.7 + HALL, 0.0, 42.5 + HALL, 3.6, "workshop", None, torch=[41.9 + HALL])
c.room(35.7 + HALL, floors[1], 42.5 + HALL, floors[1] + 3.0, "tiled", "lid_0_1", windows=[37.8 + HALL, 40.4 + HALL])

if __name__ == "__main__":
    c.write()
