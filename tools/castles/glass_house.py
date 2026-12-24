# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Glass House, first castle of Cinderreach (docs/DESIGN.md §4.6).

Hook: They live in a glass house, and they throw stones.

An iron frame that nothing will ever move, and glass in every opening of it,
floors included. No wall stops anything, so the question is only what falls
through what. Uncle Emlyn throws one back after every shot, through whatever
pane is in front of him.
"""
from castle import Castle

c = Castle("glass-house", seed=61)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Glass House"
d["subtitle"] = "In which stones are thrown"
d["hook"] = "They live in a glass house, and they throw stones."
d["grievance"] = [
    "Aunt Dilys makes windows for a living. A LIVING, Pip.",
    "She has sent me a bill for one. It was open at the time, and I was leaving through it.",
    "She may add these.",
]
d["verdict"] = "It lets in a good deal more air."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 1, "keg": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["ground"] = [[-60, 0], [90, 0]]

X = [27.4, 31.0, 34.6, 38.2, 41.8]
H = [2.9, 2.8, 2.7, 2.5]
TOP = [4, 5, 5, 4, 3]  # how many brackets each post carries
CAP, PANE = 0.18, 0.15


def level(j):
    return sum(H[:j])


# ------------------------------------------------------------- the frame ---
for i, x in enumerate(X):
    c.on(x, 0, 0.9, 0.3, "stone", static=True, style="plinth", id=f"k{i}_0")
    for j in range(1, TOP[i]):
        c.on(x, level(j), 0.72, CAP, "iron", static=True, style="bracket", id=f"k{i}_{j}")


def foot(j):
    return level(j) + (0.3 if j == 0 else CAP)


# ------------------------------------------------------------- the glass ---
for i in range(4):
    for j in range(1, min(TOP[i], TOP[i + 1])):
        attic = j == min(TOP[i], TOP[i + 1]) - 1
        w = X[i + 1] - X[i] - 0.74
        c.on((X[i] + X[i + 1]) / 2, level(j) + CAP - PANE, w, PANE, "glass", style="glass_floor", id=f"f{i}_{j}",
             held=[f"k{i}_{j}", f"k{i + 1}_{j}"], tough=2.4 if not attic else 2.0)
for i, x in enumerate(X):
    for j in range(TOP[i] - 1):
        if i in (0, 4) or (i, j) in ((1, 1), (1, 3), (2, 0), (2, 3), (3, 2), (2, 2)):
            c.on(x, foot(j) + 0.01, 0.12, level(j + 1) - foot(j) - 0.03, "glass", style="glass_wall", id=f"w{i}_{j}",
                 held=[f"k{i}_{j}", f"k{i}_{j + 1}"], tough=1.4)

# --------------------------------------------- what they keep upstairs, poor things ---
c.on(29.9, level(3) + CAP, 1.1, 1.0, "stone", style="urn", id="urn_0", heavy=0.8, tough=1.5)
c.on(36.9, level(4) + CAP, 1.9, 0.95, "stone", style="bathtub", tag="bathtub", id="bath", heavy=0.9, tough=3)
c.on(40.6, level(2) + CAP, 1.3, 1.05, "iron", style="stove", id="stove", heavy=0.3)
c.on(32.2, level(1) + CAP, 1.5, 0.78, "wood", style="table", id="table")
c.on(36.9, level(2) + CAP, 1.7, 0.7, "wood", style="bed", id="bed")
c.on(33.7, level(4) + CAP, 0.9, 0.85, "stone", style="urn", id="urn_1", heavy=0.8, tough=1.5)
c.on(40.7, 0.0, 1.0, 1.2, "wood", style="crate")
c.on(28.6, 0.0, 1.0, 0.9, "stone", style="stones", id="stones", heavy=0.7)

c.actor("Uncle Emlyn", "royal", 29.0, level(1) + CAP, look="emlyn", role="stand", height=1.6)
c.actor("Aunt Dilys", "royal", 32.7, level(2) + CAP, look="dilys", role="polish", height=1.65)
c.actor("Cousin Ifor", "royal", 35.6, level(3) + CAP, look="ifor", role="stand", height=1.5)
c.actor("Aunt Blodwen", "royal", 35.9, level(1) + CAP, look="blodwen", role="read", height=1.55)
c.actor("Uncle Gethin", "royal", 40.2, level(1) + CAP, look="gethin", role="stand", height=1.65)
c.actor("Sir Ieuan", "knight", 25.0, 0, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "bath"}, {"part": "f1_2"}, {"part": "urn_0"}]
d["cinder"] = {"throws": {"by": "Uncle Emlyn", "aim": [12, 8, 5, 2.6, 0]}}
for i in range(4):
    for j in range(min(TOP[i], TOP[i + 1]) - 1):
        c.room(X[i] + 0.1, foot(j) if j else 0, X[i + 1] - 0.1, level(j + 1), "conservatory", f"f{i}_{j}" if j else None)

if __name__ == "__main__":
    c.write()
