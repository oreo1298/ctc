# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The House of Cards, second castle of Skyreach (docs/DESIGN.md §4.7).

Hook: Aunt Walburga built it out of cards, in a gale, on a bet, and nobody has
breathed out since.

Nothing is fastened to anything. Two cards lean on each other, a third lies
across the tops, and the next storey stands on that. A void-stone inside takes
the whole hand; a boulder takes the cards it hits, and whatever was built on
them.
"""
import math

from skyreach import crag

G = 1.5
c = crag("house-of-cards", 72, 25.4, 51.6, G)
d = c.d
d["name"] = "The House of Cards"
d["subtitle"] = "In which nobody is to sneeze"
d["hook"] = "Aunt Walburga built it out of cards, in a gale, on a bet, and nobody has breathed out since."
d["grievance"] = [
    "Aunt Walburga won my summer palace at cards.",
    "Then she won the cards.",
    "She has five aces, Pip. I have counted them. She lives in one.",
]
d["verdict"] = "I believe that is called a full house. It was."
d["supply"] = {"boulder": -1, "void": 2, "iron": 1}
d["par"] = {"gold": 3, "silver": 5, "bronze": 8}
d["firm"] = 10
LONG, THICK, LEAN = 3.3, 0.2, 71.0
A = math.radians(LEAN)
OUT = LONG / 2 * math.cos(A) + THICK / 2 * math.sin(A)
UP = LONG / 2 * math.sin(A) + THICK / 2 * math.cos(A)
PITCH = 2.72
SUITS = "shdc"
n_card = 0


def card(x, y, rot, w, cid=None, **kw):
    """One card, `w` long. Its suit and pips are its number."""
    global n_card
    n_card += 1
    c.part(x, y, w, THICK, "card", style="card", tag="card", rot=rot, of=f"{SUITS[n_card * 7 % 4]}{n_card * 5 % 13 + 1}",
           **({"id": cid} if cid else {}), **kw)


def pair(x, y):
    card(x - OUT, y + UP, LEAN, LONG)
    card(x + OUT, y + UP, -LEAN, LONG)


def house(name, x0, rows):
    """A pyramid of pairs. Returns the height of every storey and where the
    middle of a pair is."""
    y, floors = G, []
    at = lambda r, k: x0 + (k - (rows - r - 1) / 2) * PITCH
    for r in range(rows):
        n = rows - r
        floors.append(y)
        for k in range(n):
            pair(at(r, k), y)
        y += 2 * UP
        for k in range(n - 1):
            card((at(r, k) + at(r, k + 1)) / 2, y + THICK / 2, 0, PITCH - 0.02, cid=f"{name}{r}{k}")
        y += THICK
    return floors, at


F, big = house("b", 34.0, 4)
_, small = house("s", 45.6, 3)

# ---------------------------------------------------------------- the bookends ---
for x, h in ((27.6, 2), (40.45, 3)):
    c.wall(x, G, 1.3, 1.1 * h, 1.1, style="ashlar", tough=2.2, heavy=1.4)
    c.on(x, G + 1.1 * h, 1.7, 0.36, "stone", style="cornice", tough=2, heavy=1.2)
# What is left of the pack.
for i in range(5):
    c.on(50.6, G + i * 0.24, 1.2, 0.24, "card", style="pack", heavy=1.4)

c.actor("Aunt Walburga", "royal", big(2, 1), F[2], look="walburga", role="read", height=1.6)
c.actor("Cousin Adelbert", "royal", big(1, 0), F[1], look="adelbert", role="stand", height=1.6)
c.actor("Uncle Eberhard", "royal", big(0, 2), F[0], look="eberhard", role="stand", height=1.6)
c.actor("Aunt Irmgard", "royal", small(1, 1), F[1], look="irmgard", role="stand", height=1.6, flip=True)
c.actor("Cousin Roswitha", "royal", small(0, 0), F[0], look="roswitha", role="stand", height=1.6)
c.actor("Uncle Ruprecht", "royal", small(2, 0), F[2], look="ruprecht", role="proud", height=1.95)
c.actor("Sir Gottfried", "knight", 26.3, G, look="knight", role="guard", height=1.6)
d["heights"] = {"cards": True}
d["tells"] = [{"part": "b11", "ammo": ["void"]}, {"part": "b01", "ammo": ["void"]}, {"part": "s01", "ammo": ["void"]}]

if __name__ == "__main__":
    c.write()
