# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Going Down, fifth castle of Mirefen (docs/DESIGN.md §4.5).

Hook: The house goes down a step after every shot, and the family moves up a
floor.

Everybody wants to be upstairs and there is less upstairs every time. Whoever
finds the floor above missing goes down with the one they are on. Wait long
enough and they are all on the roof together, which is a different sort of
plan. Two earlier houses stand under this one.
"""
from castle import Castle

c = Castle("going-down", seed=55)
d = c.d
d["realm"] = "mirefen"
d["name"] = "Going Down"
d["subtitle"] = "In which the ground floor is somebody else's attic"
d["hook"] = "The house goes down a step after every shot, and the family moves up a floor."
d["grievance"] = [
    "The house has been sinking for a hundred and forty years.",
    "Whenever the ground floor goes they add one at the top.",
    "They have asked me not to walk heavily.",
]
d["verdict"] = "There is a chimney, and a weathercock, and a very quiet Uncle Cornelis."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 1, "iron": 2, "keg": 1, "frost": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
PIT = (28.2, 42.6)
d["ground"] = [[-60, 0], [PIT[0] - 0.01, 0], [PIT[0], -12.4], [PIT[1], -12.4], [PIT[1] + 0.01, 0], [90, 0]]
d["water"] = [{"x": list(PIT), "y": -0.05, "bottom": -12.4, "kind": "bog"}]
BRICK = {"style": "brick"}
MID = 35.4
c.on(MID, -1.1, 12.0, 1.2, "wood", id="lift", style="footing", static=True)
G = 0.1

X = (30.2, 33.6, 37.2, 40.6)
H, T = (2.6, 2.6, 2.6, 2.5), (0.8, 0.76, 0.72, 0.68)
y, F = G, []
for i in range(4):
    F.append(y)
    y = c.storey(X, y, H[i], t=T[i], course=H[i] / 3, ids=[f"g{i}{k}" for k in range(3)], over=0.25, thick=0.32,
                 wall=dict(tough=1.5 - 0.12 * i, heavy=1.1, **BRICK), slab=dict(tough=2.2))
F.append(y)
# The roof is flat: it is going to be a floor.
for x in (X[0] - 0.4, X[-1] + 0.4):
    c.on(x, y, 0.5, 0.9, "stone", tough=1.2, **BRICK)
c.on(35.4, y, 1.1, 2.0, "stone", style="chimney", id="chimney", tough=1.5)



def resident(name, look, x, floor, role, h=1.6):
    k = max(i for i in range(3) if x > X[i])
    stairs = [{"pos": [x, round(F[f], 3)], "room": f"floor{f}", **({"floor": f"g{f - 1}{k}"} if f else {})} for f in range(floor, 5)]
    c.actor(name, "royal", x, F[floor], look=look, role=role, height=h, hideouts=stairs)


resident("Uncle Cornelis", "cornelis", 31.4, 0, "stand", 1.7)
resident("Aunt Saskia", "saskia", 38.4, 0, "stand")
resident("Cousin Fenna", "fenna", 32.6, 1, "stand", 1.55)
resident("Uncle Huib", "huib", 39.5, 1, "stand")
resident("Cousin Lotte", "lotte", 36.4, 2, "stand", 1.55)
c.on(34.5, F[0], 0.9, 0.9, "wood", style="crate")
c.on(36.1, F[1], 1.4, 0.7, "wood", style="bed")
c.on(34.6, F[2], 0.8, 1.5, "wood", style="shelves")
c.on(38.6, F[3], 1.2, 0.8, "wood", style="desk")
# What is left of the last two: a chimney and a ridge.
c.on(24.6, 0, 3.4, 1.5, "slate", shape="tri", style="roof", id="last_house", tough=3, heavy=0.8)
c.on(22.1, 0, 0.9, 0.8, "stone", style="brick", tough=1.4)
c.on(22.1, 0.8, 0.9, 0.8, "stone", style="chimney", tough=1.4)
c.on(46.2, 0, 1.0, 0.9, "stone", style="chimney", tough=1.4)
c.actor("Sir Diederik", "knight", 27.2, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "g10"}, {"part": "g12"}, {"part": "g21"}]
d["marsh"] = {"decks": [{"part": "lift", "kind": "sink", "steps": 7, "by": 1.46, "time": 2.6}]}
looks = (("store", "kitchen", "store"), ("study", "bedroom", "hall"), ("bedroom", "study", "study"), ("study", "store", "study"))
for i in range(4):
    for k in range(3):
        c.room(X[k] + 0.4, F[i], X[k + 1] - 0.4, F[i] + H[i], looks[i][k], f"g{i}{k}",
               windows=[round((X[k] + X[k + 1]) / 2 + 0.5, 2)] if i else [])

if __name__ == "__main__":
    c.write()
