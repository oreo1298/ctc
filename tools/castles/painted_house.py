# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Painted House, second castle of Mirefen (docs/DESIGN.md §4.5).

Hook: Half the family at the windows are painted boards, and only the real
ones flinch.

Sixteen windows and somebody in twelve of them. Cousin Maarten has painted
every relative three times over, himself included, and he is proud of the
work. A stone in the brickwork shows which is which: people duck.
"""
from castle import Castle

c = Castle("painted-house", seed=52)
d = c.d
d["realm"] = "mirefen"
d["name"] = "The Painted House"
d["subtitle"] = "In which the King shoots a very good likeness"
d["hook"] = "Half the family at the windows are painted boards, and only the real ones flinch."
d["grievance"] = [
    "Cousin Maarten paints. He has painted the whole family, life size, and cut them out.",
    "I waved at my aunt for a quarter of an hour.",
    "She was drying.",
]
d["verdict"] = "The family has been told apart. Two of the paintings were better company."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 1, "keg": 1, "chain": 1}
d["par"] = {"gold": 5, "silver": 7, "bronze": 10}
d["ground"] = [[-60, 0], [90, 0]]
BRICK = {"style": "brick"}

X = [26.4, 30.6, 34.8, 39.0, 43.2]
H = [3.0, 2.7, 2.6, 2.5]
T = [0.85, 0.78, 0.72, 0.66]
y, F = 0.0, []
for i in range(4):
    F.append(y)
    y = c.storey(X, y, H[i], t=T[i], course=H[i] / 3, floor="wood", ids=[f"f{i}{k}" for k in range(4)], over=0.3,
                 thick=0.34, wall=dict(tough=1.55 - 0.2 * i, heavy=1.1, **BRICK), slab=dict(tough=2.2))
TOP = y
# Stepped gables along the top, as if they were four respectable houses.
for k in range(4):
    m = (X[k] + X[k + 1]) / 2
    c.on(m, TOP, 3.4, 0.7, "stone", tough=1.2, **BRICK)
    c.on(m, TOP + 0.7, 2.2, 0.7, "stone", tough=1.2, **BRICK)
    c.on(m, TOP + 1.4, 1.0, 0.75, "stone", tough=1.2, **BRICK)


def at(floor, bay, off=0.0):
    return (X[bay] + X[bay + 1]) / 2 + off, F[floor]


def board(of, floor, bay, off=0.0, h=1.6):
    x, y0 = at(floor, bay, off)
    c.on(x, y0, 0.5, h, "wood", style="decoy", tag="decoy", of=of, tough=0.7, stiff=1.5)


def real(name, look, floor, bay, off=0.0, h=1.6, role="pose", then=()):
    x, y0 = at(floor, bay, off)
    rooms = [{"pos": [round(x, 3), round(y0, 3)], "floor": f"f{floor - 1}{bay}", "room": f"f{floor}{bay}"}]
    if floor == 0:
        del rooms[0]["floor"]
    for f2, b2, o2 in then:
        x2, y2 = at(f2, b2, o2)
        rooms.append({"pos": [round(x2, 3), round(y2, 3)], "floor": f"f{f2 - 1}{b2}", "room": f"f{f2}{b2}"})
    c.actor(name, "royal", x, y0, look=look, role=role, height=h, **({"hideouts": rooms} if then else {}))


real("Cousin Maarten", "maarten", 2, 1, 0.3, then=[(3, 3, -0.5)])
real("Aunt Griet", "griet", 1, 3, -0.4, then=[(1, 1, 0.9)])
real("Cousin Lotte", "lotte", 3, 0, 0.2, h=1.55)
real("Uncle Cornelis", "cornelis", 0, 2, 0.4, h=1.7)
board("maarten", 0, 0, 0.3)
board("griet", 2, 2, -0.2)
board("lotte", 1, 2, 0.5, 1.55)
board("cornelis", 3, 2, 0.2, 1.7)
board("griet", 0, 1, -0.3)
board("maarten", 1, 0, -0.5)
board("lotte", 2, 3, 0.4, 1.55)
board("cornelis", 2, 0, 0.6, 1.7)
board("knight", 0, 3, 1.0)
c.on(at(0, 3)[0] - 0.9, 0, 1.0, 1.0, "wood", style="crate")
c.on(at(2, 1)[0] - 1.1, F[2], 0.9, 1.3, "wood", style="easel", id="easel")
c.on(at(1, 1)[0] - 0.9, F[1], 1.3, 0.8, "wood", style="table_small")
c.on(at(3, 1)[0], F[3], 1.5, 0.7, "wood", style="bed")
c.actor("Sir Diederik", "knight", 24.4, 0, look="knight", role="guard", height=1.6)
d["marsh"] = {"decoys": True}
for i in range(4):
    for k in range(4):
        look = ["store", "hall", "study", "bedroom"][i] if (i + k) % 3 else "study"
        c.room(X[k] + T[i] / 2, F[i], X[k + 1] - T[i] / 2, F[i] + H[i], look, f"f{i}{k}",
               windows=[round((X[k] + X[k + 1]) / 2 + (0.9 if k % 2 else -0.9), 2)])

if __name__ == "__main__":
    c.write()
