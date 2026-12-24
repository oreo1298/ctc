# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Houseboat, first castle of Mirefen (docs/DESIGN.md §4.5).

Hook: The house is a raft, and it is only level as long as everything on it
stays where it is.

A chimney's worth of brick knocked off one end puts that end up and the other
one under. The anchor hangs over the bow on a chain and weighs as much as the
kitchen. The house can be shot, or it can be unbalanced and left to it.
"""
from castle import Castle

c = Castle("houseboat", seed=51)
d = c.d
d["realm"] = "mirefen"
d["name"] = "The Houseboat"
d["subtitle"] = "In which everybody is asked to stay where they are"
d["hook"] = "The house is a raft, and it is only level as long as everything on it stays where it is."
d["grievance"] = [
    "My wife's family have written. I was not aware that I had a wife's family.",
    "I was not aware that I had a wife.",
    "They live on the water, and would I please not rock it.",
]
d["verdict"] = "The house has been put back the right way up. Nobody remembers which side the kitchen was on."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 1, "chain": 2, "keg": 1}
d["par"] = {"gold": 2, "silver": 4, "bronze": 6}
d["ground"] = [[-60, 0], [15.4, 0], [17.6, -5], [48.2, -5], [50.4, 0], [90, 0]]
d["water"] = [{"x": [15.4, 50.4], "y": -0.3, "bottom": -5}]
BRICK = {"style": "brick"}
HULL, L, R = 33.0, 21.4, 44.6
D = 0.35
c.on(HULL, -0.65, R - L, 1.0, "wood", id="deck", tag="houseboat", style="raft", static=True)

# --------------------------------------------- the bow, and what hangs from it ---
c.on(22.6, D, 0.5, 2.7, "wood", style="post", id="bow_post", tough=1.6)
c.part(20.5, D + 0.95, 0.9, 1.1, "iron", style="anchor", tag="anchor", id="anchor", stiff=2, tough=3)
c.link("rope", "anchor", (20.5, D + 2.7), (20.5, D + 1.5), a="front_1", chain=True, tough=1.8)
c.on(24.2, D, 0.9, 0.9, "wood", style="barrel")

# ------------------------------------------------------------ the front house ---
A = (26.2, 29.8, 33.4)
for x in A:
    c.wall(x, D, 0.75, 2.7, 0.9, tough=1.5, **BRICK)
# The upstairs floor goes on out over the bow, and the anchor hangs from it.
c.on((19.9 + A[1]) / 2, D + 2.7, A[1] - 19.9 - 0.01, 0.34, "wood", style="floor", id="front_1", tough=2.6)
c.on((A[1] + A[2] + 0.75) / 2, D + 2.7, A[2] - A[1] + 0.74, 0.34, "wood", style="floor", id="front_2", tough=1.8)
G1 = D + 2.7 + 0.34
G2 = c.storey(A, G1, 2.4, t=0.78, course=0.8, mat="wood", ids="front_3", over=0.45, wall=dict(style="timber", tough=1.6), slab=dict(tough=2.4))
c.on((A[0] + A[1]) / 2, G2, A[1] - A[0] + 1.2, 2.5, "slate", shape="tri", style="roof", id="roof_1", tough=2, heavy=0.5)
c.on((A[1] + A[2]) / 2 + 0.75, G2, A[2] - A[1] - 0.5, 1.9, "slate", shape="tri", style="roof", id="roof_2", tough=2, heavy=0.5)
c.on(31.3, D, 1.5, 0.95, "wood", style="stove", id="stove", tough=1.6)
c.on(27.4, G1, 1.5, 0.7, "wood", style="bed")
c.on(28.0, D, 1.0, 1.0, "wood", style="crate")

# ------------------------------------------------------- the chimney, and the stern ---
B = (36.0, 38.8)
y = D
for i, (h, t) in enumerate(((2.8, 0.85), (2.6, 0.78), (2.5, 0.72))):
    y = c.storey(B, y, h, t=t, course=h / 3, floor="stone", ids=f"stack_{i}", over=0.3, thick=0.34,
                 wall=dict(tough=1.6 - 0.1 * i, heavy=1.25, **BRICK), slab=dict(tough=2))
S1, S2 = D + 2.8 + 0.34, D + 2.8 + 0.34 + 2.6 + 0.34
c.on((B[0] + B[1]) / 2, y, 1.5, 1.6, "stone", style="chimney", id="chimney", tough=1.6, heavy=1.3)
c.on(37.9, S1, 0.9, 1.5, "wood", style="shelves")
c.on(36.9, D, 0.8, 0.8, "wood", style="barrel")
c.on(37.9, D, 0.8, 0.8, "wood", style="barrel")
E = (41.2, 43.9)
E1 = c.storey(E, D, 2.5, t=0.55, course=0.84, mat="wood", ids="stern", over=0.4, wall=dict(style="timber", tough=1.6), slab=dict(tough=2))
for x in E:
    c.on(x, E1, 0.4, 0.8, "wood", style="post")

c.actor("Cousin Fenna", "royal", 23.4, D, look="fenna", role="fish", flip=True, height=1.55)
c.actor("Aunt Griet", "royal", 32.5, D, look="griet", role="brew", height=1.6)
c.actor("Uncle Joost", "royal", 42.6, E1, look="joost", role="stand", height=1.65)
c.actor("Cousin Maarten", "royal", 37.0, S2, look="maarten", role="read", height=1.6)
c.actor("Sir Diederik", "knight", 42.5, D, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "anchor"}, {"link": 0, "ammo": ["chain", "iron"]}, {"part": "chimney"}, {"part": "front_1"}]
d["marsh"] = {"decks": [{"part": "deck", "kind": "raft", "roll": 1.2, "most": 24}]}
c.room(A[0] + 0.4, D, A[1] - 0.4, D + 2.7, "store", "front_1")
c.room(A[1] + 0.4, D, A[2] - 0.4, D + 2.7, "kitchen", "front_2")
c.room(A[0] + 0.35, G1, A[1] - 0.35, G1 + 2.4, "bedroom", "front_3", windows=[28.6])
c.room(A[1] + 0.35, G1, A[2] - 0.35, G1 + 2.4, "study", "front_3", windows=[31.6])
c.room(B[0] + 0.45, D, B[1] - 0.45, D + 2.8, "store", "stack_0")
c.room(B[0] + 0.4, S1, B[1] - 0.4, S1 + 2.6, "study", "stack_1", windows=[36.9])
c.room(B[0] + 0.4, S2, B[1] - 0.4, S2 + 2.5, "study", "stack_2", windows=[37.4])
c.room(E[0] + 0.3, D, E[1] - 0.3, D + 2.5, "store", "stern")

if __name__ == "__main__":
    c.write()
