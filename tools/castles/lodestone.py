# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The Lodestone, third castle of Cinderreach (docs/DESIGN.md §4.6).

Hook: The smith keeps a lodestone as big as a cart, and anything made of iron
goes to it, whatever it was doing before.

It hangs between two towers over the roof of the smithy, with half the
smithy stuck to it. Iron shot bends towards it, round corners if need be. A
firepot spoils it for a while, and then the anvils remember that they are
anvils.
"""
from castle import Castle

c = Castle("lodestone", seed=63)
d = c.d
d["realm"] = "cinderreach"
d["name"] = "The Lodestone"
d["subtitle"] = "In which everybody is drawn together"
d["hook"] = "The smith keeps a lodestone as big as a cart, and anything made of iron goes to it, whatever it was doing before."
d["grievance"] = [
    "My best sword flew out of its scabbard and went to live with Uncle Idris.",
    "Then the spoons. Then Sir Ieuan, who was wearing his.",
    "Idris says that they are welcome to leave whenever they like.",
]
d["verdict"] = "I have my sword back. Also a great many horseshoes."
d["look"] = "embers"
d["wind"] = 0
d["trebuchet"] = [0, 0]
d["supply"] = {"boulder": -1, "iron": 3, "firepot": 1, "chain": 1, "keg": 1}
d["par"] = {"gold": 4, "silver": 6, "bronze": 9}
d["ground"] = [[-60, 0], [90, 0]]
ASHLAR = {"style": "ashlar"}


def tower(x0, x1, floors, name, tough):
    y, at = 0, []
    for i, h in enumerate(floors):
        at.append(y)
        y = c.storey((x0, x1), y, h, t=1.0 - 0.08 * i, course=h / 3, ids=f"{name}{i}", over=0.25, floor="stone" if i % 2 else "wood",
                     thick=0.34, wall=dict(tough=tough - 0.15 * i, heavy=1.2, **ASHLAR), slab=dict(tough=2.6))
    return at, y


# ------------------------------------------------------------- the two towers ---
L, LT = tower(26.4, 29.6, (3.0, 2.8), "l", 1.3)
R, RT = tower(41.4, 44.8, (3.0, 2.8, 2.7), "r", 1.25)
c.merlons(25.7, 27.0, LT, w=0.5, h=0.7, gap=0.3, tough=1.2)
c.on(29.5, LT, 0.5, RT - LT, "wood", style="post", id="gallows", tough=2.6, heavy=1.4)
c.merlons(44.1, 45.4, RT, w=0.5, h=0.7, gap=0.3, tough=1.2)
c.on(35.5, RT, 14.6, 0.55, "wood", style="great_beam", id="beam", tough=4.5, heavy=1.2)

# ---------------------------------------------- the stone, and what has joined it ---
M = (35.5, 6.9)
c.part(M[0], M[1], 2.5, 1.35, "stone", style="lodestone", tag="lodestone", id="stone", tough=9, heavy=0.8, damp=0.3, stiff=3)
for sx in (-0.9, 0.9):
    c.link("rope", "stone", (M[0] + sx, RT), (M[0] + sx, M[1] + 0.67), a="beam", chain=True, tough=4)
IRON = [
    (-0.75, -1.05, 1.0, 0.7, "anvil"), (0.35, -1.02, 0.95, 0.64, "anvil"), (1.65, -0.35, 0.72, 0.72, "pan"),
    (-1.62, -0.3, 0.7, 0.9, "breastplate"), (1.05, -0.98, 0.34, 0.6, "horseshoe"), (-1.6, 0.45, 0.62, 0.34, "horseshoe"),
]
for i, (x, y, w, h, st) in enumerate(IRON):
    c.part(M[0] + x, M[1] + y, w, h, "iron", style=st, tag="clinging", id=f"iron_{i}", held=["stone"], heavy=1.0, tough=1.5)

# ------------------------------------------------------- the smithy underneath ---
S = (32.2, 35.5, 38.8)
y = c.storey(S, 0, 3.0, t=0.85, course=1.0, ids=["s0", "s1"], over=0.4, wall=dict(tough=1.4, style="brick"), slab=dict(tough=0.9))
S1 = y
for a, b in ((S[0], S[1]), (S[1], S[2])):
    c.on((a + b) / 2, y, 3.2, 1.5, "slate", shape="tri", style="roof", tough=0.8, heavy=0.4)
c.on(33.4, 0, 1.0, 0.75, "iron", style="anvil", id="anvil", heavy=0.8)
c.on(37.8, 0, 1.0, 1.0, "wood", style="barrel")
c.on(28.6, L[1], 0.9, 1.5, "wood", style="shelves")
c.on(43.5, R[2], 1.6, 0.7, "wood", style="bed")
c.on(43.9, R[1], 0.9, 1.5, "wood", style="shelves")

c.actor("Uncle Idris", "royal", 34.7, 0, look="idris", role="forge", height=1.65, iron=True)
c.actor("Aunt Dilys", "royal", 36.9, 0, look="dilys", role="stand", height=1.65)
c.actor("Cousin Ifor", "royal", 28.3, LT, look="ifor", role="stand", height=1.5)
c.actor("Aunt Angharad", "royal", 42.6, R[1], look="angharad", role="read", height=1.6)
c.actor("Uncle Emlyn", "royal", 42.4, R[2], look="emlyn", role="stand", height=1.6)
c.actor("Sir Ieuan", "knight", 30.7, 0, look="knight", role="guard", height=1.6, iron=True)
d["tells"] = [{"part": "stone", "ammo": ["firepot"]}, {"link": 0, "ammo": ["chain", "iron"]}, {"part": "gallows"}]
d["cinder"] = {"magnet": {"part": "stone", "reach": 11.0, "pull": 46.0}}
c.room(S[0] + 0.45, 0, S[1] - 0.45, 3.0, "smithy", "s0")
c.room(S[1] + 0.45, 0, S[2] - 0.45, 3.0, "smithy", "s1")
for at, xs, n, looks in ((L, (26.4, 29.6), "l", ("store", "study")),
                         (R, (41.4, 44.8), "r", ("store", "study", "bedroom"))):
    for i, look in enumerate(looks):
        c.room(xs[0] + 0.5, at[i], xs[1] - 0.5, at[i] + (3.0, 2.8, 2.7)[i], look, f"{n}{i}",
               **({"windows": [sum(xs) / 2]} if i else {}))

if __name__ == "__main__":
    c.write()
