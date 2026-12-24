# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Below the Lake, third castle of Mirefen (docs/DESIGN.md §4.5).

Hook: The house lies lower than the lake beside it, and one wooden gate is
all that keeps the two apart.

Open the gate and the two lower floors are lake. The upper floor and the mill
stay dry, and so does Uncle Joost, who has been building a boat in the garden
for thirty years and has waited for somebody to do exactly this.
"""
from castle import Castle

c = Castle("low-house", seed=53)
d = c.d
d["realm"] = "mirefen"
d["name"] = "Below the Lake"
d["subtitle"] = "In which there is one gate"
d["hook"] = "The house lies lower than the lake beside it, and one wooden gate is all that keeps the two apart."
d["grievance"] = [
    "They pumped out the bottom of a lake and moved in.",
    "The rest of the lake is still next door. It has been told to stay there.",
    "Uncle Joost is building a boat, in case.",
]
d["verdict"] = "The lake has moved back in. Uncle Joost is asking who is laughing now."
d["look"] = "fog"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "firepot": 1, "iron": 1, "keg": 1, "void": 1}
d["par"] = {"gold": 5, "silver": 7, "bronze": 10}
LAKE, LOW, HIGH = -0.45, -7.0, -0.75
d["ground"] = [[-60, 0], [8.6, 0], [10.4, -3.6], [24.0, -3.6], [25.8, LOW], [52.6, LOW], [55.6, 0.3], [90, 0.3]]
d["water"] = [{"x": [8.6, 21.9], "y": LAKE, "bottom": -3.6}, {"x": [21.9, 55.6], "y": LOW, "bottom": LOW}]
BRICK = {"style": "brick"}

# ------------------------------------------------------------------- the gate ---
c.on(21.9, -4.1, 1.6, 0.5, "stone", style="sill", id="sill", static=True)
for i, h in enumerate((1.5, 1.4, 1.3)):
    c.on(21.9, -3.6 + sum((1.5, 1.4, 1.3)[:i]), 0.5, h, "wood", style="lock_gate", tag="gate", id=f"gate_{i}",
         held=["sill"], tough=1.7)
for x in (20.5, 23.3):
    c.wall(x, -3.6, 0.7, 5.4, 0.9, tough=1.5, **BRICK)
c.on(21.9, 1.8, 3.9, 0.4, "wood", style="floor", id="lock", tough=2.4)
c.on(21.9, 2.2, 4.2, 1.7, "slate", shape="tri", style="roof", id="lock_roof", tough=2, heavy=0.6)

# ------------------------------------------------------------------ the house ---
X = (27.6, 31.8, 36.0)
y, F = LOW, []
for i, h in enumerate((2.8, 2.7, 2.6)):
    F.append(y)
    y = c.storey(X, y, h, t=0.9 - 0.08 * i, course=h / 3, ids=[f"h{i}0", f"h{i}1"], over=0.35, thick=0.34,
                 wall=dict(tough=1.4 - 0.2 * i, heavy=1.2, **BRICK), slab=dict(tough=2.2))
for a, b in ((X[0], X[1]), (X[1], X[2])):
    c.on((a + b) / 2, y, 4.0, 2.6, "slate", shape="tri", style="roof", tough=2.4, heavy=0.5)
c.on(33.2, F[0], 1.5, 0.95, "wood", style="stove", tough=1.4)
c.on(28.9, F[0], 1.0, 1.0, "wood", style="barrel")
c.on(34.6, F[1], 1.6, 0.7, "wood", style="bed")
c.on(29.0, F[1], 0.9, 1.6, "wood", style="shelves")
c.on(30.3, F[2], 1.1, 0.8, "wood", style="desk")

# -------------------------------------------------------- thirty years of boat ---
c.on(41.0, LOW + 0.5, 5.0, 0.9, "wood", style="ark", tag="ark", id="ark", static=True)
ARK = LOW + 1.4
c.on(42.4, ARK, 0.3, 2.0, "wood", style="post")
c.on(40.4, ARK, 0.3, 2.0, "wood", style="post")
c.on(41.4, ARK + 2.0, 2.9, 0.26, "wood", style="planks", tough=1.6)
c.on(39.1, ARK, 0.7, 0.8, "wood", style="crate")

# ---------------------------------------------------- the mill that pumped it dry ---
M = (46.4, 49.8)
y = LOW
G = []
for i, (h, t) in enumerate(((3.0, 1.0), (2.9, 0.9), (2.8, 0.82), (2.6, 0.74))):
    G.append(y)
    y = c.storey(M, y, h, t=t, course=h / 3, floor="stone", ids=f"m{i}", over=0.12, thick=0.34,
                 wall=dict(tough=1.25 - 0.12 * i, heavy=1.25, **BRICK), slab=dict(tough=2.2))
c.on(48.1, y, 3.9, 1.9, "wood", shape="tri", style="mill_cap", id="cap", tough=2.4)

c.actor("Uncle Huib", "royal", 30.6, F[0], look="huib", role="stand", height=1.6)
c.actor("Aunt Saskia", "royal", 33.2, F[1], look="saskia", role="stand", height=1.6)
c.actor("Cousin Fenna", "royal", 33.9, F[2], look="fenna", role="stand", height=1.55)
c.actor("Uncle Joost", "royal", 41.4, ARK, look="joost", role="build", height=1.65)
c.actor("Cousin Pieter", "royal", 48.1, G[3], look="pieter", role="mill", height=1.6)
d["tells"] = [{"part": "gate_2"}, {"part": "gate_1"}]
d["marsh"] = {
    "flood": {"gate": ["gate_0", "gate_1", "gate_2"], "pool": 1, "to": HIGH, "time": 11},
    "decks": [{"part": "ark", "kind": "ark", "roll": 1.0, "most": 16, "draft": 0.35}],
}
for i, h in enumerate((2.8, 2.7, 2.6)):
    for k in range(2):
        look = (("store", "kitchen"), ("study", "bedroom"), ("study", "hall"))[i][k]
        c.room(X[k] + 0.45, F[i], X[k + 1] - 0.45, F[i] + h, look, f"h{i}{k}", windows=[(X[k] + X[k + 1]) / 2] if i else [])
for i, h in enumerate((3.0, 2.9, 2.8, 2.6)):
    c.room(M[0] + 0.5, G[i], M[1] - 0.5, G[i] + h, "store", f"m{i}", windows=[48.1] if i > 1 else [])

if __name__ == "__main__":
    c.write()
