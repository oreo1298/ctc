# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The king's mother's side, who live in the north and like it there.

Wool, fur, and more wool. Used by `cast.py`.
"""
import math

import numpy as np

from body import Body, smooth
import relatives
import cast
from cast import AND, OR, SUM, beard, brows, flat_ears, head_shape, hose, mane, moustache, mop, rot, shoe
from relatives import apron, coronet, felt_hat, fringe, jerkin, kerchief, mantle, purse, round_neck, since, spectacles
from wardrobe import finer, grid, tris, unit

CREAM, RED, INK, MOSS = (.70, .65, .54), (.40, .10, .085), (.10, .135, .20), (.20, .235, .16)
GREY, SLATE, PALE, RUST = (.36, .36, .35), (.17, .205, .235), (.52, .58, .60), (.42, .21, .11)
SEAL, BEARSKIN, HARE = (.21, .20, .195), (.20, .135, .09), (.76, .74, .69)
dim = lambda c, k: tuple(np.array(c) * k)


class Person(relatives.Person):
    def add(self, mat, v, t, uv, w, tint=(1, 1, 1), *rest, **more):
        """Washed in melted snow since before anybody here was born."""
        if mat in ("linen", "wool", "velvet"):
            c = np.asarray(tint, float); grey = c.mean(-1, keepdims=True); tint = (c * .62 + grey * (1.02, 1.0, .94) * .38) * .88
        return super().add(mat, v, t, uv, w, tint, *rest, **more)


def top(p, mat, tint, off=.032, **more):
    """Thick enough to stand up by itself."""
    cast.top(p, mat, tint, off, **{"loose": .036, **more, "folds": .012})


def gown(p, mat, tint, waist=1.09, hem=.05, folds=13, flare=.12, belt=None, buckle="bronze", collar=1.40):
    top(p, mat, tint, .026, tie=waist, collar=collar); p.skirt(mat, waist, hem, .024, flare, folds, tint, m=50 if hem < .3 else 34)
    if belt: p.belt(waist, .038, .030, belt, buckle)


def strip(p, path, wide, tint, bone="spine_03", thick=.006, mat="wool"):
    """A flat piece of cloth hanging down, broad side to the front."""
    a = np.linspace(0, math.tau, 13)[:-1]; R = [np.array(q) + np.stack([np.cos(a) * w, np.sin(a) * thick, 0 * a], 1) for q, w in zip(path, np.broadcast_to(wide, (len(path),)))]
    v, q, uv = grid(R); p.add(mat, v, q, uv, bone, tint)


# -------------------------------------------------------------- shared pieces ---
def zigzag(p, n, z, tint, tall=.010, amp=.014, teeth=22, spread=9.0):
    """A knitted zigzag round everything sewn since part `n`."""
    def f(v):
        a = np.arctan2(v[:, 0], -(v[:, 1] - .01)) / math.tau * teeth
        return np.minimum(tall - abs(v[:, 2] - z - amp * (abs((a % 1) * 2 - 1) * 2 - 1)), spread - abs(v[:, 0]))
    for q in list(since(p, n)):
        if not len(q["v"]) or not q["v"][:, 2].min() < z < q["v"][:, 2].max(): continue
        # A skirt is woven too coarsely to show a zigzag: smaller triangles where it goes.
        t = q["t"].reshape(-1, 3); t = t[(abs(q["v"][t][:, :, 2] - z) < amp + tall + .03).any(1)]; d = [q[k] for k in ("v", "n", "uv", "w", "c")]
        for _ in range(2): t, *d = finer(t, *d)
        p.overlay({**q, "t": t, **dict(zip(("v", "n", "uv", "w", "c"), d))}, f, .0050, tint)


def bands(p, n, z, tints, tall=.012, gap=.012, spread=9.0):
    for k, tint in enumerate(tints):
        h = z + k * (tall + gap)
        for q in list(since(p, n)):
            if len(q["v"]) and q["v"][:, 2].min() < h < q["v"][:, 2].max(): p.overlay(q, lambda v: np.minimum(tall * .5 - abs(v[:, 2] - h), spread - abs(v[:, 0])), .0046, tint)


def pattern(p, n, z, light=CREAM, dark=RED, spread=9.0):
    """Two lines, a zigzag, two lines: the way her mother did it."""
    bands(p, n, z - .045, (dark, light), spread=spread); zigzag(p, n, z, light, spread=spread); bands(p, n, z + .032, (light, dark), spread=spread)


def shawl(p, tint, size=1.18, drop=.08, waves=.010, clear=.022):
    """Lies over everything that was put on before it, instead of through it."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    worn = [q for q in p.parts if len(q["v"]) and q["v"][:, 2].max() > 1.2 and q["v"][:, 2].min() > .8 and q["mat"] != "hair"]; trees = [BVHTree.FromPolygons(q["v"].tolist(), np.asarray(q["t"]).reshape(-1, 3).tolist()) for q in worn]
    mantle(p, "wool", tint, size, drop, waves); q = p.parts[-1]; v = q["v"]; t = np.asarray(q["t"]).reshape(-1, 3); c = np.array((0, .01, 1.22)); e = np.unique(np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1), axis=0); deg = np.bincount(e.ravel(), minlength=len(v))[:, None]
    for lap in range(5):
        for i, x in enumerate(v):
            for tree in trees:
                at, m, _, far = tree.find_nearest(Vector(x), .12)
                if at is None: continue
                at, m = np.array(at), np.array(m); out = unit((at - c) * (1, 1, .6)); m = m if m @ out > 0 else -m; d = (x - at) @ m
                if d < clear: x = x + m * (clear - d)
            v[i] = x
        if lap < 4:
            k = np.zeros_like(v); np.add.at(k, e[:, 0], v[e[:, 1]]); np.add.at(k, e[:, 1], v[e[:, 0]]); v[:] = v * .6 + k / deg * .4
    g = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); N = np.zeros_like(v)
    for k in range(3): np.add.at(N, t[:, k], g)
    q["n"] = unit(N)


