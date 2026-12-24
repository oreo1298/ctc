# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's Funeral, seventh castle and spectacle of Mirefen (docs/DESIGN.md §4.5).

Hook: They are burying the King, in a procession of boats that goes up and
down the lake and does not stop for him.

Four boats in line, all under way: the choir and its bell, the King himself
(the box is empty, for obvious reasons), those who have lost to him, and the
funeral tea. Everything has to be aimed at where it is going to be. A hull is
a hull, and holes in it count.
"""
from castle import Castle

c = Castle("the-funeral", seed=57)
d = c.d
d["realm"] = "mirefen"
d["name"] = "The King's Funeral"
d["subtitle"] = "In which the King attends"
d["hook"] = "They are burying the King, in a procession of boats that goes up and down the lake and does not stop for him."
d["grievance"] = [
    "I have been invited to a funeral. It is mine.",
    "Everybody I have ever beaten will be there, and there is to be cake.",
    "Nobody has asked me to say a few words. I have brought them anyway.",
]
d["verdict"] = "The King is not dead. The tea is ruined. Both were announced from the bank."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 2, "keg": 1, "firepot": 1}
d["par"] = {"gold": 3, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [13.6, 0], [15.6, -4.5], [57.4, -4.5], [59.4, 0], [90, 0]]
d["water"] = [{"x": [13.6, 59.4], "y": -0.3, "bottom": -4.5}]
D = 0.3
AWAY, WAY = 4.0, 0.8
decks = []


def boat(n, x, w, tough=0.75):
    """A barge with its deck at D. Everything on it goes along."""
    c.on(x, D - 1.1, w, 1.1, "wood", style="barge", tag="hull", id=f"hull_{n}", static=True, tough=tough)
    decks.append({"part": f"hull_{n}", "kind": "sail", "from": -AWAY, "to": AWAY, "speed": WAY, "breaks": True})
    return x


# ---------------------------------------------------- the choir, with its own bell ---
b = boat(0, 23.4, 5.8)
for x in (b - 2.1, b + 0.1):
    c.wall(x, D, 0.5, 3.9, 1.3, "wood", style="post", tough=2.2, heavy=1.4)
c.on(b - 1.0, D + 3.9, 3.4, 0.36, "wood", style="beam", id="bell_beam", tough=3, heavy=1.4)
c.part(b - 1.0, D + 2.95, 1.0, 0.9, "iron", style="bell", tag="bell", id="bell", stiff=2, tough=2)
c.link("rope", "bell", (b - 1.0, D + 3.9), (b - 1.0, D + 3.4), a="bell_beam", tough=1)
c.on(b - 1.0, D + 4.26, 3.2, 1.3, "slate", shape="tri", style="roof", tough=1.6, heavy=0.4)
c.on(b + 1.9, D, 0.8, 1.1, "wood", style="lectern")
c.on(b + 1.0, D, 0.5, 0.9, "wood", style="barrel", tough=0.8)
c.actor("Cousin Lotte", "royal", b - 0.9, D, look="lotte", role="sob", height=1.55)

# ------------------------------------------------------------ the King, supposedly ---
b = boat(1, 32.4, 9.4, 0.6)
c.on(b, D, 7.4, 0.5, "stone", style="step", id="step_0", tough=2.4, heavy=0.8)
for x in (-3.2, -1.15, 1.15, 3.2):
    c.wall(b + x, D + 0.5, 0.55, 3.6, 1.2, "stone", style="pillar", tough=0.95)
c.on(b, D + 4.1, 7.6, 0.4, "wood", style="canopy", id="canopy", tough=1.8, heavy=1.6)
c.on(b, D + 4.5, 5.4, 0.7, "wood", style="canopy_step", tough=1.4, heavy=2)
c.on(b, D + 5.2, 3.0, 0.7, "wood", style="canopy_step", tough=1.4, heavy=2)
c.on(b, D + 5.9, 1.7, 1.5, "wood", style="big_crown", id="crown", tag="big_crown", tough=1.6, heavy=2.4, stiff=1.5)
c.on(b, D + 0.5, 1.1, 0.7, "stone", style="plinth", tough=2)
c.on(b, D + 1.2, 1.7, 0.75, "wood", style="coffin", id="coffin", tag="coffin", tough=1.6)
for x in (-3.55, 3.55):
    c.on(b + x, D + 4.5, 0.4, 1.0, "stone", style="urn", tough=0.8)
for x in (-1.75, 1.75):
    c.on(b + x, D + 0.5, 0.34, 1.7, "wood", style="candle", tough=0.8, heavy=1.6)
c.actor("Uncle Cornelis", "royal", b + 2.45, D + 0.5, look="cornelis", role="preach", height=1.7)

# ------------------------------------------------------- everybody who has lost to him ---
b = boat(2, 42.0, 6.6)
c.on(b, D, 5.8, 0.5, "wood", style="planks", id="pews", tough=2.4)
for i, x in enumerate((-2.4, -0.05, 2.3)):
    c.wall(b + x, D + 0.5, 0.42, 2.6, 1.3, "wood", style="post", tough=1.8)
c.on(b - 0.05, D + 3.1, 5.6, 0.32, "wood", style="floor", id="upper", tough=2.4)
U = D + 3.42
c.on(b - 2.6, U, 0.3, 0.9, "wood", style="rail")
c.on(b + 2.5, U, 0.3, 0.9, "wood", style="rail")
c.actor("Cousin Osgar", "royal", b - 1.2, D + 0.5, look="osgar", role="sob", height=1.65)
c.actor("Aunt Griselda", "royal", b + 1.2, U, look="griselda", role="stand", height=1.6)
c.on(b - 0.6, U, 1.4, 0.75, "wood", style="bench")

# ------------------------------------------------------------------------ the tea ---
b = boat(3, 49.6, 5.4)
c.on(b - 0.4, D, 2.6, 0.8, "wood", style="table", id="tea", tough=1.4)
for i, (w, h) in enumerate(((1.7, 0.6), (1.2, 0.55), (0.75, 0.5))):
    c.on(b - 0.3, D + 0.8 + sum((0.6, 0.55, 0.5)[:i]), w, h, "wood", style="funeral_cake", tag="cake", tough=0.7)
for x in (1.35, 2.3):
    c.on(b + x + 0.1, D, 0.3, 2.5, "wood", style="post", tough=1.6)
c.on(b + 1.7, D + 2.5, 1.9, 0.26, "wood", style="planks", tough=1.6)
c.on(b + 1.93, D, 0.6, 0.7, "wood", style="barrel")
c.actor("Aunt Griet", "royal", b - 2.25, D, look="griet", role="stand", height=1.6)
c.actor("Sir Diederik", "knight", 11.6, 0, look="knight", role="guard", height=1.6)
# The landing, where they set out from. It has been a long service.
for x in (55.2, 57.0):
    c.on(x, -4.5, 0.4, 4.9, "wood", style="post", static=True)

d["tells"] = [{"part": f"hull_{n}"} for n in range(4)] + [{"link": 0, "ammo": ["iron", "scatter"]}]
d["marsh"] = {"decks": decks}

if __name__ == "__main__":
    c.write()
