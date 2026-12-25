# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Cuckoo Clock, sixth castle of Skyreach (docs/DESIGN.md §4.7).

Hook: when the clock strikes, everybody comes out, and then they all go in
again and shut the doors.

It strikes every quarter of a minute, more or less, and they stay out for half of that. Lead them, or
stop the clock while they are out: the pendulum hangs under the house, and
frost has always been bad for clocks. Stop it while they are in, and they are
in.
"""
from skyreach import crag

G = 1.5
c = crag("cuckoo-clock", 76, 26.6, 48.0, G)
d = c.d
d["name"] = "The Cuckoo Clock"
d["subtitle"] = "In which everybody comes out at once"
d["hook"] = "When the clock strikes, everybody comes out, and then they all go in again and shut the doors."
d["grievance"] = [
    "Uncle Eberhard built the largest clock in the world and moved the family into it.",
    "It strikes every quarter of a minute. He says that is more often than other clocks.",
    "I have not slept since Tuesday, Pip.",
]
d["verdict"] = "It is right twice a day now. That is a great improvement."
d["supply"] = {"boulder": -1, "frost": 2, "iron": 1}
d["par"] = {"gold": 5, "silver": 8, "bronze": 11}
S = {"style": "ashlar"}
X0, X1 = 32.6, 41.8
MID = (X0 + X1) / 2

# ------------------------------------------------------------ what it stands on ---
for x, w in ((36.1, 1.5), (40.6, 1.5)):
    c.wall(x, G, w, 4.6, 1.15, tough=3, heavy=1.4, **S)
Y = G + 4.6
c.on(MID, Y, X1 - X0 + 0.5, 0.6, "stone", style="cornice", id="base", tough=5, heavy=0.9)
# ------------------------------------------------------------------- the house ---
trays = []
F, y = [], Y + 0.6
# The ones below come out further, or they would never see any weather.
BY = (3.3, 1.9)
for i in range(2):
    F.append(y)
    H = 2.55
    for x in (35.0, 39.4):
        c.wall(x, y, 0.9, H, 0.85, tough=2.2, heavy=1.2, **S)
    top = f"c{i}"
    c.on(MID, y + H, X1 - X0 + 0.5, 0.42, "wood", style="floor", id=top, tough=5)
    for s, x in (("l", X0), ("r", X1)):
        side = -1 if s == "l" else 1
        c.on(x - side * 0.2, y, 0.34, 2.05, "wood", style="clock_door", tag="door", id=f"door_{s}{i}", tough=3.4)
        c.on(x - side * 0.2, y + 2.07, 0.4, 0.46, "wood", style="lintel", held=[top], tough=3)
        c.part(x - side * 1.12, y + 0.12, 1.25, 0.18, "wood", style="tray", tag="tray", id=f"tray_{s}{i}", static=True)
        trays.append({"part": f"tray_{s}{i}", "by": side * BY[i], "door": f"door_{s}{i}"})
    # What makes it go.
    c.on(37.2, y, 1.7, 1.7, "wood", style="clockwork", tough=1.4, tone=i)
    y += H + 0.42
F.append(y)
# ----------------------------------------------------------- the loft, and the roof ---
for x in (35.0, 39.4):
    c.wall(x, y, 0.55, 2.2, 1.1, "wood", style="post", tough=1.8)
c.on(37.2, y + 2.2, 6.4, 0.34, "wood", style="floor", id="c2", tough=2)
c.on(37.2, y + 2.54, 8.0, 3.3, "slate", shape="tri", style="roof", tough=2.2, heavy=0.5)
for x in (33.6, 40.8):
    c.on(x, y, 1.0, 0.5, "wood", style="crate")
# ---------------------------------------------------------------- the pendulum ---
PX, PY = 33.6, Y - 0.1
c.part(PX, PY - 3.05, 1.05, 1.05, "iron", shape="circle", radius=0.52, style="pendulum", tag="pendulum", id="bob", tough=0.3)
d["heights"] = {"clock": {"every": 14, "open": 7, "first": 5, "pendulum": "bob", "pivot": [PX, PY], "trays": trays}}
# ------------------------------------------------------------------- underneath ---
c.on(38.4, G, 1.0, 1.0, "wood", style="barrel")
c.on(30.0, G, 0.9, 0.9, "wood", style="crate")
c.on(43.6, G, 1.0, 1.0, "wood", style="barrel")
c.on(44.7, G, 1.0, 1.0, "wood", style="barrel")

UP = 0.21
c.actor("Cousin Adelbert", "royal", X0 + 1.12, F[0] + UP, look="adelbert", role="stand", height=1.6)
c.actor("Aunt Kunigunde", "royal", X0 + 1.12, F[1] + UP, look="kunigunde", role="stand", height=1.6)
c.actor("Aunt Walburga", "royal", X1 - 1.12, F[0] + UP, look="walburga", role="stand", height=1.6)
c.actor("Cousin Balduin", "royal", X1 - 1.12, F[1] + UP, look="balduin", role="stand", height=1.6)
c.actor("Uncle Eberhard", "royal", 36.6, F[2], look="eberhard", role="polish", height=1.6)
c.actor("Sir Gottfried", "knight", 28.6, G, look="knight", role="guard", height=1.6)
d["tells"] = [{"part": "bob", "ammo": ["frost"]}, {"part": "bob"}, {"part": "bob", "ammo": ["frost", "iron"]}]
for i in range(2):
    c.room(X0 + 0.2, F[i], 34.55, F[i] + 2.5, "study", f"c{i}")
    c.room(35.45, F[i], 38.95, F[i] + 2.5, "clockwork", f"c{i}")
    c.room(39.85, F[i], X1 - 0.2, F[i] + 2.5, "study", f"c{i}")
c.room(35.3, F[2], 39.1, F[2] + 2.2, "study", "c1", windows=[37.2])

if __name__ == "__main__":
    c.write()