def neck_line(p, wide=.022, out=.108, up=.055, dip=.030, gap=0):
    s = p.J["upperarm_l"]; a = np.radians(np.linspace(gap, 360 - gap, 40))
    return [(math.sin(t) * (s[0] - wide), .012 - math.cos(t) * out, s[2] + up - dip * max(0, math.cos(t)) ** 1.5) for t in a]


def fur_collar(p, tint, r=.040, count=2400, length=.034, **line):
    p.fur(neck_line(p, **line), r, count, length, tint, width=.012)


def fur_hem(p, z, r, tint, count=1700, length=.030):
    """Round the bottom of whatever hangs there already."""
    v = np.concatenate([q["v"][abs(q["v"][:, 2] - z) < .05] for q in p.parts if abs(q["v"][:, 2] - z).min() < .05]); a = np.arctan2(v[:, 0], -v[:, 1]); R = np.hypot(v[:, 0], v[:, 1]); line = []
    t = np.linspace(-math.pi, math.pi, 40); far = np.array([np.max(np.where(abs((a - k + math.pi) % math.tau - math.pi) < .16, R, .05)) for k in t]); far = (far + np.roll(far, 1) + np.roll(far, -1)) / 3; far[-1] = far[0]
    line = [(math.sin(k) * f, -math.cos(k) * f, z) for k, f in zip(t, far)]
    p.fur(line, r, count, length, tint, width=.012)


def fur_hat(p, tint, cloth, tall=.080, flaps=.0, r=.026, count=1500, tilt=(-5, 3), low=.070, length=.026):
    """Warm. `flaps`: how far the ears hang down."""
    c, w, d, t = head_shape(p); w, d = w + .010, d + .010; at = c + (0, .004, t - low); turn = rot("x", tilt[0]) @ rot("y", tilt[1])
    p.lathe("wool", [(1.0, -.020), (1.05, .010), (1.04, .040), (.95, .045 + tall * .5), (.70, .045 + tall * .86), (.34, .045 + tall), (0, .047 + tall)], at, "head", cloth, 44, w, d, turn)
    a = np.linspace(0, math.tau, 34); ring = np.stack([np.sin(a) * (w + r * .55), -np.cos(a) * (d + r * .55), .012 + 0 * a], 1) @ turn.T + at
    p.fur(ring, r, count, length, tint, width=.010)
    if flaps:
        for s in (-1, 1):
            q = c + (s * (w + .012), .006, t - low - .010); path = [q + (0, 0, 0), q + (s * .006, -.004, -flaps * .5), q + (s * .002, -.010, -flaps)]
            p.tube("wool", path, [.030, .030, .018], "head", cloth, 12, .32); p.fur(path, .022, int(5200 * flaps), length * .9, tint, width=.010)
            p.tube("leather", [path[-1], path[-1] + (s * .004, -.010, -.030), path[-1] + (s * .001, -.012, -.070)], .0022, "head", (.30, .21, .13), 5)
    return at, w + r, d + r


