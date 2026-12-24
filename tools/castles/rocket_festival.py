# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Night of Rockets, seventh castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: the whole building is full of festival rockets, and every one of them
flies the way it happens to be pointing.

The works on the left, where they are made and stacked in racks; the
grandstand in the middle, from which they will be admired; the tower of the
Master of Ceremonies on the right, with the big ones.
"""
import math

from castle import Castle

c = Castle("rocket-festival", seed=37)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Night of Rockets"
d["subtitle"] = "In which everything goes up"
d["hook"] = "The whole place is full of festival rockets, and every one of them flies the way it happens to be pointing."
d["grievance"] = [
    "It is the family fireworks tonight.",
    "They wrote that it would be unsafe for me to attend.",
    "They are quite right.",
]
d["verdict"] = "The finale came first. It was generally agreed to be the best part."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 2, "frost": 1}
d["par"] = {"gold": 2, "silver": 4, "bronze": 7}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}


def rocket(x, y, deg, by, big=False):
    """Its foot at (x, y), leaning `deg` to the right of upright."""
    w, h = (0.34, 1.9) if big else (0.2, 1.2)
    a = math.radians(-deg)
    c.part(x - math.sin(a) * h / 2, y + math.cos(a) * h / 2, w, h, "rocket", style="rocket_big" if big else "rocket",
           tag="rocket", rot=-deg, held=[by])


# --------------------------------------------------------------- the works ---
# x 20.4 to 25.6
for x in (20.7, 25.3):
    c.wall(x, 0, 0.6, 2.8, 0.93, **STONE)
c.part(23.0, 2.95, 5.2, 0.3, "wood", style="floor", id="works_roof", tough=1.4)
c.on(23.2, 0, 1.5, 0.9, "wood", style="table")
c.part(24.55, 0.85, 0.5, 1.7, "wood", style="rocket_rack", id="rack_w")
# On the roof, waiting for dark, pointing more or less at the sky.
c.on(21.6, 3.1, 1.5, 0.3, "wood", style="rocket_trough", id="trough_a")
for k, deg in enumerate((8, 30, 52)):
    rocket(21.15 + 0.42 * k, 3.5, deg, "trough_a")
c.on(24.3, 3.1, 1.5, 0.3, "wood", style="rocket_trough", id="trough_b")
for k, deg in enumerate((60, 74, 84)):
    rocket(23.85 + 0.42 * k, 3.5 + 0.5 * (2 - k), deg, "trough_b")

# ---------------------------------------------------------- the grandstand ---
# x 27.4 to 34.4: three benches, one above the other, under one cloth
rows = [(28.6, 0.0), (31.0, 2.2), (33.4, 4.4)]
for i, (x, y) in enumerate(rows):
    for s in (-1, 1):
        for lvl in range(i):
            c.on(x + s * 0.95, lvl * 2.2, 0.26, 1.92, "wood", style="post", tough=1.3)
    for lvl in range(i):
        c.part(x, lvl * 2.2 + 2.06, 2.3, 0.28, "wood", style="planks", id=f"stand_{i}_{lvl}", tough=1.4)
    c.on(x + 0.62, y, 0.9, 0.55, "wood", style="bench")
c.on(32.95, 0, 0.7, 0.7, "powder", style="cask", tag="powder")

# --------------------------------------------------------------- the tower ---
# x 36.2 to 40.2
TX = 38.2
y = 0.0
floors = [0.0]
for i, h in enumerate((3.1, 3.0, 2.9)):
    for s in (-1, 1):
        c.wall(TX + s * 1.6, y, 0.7, h, 1.0, tough=1.2, **STONE)
    y += h
    c.part(TX, y + 0.16, 4.0, 0.32, "wood", style="floor", id=f"tower_{i}", tough=1.6)
    y += 0.32
    floors.append(y)
c.on(TX - 0.2, y, 2.6, 0.35, "wood", style="rocket_trough", id="trough_c")
for k, deg in enumerate((-78, -40, 12)):
    rocket(TX - 0.9 + 0.7 * k, y + 0.45 + [0.75, 0.05, 0.0][k], deg, "trough_c", big=True)
c.on(TX + 0.7, 0, 0.8, 0.8, "wood", style="crate")
c.on(TX + 0.75, floors[1], 0.7, 1.5, "wood", style="shelves")
c.on(TX + 0.6, floors[2], 0.7, 0.9, "wood", style="desk")

c.actor("Cousin Florian", "royal", 22.0, 0, look="florian", role="brew", height=1.6)
c.actor("Cousin Beatrix", "royal", 28.2, 0, look="beatrix", role="attend", height=1.6)
c.actor("Lord Crispin", "royal", 33.0, 4.4, look="crispin", role="attend", height=1.6)
c.actor("The Master of Ceremonies", "royal", TX - 0.6, floors[2], look="linus", role="preach", height=1.6)
c.actor("Sir Wilfred", "knight", 18.4, 0, look="knight", role="guard", height=1.6)
c.room(21.0, 0.0, 25.0, 2.8, "powder_works", None, windows=[22.2])
c.room(TX - 1.25, 0.0, TX + 1.25, 3.1, "store", None, torch=[TX])
c.room(TX - 1.25, floors[1], TX + 1.25, floors[1] + 3.0, "bazaar", "tower_0", windows=[TX])
c.room(TX - 1.25, floors[2], TX + 1.25, floors[2] + 2.9, "tiled", "tower_1", windows=[TX + 0.4])

if __name__ == "__main__":
    c.write()
