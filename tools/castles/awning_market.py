# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Awning Market, first castle of Saffron Reach (docs/DESIGN.md §4.3).

Hook: every stall has an awning stretched drum-tight, and an awning throws
back whatever lands on it.

From left to right: the melon stall, the carpet stall one storey up, and the
Exchange, three open galleries under stone vaults. The vaults keep off
anything that falls from above; the awnings in front of them do not.
"""
from castle import Castle

c = Castle("awning-market", seed=31)
d = c.d
d["realm"] = "saffron"
d["name"] = "The Awning Market"
d["subtitle"] = "In which everything must go"
d["hook"] = "Every stall has an awning stretched drum-tight, and an awning throws back whatever lands on it."
d["grievance"] = [
    "Aunt Priscilla sold me a carpet once.",
    "It was my own carpet.",
    "I should like a refund.",
]
d["verdict"] = "Closed for stocktaking. There is a great deal less stock."
d["look"] = "dust"
d["wind"] = 0
d["firm"] = 4
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 2}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
SAND = {"style": "ashlar"}


def awning(x, y, w, props, deg=0, **kw):
    """Cloth that stays up for as long as its poles do."""
    return c.part(x, y, w, 0.12, "cloth", style="awning", tag="awning", rot=deg, spring=0.82, held=props, tough=9, **kw)


# --------------------------------------------------------- the melon stall ---
# x 19.6 to 23.8
for i, x in enumerate((19.8, 23.6)):
    c.on(x, 0, 0.2, 2.5, "wood", style="pole", id=f"melon_{i}", tough=1.2)
awning(21.7, 2.58, 4.6, ["melon_0", "melon_1"])
c.on(22.3, 0, 1.9, 0.85, "wood", style="stall")
for x, y in ((21.7, 0.85), (22.2, 0.85), (22.7, 0.85), (21.95, 1.2), (22.45, 1.2)):
    c.part(x, y + 0.2, shape="circle", radius=0.2, mat="wood", style="melon")
c.on(24.35, 0, 0.6, 0.6, "wood", style="crate")

# -------------------------------------------------------- the carpet stall ---
# x 25.2 to 29.6: a shop below, a stall on its roof
for i, x in enumerate((25.3, 29.0)):
    c.wall(x, 0, 0.6, 2.8, 0.93, **SAND)
c.part(27.15, 2.95, 4.4, 0.3, "wood", style="floor", id="carpet_floor", tough=1.6)
for i, x in enumerate((25.15, 29.15)):
    c.on(x, 3.1, 0.18, 2.3, "wood", style="pole", id=f"carpet_{i}", tough=1.2)
awning(27.15, 5.48, 4.7, ["carpet_0", "carpet_1"])
for x, y in ((27.9, 3.1), (28.5, 3.1), (28.2, 3.52)):
    c.on(x, y, 0.56, 0.42, "cloth", style="carpet_roll", heavy=2)
c.on(26.2, 0, 0.8, 0.9, "wood", style="chest")
c.on(28.0, 0, 1.0, 1.5, "wood", style="shelves")

# ------------------------------------------------------------ the Exchange ---
# x 31.2 to 38.2: three galleries, open to the left
BACK, FRONT = 37.7, 32.0
y = 0.0
floors = [0.0]
for i, h in enumerate((3.0, 2.9, 2.8)):
    c.wall(BACK, y, 1.0, h, 0.97, heavy=1.1, tough=1.3, **SAND)
    c.on(FRONT, y, 0.55, h, "stone", style="pillar", tough=1.5, id=f"column_{i}")
    c.on(34.9, y, 0.55, h, "stone", style="pillar", tough=1.5)
    y += h
    for k, (a, b) in enumerate(((31.6, 34.9), (34.9, 38.25))):
        c.on((a + b) / 2, y, b - a - 0.01, 0.55, "stone", style="vault", id=f"vault_{i}_{k}", tough=1.8)
    y += 0.55
    floors.append(y)
c.merlons(31.4, 38.0, y, w=0.6, h=0.6, gap=0.55)
# An awning over each front door, and one over the carpets nobody can afford.
awning(30.62, floors[1] - 0.95, 1.95, ["column_0", "vault_0_0"], deg=12)
awning(30.55, floors[2] - 0.7, 2.0, ["column_1", "vault_1_0"], deg=12)
c.on(36.2, floors[0], 1.2, 1.0, "wood", style="counter")
c.on(36.3, floors[1], 1.0, 0.8, "wood", style="desk")
c.on(33.4, floors[1], 0.5, 0.5, "wood", style="crate")
c.on(36.5, floors[2], 0.9, 1.1, "wood", style="strongbox", heavy=1.6)

# ----------------------------------------------------------- the household ---
c.actor("Cousin Dinah", "royal", 20.8, 0, look="dinah", role="sell", height=1.6)
c.actor("Aunt Priscilla", "royal", 26.6, 3.1, look="priscilla", role="sell", height=1.6)
c.actor("Cousin Leopold", "royal", 35.6, floors[2], look="leopold", role="collect", height=1.6, flip=True)
c.actor("Sir Mortimer", "knight", 30.5, 0, look="knight", role="guard", height=1.6)
c.room(25.6, 0.0, 28.7, 2.8, "bazaar", None, windows=[])
c.room(32.3, 0.0, 37.2, 3.0, "bazaar", None, torch=[36.4])
c.room(32.3, floors[1], 37.2, floors[1] + 2.9, "tiled", "vault_0_1", windows=[36.2])
c.room(32.3, floors[2], 37.2, floors[2] + 2.8, "tiled", "vault_1_1", windows=[33.6], torch=[36.0])

if __name__ == "__main__":
    c.write()
