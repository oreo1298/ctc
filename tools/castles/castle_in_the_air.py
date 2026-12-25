# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Castle in the Air, third castle of Skyreach (docs/DESIGN.md §4.7).

Hook: it hangs from five balloons, and the ropes are there to hold it down.

A wicker deck with a village on it, five balloons over it and three ropes under
it. One balloon fewer and it leans, two and it comes down. Cut a rope at one
end and that end goes up. Cut all three and the whole family leaves.
"""
from skyreach import crag

G = 1.5
c = crag("castle-in-the-air", 73, 25.0, 44.6, G, more=[(48.0, 51.4, 3.0)])
d = c.d
d["name"] = "Castle in the Air"
d["subtitle"] = "In which somebody is let go of"
d["hook"] = "It hangs from five balloons, and the ropes are there to hold it down."
d["grievance"] = [
    "Cousin Balduin pays no taxes.",
    "He says his house is not ON my land. It is over it.",
    "It has been raining on us off his gutters since Michaelmas, Pip.",
]
d["verdict"] = "It is on my land now. That will be nine years, with interest."
d["supply"] = {"boulder": -1, "scatter": 2, "iron": 1}
d["par"] = {"gold": 3, "silver": 4, "bronze": 6}
d["firm"] = 8

D = 9.0
X0, X1 = 29.2, 41.2
MID = (X0 + X1) / 2
# ------------------------------------------------------------------- the deck ---
c.part(MID, D - 0.22, X1 - X0, 0.44, "wood", style="deck", id="deck", tag="deck", tough=6, heavy=0.9, damp=0.35, stiff=0.9)
W = dict(mat="wood", style="wicker", tough=1.1, heavy=0.3)


def cabin(xs, y, h, name, roof, t=0.5):
    for x in xs:
        c.on(x, y, t, h, **W)
    a, b = xs[0] - t / 2 - 0.12, xs[-1] + t / 2 + 0.12
    c.on((a + b) / 2, y + h, b - a, 0.2, "wood", style="floor", id=name, tough=1.4, heavy=0.8)
    if roof:
        c.on((a + b) / 2, y + h + 0.2, b - a + 0.5, roof, "thatch", shape="tri", style="thatch", tough=1.2, heavy=0.6)
    return y + h + 0.2


cabin((29.6, 32.4), D, 2.0, "a0", 1.4)
y1 = cabin((33.5, 36.9), D, 2.1, "b0", 0)
cabin((33.8, 36.6), y1, 1.9, "b1", 1.4)
cabin((38.0, 40.8), D, 2.0, "c0", 1.4)
c.on(30.35, D, 0.7, 0.7, "wood", style="crate", heavy=0.6)
c.on(36.1, D, 0.8, 0.75, "wood", style="table", heavy=0.6)
c.on(40.0, D, 0.8, 0.75, "wood", style="desk", heavy=0.6)
c.on(38.7, D, 0.6, 0.9, "wood", style="jar", heavy=0.6)

# ---------------------------------------------------------------- the balloons ---
LIFT = 2.6


def balloon(name, x, y, r, foot, deck, lift, tone=1.0):
    c.part(x, y, 2 * r, 2 * r, "balloon", shape="circle", radius=r, style="balloon", tag="balloon", id=name, lift=lift, tough=0.9,
           damp=0.5, stiff=0.8, tone=tone)
    c.link("rope", name, list(foot), [x, y - r + 0.05], a=deck, tough=1.0)


for i, (x, y, foot) in enumerate(((29.1, 17.4, 30.9), (32.15, 17.9, 33.0), (35.2, 18.1, 35.2), (38.25, 17.9, 37.4), (41.3, 17.4, 39.5))):
    balloon(f"balloon_{i}", x, y, 1.45, (foot, D - 0.05), "deck", LIFT, round(0.8 + 0.1 * (i % 3), 2))
# ------------------------------------------------------- and what holds it down ---
for x, gx in ((29.5, 28.0), (MID, 34.2), (40.9, 42.4)):
    c.link("rope", "deck", [gx, G], [x, D - 0.4], tough=0.9)
for x in (28.0, 34.2, 42.4):
    c.on(x, G, 0.7, 0.5, "iron", style="mooring", heavy=0.5, tough=3, static=True)

# -------------------------------------------------------- the smallest room ---
# One balloon and one rope, for reasons nobody goes into.
P, PX = 11.2, 49.6
c.part(PX, P - 0.15, 2.3, 0.3, "wood", style="deck", id="annexe", tag="deck", tough=3, damp=0.35, stiff=0.9)
for x in (PX - 0.9, PX + 0.9):
    c.on(x, P, 0.3, 2.0, **W)
c.on(PX, P + 2.0, 2.5, 1.1, "thatch", shape="tri", style="thatch", tough=1.1, heavy=0.5)
balloon("balloon_5", PX, 18.2, 1.3, (PX - 1.0, P - 0.05), "annexe", 1.1, 1.1)
c.link("rope", "balloon_5", [PX + 1.0, P - 0.05], [PX, 16.95], a="annexe", tough=1.0)
c.link("rope", "annexe", [PX, 3.0], [PX, P - 0.28], tough=0.8)

# ------------------------------------------------------------- and the look-out ---
B, BX = 13.2, 25.2
c.part(BX, B - 0.12, 1.7, 0.24, "wood", style="deck", id="basket", tag="deck", tough=2.4, damp=0.35, stiff=0.9)
for x in (BX - 0.72, BX + 0.72):
    c.on(x, B, 0.2, 0.75, **W)
balloon("balloon_6", BX, 18.9, 1.25, (BX - 0.8, B - 0.05), "basket", 0.75, 0.9)
c.link("rope", "balloon_6", [BX + 0.8, B - 0.05], [BX, 17.7], a="basket", tough=1.0)
c.link("rope", "basket", [25.6, G], [BX + 0.4, B - 0.2], tough=0.8)

# ------------------------------------------------------------------- the crag ---
c.wall(33.0, G, 1.6, 1.8, 0.9, style="ashlar", tough=1.3)
c.on(33.0, G + 1.8, 1.9, 0.3, "stone", style="cornice")
for x, y in ((38.6, 0), (39.5, 0), (39.05, 0.8)):
    c.on(x, G + y, 0.8, 0.8, "wood", style="crate")
c.storey((35.0, 37.4), G, 2.2, t=0.6, course=0.74, ids="hut", over=0.3, wall=dict(style="ashlar", tough=1.3), slab=dict(tough=1.8))
c.on(36.2, G + 2.52, 3.4, 1.5, "slate", shape="tri", style="roof", tough=1.5, heavy=0.6)

c.actor("Cousin Balduin", "royal", 34.9, D, look="balduin", role="proud", height=1.6)
c.actor("Cousin Roswitha", "royal", BX, B, look="roswitha", role="spy", height=1.6)
c.actor("Uncle Ruprecht", "royal", 35.2, y1, look="ruprecht", role="proud", height=1.8)
c.actor("Uncle Eberhard", "royal", 31.4, D, look="eberhard", role="stand", height=1.6)
c.actor("Aunt Irmgard", "royal", PX, P, look="irmgard", role="wait", height=1.6, flip=True)
c.actor("Cousin Adelbert", "royal", 36.2, G, look="adelbert", role="stand", height=1.6)
c.actor("Sir Gottfried", "knight", 30.6, G, look="knight", role="guard", height=1.6)
d["heights"] = {"ceiling": 36}
d["tells"] = [{"part": "balloon_0", "ammo": ["scatter", "iron", "boulder"]}, {"part": "balloon_2", "ammo": ["scatter", "iron", "boulder"]},
              {"part": "balloon_1", "ammo": ["scatter", "iron"]}, {"part": "balloon_3", "ammo": ["scatter", "iron"]}, {"part": "balloon_5"}, {"link": 10, "ammo": ["iron", "boulder"]}, {"part": "balloon_6"}, {"link": 13, "ammo": ["iron", "boulder"]}]
c.room(29.85, D, 32.15, D + 2.0, "cabin", "deck", windows=[31.0])
c.room(33.75, D, 36.65, D + 2.1, "cabin", "deck", windows=[35.2])
c.room(38.25, D, 40.55, D + 2.0, "cabin", "deck", windows=[39.4])

if __name__ == "__main__":
    print("house", c.balance((0, 0)))
    c.write()