def scarf(p, tints, turns=2, tail=1, r=.024, long=.42, stripe=.045):
    """Longer than its owner, usually."""
    s = p.J["upperarm_l"]
    for k in range(turns):
        a = np.linspace(0, math.tau, 40); up = .046 + .034 * k; out = .100 - .006 * k; wide = .048 + .012 * k
        p.tube("wool", np.stack([np.sin(a) * (s[0] - wide), .014 - np.cos(a) * out, s[2] + up - .026 * np.maximum(0, np.cos(a)) + .006 * np.sin(a * 3 + k)], 1), r + .003 * np.sin(a * 5 + k), "spine_03", tints[k % len(tints)], 11, .85)
    if tail:
        x = .055 * tail; y = min(q["v"][(abs(q["v"][:, 0] - x) < .04) & (q["v"][:, 2] > 1.0) & (q["v"][:, 2] < 1.36), 1].min() for q in p.parts if ((abs(q["v"][:, 0] - x) < .04) & (q["v"][:, 2] > 1.0) & (q["v"][:, 2] < 1.36)).any()) - .012
        z = np.linspace(s[2] + .030, s[2] + .010 - long, 40); m = len(p.parts); strip(p, np.stack([x + tail * .03 * (z[0] - z) / long, y - .012 * np.sin((z[0] - z) / long * 5) + .030 * np.exp((z - z[0]) * 40), z], 1), [.030 + .012 * min(1, k / 12) for k in range(40)], tints[0], thick=.008)
        if len(tints) > 1: relatives.dye(p.parts[-1], tints[1], lambda v: ((z[0] - v[:, 2]) % (stripe * 2) > stripe) * 1.0)
        for k in range(7):
            q = np.array([x + tail * .03 + (k - 3) * .012, y - .010, z[-1] + .004]); p.tube("wool", [q, q + (.001 * (k - 3), -.002, -.022), q + (.002 * (k - 3), 0, -.046)], [.0036, .0036, .0024], "spine_03", tints[0], 5)


