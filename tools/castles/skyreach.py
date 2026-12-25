# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""What every house in Skyreach stands on (docs/DESIGN.md §4.7): a crag, with
cloud all round it. Ours is another crag."""
from castle import Castle

FOG = -4.0


def crag(cid, seed, x0, x1, top=1.5, camp=13.0, more=()):
    """A castle on a rock from x0 to x1. `more` is for smaller rocks: (x0, x1, top)."""
    c = Castle(cid, seed=seed)
    d = c.d
    d["realm"] = "skyreach"
    d["look"] = "tempest"
    d["wind"] = 0
    d["trebuchet"] = [0, 0]
    rocks = sorted([(x0, x1, top), *more])
    ground = [[-60, 0], [camp, 0]]
    was = camp
    for a, b, y in rocks:
        ground += [[was + 1.6, -11], [a - 1.4, -11], [a, y], [b, y]]
        d["water"].append({"x": [was + 0.55, a - 0.45], "y": FOG, "bottom": -11, "kind": "cloud"})
        was = b
    ground += [[was + 1.8, -11], [96, -11]]
    d["water"].append({"x": [was + 0.55, 96], "y": FOG, "bottom": -11, "kind": "cloud"})
    d["ground"] = ground
    return c
