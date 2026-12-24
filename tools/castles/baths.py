# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Baths, sixth castle of Mirefen (docs/DESIGN.md §4.5).

Hook: Hot springs go off under the house like a clock, and one iron weight on
a chain keeps the lid on each of them.

Three towers stand on three springs. Each spring has a lid, each lid a lever,
and each lever an iron weight on a chain outside the wall. Bring a weight down
and the next time that spring is due it goes up through the house, floor by
floor, with everybody who is standing in the way. It takes stones in flight as
well, so it pays to know what time it is.
"""
from castle import Castle

c = Castle("the-baths", seed=56)
d = c.d
d["realm"] = "mirefen"
d["name"] = "The Baths"
d["subtitle"] = "In which it is nearly eight o'clock"
d["hook"] = "Hot springs go off under the house like a clock, and one iron weight on a chain keeps the lid on each of them."
d["grievance"] = [
    "Aunt Saskia keeps a bath house. The water comes up by itself, on the hour.",
    "It wants to come up a great deal further. They have put weights on it.",
    "I have been sent a towel. It has somebody else's initials on it.",
]
d["verdict"] = "It is one minute past eight. The bath has not come down yet."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "chain": 2, "frost": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]
TILE = {"style": "brick"}
VENTS = (28.0, 36.0, 44.2)


def tower(n, x, half, storeys):
    """A tower over a spring, with its weight on the side that faces us."""
    y, out = 0.0, [0.0]
    for i, h in enumerate(storeys):
        t = 0.88 - 0.06 * i
        xs = (x - half + t / 2, x + half - t / 2)
        for q in xs:
            c.wall(q, y, t, h, h / 3, tough=1.75 - 0.15 * i, heavy=1.1, **TILE)
        out_left = 1.75 if i == 1 else 0.14
        c.on(x - out_left / 2 + 0.07, y + h, 2 * half + out_left + 0.14, 0.32, "wood", style="floor", id=f"t{n}{i}", tough=2.4, heavy=1.2)
        if i == 1:
            wx = x - half - 1.25
            c.part(wx, y + h - 1.75, 0.75, 0.85, "iron", style="valve_weight", tag="valve", id=f"weight_{n}", stiff=2, tough=2.5)
            c.link("rope", f"weight_{n}", (wx, y + h), (wx, y + h - 1.32), a=f"t{n}1", chain=True, tough=1.4)
        y += h + 0.32
        out.append(y)
    return out


P = tower(0, VENTS[0], 2.05, (2.9, 2.6, 2.4))
Q = tower(1, VENTS[1], 2.15, (2.9, 2.6, 2.5, 2.4))
R = tower(2, VENTS[2], 2.05, (2.9, 2.6, 2.4))
c.merlons(VENTS[0] - 2.1, VENTS[0] + 2.1, P[3], w=0.5, h=0.7, gap=0.5)
c.on(VENTS[1], Q[4], 4.9, 2.6, "slate", shape="tri", style="roof", id="roof_q", tough=2.2, heavy=0.4)
c.on(VENTS[2], R[3], 4.7, 2.4, "slate", shape="tri", style="roof", id="roof_r", tough=2.2, heavy=0.4)

# ------------------------------------------- the plunge pools, in the arcades between ---
for a, b, n in ((30.05, 33.85, 0), (38.15, 42.15, 1)):
    for x in (a + 0.36, b - 0.36):
        c.wall(x, 0, 0.5, 2.3, 1.15, "stone", style="pillar", tough=1.5)
    c.on((a + b) / 2, 2.3, b - a - 0.1, 0.34, "stone", style="cornice", id=f"arcade_{n}", tough=2)
c.on(31.95, 0, 1.6, 0.85, "wood", style="tub", tough=1.4)
c.actor("Aunt Saskia", "royal", 28.9, P[1], look="saskia", role="stand", height=1.6)
c.actor("Uncle Joost", "royal", 27.3, P[2], look="joost", role="stand", height=1.65)
c.actor("Uncle Huib", "royal", 36.8, Q[3], look="huib", role="read", height=1.6)
c.actor("Cousin Lotte", "royal", 35.4, Q[1], look="lotte", role="stand", height=1.55)
c.actor("Aunt Griet", "royal", 44.0, R[2], look="griet", role="stand", height=1.6)
c.actor("Sir Diederik", "knight", 24.0, 0, look="knight", role="guard", height=1.6)
c.on(40.4, 0, 1.0, 0.95, "wood", style="barrel")
c.on(27.25, P[1], 0.8, 1.4, "wood", style="shelves")
c.on(36.7, Q[2], 1.3, 0.7, "wood", style="bench")
c.on(44.8, R[1], 1.2, 0.8, "wood", style="desk")
c.on(35.0, Q[3], 0.8, 1.4, "wood", style="shelves")
d["tells"] = [{"part": f"weight_{n}"} for n in range(3)] + [{"link": n, "ammo": ["chain", "iron"]} for n in range(3)]
d["marsh"] = {"vents": [
    {"at": [x, 0.0], "width": 1.5, "high": 13.0, "every": 9.0, "late": 3.0 * n, "lasts": 1.1, "plug": f"weight_{n}"}
    for n, x in enumerate(VENTS)
]}
for n, F, looks in ((0, P, ("tiled", "tiled", "study")), (1, Q, ("tiled", "tiled", "store", "study")), (2, R, ("tiled", "tiled", "bedroom"))):
    for i, look in enumerate(looks):
        half = (2.05, 2.15, 2.05)[n] - 0.88 + 0.06 * i
        c.room(VENTS[n] - half, F[i], VENTS[n] + half, F[i + 1] - 0.32, look, f"t{n}{i}", windows=[VENTS[n]] if i else [])
c.room(30.7, 0, 33.2, 2.3, "tiled", "arcade_0")
c.room(38.8, 0, 41.5, 2.3, "tiled", "arcade_1")

if __name__ == "__main__":
    c.write()
