# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Burning Glass, the boss of Saffron Reach (docs/DESIGN.md §4.3).

Hook: Aunt Zenobia owns a mirror as big as a barn door, and whatever it is
pointed at catches fire. It is pointed at you.

It turns in its frame at the lightest push. Hit it high and it looks at the
sky; hit it low and it looks down, along the whole length of her own palace:
the awnings, the straw, the hanging lamps, and what she keeps in the cellar.
"""
from castle import Castle

c = Castle("burning-glass", seed=38)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Burning Glass"
d["subtitle"] = "In which the sun takes sides"
d["hook"] = "Aunt Zenobia owns a mirror as big as a barn door: whatever it points at catches fire, and it points at you."
d["grievance"] = [
    "Aunt Zenobia has my second-best sceptre.",
    "She uses it to hold up a mirror.",
    "I should like her to take a long look at herself.",
]
d["verdict"] = "She has seen the error of her ways, brightly lit and from very close by."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 5
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "keg": 1, "chain": 1, "frost": 1}
d["par"] = {"gold": 4, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [90, 0]]
STONE = {"style": "ashlar"}

# ----------------------------------------------------------- the gate house ---
# x 19.4 to 23.4: a straw roof, and a knight who has asked for a better one
for x in (19.8, 23.0):
    c.wall(x, 0, 0.7, 3.0, 1.0, **STONE)
c.part(21.4, 3.16, 4.2, 0.32, "wood", style="floor", id="gate_floor", tough=1.5)
for x in (20.0, 22.8):
    c.on(x, 3.32, 0.22, 1.7, "wood", style="post")
c.on(21.4, 5.02, 4.3, 1.5, "thatch", shape="tri", style="thatch", tag="roof")

# ------------------------------------------------------------- the terrace ---
# x 24.6 to 29.4: awnings over cushions, and the powder underneath
for x in (24.9, 29.1):
    c.wall(x, 0, 0.7, 2.7, 0.9, **STONE)
c.part(27.0, 2.86, 5.0, 0.32, "wood", style="floor", id="terrace", tough=1.5)
for i, x in enumerate((25.0, 29.0)):
    c.on(x, 3.02, 0.18, 2.1, "wood", style="pole", id=f"shade_{i}")
c.part(27.0, 5.2, 4.9, 0.12, "cloth", style="awning", tag="awning", spring=0.82, held=["shade_0", "shade_1"], tough=9)
c.on(28.0, 3.02, 1.5, 0.6, "wood", style="divan")
for x, y0 in ((26.4, 0), (27.2, 0), (26.8, 0.72)):
    c.on(x, y0, 0.66, 0.72, "powder", style="cask", tag="powder")

# ---------------------------------------------------------------- the dome ---
# x 30.6 to 37.4: the throne room, with lamps on long ropes
for x in (31.0, 37.0):
    c.wall(x, 0, 0.8, 4.2, 1.05, tough=1.3, heavy=1.2, **STONE)
c.part(34.0, 4.42, 7.0, 0.44, "wood", style="beam", id="lintel", tag="beam", tough=3)
HALF = 3.3
for i, (w, h) in enumerate(((6.4, 0.95), (5.7, 0.95), (4.3, 0.85))):
    c.on(34.0, 4.64 + 0.95 * i, w, h, "wood", style="dome", tag="dome", heavy=2.2, tough=1.5, id=f"dome_{i}")
c.on(34.0, 4.64 + 0.95 * 2 + 0.85, 0.9, 1.1, "iron", style="finial", shape="tri", heavy=0.3)
c.part(33.1, 2.7, 0.7, 0.5, "iron", style="lamp", id="lamp_0", tag="lamp", heavy=0.8)
c.link("rope", "lamp_0", [33.1, 4.2], [33.1, 2.95], a="lintel")
c.part(35.2, 2.7, 0.7, 0.5, "iron", style="lamp", id="lamp_1", tag="lamp", heavy=0.8)
c.link("rope", "lamp_1", [35.2, 4.2], [35.2, 2.95], a="lintel")
c.on(35.6, 0, 1.0, 1.5, "wood", style="throne")
c.on(32.3, 0, 1.1, 0.8, "wood", style="table")

# ------------------------------------------------------- the mirror's tower ---
# x 38.6 to 42.6
TX = 40.6
y = 0.0
floors = [0.0]
for i, h in enumerate((3.4, 3.2, 3.0)):
    for s in (-1, 1):
        c.wall(TX + s * 1.55, y, 0.85, h, 1.05, tough=1.7, heavy=1.35, **STONE)
    y += h
    c.part(TX, y + 0.18, 4.1, 0.36, "stone", style="cornice", id=f"mirror_{i}", tough=2)
    y += 0.36
    floors.append(y)
c.poly(TX, y + 0.8, [(0.1, -0.8), (1.5, -0.8), (0.7, 0.95), (0.35, 0.95)], "wood", style="mirror_frame", id="frame", tag="frame", tough=6, held=["mirror_2"])
AX = y + 1.75
c.part(TX - 0.2, AX, 0.34, 3.2, "iron", style="mirror", id="mirror", tag="mirror", beam=True, aloof=True, tough=4, stiff=5, heavy=0.5, rot=13)
c.link("hinge", "mirror", [TX - 0.2, AX], a="frame")
c.on(TX + 0.55, floors[1], 0.7, 1.6, "wood", style="shelves")
c.on(TX - 0.65, floors[2], 0.6, 0.6, "wood", style="chest")

c.actor("Lord Basil", "royal", 26.4, 3.02, look="basil", role="sunbathe", height=1.6)
c.actor("Aunt Zenobia", "royal", 34.3, 0, look="zenobia", role="throne", height=1.6, flip=True)
c.actor("Cousin Casimir", "royal", TX + 0.3, floors[2], look="casimir", role="polish", height=1.6)
c.actor("Sir Anselm", "knight", 21.4, 3.32, look="knight", role="guard", height=1.6)
c.room(20.15, 0.0, 22.65, 3.0, "passage", None)
c.room(25.25, 0.0, 28.75, 2.7, "cellar", None)
c.room(31.4, 0.0, 36.6, 4.2, "throne", None, torch=[32.0], windows=[34.0])
c.room(TX - 1.12, 0.0, TX + 1.12, 3.4, "rough", None)
c.room(TX - 1.12, floors[1], TX + 1.12, floors[1] + 3.2, "study", "mirror_0", windows=[TX])
c.room(TX - 1.12, floors[2], TX + 1.12, floors[2] + 3.0, "tiled", "mirror_1", windows=[TX])

if __name__ == "__main__":
    c.write()
