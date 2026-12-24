# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Thin Ice, third castle of Frostfang (docs/DESIGN.md §4.4).

Hook: the whole house stands on a frozen lake, and the ice is a hand thick.

A floe holds as long as it is joined to one of the banks. When one breaks,
its neighbours crack; when a stretch is cut off on both sides it goes down
with everything on it. Dame Hedvig built here for the fishing.
"""
from castle import Castle

c = Castle("thin-ice", seed=43)
d = c.d
d["realm"] = "frostfang"
d["name"] = "Thin Ice"
d["subtitle"] = "In which the cellar is fuller than expected"
d["hook"] = "The whole house stands on a frozen lake, and the ice is a hand thick."
d["grievance"] = [
    "Dame Hedvig moved out onto the lake for the fishing.",
    "She has a hole in her floor and eats what comes up.",
    "I asked what happens in spring. She said: soup.",
]
d["verdict"] = "The house is now a houseboat, and the houseboat is now a wreck."
d["look"] = "frost"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 2, "firepot": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
L, R = 21.4, 38.6
d["ground"] = [[-60, 0], [L - 0.6, 0], [L, -0.5], [L + 0.6, -5.2], [R - 0.6, -5.2], [R, -0.3], [R + 0.7, 0], [90, 0]]
d["water"] = [{"x": [L + 0.02, R - 0.02], "y": -0.55, "bottom": -5.2}]
d["tells"] = [{"part": "floe_1"}, {"part": "floe_9"}, {"part": "floe_10"}]
d["winter"] = {"cold": True}

# ----------------------------------------------------------------- the ice ---
c.part(L - 0.5, -0.65, 1.4, 1.2, "stone", style="bank", id="bank_w", static=True)
c.part(R + 0.6, -0.65, 1.4, 1.2, "stone", style="bank", id="bank_e", static=True)
X0, X1, N = L + 0.22, R - 0.12, 11
W = (X1 - X0) / N
for i in range(N):
    c.part(X0 + (i + 0.5) * W, -0.24, W - 0.02, 0.44, "ice", style="floe", tag="lake", id=f"floe_{i}",
           held=["bank_w", "bank_e"], tough=6.5, stiff=1)
ICE = -0.02

# --------------------------------------------------------------- the house ---
# Logs, because stone would have gone through by Tuesday.
LOG = {"style": "logs", "mat": "wood"}
HW, HE = 26.3, 33.7
c.part((HW + HE) / 2, ICE + 0.16, HE - HW + 1.0, 0.3, "wood", style="floor", id="deck", tag="deck", tough=8, heavy=1.6)
F1 = ICE + 0.31
for x, w in ((HW, 0.5), (30.0, 0.4), (HE, 0.5)):
    c.wall(x, F1, w, 2.5, 0.84, tough=3.4, heavy=1.7, **LOG)
c.on((HW + HE) / 2, F1 + 2.5, HE - HW + 0.9, 0.26, "wood", style="floor", id="loft", tough=5, heavy=1.5)
F2 = F1 + 2.76
for x, w in ((HW + 0.15, 0.45), (HE - 0.15, 0.45)):
    c.wall(x, F2, w, 2.2, 1.1, tough=3.2, heavy=1.6, **LOG)
c.on((HW + HE) / 2, F2 + 2.2, HE - HW + 0.8, 0.26, "wood", style="floor", id="top", tough=5, heavy=1.5)
c.on((HW + HE) / 2, F2 + 2.46, HE - HW + 1.6, 2.5, "thatch", shape="tri", style="snow_roof", id="roof", tough=9, heavy=1.6)
c.on(32.7, F1, 0.9, 1.4, "iron", style="stove", tag="stove", heavy=0.35)
c.on(27.3, F1, 0.9, 0.8, "wood", style="crate", tag="fish")
c.on(32.4, F2, 1.5, 0.75, "wood", style="bed")
c.on(28.0, F2, 1.1, 0.75, "wood", style="table", id="cards")

# --------------------------------------------------------- on the far bank ---
# Great-Uncle Ragnar has never trusted ice.
B0, B1 = 40.4, 43.8
for x in (B0, B1):
    c.wall(x, 0, 0.8, 5.4, 0.9, style="ashlar", tough=1.1)
c.part((B0 + B1) / 2, 2.6, B1 - B0 - 0.84, 0.26, "wood", style="floor", id="watch", tough=1.4)
c.on((B0 + B1) / 2, 5.4, B1 - B0 + 1.1, 0.4, "stone", style="cornice", id="tower_top", tough=1.3)
c.merlons(B0 - 0.5, B1 + 0.5, 5.8, w=0.6, h=0.7, gap=0.5)
c.on(B0 + 1.1, 0, 0.9, 2.45, "stone", style="ashlar", id="stair_a")
c.on(B1 - 1.1, 0, 0.9, 2.45, "stone", style="ashlar", id="stair_b")

c.actor("Dame Hedvig", "royal", 28.7, F1, look="hedvig", role="fish", height=1.6)
c.actor("Uncle Frode", "royal", 30.4, F2, look="frode", role="stand", height=1.65)
c.actor("Cousin Arvid", "royal", 24.4, ICE, look="arvid", role="skate", height=1.6)
c.actor("Great-Uncle Ragnar", "royal", (B0 + B1) / 2, 2.75, look="ragnar", role="stand", height=1.65)
c.actor("Sir Halvard", "knight", 36.0, ICE, look="knight", role="guard", height=1.6)
c.room(HW + 0.25, F1, HE - 0.25, F1 + 2.5, "cabin", "loft", windows=[31.4], portrait={"of": "thyra", "x": 27.5})
c.room(HW + 0.4, F2, HE - 0.4, F2 + 2.2, "cabin", "top", windows=[29.4])
c.room(B0 + 0.4, 0, B1 - 0.4, 5.4, "hall", "tower_top", windows=[42.1])

if __name__ == "__main__":
    c.write()