def bun(p, tint, at=(0, .10, 1.655), r=.036, count=260, needles=0):
    c, w, d, t = head_shape(p); q = np.array([at[0], c[1] + d + r * .30, at[2] - 1.65 + t - .055])
    p.lathe("wool", [(0, -r), (r * .7, -r * .72), (r, 0), (r * .72, r * .7), (0, r * .96)], q, "head", dim(tint, .8), 20)
    for k in range(5):
        a = np.linspace(0, math.tau, 26); turn = rot("x", 60 + k * 14) @ rot("y", k * 31); p.fur(np.stack([np.cos(a) * r * .9, np.sin(a) * r * .9, 0 * a], 1) @ turn.T + q, .008, count // 5, .020, tint, width=.008)
    for k in range(needles):
        s = 1 if k % 2 else -1; e = np.array([s * .095, .012 - .02 * k, .050]); p.tube("wood", [q - e, q + e], .0032, "head", (.72, .60, .42), 7); p.lathe("wood", [(0, -.007), (.0075, 0), (0, .007)], q + e, "head", (.55, .16, .12), 10)
    return q


def braid(p, start, way, long, tint, r=.017, turns=9, ribbon=RED, bone="spine_03"):
    """Three strands, over and under. `way`: which side, and how far forward it hangs."""
    n = 60; k = np.linspace(0, 1, n); fall = np.stack([start[0] + way[0] * np.sin(k * 1.6) * .05, start[1] + way[1] * np.minimum(k * 3.2, 1) ** 1.3, start[2] - long * k], 1)
    for j in range(3):
        a = k * turns * math.pi + j * math.tau / 3; path = fall + np.stack([np.sin(a) * r * .75, np.sin(a * 2) * r * .36, 0 * k], 1) * (1 - .35 * k)[:, None]
        p.tube("wool", path, r * .72 * (1 - .35 * k), bone, dim(tint, [.92, 1.02, .84][j]), 8)
    p.fur(fall, r * .72, int(220 * long / .3), .012, dim(tint, .95), width=.005); p.tube("linen", [fall[-1] + (0, 0, .012), fall[-1]], r * .9, bone, ribbon, 9); p.fur([fall[-1], fall[-1] - (0, 0, .03)], r * .5, 60, .03, tint, width=.007)


def mitten_cuffs(p, tint):
    for e, s in (("l", 1), ("r", -1)):
        a, b = p.J[f"lowerarm_{e}"], p.J[f"hand_{e}"]; d = unit(b - a); q = b - d * .035; u = unit(np.cross(d, (0, 0, 1.0))); v = np.cross(d, u); t = np.linspace(0, math.tau, 16); p.fur(q + np.outer(np.cos(t), u) * .034 + np.outer(np.sin(t), v) * .034, .016, 420, .020, tint, width=.009)


def icicles(p, count, z=(1.44, 1.50), wide=.040, longest=.05):
    """In a beard. They stop when one is indoors, which in this family is never."""
    P, N, C, near = p.roots(lambda c: smooth(wide, wide * .7, abs(c[:, 0])) * (c[:, 2] > z[0]) * (c[:, 2] < z[1]) * (c[:, 1] < -.10), count)
    for q, m in zip(P, N):
        l = longest * p.rng.uniform(.5, 1); at = q + m * .030 + (0, -.006, -.022); p.lathe("gem", [(.0008, -l), (.0030, -l * .4), (.0044, 0), (0, .003)], at, "head", (.62, .74, .80), 7)


# -------------------------------------------------------------------- people ---
def frode(base, rest):
    """Uncle Frode, who built it out of ice, because ice is free."""
    p = Person(base, rest, Body(base, fat=.55, belly=.9, wide=.5, neck=.6, cheeks=1.0, bulb=1.0, nose_wide=.5, double=.5, sag=.5, lids=4, ears=.3), 61)
    hair = (.72, .64, .47); blue = (.205, .255, .295)
    hose(p, SLATE); shoe(p, (.34, .25, .17), .22); n = len(p.parts); gown(p, "wool", blue, 1.02, .40, 11, .10, belt=None); pattern(p, n, .60, CREAM, RED)
    p.belt(1.02, .040, .052, (.28, .19, .12)); fur_hem(p, .41, .026, HARE); fur_collar(p, HARE, .046, 3000, .034, gap=0); mitten_cuffs(p, HARE)
    beard(p, 820, .19, hair, .013, .16, .35, .012); moustache(p, 130, .075, hair, .7); icicles(p, 12); brows(p, hair, 90, .022, .007, .7)
    fur_hat(p, HARE, blue, .070, .085); coronet(p, (-8, 5), .034, .034, up=.022); p.eyes((.34, .46, .54), .5); p.teeth((.74, .68, .54))
    return p, dict(tone=(0.754, 0.522, 0.441), hair=hair, beard=hair, scalp=None, age=.6, grime=.2, red=1.9, seed=61), None


def sigrun(base, rest):
    """Aunt Sigrun, who has not been warm since the wedding and does not hold with it."""
    p = Person(base, rest, Body(base, .95, wide=-.15, limbs=-.2, bust=.15, hollow=.8, nose_long=.5, brow=.3, jaw=.4, chin=.4, sag=.5, lids=7, lips=-.2), 62)
    hair = (.66, .63, .57); steel = (.235, .275, .290)
    shoe(p, (.30, .24, .20)); n = len(p.parts); gown(p, "wool", steel, 1.10, .04, 13, .11, belt=None); pattern(p, n, .22, PALE, INK); p.belt(1.10, .032, .034, (.20, .15, .11))
    p.cloak("wool", INK, .12, 62, 1.0, lining=("wool", dim(HARE, .7))); fur_collar(p, HARE, .042, 2800, .034, gap=14)
    mane(p, 420, .12, hair, .015, .03, puff=.003)
    s = p.J["upperarm_l"]
    for e in (-1, 1): braid(p, (e * .078, -.010, 1.530), (e, -.135), .50, hair, .018, 11, RED)
    c, w, d, t = head_shape(p); a = np.linspace(0, math.tau, 40); p.tube("wool", np.stack([np.sin(a) * (w + .010), -np.cos(a) * (d + .010), .004 * np.sin(a * 11)], 1) @ rot("x", -5).T + c + (0, .002, t - .066), .012, "head", RED, 9, .8); coronet(p, (-3, 2), .012, .036, up=.056)
    brows(p, dim(hair, .8), 54, .015, .005); p.eyes((.42, .50, .54), .15); p.teeth()
    return p, dict(tone=(0.764, 0.594, 0.522), hair=hair, scalp=(.56, .50, .44), age=.6, grime=0, red=.9, lips=(.60, .32, .30), seed=62), None


def arvid(base, rest):
    """Cousin Arvid. His grandmother knits, he wears it. All of it."""
    p = Person(base, rest, Body(base, wide=-.5, limbs=-.5, hollow=.2, cheeks=.4, nose_long=.3, chin=-.2, neck=-.5, lids=1, ears=1.0), 63)
    hair = (.66, .46, .22)
    hose(p, (.25, .22, .19)); shoe(p, (.36, .26, .17), .14); n = len(p.parts)
    top(p, "wool", RED, .034, tie=.92, loose=.040, collar=1.41); p.skirt("wool", .95, .74, .034, .03, 9, RED, m=22)
    pattern(p, n, 1.20, CREAM, INK); zigzag(p, n, 1.05, CREAM, .008, .010, 26); bands(p, n, .775, (CREAM, INK, CREAM), .014, .010)
    scarf(p, (MOSS, CREAM), 2, 1, .028, .62)
    mop(p, 420, .085, hair, curl=.35); c, w, d, t = head_shape(p); at = c + (0, .004, t - .072); turn = rot("x", -9) @ rot("y", 7)
    for tint, prof in ((INK, [(1.0, -.012), (1.06, -.008), (1.07, .018), (1.02, .022)]), (CREAM, [(1.02, .020), (1.03, .044), (.99, .048)]), (RED, [(1.0, .046), (.94, .080), (.72, .118), (.38, .140), (0, .144)])): p.lathe("wool", prof, at, "head", tint, 44, w + .010, d + .010, turn)
    q = turn @ np.array([0, 0, .160]) + at; p.fur([q - (.012, 0, 0), q + (.012, 0, 0)], .020, 420, .022, CREAM, width=.009); coronet(p, (-10, 9), .022, .032, up=.030)
    brows(p, dim(hair, .8), 44, .014, .0045); p.eyes((.30, .44, .50), .1); p.teeth()
    return p, dict(tone=(0.791, 0.603, 0.522), hair=hair, scalp=(.46, .30, .14), freckles=1.0, age=0, grime=.1, red=1.6, seed=63), None


def linnea(base, rest):
    """Cousin Linnea, curator. She has given every one of them a name."""
    p = Person(base, rest, Body(base, .95, wide=-.4, limbs=-.4, bust=.1, hollow=.3, nose_long=.5, chin=-.1, neck=-.3, lids=3, lips=.1), 64)
    hair = (.30, .20, .12); ash = (.40, .45, .47)
    shoe(p, (.26, .20, .17)); n = len(p.parts); gown(p, "wool", ash, 1.12, .05, 14, .10, belt=(.22, .16, .12)); zigzag(p, n, .17, CREAM, .007, .012, 30); bands(p, n, .115, (INK, CREAM), .010, .010)
    n = len(p.parts); shawl(p, dim(RUST, .95), 1.14, .06, .008); bands(p, n, p.parts[n]["v"][:, 2].min() + .030, (CREAM, INK, CREAM), .009, .009); round_neck(p, dim(RUST, .95), .024, .050)
    mane(p, 420, .06, hair, .014, .04, puff=.003); bun(p, hair, r=.040, needles=0); spectacles(p); coronet(p, (-5, 5), .006, .032)
    brows(p, hair, 50, .014, .0045); p.eyes((.28, .34, .30), .15); p.teeth()
    return p, dict(tone=(0.764, 0.585, 0.504), hair=hair, scalp=(.22, .15, .09), age=.12, grime=0, red=1.0, freckles=.3, seed=64), None


def ragnar(base, rest):
    """Great-Uncle Ragnar, who was at a battle once. He keeps the hat."""
    p = Person(base, rest, Body(base, wide=.9, limbs=.7, fat=.2, belly=.4, neck=.6, brow=.9, jaw=.6, nose_long=.6, hook=.5, nose_wide=.4, hollow=.5, sag=1.0, lids=7, ears=.6), 65)
    hair = (.62, .60, .56); wool = (.250, .215, .175)
    hose(p, (.24, .21, .18)); shoe(p, (.30, .22, .15), .22); n = len(p.parts); top(p, "wool", wool, .032, tie=1.03); p.skirt("wool", 1.03, .50, .024, .09, 11, wool); bands(p, n, .535, (RED, CREAM), .014, .012); p.belt(1.03, .036, .060, (.25, .17, .11), "gold")
    p.cloak("wool", (.17, .15, .13), .30, 66, 1.12, lining=("wool", dim(BEARSKIN, 1.1))); fur_collar(p, BEARSKIN, .060, 3600, .050, gap=20, up=.040)
    c, w, d, t = head_shape(p); at = c + (0, .004, t - .078); turn = rot("x", -6) @ rot("y", 4); W, D = w + .014, d + .014; prof = [(1.0, 0), (1.04, .002), (1.04, .026), (1.0, .028), (.97, .060), (.80, .098), (.44, .122), (.06, .132), (0, .140)]
    was, p.now = p.now, "Crown"; p.lathe("iron", prof, at, "head", (.62, .60, .57), 48, W, D, turn)
    for k in range(10):
        a = math.tau * k / 10; p.lathe("iron", [(0, -.004), (.0055, 0), (0, .005)], turn @ np.array([math.sin(a) * W * 1.05, -math.cos(a) * D * 1.05, .014]) + at, "head", (.75, .70, .60), 8)
    # One horn. He knows. He was there.
    for s, l in ((1, 1.0), (-1, .30)):
        k = np.linspace(0, l, 12); path = np.stack([s * (W * .96 + .085 * np.sin(k * 1.7)), 0 * k + .004, .050 + .115 * k ** 1.6], 1) @ turn.T + at; p.tube("leather", path, .021 * (1 - .82 * k ** 1.3) * (1 if s > 0 else 1.0), "head", (.70, .62, .47), 12)
        p.lathe("iron", [(.026, -.004), (.027, 0), (.026, .008), (0, .008)], turn @ np.array([s * W * .97, .004, .050]) + at, "head", (.6, .58, .54), 16, turn=turn @ rot("y", 84 * s))
    p.now = was; coronet(p, (-4, 6), .016, .032, up=.050)
    mane(p, 380, .20, hair, .016, .08, puff=.004); beard(p, 640, .13, hair, .014, .14, .4, .012); moustache(p, 120, .10, hair, .9); brows(p, hair, 100, .026, .008, .9)
    for e in (-1, 1): braid(p, (e * .024, -.150, 1.445), (e * .4, -.030), .24, hair, .015, 7, RED if e > 0 else INK)
    # The patch: over the left one, usually.
    v = p.b.eye["l"][0]; q = v.mean(0); y = v[:, 1].min(); p.lathe("leather", [(0, .008), (.012, .0065), (.0225, .001), (.0235, -.003)], (q[0] + .002, y - .009, q[2]), "head", (.12, .095, .08), 24, 1, 1.05, rot("x", 90) @ rot("z", 0))
    p.tube("leather", [(q[0] - .018, y - .008, q[2] + .010), (.002, -.155, 1.612), (-.045, -.128, 1.632), (-w * .98, -.040, 1.640)], .0028, "head", (.12, .095, .08), 6); p.tube("leather", [(q[0] + .020, y - .004, q[2] + .002), (w * .92, -.078, 1.570), (w * 1.03, -.030, 1.572)], .0028, "head", (.12, .095, .08), 6)
    p.eyes((.40, .46, .48), .5); p.teeth((.66, .58, .44), (1,))
    return p, dict(tone=(0.699, 0.495, 0.405), hair=hair, beard=hair, scalp=(.50, .44, .38), age=1.0, grime=.5, red=1.2, seed=65), None


def hedvig(base, rest):
    """Dame Hedvig, who has been catching the same fish for eleven years."""
    p = Person(base, rest, Body(base, .9, fat=.35, belly=.3, wide=.35, limbs=.4, bust=.1, cheeks=.7, bulb=.4, jaw=.3, sag=.6, lids=8, double=.3), 66)
    hair = (.42, .38, .33); seal = SEAL
    hose(p, (.23, .21, .19)); shoe(p, (.27, .23, .20), .24); n = len(p.parts); top(p, "velvet", seal, .034, tie=1.02); p.skirt("velvet", 1.03, .44, .032, .10, 9, seal, m=36, stiff=.6); hem = (.62, .52, .38)
    bands(p, n, .475, (hem, dim(seal, .5), hem), .014, .008); zigzag(p, n, 1.255, hem, .006, .010, 28); p.belt(1.03, .042, .040, (.40, .29, .18), None)
    fur_collar(p, (.40, .37, .33), .050, 3000, .036, gap=0, up=.050); mitten_cuffs(p, (.40, .37, .33))
    # Lunch. Or bait: she has not decided.
    y = min(q["v"][(abs(q["v"][:, 0] - .10) < .03) & (abs(q["v"][:, 2] - .95) < .08), 1].min() for q in since(p, n) if ((abs(q["v"][:, 0] - .10) < .03) & (abs(q["v"][:, 2] - .95) < .08)).any()) - .020
    for k, x in enumerate((.085, .130)):
        at = (x, y + .006 * k, .905 - .02 * k); p.tube("rope", [(x, y + .006, 1.03), (x, y, .985)], .003, "pelvis", (.55, .45, .30), 5); p.lathe("leather", [(0, -.095), (.010, -.090), (.020, -.055), (.024, -.010), (.018, .040), (.007, .068), (.017, .086), (0, .082)], at, "pelvis", (.50, .53, .54), 14, 1, .5); p.lathe("gem", [(0, -.003), (.004, 0), (0, .003)], (x + .008, y - .010 + .006 * k, .838 - .02 * k), "pelvis", (.05, .04, .03), 7)
    kerchief(p, RED, 1.44, 74); fur_hat(p, (.40, .37, .33), (.30, .25, .20), .055, .0, .024, 1300, (-8, -4), .060); coronet(p, (6, 4), .032, .032, up=.014)
    brows(p, hair, 62, .016, .006, .3); p.eyes((.30, .36, .38), .4); p.teeth((.70, .62, .48))
    return p, dict(tone=(0.672, 0.459, 0.369), hair=hair, scalp=hair, age=.7, grime=.6, red=1.7, seed=66), None


def torsten(base, rest):
    """Uncle Torsten, removals. Nothing has ever been broken that was not broken already."""
    p = Person(base, rest, Body(base, wide=1.0, limbs=1.0, fat=.25, belly=.5, neck=1.0, jaw=.9, chin=.3, brow=.5, bulb=.5, cheeks=.5, sag=.2, lids=4), 67)
    hair = (.40, .22, .10)
    hose(p, (.27, .24, .19)); shoe(p, (.33, .24, .16), .22); n = len(p.parts); top(p, "wool", MOSS, .032, tie=1.02); pattern(p, n, 1.215, CREAM, RUST); m = len(p.parts); p.skirt("wool", 1.02, .60, .026, .07, 10, MOSS)
    apron(p, m, (.36, .25, .16), 1.0, .36, .8, .12, "leather"); p.belt(1.03, .040, .060, (.30, .20, .12)); purse(p, 1.0, -1)
    # A rope, in case.
    s = p.J["upperarm_l"]
    for k in range(4):
        a = np.linspace(0, math.tau, 48); off = .012 * k; v = np.stack([-.015 + np.sin(a) * (.185 + off * .3) * .92, .010 - np.cos(a) * (.165 + off), 1.205 + np.sin(a) * (.215 + off * .6) + .010 * k], 1); v = p.outside(v, .046 + .010 * (k % 2)); w = p.cling(v); p.tube("rope", v, .0095, "spine_03", dim((.62, .50, .32), .86 + .06 * k), 7); p.parts[-1]["w"] = np.repeat(w, len(p.parts[-1]["v"]) // len(v), 0) if len(p.parts[-1]["v"]) % len(v) == 0 else p.parts[-1]["w"]
    round_neck(p, RUST, .030, .052); fur_hat(p, (.34, .23, .14), (.27, .21, .15), .070, .075, .026, 1500, (-7, 6)); coronet(p, (9, 5), .034, .034, up=.020)
    fringe(p, 180, .07, hair, 1.60); moustache(p, 260, .105, hair, .55, .012, .14); beard(p, 260, .020, hair, .010, .1, .7, .004); brows(p, hair, 80, .020, .007, .5); p.eyes((.30, .28, .16), .3); p.teeth((.74, .66, .52))
    return p, dict(tone=(0.708, 0.495, 0.405), hair=hair, scalp=hair, stubble=.7, age=.4, grime=.7, red=1.6, seed=67), None


def solveig(base, rest):
    """Aunt Solveig. Shh."""
    p = Person(base, rest, Body(base, .95, wide=-.2, bust=.3, fat=.1, cheeks=.4, hollow=.3, nose_long=.2, lids=2, sag=.4, lips=.3), 68)
    hair = (.55, .40, .24); lilac = (.330, .275, .335)
    shoe(p, (.60, .56, .48)); n = len(p.parts); gown(p, "wool", lilac, 1.12, .05, 13, .12, belt=None); pattern(p, n, .20, CREAM, INK)
    n = len(p.parts); shawl(p, CREAM, 1.16, .10, .010); low = p.parts[n]["v"][:, 2].min(); bands(p, n, low + .028, (lilac, dim(PALE, .8), lilac), .010, .010); zigzag(p, n, low + .100, lilac, .006, .010, 34)
    scarf(p, (CREAM, lilac), 2, 0, .026)
    mane(p, 640, .22, hair, .016, .10, puff=.006); coronet(p, (-4, 6), .004, .034)
    # Ear muffs: she can still hear you.
    c, w, d, t = head_shape(p); a = np.linspace(-1.62, 1.62, 26); p.tube("leather", np.stack([np.sin(a) * (w + .016), .018 + 0 * a, (t - 1.565 + .012) * np.cos(a) + 1.565], 1), .006, "head", (.34, .24, .16), 8, .6)
    for e in (-1, 1):
        k = np.linspace(0, math.tau, 14); at = np.array([e * (w + .020), .004, 1.555]); p.lathe("wool", [(0, -.012), (.030, -.010), (.034, 0), (.026, .012), (0, .016)], at, "head", dim(HARE, .8), 18, turn=rot("y", 90 * e)); p.fur(at + np.stack([0 * k + e * .004, np.cos(k) * .018, np.sin(k) * .018], 1), .020, 620, .022, HARE, width=.009)
    brows(p, dim(hair, .7), 52, .015, .005); p.eyes((.36, .44, .36), .1); p.teeth()
    return p, dict(tone=(0.773, 0.603, 0.522), hair=hair, scalp=(.42, .30, .18), age=.4, grime=0, red=1.0, lips=(.62, .32, .30), seed=68), None


def bjarne(base, rest):
    """Cousin Bjarne, sculptor. Lets rooms. Has not mentioned who to."""
    p = Person(base, rest, Body(base, wide=.3, limbs=.3, fat=.4, belly=.7, cheeks=.8, bulb=.8, nose_wide=.4, double=.4, lids=3, ears=.5), 69)
    hair = (.34, .24, .15); coat = (.285, .225, .165)
    hose(p, (.25, .23, .21)); shoe(p, (.34, .25, .17), .20); n = len(p.parts); top(p, "wool", coat, .038, tie=1.0, loose=.044); p.skirt("wool", 1.0, .52, .032, .08, 10, coat); p.belt(1.0, .042, .044, (.24, .17, .11))
    # Shaggy all over: it was somebody else's coat first.
    for z in np.linspace(.58, .92, 4): fur_hem(p, z, .012, dim(BEARSKIN, 1.35), 900, .060)
    fur_hem(p, .53, .022, dim(BEARSKIN, 1.35), 1500, .050); fur_collar(p, dim(BEARSKIN, 1.35), .054, 3400, .050, gap=0, up=.044); mitten_cuffs(p, dim(BEARSKIN, 1.35))
    scarf(p, (RED, CREAM), 1, -1, .024, .40)
    mop(p, 520, .10, hair, curl=.30); at, w, d = fur_hat(p, dim(BEARSKIN, 1.35), (.33, .27, .20), .060, .0, .026, 1500, (-9, -6)); coronet(p, (7, 6), .034, .032, up=.018)
    # A spare nose, for whoever needs one next.
    q = at + (-w * .72, -d * .70, .020); e = unit(np.array([-.35, -.25, 1.0])); k = np.linspace(0, 1, 9); p.tube("linen", [q + e * .13 * t for t in k[::-1]], [.0125 * (1 - .85 * (1 - t) ** 1.1) + .0012 * math.sin(t * 40) for t in k], "head", (.80, .34, .08), 10)
    beard(p, 520, .07, hair, .012, .26, .5, .010); moustache(p, 100, .045, hair, .7); brows(p, hair, 72, .018, .006, .4); p.eyes((.28, .20, .10), .3); p.teeth((.76, .68, .54))
    return p, dict(tone=(0.736, 0.522, 0.441), hair=hair, beard=hair, scalp=(.26, .18, .11), age=.25, grime=.5, red=1.7, seed=69), None


def thyra(base, rest):
    """Grandmother. She has a trebuchet too. She had it first."""
    p = Person(base, rest, Body(base, .95, wide=-.45, limbs=-.6, hollow=1.0, nose_long=1.0, hook=.9, chin=.7, sag=1.3, lids=9, lips=-.4, neck=-.3, ears=.7, brow=.4, head=.05), 70)
    hair = (.80, .79, .76); black = (.115, .110, .120)
    shoe(p, (.16, .13, .11)); n = len(p.parts); gown(p, "wool", black, 1.12, .03, 14, .13, belt=None); pattern(p, n, .20, CREAM, RED); m = len(p.parts); apron(p, n, dim(CREAM, .92), 1.10, .34, .52); p.belt(1.12, .030, .030, (.22, .15, .10))
    # The shawl has everybody in it: a row for each grandchild, fewer now.
    n = len(p.parts); shawl(p, RED, 1.18, .12, .010); low = p.parts[n]["v"][:, 2].min(); m = n + 1
    for k in range(3): zigzag(p, n, low + .034 + .048 * k, (CREAM, INK, CREAM)[k], .0055, .009, 34); bands(p, n, low + .058 + .048 * k, (INK if k % 2 else CREAM,), .006)
    a = np.linspace(0, math.tau, 90)[:-1]; rim = p.parts[n]["v"]; rim = rim[rim[:, 2] < low + .012]
    for k in a:
        q = rim[np.argmin(np.hypot(rim[:, 0] / .22 - math.sin(k), rim[:, 1] / .18 + math.cos(k)))]; p.tube("wool", [q + (0, 0, .004), q + (math.sin(k) * .004, -math.cos(k) * .004, -.022), q + (math.sin(k) * .003, -math.cos(k) * .003, -.050)], [.0034, .0034, .002], "spine_03", RED, 4)
    fur_collar(p, HARE, .046, 3000, .034, gap=16, up=.066, out=.122)
    s = p.J["upperarm_l"]; p.lathe("gold", [(0, -.004), (.026, -.003), (.028, .002), (.018, .006), (0, .006)], (0, p.parts[-1]["v"][:, 1].min() - .004, s[2] - .015), "spine_03", (1, 1, 1), 20, 1, 1, rot("x", 80)); p.lathe("gem", [(0, -.004), (.013, 0), (.008, .007), (0, .009)], (0, p.parts[-2]["v"][:, 1].min() - .010, s[2] - .015), "spine_03", (.06, .20, .42), 12, 1, 1, rot("x", 80))
    mane(p, 560, .06, hair, .014, .03, puff=.004); bun(p, hair, r=.052, count=420, needles=2); coronet(p, (-2, 3), .006, .042)
    brows(p, hair, 70, .020, .006, .6); p.eyes((.46, .56, .62), .3); p.teeth((.70, .62, .46), (-2, 1, 3))
    return p, dict(tone=(0.736, 0.558, 0.486), hair=hair, scalp=(.70, .60, .54), age=1.25, grime=0, red=.9, lips=(.56, .34, .32), seed=70), None


CAST = {f.__name__: f for f in (frode, sigrun, arvid, linnea, ragnar, hedvig, torsten, solveig, bjarne, thyra)}
