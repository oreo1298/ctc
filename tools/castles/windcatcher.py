# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Windcatcher, fifth castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: the storm breathes in and out like a sleeper, and a stone let go in a
gust comes down somewhere else entirely.

The house hides behind a tower as tall as a church, which catches the wind for
it. A throw over the top in a calm lands far beyond; in a gust the same throw
is blown back onto the roof. The wheel on the tower shows how hard it blows.
"""
from castle import Castle

c = Castle("windcatcher", seed=35)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Windcatcher"
d["subtitle"] = "In which one waits for the weather"
d["hook"] = ("The storm breathes in and out like a sleeper, and a stone let go in a gust comes down "
             "somewhere else entirely.")
d["grievance"] = [
    "Aunt Cordelia has a tower that catches the breeze.",
    "All of it.",
    "I have been sweating since the spring.",
]
d["verdict"] = "It is an ill wind. It was, however, very well aimed."
d["look"] = "dust"
d["wind"] = 0
d["gusts"] = {"period": 7.0, "speed": -13, "calm": 0.45}
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 1, "frost": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}

# --------------------------------------------------------------- the tower ---
# x 25.6 to 29.2: solid for two storeys, then slots that swallow the wind.
CX, HALF = 27.4, 1.5
y = 0.0
floors = []
for i, h in enumerate((3.3, 3.3, 3.3)):
    for s in (-1, 1):
        c.wall(CX + s * HALF, y, 0.85, h, 1.1, tough=1.6, heavy=1.3, **STONE)
    y += h
    c.part(CX, y + 0.17, 2 * HALF + 0.9, 0.34, "stone", style="cornice", id=f"tower_{i}", tough=1.8)
    y += 0.34
    floors.append(y)
for x in (-1.6, -0.8, 0.0, 0.8, 1.6):
    c.on(CX + x, y, 0.3, 2.6, "stone", style="fin", tough=2.2)
y += 2.6
c.part(CX, y + 0.2, 4.2, 0.4, "stone", style="cornice", id="cap", tough=2)
y += 0.4
c.on(CX, y, 0.4, 1.0, "wood", style="post", id="mast", tough=3)
c.part(CX, y + 1.15, 0.3, 0.3, "iron", style="hub", id="hub", aloof=True)
c.part(CX, y + 1.15, 3.0, 3.0, "wood", shape="sails", blade=0.34, style="wind_wheel", id="wheel", aloof=True, tough=2, heavy=0.4)
c.link("hinge", "hub", [CX, y + 1.15], a="mast")
c.link("axle", "wheel", [CX, y + 1.15], a="mast", spin=4.5)
TALL = y

# --------------------------------------------------------------- the house ---
# x 30.2 to 37.4, in the lee: low, cool and smug.
y = 0.0
for x in (30.5, 33.8, 37.1):
    c.wall(x, y, 0.6, 2.8, 0.93, **STONE)
y = 2.8
c.part(32.05, y + 0.16, 3.6, 0.32, "wood", style="floor", id="roof_l", tough=1.0)
c.part(35.55, y + 0.16, 3.4, 0.32, "wood", style="floor", id="roof_r", tough=1.0)
ROOF = y + 0.32
for x in (34.2, 37.0):
    c.on(x, ROOF, 0.18, 2.2, "wood", style="pole", id=f"shade_{x}")
c.on(35.6, ROOF + 2.2, 3.3, 0.16, "thatch", style="palm_mat")
c.on(31.0, ROOF, 0.5, 0.9, "wood", style="jar")
c.on(33.2, ROOF, 0.5, 0.9, "wood", style="jar")
c.on(35.25, ROOF, 1.5, 0.6, "wood", style="divan")
c.on(31.4, 0, 0.6, 0.6, "wood", style="crate")
c.on(36.2, 0, 1.1, 0.9, "wood", style="desk")
# The garden behind, which only gets what the house lets through.
for x in (39.0, 41.6):
    c.wall(x, 0, 0.5, 1.8, 0.9, **STONE)
c.part(40.3, 1.95, 3.3, 0.28, "wood", style="planks", id="arbour", tough=1.0)
c.on(39.8, 0, 0.5, 0.9, "wood", style="jar")
c.on(40.7, 0, 0.5, 0.9, "wood", style="jar")
# Outside: what the storm has brought so far.
c.on(22.4, 0, 0.8, 0.8, "wood", style="crate")
c.on(23.3, 0, 0.8, 0.8, "wood", style="crate")
c.on(22.9, 0.8, 0.8, 0.8, "wood", style="crate")

c.actor("Aunt Cordelia", "royal", 36.3, ROOF, look="cordelia", role="stand", height=1.6)
c.actor("Cousin Isidore", "royal", 32.4, 0, look="isidore", role="read", height=1.6)
c.actor("Dr Hieronymus", "royal", CX, floors[1], look="hieronymus", role="stargaze", height=1.6, flip=True)
c.actor("Sir Percival", "knight", 20.4, 0, look="knight", role="guard", height=1.6)
c.room(CX - 1.05, 0.0, CX + 1.05, 3.3, "cistern", None)
c.room(CX - 1.05, floors[0], CX + 1.05, floors[0] + 3.3, "rough", "tower_0", windows=[])
c.room(CX - 1.05, floors[1], CX + 1.05, floors[1] + 3.3, "study", "tower_1", windows=[CX])
c.room(30.8, 0.0, 33.5, 2.8, "tiled", None, windows=[32.0])
c.room(34.1, 0.0, 36.8, 2.8, "study", None, torch=[35.0])

if __name__ == "__main__":
    c.write()
