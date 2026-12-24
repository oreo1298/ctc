# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The king's father's side, who moved to Saffron Reach for the climate.

Same coronets, less wool. Used by `cast.py`.
"""
import math

import numpy as np

from body import Body, smooth
import cast
import relatives
from cast import AND, OR, SUM, beard, brows, flat_ears, head_shape, hose, mane, mop, moustache, rot, shoe
from relatives import coronet, felt_hat, fringe, jerkin, kerchief, mantle, purse, round_neck, since, spectacles, wimple
from wardrobe import grid, unit


class Person(relatives.Person):
    def add(self, mat, v, t, uv, w, tint=(1, 1, 1), *rest, **more):
        """Everything here has been in the sun for years, and in the sand."""
        if mat in ("linen", "wool", "velvet"):
            c = np.asarray(tint, float); grey = c.mean(-1, keepdims=True); tint = (c * .74 + grey * (1.10, 1.0, .84) * .26) * .86
        return super().add(mat, v, t, uv, w, tint, *rest, **more)


def top(p, mat, tint, off=.026, **more):
    cast.top(p, mat, tint, off, **{"loose": .034, **more, "folds": .010})


def gown(p, mat, tint, waist=1.09, hem=.05, folds=13, flare=.12, belt=None, buckle=None, collar=1.40):
    """Cut generously, for the air."""
    top(p, mat, tint, .028, tie=waist, collar=collar); p.skirt(mat, waist, hem, .026, flare, folds, tint, m=50 if hem < .3 else 34)
    if belt: p.belt(waist, .040, .030, belt, buckle)


def apron(p, n, *a, **k):
    """As in Greenmantle, but above the belt it hangs from the bib instead of clinging."""
    m = len(p.parts); relatives.apron(p, n, *a, **k)
    for q in since(p, m):
        v = q["v"]; q["v"] = v = v + q["n"] * .006 * np.sign((q["n"] * v * [1, 1, 0]).sum(1).mean())
        if v[:, 2].min() < .85 or np.ptp(v[:, 2]) < .12: continue
        z = np.linspace(v[:, 2].min(), v[:, 2].max(), 24); f = np.array([v[np.argsort(abs(v[:, 2] - h))[:12], 1].min() for h in z])
        for _ in range(3): f = np.minimum(f, np.convolve(np.pad(f, 2, "edge"), np.ones(5) / 5, "valid"))
        v[:, 1] = np.minimum(v[:, 1], np.interp(v[:, 2], z, f) + 2.2 * v[:, 0] ** 2); t = q["t"].reshape(-1, 3); g = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); N = np.zeros_like(v)
        for c in range(3): np.add.at(N, t[:, c], g)
        q["n"] = unit(N)


CREAM, SAND, OCHRE = (.76, .70, .58), (.60, .50, .36), (.56, .36, .13)
MADDER, COBALT, TURQ, INDIGO = (.42, .115, .085), (.085, .15, .34), (.09, .33, .34), (.10, .125, .22)
GOLD = (.66, .48, .18)
dim = lambda c, k: tuple(np.array(c) * k)


# -------------------------------------------------------------- shared pieces ---
def turban(p, tint, size=1.0, turns=9, other=None, tail=0, lean=(-8, 3)):
    """Several metres of cloth, wound on by somebody in a hurry."""
    c, w, d, t = head_shape(p); turn = rot("x", lean[0]) @ rot("y", lean[1]); at = c + (0, .008, t - .074)
    p.tight("linen", lambda q, W: AND(SUM(W, "head") - .5, q[:, 2] - 1.640 + 1.05 * np.clip(q[:, 1] + .09, 0, .11)), .010, dim(tint, .8), .002, calm=8, clip=flat_ears(p, .006), clear=.008)
    a = np.linspace(0, math.tau, 40)
    for k in range(turns):
        f = k / (turns - 1); s = 1 if k % 2 else -1; r = .018 + .026 * size * math.sin(math.pi * (.16 + .62 * f)); q = .020 * size * (1 - f)
        # Every other turn dips to the other side, so that they cross in front.
        z = .078 * size * f + s * (.016 + .010 * (1 - f)) * np.sin(a) * .9 + .020 * np.cos(a) * -1 * (1 - f)
        x = np.sin(a) * (w + .010 + r * .55 - .030 * f ** 2); y = -np.cos(a) * (d + .010 + r * .55 - .030 * f ** 2)
        p.tube("linen", np.stack([x, y, z + q * 0], 1) @ turn.T + at, (.0165 + .006 * size * math.sin(math.pi * (.2 + .6 * f))) * (1 + .13 * np.sin(a * 5 + k)), "head", tuple(np.array(other if other and k % 3 == 1 else tint) * (.88 + .05 * (k % 4))), 9, .72)
    p.lathe("linen", [(1.0, .02), (.96, .060 * size), (.72, .098 * size), (.36, .116 * size), (0, .120 * size)], at, "head", dim(tint, .9), 36, w + .004, d + .004, turn)
    if tail:
        s = 1 if tail > 0 else -1; q = c + (s * (w * .72), d * .74, t - .07)
        p.tube("linen", [q + v for v in ((0, 0, 0), (s * .010, .026, -.05), (s * .020, .030, -.12), (s * .026, .016, -.20), (s * .030, .010, -.27))], [.020, .024, .026, .028, .030], "spine_03", dim(tint, .92), 9, .28)
    return at, w + .030 + .010 * size, d + .030 + .010 * size


def on_turban(p, at, w, d, z=.036, tall=.036, gold=(1, 1, 1)):
    """The coronet goes over all that, and has had to be opened up a bit."""
    from cast import crown
    was, p.now = p.now, "Crown"; crown(p, at + (0, 0, z), d + .012, (w + .012) / (d + .012), 1.02, rot("x", -8) @ rot("y", 5), tall, gold); p.now = was


def jewel(p, at, d, stone=(.50, .03, .05), plume=None):
    q = at + (0, -d - .020, .040)
    p.lathe("gold", [(0, -.004), (.020, -.003), (.021, .002), (.014, .005), (0, .005)], q, "head", (1, 1, 1), 16, 1, 1, rot("x", 82))
    p.lathe("gem", [(0, -.004), (.011, 0), (.007, .006), (0, .008)], q + (0, -.004, 0), "head", stone, 10, 1, 1, rot("x", 82))
    if plume:
        for k in range(5):
            s = (k - 2) * .010; p.tube("linen", [q + v for v in ((s * .3, 0, .01), (s, .006, .060), (s * 1.7, .016, .110), (s * 2.6, .040, .140))], [.004, .010, .010, .002], "head", plume, 6, .3)


def straw_hat(p, brim=.15, tall=.085, band=MADDER, tilt=(-7, 5), droop=.030):
    c, w, d, t = head_shape(p); w, d = w + .014, d + .014; at = c + (0, .004, t - .078); turn = rot("x", tilt[0]) @ rot("y", tilt[1]); b = 1 + brim / d; tint = (.70, .55, .30)
    p.lathe("straw", [(b, -droop), (b + .02, -droop + .005), (b, -droop + .009), (1.4, .004), (1.0, .012), (.98, .034), (.95, .034 + tall * .55), (.80, .034 + tall * .9), (.42, .034 + tall), (0, .034 + tall)], at, "head", tint, 56, w, d, turn)
    p.lathe("straw", [(1.0, .006), (1.4, -.002), (b, -droop)], at, "head", dim(tint, .55), 56, w, d, turn)
    p.lathe("linen", [(1.0, .012), (1.03, .014), (1.02, .040), (.98, .041)], at, "head", band, 48, w, d, turn)


def smoked(p):
    """Spectacles held over a candle until they are any use out here."""
    spectacles(p, (.10, .08, .07))
    for e in "lr":
        v = p.b.eye[e][0]; c = v.mean(0); y = v[:, 1].min() - .016
        p.lathe("gem", [(.0195, 0), (.016, .0022), (.009, .0035), (0, .004)], (c[0], y + .001, c[2] - .003), "head", (.030, .022, .018), 22, 1, 1, rot("x", 90))


def open_front(p, n, tint, trim=None, wide=.050, spread=.10, collar=1.40):
    """A long coat worn open: what is under it shows down the middle."""
    gap = lambda v: wide + spread * np.clip(1.02 - v[:, 2], 0, 1) ** 1.3 + .26 * np.clip(v[:, 2] - 1.24, 0, .2) - abs(v[:, 0])
    for q in list(since(p, n)):
        p.overlay(q, lambda v: np.minimum(gap(v), .02 - v[:, 1]), .0025, tint)
        if trim: p.overlay(q, lambda v: np.minimum.reduce([gap(v) + .016, -gap(v), .02 - v[:, 1]]), .005, trim)


def hem_band(p, n, tint, tall=.055):
    for q in list(since(p, n)):
        low = q["v"][:, 2].min()
        if low < .75: p.overlay(q, lambda v: low + tall + .02 - v[:, 2], .004, tint)


def sash(p, tint, z=1.05, wide=.085, tail=1):
    """A yard of cloth round the middle, tied where it can be found again."""
    s = np.linspace(0, 1, 3)
    for k in s: p.belt(z + (k - .5) * wide * .62, .026 + .006 * math.sin(math.pi * k), wide * .46, tuple(np.array(tint) * (.86 + .14 * k)), None)
    for q in p.parts[-3:]: q["mat"] = "linen"
    if tail:
        y = min(q["v"][abs(q["v"][:, 0] - .07 * tail) < .02, 1].min() for q in p.parts[-3:]) - .010
        for k, l in ((0, .30), (.030, .24)): p.tube("linen", [(tail * (.070 + k), y, z + .01), (tail * (.076 + k * 1.2), y - .010, z - .05), (tail * (.080 + k * 1.5), y - .012, z - l * .6), (tail * (.082 + k * 1.6), y - .008, z - l)], [.014, .017, .022, .027], "pelvis", dim(tint, .95), 8, .28)


def collar_of_beads(p, rows=4, tints=(TURQ, GOLD, MADDER, COBALT)):
    """Rows of beads on a stiff cloth, out to the points of the shoulders."""
    up = p.J["upperarm_l"][2] - 1.375; a = 2 * np.pi * np.arange(72) / 72; key = np.array(((.076, .074, 1.452, 0), (.088, .084, 1.438, .15), (.112, .106, 1.422, .4), (.158, .130, 1.404, .75), (.194, .152, 1.372, 1.0), (.206, .166, 1.340, 1.2))); n = rows * 3 + 1
    f = np.linspace(0, min(1, .42 + .15 * rows) * 5, n); prof = np.stack([np.interp(f, np.arange(6), key[:, k]) for k in range(4)], 1)
    R = [np.stack([np.sin(a) * x, .012 - np.cos(a) * y - .012 * (np.cos(a) > 0), 0 * a + z + up - .034 * np.maximum(0, np.cos(a)) * k], 1) for x, y, z, k in prof]
    v, q, uv = grid(R); v = p.outside(v, .046); w = p.cling(v); band = np.minimum(np.arange(n) // 3, rows - 1); m = len(v) // n; c = np.repeat(np.array([tints[k % len(tints)] for k in band]), m, 0)
    p.add("linen", v, q, uv, p.relax(w, v, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), 5), c)
    V = v.reshape(n, m, 3); lines = [k * 3 for k in range(1, rows + 1)]
    for k in lines: p.tube("gold", V[k] + (0, 0, .002), .0050, "spine_03", (1, 1, 1), 6); p.parts[-1]["w"] = np.pad(p.cling(p.parts[-1]["v"]), ((0, 0), (0, 2)))


# -------------------------------------------------------------------- people ---
def dinah(base, rest):
    """Cousin Dinah, melons. All of them are ripe. She has thumped them."""
    p = Person(base, rest, Body(base, .95, fat=.2, belly=.1, bust=.35, wide=-.1, limbs=.2, cheeks=.6, nose_long=.2, nose_wide=.3, bulb=.3, lids=4, lips=.4), 41)
    hair = (.06, .045, .04)
    shoe(p, (.40, .26, .15)); n = len(p.parts); gown(p, "linen", OCHRE, 1.10, .10, 12, .13, belt=None); hem_band(p, n, MADDER, .06); apron(p, n, CREAM, 1.10, .26, .72); sash(p, MADDER, 1.08, .075)
    at, w, d = turban(p, TURQ, .75, 8, None, 1, (-14, -4)); on_turban(p, at, w, d, .022, .032)
    brows(p, hair, 60, .015, .005); p.eyes((.14, .085, .05), .1); p.teeth()
    return p, dict(tone=(.52, .345, .245), hair=hair, scalp=hair, age=.25, grime=.2, red=.4, lips=(.50, .23, .20), seed=41), None


def priscilla(base, rest):
    """Aunt Priscilla, carpets. That one is not for sale. That one is also not for sale."""
    p = Person(base, rest, Body(base, .95, fat=.75, belly=.5, wide=.3, bust=.55, neck=.5, cheeks=1.0, double=.8, sag=.6, bulb=.5, lids=7, lips=.3), 42)
    hair = (.50, .47, .43)
    shoe(p, (.36, .13, .10)); n = len(p.parts); gown(p, "velvet", MADDER, 1.12, .05, 13, .14, belt=None); open_front(p, n, OCHRE, INDIGO, .055, .16); hem_band(p, n, INDIGO, .07); sash(p, INDIGO, 1.10, .070, -1)
    kerchief(p, CREAM, 1.36, 74); collar_of_beads(p, 2); coronet(p, (6, 5), .020, .040); brows(p, dim(hair, .6), 54, .016, .0055); p.eyes((.30, .36, .40), .3); p.teeth((.78, .70, .54), {(True, 2)})
    return p, dict(tone=(.80, .56, .46), red=2.0, hair=hair, age=.7, freckles=.3, grime=.05, seed=42), None


def leopold(base, rest):
    """Cousin Leopold, who owns the shade and rents it out by the hour."""
    p = Person(base, rest, Body(base, wide=-.4, limbs=-.5, hollow=1.0, nose_long=.8, hook=.6, chin=.4, neck=-.4, sag=.3, lids=10), 43)
    hair = (.075, .055, .045)
    hose(p, CREAM, "linen"); shoe(p, (.34, .12, .09)); n = len(p.parts); gown(p, "velvet", INDIGO, 1.06, .16, 11, .09, belt=None); open_front(p, n, CREAM, GOLD, .045, .12); hem_band(p, n, GOLD, .035); sash(p, OCHRE, 1.05, .070); purse(p, 1.0, -1); purse(p, 1.0, 1, (.40, .14, .10))
    c, w, d, t = head_shape(p); w, d = w + .012, d + .012
    p.lathe("wool", [(1.0, -.012), (1.04, -.008), (1.03, .02), (.94, .075), (.84, .125), (.78, .136), (0, .138)], c + (0, .006, t - .070), "head", MADDER, 44, w, d, rot("x", -9)); fringe(p, 260, .055, hair, 1.635, curl=.3)
    coronet(p, (-3, 5), .012, .034, up=.074); beard(p, 420, .075, hair, .011, .08, .16, .005, .7); moustache(p, 70, .036, hair, .2); brows(p, hair, 70, .017, .005, .2); p.eyes((.16, .10, .06), .2); p.teeth()
    return p, dict(tone=(.66, .465, .345), hair=hair, beard=hair, scalp=hair, age=.4, red=.4, grime=0, seed=43), None


def cosmo(base, rest):
    """Uncle Cosmo, posing for his own monument. Third day."""
    p = Person(base, rest, Body(base, fat=.45, belly=.8, wide=.7, limbs=.5, neck=.7, cheeks=.5, double=.4, jaw=.4, nose_long=.3, lids=6), 44)
    hair = (.10, .08, .07); blue, gold = COBALT, (.62, .43, .13)
    shoe(p, (.52, .36, .18)); gown(p, "linen", CREAM, 1.04, .34, 15, .05, belt=(.52, .36, .14), buckle="gold", collar=1.40); apron(p, len(p.parts) - 2, GOLD, 1.02, .42, .20); collar_of_beads(p, 4)
    # The striped cloth, which he had made up from a picture.
    n = len(p.parts)
    p.tight("linen", lambda c, W: AND(SUM(W, "head") - .5, c[:, 2] - 1.632 + 1.05 * np.clip(c[:, 1] + .09, 0, .12)), .013, blue, .001, calm=10, clip=flat_ears(p, .010), clear=.010); p.veil("linen", blue, 1.30, 66, .032, flare=.030, tail=.02, over=(.022, .046))
    for q in list(since(p, n)): p.overlay(q, lambda v: np.sin(v[:, 2] * 210 + 3.0 * np.clip(abs(v[:, 0]) * 14, 0, 1)) - .1, .0020, gold)
    c, w, d, t = head_shape(p); p.lathe("gold", [(1.0, -.012), (1.03, -.010), (1.03, .012), (1.0, .014)], c + (0, 0, t - .078), "head", (1, 1, 1), 48, w + .018, d + .018, rot("x", -5)); coronet(p, (-9, -7), .020, .034, up=.050)
    # The beard is on a string.
    ch = p.b.co[(abs(p.b.C[:, 0]) < .006) & (p.b.C[:, 2] > 1.44) & (p.b.C[:, 2] < 1.47)]; q = ch[ch[:, 1].argmin()]
    p.lathe("gold", [(0, .012), (.013, .008), (.015, -.006), (.013, -.050), (.017, -.090), (.012, -.102), (0, -.104)], q + (0, .004, -.012), "head", (.62, .62, .85), 16, 1, .8, rot("x", 10))
    for s in (-1, 1): p.tube("leather", [q + (s * .010, .004, -.006), q + (s * .055, .040, .040), (s * (w + .004), q[1] + .085, 1.555)], .0016, "head", (.10, .07, .05), 5)
    brows(p, hair, 80, .020, .006, .2); p.eyes((.18, .11, .06), .4); p.teeth()
    return p, dict(tone=(.56, .375, .265), hair=hair, scalp=None, stubble=.5, age=.6, red=.6, grime=0, seed=44), None


def philippa(base, rest):
    """Dame Philippa, sculptor. He keeps asking for it bigger."""
    p = Person(base, rest, Body(base, .85, fat=.1, wide=.45, limbs=.8, bust=.0, neck=.4, jaw=.4, cheeks=.3, nose_wide=.6, bulb=.3, lips=.5, sag=.2, lids=6), 45)
    hair = (.045, .036, .034); shirt_ = (.62, .57, .46)
    hose(p, (.30, .24, .17)); shoe(p, (.34, .23, .14), .10); n = len(p.parts); top(p, "linen", shirt_, tie=1.05); p.skirt("linen", 1.05, .50, .026, .08, 11, shirt_); apron(p, n, (.40, .27, .16), 1.30, .36, .85, .12, "leather"); p.belt(1.05, .038, .038, (.25, .17, .11))
    # Chisels in the belt, where a knight would have opinions about it.
    for k in range(3): p.tube("steel", [(-.120 - .016 * k, -.135 + .010 * k, 1.09), (-.122 - .016 * k, -.140 + .010 * k, .98)], [.0045, .006], "pelvis", (.55, .55, .55), 6); p.tube("leather", [(-.119 - .016 * k, -.134 + .010 * k, 1.13), (-.120 - .016 * k, -.135 + .010 * k, 1.09)], .008, "pelvis", (.48, .32, .18), 7)
    kerchief(p, OCHRE, 1.46, 88); coronet(p, (9, 4), .018, .032); brows(p, hair, 60, .015, .0055, .2); p.eyes((.12, .075, .05), .2); p.teeth()
    return p, dict(tone=(.38, .245, .175), hair=hair, scalp=hair, age=.4, grime=.8, red=.3, seed=45), None


def aurelio(base, rest):
    """Cousin Aurelio, who is next, and has been practising his good side."""
    p = Person(base, rest, Body(base, wide=.3, limbs=.2, jaw=.6, chin=.6, cheeks=.2, nose_long=.2, lids=8, lips=.4, neck=.2), 46)
    hair = (.52, .345, .13)
    shoe(p, (.56, .40, .20)); gown(p, "linen", (.80, .77, .70), 1.06, .07, 15, .08, belt=(.60, .46, .22), buckle="gold"); p.cloak("velvet", (.40, .10, .15), .10, 60, 1.0, lining=("linen", GOLD))
    p.lathe("gold", [(0, -.006), (.024, -.003), (.026, .002), (.012, .007), (0, .007)], (-.115, -.105, p.J["upperarm_l"][2] + .02), "spine_03", (1, 1, 1), 20, 1, 1, rot("x", 70))
    mop(p, 760, .090, hair, curl=.55, line=1.650); c, w, d, t = head_shape(p)
    for k in range(22):
        a = math.radians(40 + 280 * k / 21); s = 1 if k % 2 else -1; q = c + (-math.sin(a) * (w + .022), -math.cos(a) * (d + .024), t - .050 + .010 * math.cos(a))
        p.lathe("gold", [(0, -.024), (.009, -.008), (.007, .010), (0, .026)], q, "head", (.75, .9, .55), 7, 1, .3, rot("z", math.degrees(a) + 90) @ rot("y", 62 + s * 22))
    coronet(p, (-12, 3), .022, .036, up=.040); brows(p, dim(hair, .7), 60, .016, .005); p.eyes((.24, .40, .46), .05); p.teeth((.86, .82, .74))
    return p, dict(tone=(.78, .56, .43), hair=hair, scalp=dim(hair, .6), age=.05, red=.7, lips=(.66, .32, .28), grime=0, seed=46), None


def balthazar(base, rest):
    """Great-Uncle Balthazar, who has the top floor and holds up everybody else."""
    p = Person(base, rest, Body(base, fat=.95, belly=1.35, wide=.7, neck=1.3, limbs=.7, cheeks=1.3, double=1.3, bulb=.9, nose_wide=.7, brow=.5, sag=.9, lids=8), 47)
    grey = (.50, .47, .43); plum = (.215, .085, .165)
    shoe(p, (.38, .14, .10)); n = len(p.parts); gown(p, "velvet", plum, 1.08, .05, 13, .12, belt=None); open_front(p, n, OCHRE, GOLD, .06, .14); hem_band(p, n, GOLD, .05); sash(p, TURQ, 1.07, .10)
    s = p.J["upperarm_l"]; p.fur([(math.sin(a) * (s[0] - .014), .012 - math.cos(a) * .112, s[2] + .055 - .03 * max(0, math.cos(a)) ** 1.5) for a in np.radians(np.linspace(24, 336, 36))], .034, 1800, .032, (.36, .27, .19), width=.012)
    at, w, d = turban(p, CREAM, 1.6, 12, GOLD, 0, (-6, 3)); on_turban(p, at, w, d, .074, .044); jewel(p, at, d + .010, (.03, .22, .12), CREAM)
    beard(p, 800, .24, grey, .017, .22, .45, .015); moustache(p, 120, .090, grey, .5, .013, .14); brows(p, grey, 100, .026, .008, 1.0); p.eyes((.16, .10, .06), .5); p.teeth((.74, .64, .46), {(False, 1)})
    return p, dict(tone=(.47, .31, .22), hair=grey, beard=grey, scalp=None, age=.9, red=.6, grime=0, seed=47), None


def valentine(base, rest):
    """Cousin Valentine, second floor, who has read about gravity."""
    p = Person(base, rest, Body(base, wide=-.5, limbs=-.7, hollow=.8, nose_long=.6, chin=-.2, neck=-.6, lids=5, ears=.8), 48)
    hair = (.17, .10, .06); teal = (.14, .27, .26)
    hose(p, (.30, .20, .14)); shoe(p, (.32, .21, .13)); n = len(p.parts); gown(p, "linen", teal, 1.06, .24, 12, .09, belt=None); hem_band(p, n, OCHRE, .04); sash(p, CREAM, 1.05, .060); round_neck(p, OCHRE, .022, mat="linen")
    mop(p, 520, .085, hair, curl=.35); moustache(p, 110, .046, hair, .15, .009, .25); brows(p, hair, 64, .017, .005, .3); spectacles(p); coronet(p, (12, -4), .012, .030); p.eyes((.28, .32, .22), .4); p.teeth()
    return p, dict(tone=(.72, .52, .41), hair=hair, scalp=dim(hair, .6), stubble=.4, age=.25, red=.7, grime=.05, seed=48), None


def ottilie(base, rest):
    """Cousin Ottilie, bottom floor, who has looked up and worked it out."""
    p = Person(base, rest, Body(base, .95, fat=.1, wide=-.3, bust=.25, hollow=.3, nose_long=.4, hook=.2, sag=.5, lids=12, lips=-.1), 49)
    grey = (.36, .335, .30)
    shoe(p, (.34, .24, .16)); n = len(p.parts); gown(p, "linen", grey, 1.11, .05, 13, .11, belt=(.36, .25, .15)); hem_band(p, n, (.40, .22, .13), .045)
    wimple(p, (.68, .56, .37), (.62, .47, .27), (.060, .076), hem=1.16); coronet(p, (-10, 8), .022, .030); brows(p, (.34, .22, .13), 46, .013, .0045); p.eyes((.36, .42, .40), .5); p.teeth()
    return p, dict(tone=(.80, .58, .48), red=1.7, freckles=.8, hair=(.34, .22, .13), age=.5, grime=.15, seed=49), None


def thaddeus(base, rest):
    """Cousin Thaddeus, who built on the rock and has never once let it drop."""
    p = Person(base, rest, Body(base, wide=.0, limbs=.0, cheeks=.2, chin=.5, jaw=.3, nose_wide=.4, lids=9, lips=.3), 50)
    hair = (.05, .04, .036); green = (.105, .20, .13)
    hose(p, CREAM, "linen"); shoe(p, (.28, .17, .10)); n = len(p.parts); gown(p, "velvet", green, 1.06, .20, 11, .08, belt=None); open_front(p, n, CREAM, GOLD, .038, .08); sash(p, MADDER, 1.05, .065)
    mop(p, 420, .030, hair, curl=.8, line=1.650); beard(p, 460, .032, hair, .010, .3, .6, .004, .4); moustache(p, 60, .022, hair, .7); brows(p, hair, 70, .016, .005); coronet(p, (0, 3), .006, .040); p.eyes((.13, .08, .05), .05); p.teeth((.86, .82, .74))
    return p, dict(tone=(.43, .28, .20), hair=hair, beard=hair, scalp=hair, age=.35, red=.3, grime=0, seed=50), None


def rufus(base, rest):
    """Uncle Rufus, who got the land very cheaply."""
    p = Person(base, rest, Body(base, fat=.6, belly=.9, wide=.4, limbs=.3, neck=.6, cheeks=1.1, double=.7, bulb=1.1, nose_wide=.6, sag=.4, lids=3, ears=.7), 51)
    ginger = (.50, .225, .075); smock = (.66, .60, .47)
    hose(p, (.36, .27, .17), "linen"); shoe(p, (.38, .26, .16)); top(p, "linen", smock, tie=1.04); p.skirt("linen", 1.04, .50, .028, .09, 12, smock); sash(p, OCHRE, 1.04, .080); round_neck(p, TURQ, .018, .048, "linen")
    straw_hat(p, .15, .080, TURQ); coronet(p, (-8, 6), .026, .032, up=.040); fringe(p, 200, .060, ginger, 1.61, curl=.3); beard(p, 560, .060, ginger, .013, .3, .5, .009, .4); moustache(p, 90, .050, ginger, .7, .012); brows(p, ginger, 80, .020, .007, .6); p.eyes((.28, .42, .46), .8); p.teeth((.78, .70, .54), {(True, 0)})
    return p, dict(tone=(.84, .55, .44), red=2.4, freckles=1.0, hair=ginger, beard=ginger, scalp=None, age=.45, grime=.3, seed=51), None


def rosalind(base, rest):
    """Aunt Rosalind, sweeping sand out of a house made of sand."""
    p = Person(base, rest, Body(base, .9, fat=.05, wide=-.2, limbs=.2, bust=.25, hollow=.4, nose_long=.3, sag=.6, lids=5, chin=.2), 52)
    hair = (.13, .10, .085)
    shoe(p, (.36, .25, .16)); n = len(p.parts); gown(p, "linen", (.36, .17, .12), 1.10, .10, 12, .12, belt=None); apron(p, n, (.70, .65, .52), 1.30, .18, .82, .115); p.belt(1.10, .032, .022, (.66, .60, .48), None)
    kerchief(p, TURQ, 1.42, 80); coronet(p, (-6, 7), .020, .030); brows(p, hair, 60, .016, .0055, .3); p.eyes((.20, .15, .08), .3); p.teeth()
    return p, dict(tone=(.62, .43, .315), hair=hair, scalp=hair, age=.65, red=.7, grime=.5, seed=52), None


def cordelia(base, rest):
    """Aunt Cordelia, who came for the breeze and is getting it."""
    p = Person(base, rest, Body(base, 1.0, fat=.15, wide=-.1, bust=.45, cheeks=.3, nose_long=.5, hook=.3, sag=.5, lids=10, lips=.5), 53)
    hair = (.10, .075, .065)
    shoe(p, (.50, .36, .16)); n = len(p.parts); gown(p, "velvet", COBALT, 1.13, .02, 14, .15, belt=None); hem_band(p, n, GOLD, .06); p.belt(1.13, .040, .034, (.62, .46, .18), None); p.cloak("linen", (.62, .42, .16), .06, 64, 1.05); collar_of_beads(p, 3)
    mane(p, 620, .40, hair, .018, .10, puff=.006); coronet(p, (6, 6), .012, .050); brows(p, hair, 60, .017, .005); p.eyes((.20, .24, .12), .2); p.teeth()
    return p, dict(tone=(.67, .47, .35), hair=hair, scalp=dim(hair, .7), age=.6, red=.6, lips=(.56, .17, .15), grime=0, seed=53), None


def isidore(base, rest):
    """Cousin Isidore, in the cellar, where the letters stay on the table."""
    p = Person(base, rest, Body(base, .1, wide=-.4, limbs=-.5, hollow=.2, nose_wide=.5, bulb=.2, ears=.6, lids=6, lips=.5, neck=-.4), 54)
    hair = (.04, .032, .03); coat = (.42, .28, .15)
    hose(p, (.28, .19, .14)); shoe(p, (.34, .22, .13)); jerkin(p, "wool", coat, CREAM, 1.05); p.skirt("wool", 1.04, .42, .028, .08, 11, coat); sash(p, INDIGO, 1.05, .070, -1); round_neck(p, (.56, .20, .10), .024, mat="linen")
    mop(p, 640, .060, hair, curl=.9, line=1.645); brows(p, hair, 60, .016, .0055, .2); coronet(p, (-14, -6), .016, .032); p.eyes((.12, .075, .05), .1); p.teeth((.86, .82, .74))
    return p, dict(tone=(.45, .295, .21), hair=hair, scalp=hair, stubble=.2, age=.05, red=.4, grime=.1, seed=54), None


def hieronymus(base, rest):
    """Dr Hieronymus, who predicted a calm evening."""
    p = Person(base, rest, Body(base, wide=-.4, limbs=-.7, hollow=1.0, nose_long=1.2, bulb=.3, brow=.4, sag=1.1, lids=6, ears=.9, neck=-.5), 55)
    white = (.74, .71, .65); night = (.085, .10, .20)
    shoe(p, (.30, .20, .12)); n = len(p.parts); gown(p, "velvet", night, 1.07, .05, 13, .11, belt=None); hem_band(p, n, GOLD, .045); sash(p, OCHRE, 1.06, .065)
    c, w, d, t = head_shape(p); turn = rot("x", -12) @ rot("y", 5); at = c + (0, .008, t - .072)
    p.lathe("velvet", [(1.0, -.010), (1.05, -.004), (1.03, .02), (.86, .10), (.60, .20), (.34, .29), (.12, .355), (0, .372)], at, "head", night, 44, w + .012, d + .012, turn); p.lathe("gold", [(1.0, -.012), (1.07, -.008), (1.07, .012), (1.02, .014)], at, "head", (1, 1, 1), 44, w + .012, d + .012, turn)
    rg = np.random.default_rng(3)
    for k in range(17):
        a, h = rg.uniform(0, math.tau), rg.uniform(.05, .27); r = 1.03 - h * 2.0 + .02; q = (np.array([math.sin(a) * (w + .012) * r, -math.cos(a) * (d + .012) * r, h])) @ turn.T + at; p.lathe("gold", [(0, -.006), (.0065, 0), (0, .006)], q, "head", (1, 1, 1), 5)
    coronet(p, (-4, 6), .018, .032, up=.052); beard(p, 780, .40, white, .015, .08, .24, .011, .75); moustache(p, 80, .080, white, .9); brows(p, white, 100, .030, .008, 1.1); fringe(p, 200, .10, white, 1.61); spectacles(p); p.eyes((.34, .40, .42), .4); p.teeth((.68, .60, .44), {(True, 1)})
    return p, dict(tone=(.72, .52, .41), red=.9, hair=white, beard=white, scalp=None, age=1.0, grime=.05, seed=55), None


def ignatius(base, rest):
    """Great-Uncle Ignatius, who has moved into his tomb early to get the use of it."""
    p = Person(base, rest, Body(base, wide=-.7, limbs=-1.0, hollow=1.5, nose_long=1.1, hook=.9, brow=.6, chin=.3, sag=1.4, lids=11, ears=1.3, neck=-.9), 56)
    white = (.72, .70, .65); robe = (.60, .53, .40)
    shoe(p, (.44, .32, .20)); gown(p, "linen", robe, 1.07, .05, 14, .07, belt=None)
    # Already in his wrappings, for convenience.
    for k in range(9): z = 1.31 - .036 * k; p.belt(z, .021 + .0016 * (k % 3), .031, tuple(np.array((.70, .63, .49)) * (.86 + .05 * (k * 7 % 4))), None); p.parts[-1]["mat"] = "linen"
    mantle(p, "linen", (.66, .58, .44), 1.0, .0, .010); collar_of_beads(p, 2, (TURQ, GOLD, MADDER, COBALT)); fringe(p, 200, .10, white, 1.60); beard(p, 640, .20, dim(white, .85), .015, .08, .26, .012, .8); brows(p, white, 90, .030, .008, 1.1)
    coronet(p, (-5, 9), 0, .044, (.004, .006), .062); p.eyes((.38, .42, .44), .7); p.teeth((.62, .54, .38), {(True, 0), (True, -2), (True, 3), (False, 1), (False, -2)})
    return p, dict(tone=(.62, .45, .35), red=.4, hair=white, scalp=None, stubble=.4, age=1.35, grime=.25, seed=56), None


def delphine(base, rest):
    """Cousin Delphine, on top of a pyramid, for the sun. There is a sandstorm."""
    p = Person(base, rest, Body(base, 1.0, fat=.2, wide=-.2, bust=.4, cheeks=.6, nose_long=.0, bulb=.3, lids=2, lips=.6), 57)
    hair = (.60, .42, .20); gown_ = (.78, .62, .42)
    shoe(p, (.60, .44, .24)); n = len(p.parts); gown(p, "linen", gown_, 1.13, .05, 14, .13, belt=None); hem_band(p, n, (.62, .24, .15), .055); sash(p, (.62, .24, .15), 1.12, .060)
    mane(p, 520, .26, hair, .017, .15, puff=.007); straw_hat(p, .20, .075, (.62, .24, .15), (-13, 6), .045); coronet(p, (-14, 8), .026, .034, up=.036); smoked(p); brows(p, dim(hair, .7), 46, .013, .0045); p.eyes((.26, .38, .30), .1); p.teeth((.84, .80, .72))
    return p, dict(tone=(.84, .56, .45), red=2.6, hair=hair, scalp=dim(hair, .6), age=.1, freckles=.7, lips=(.62, .22, .20), grime=0, seed=57), None


def florian(base, rest):
    """Cousin Florian, who made the rockets and has no eyebrows."""
    p = Person(base, rest, Body(base, fat=.2, belly=.3, wide=.1, cheeks=.7, nose_long=.1, bulb=.6, ears=.9, lids=-2, lips=.2), 58)
    hair = (.20, .12, .075); a, b = MADDER, OCHRE
    hose(p, INDIGO); shoe(p, (.30, .20, .13), .05); n = len(p.parts); top(p, "wool", a, tie=1.05); p.skirt("wool", 1.05, .52, .022, .10, 12, a)
    for q in list(since(p, n)): p.overlay(q, lambda v: v[:, 0], .0015, b)
    apron(p, n, (.23, .16, .11), 1.28, .56, .62, .105, "leather"); p.belt(1.05, .038, .036, (.22, .15, .10))
    # Fuses, kept handy.
    for k in range(4): p.tube("linen", [(.10 + .016 * k, -.150 + .008 * k, 1.075), (.105 + .018 * k, -.158 + .008 * k, 1.03), (.108 + .020 * k, -.150 + .008 * k, .95 - .02 * k)], .0035, "pelvis", CREAM, 5)
    round_neck(p, CREAM, .013, .046, "linen", .048); mop(p, 560, .070, hair, curl=.75, line=1.662); coronet(p, (-15, 10), .014, .032); p.eyes((.28, .38, .42), .9); p.teeth()
    return p, dict(tone=(.76, .55, .44), red=1.6, hair=hair, scalp=dim(hair, .5), stubble=.15, age=.1, grime=1.5, seed=58), None


def beatrix(base, rest):
    """Cousin Beatrix, front row, who was told there would be a view."""
    p = Person(base, rest, Body(base, .95, fat=.25, wide=.0, bust=.45, cheeks=.5, nose_wide=.6, bulb=.2, lips=.8, lids=7), 59)
    hair = (.035, .028, .027)
    shoe(p, (.52, .38, .18)); n = len(p.parts); gown(p, "velvet", TURQ, 1.12, .03, 14, .14, belt=None); hem_band(p, n, GOLD, .08); open_front(p, n, (.60, .42, .15), GOLD, .035, .09); p.belt(1.12, .040, .034, (.62, .46, .18), None); collar_of_beads(p, 3, (GOLD, MADDER, GOLD, COBALT))
    at, w, d = turban(p, (.62, .19, .08), 1.35, 11, OCHRE, -1, (-20, 2)); on_turban(p, at, w, d, .030, .046); brows(p, hair, 56, .015, .005); p.eyes((.10, .065, .045), .05); p.teeth((.88, .84, .77))
    for s in (-1, 1): p.lathe("gold", [(0, .012), (.004, .008), (.012, -.010), (.013, -.018), (0, -.022)], (s * (head_shape(p)[1] + .010), -.012, 1.522), "head", (1, 1, 1), 12)
    return p, dict(tone=(.31, .195, .14), hair=hair, scalp=hair, age=.2, red=.2, lips=(.34, .10, .10), grime=0, seed=59), None


def crispin(base, rest):
    """Lord Crispin, best seat in the house, on the side the rockets point."""
    p = Person(base, rest, Body(base, wide=-.6, limbs=-.6, hollow=.9, nose_long=.7, chin=-.4, sag=.3, lids=9, ears=.5, neck=-.7), 60)
    hair = (.42, .33, .22); lilac = (.34, .235, .36)
    hose(p, CREAM, "linen"); shoe(p, (.24, .16, .11)); n = len(p.parts); top(p, "velvet", lilac, tie=1.05); p.skirt("velvet", 1.05, .62, .020, .10, 13, lilac); hem_band(p, n, GOLD, .035); open_front(p, n, CREAM, GOLD, .030, .05); p.belt(1.05, .034, .030, (.26, .17, .11), "gold"); p.cloak("velvet", (.22, .14, .25), .55, 58, .95, lining=("linen", GOLD))
    round_neck(p, CREAM, .024, .050, "linen", .046); mane(p, 480, .13, hair, .015, .10, puff=.006); felt_hat(p, (.20, .13, .23), .050, .120, (-8, 9), "velvet"); jewel(p, head_shape(p)[0] + (0, 0, head_shape(p)[3] - .070), head_shape(p)[2], (.06, .10, .34), CREAM); coronet(p, (8, 6), .024, .032, up=.030)
    moustache(p, 80, .040, hair, -.45, .007, .30); brows(p, hair, 46, .014, .0045); p.eyes((.34, .42, .46), .2); p.teeth()
    return p, dict(tone=(.86, .66, .56), red=1.5, hair=hair, scalp=dim(hair, .6), age=.35, grime=0, seed=60), None


def linus(base, rest):
    """The Master of Ceremonies, who has a programme and is keeping to it."""
    p = Person(base, rest, Body(base, fat=.5, belly=.85, wide=.6, limbs=.4, neck=.6, cheeks=.8, double=.5, jaw=.3, nose_wide=.6, bulb=.6, brow=.4, sag=.3, lids=2), 61)
    hair = (.055, .042, .038); scarlet = (.52, .070, .045)
    hose(p, CREAM, "linen"); shoe(p, (.10, .075, .06), .26); n = len(p.parts); gown(p, "velvet", scarlet, 1.06, .34, 12, .11, belt=None); open_front(p, n, CREAM, GOLD, .050, .14); hem_band(p, n, GOLD, .045); sash(p, GOLD, 1.05, .100); s = p.J["upperarm_l"]
    for e in (-1, 1): p.lathe("gold", [(1, -.006), (1.08, 0), (1.0, .010), (.5, .016), (0, .018)], (e * (s[0] - .004), .010, s[2] + .042), "spine_03", (1, 1, 1), 22, .046, .046, rot("y", e * 26))
    at, w, d = turban(p, scarlet, 1.15, 10, GOLD, 1, (-9, 5)); on_turban(p, at, w, d, .040, .042); jewel(p, at, d + .004, (.06, .14, .42), GOLD); moustache(p, 190, .085, hair, -.35, .012, .28); beard(p, 260, .045, hair, .010, .1, .04, .003, .7); brows(p, hair, 90, .022, .007, .7); p.eyes((.14, .085, .05), .4); p.teeth((.86, .82, .74), {(True, -1)})
    return p, dict(tone=(.53, .355, .25), hair=hair, beard=hair, scalp=None, age=.45, red=.6, grime=.1, seed=61), None


def basil(base, rest):
    """Lord Basil, sunbathing in front of a burning glass, medium to well done."""
    p = Person(base, rest, Body(base, fat=.7, belly=1.1, wide=.2, limbs=.1, neck=.7, cheeks=1.0, double=.9, bulb=.8, nose_wide=.4, sag=.6, lids=5, ears=.6), 62)
    hair = (.58, .54, .47); robe = (.74, .70, .60)
    shoe(p, (.56, .42, .24)); n = len(p.parts); gown(p, "linen", robe, 1.05, .40, 12, .09, belt=None, collar=1.385); hem_band(p, n, TURQ, .045); open_front(p, n, (.62, .55, .42), TURQ, .016, .03); sash(p, TURQ, 1.05, .075, -1)
    p.tube("linen", [(math.sin(a) * .105, .020 - math.cos(a) * .092, p.J["upperarm_l"][2] + .060 - .045 * max(0, math.cos(a))) for a in np.radians(np.linspace(28, 332, 30))], .024, "spine_03", (.60, .20, .13), 9, .6)
    straw_hat(p, .13, .070, TURQ, (-16, -7), .024); coronet(p, (-20, -6), .026, .032, up=.040); smoked(p); fringe(p, 180, .045, hair, 1.60); moustache(p, 120, .056, hair, .8, .012, .1); brows(p, hair, 80, .020, .007, .6); p.eyes((.32, .42, .46), .5); p.teeth((.76, .68, .52))
    return p, dict(tone=(.86, .47, .37), red=3.0, hair=hair, scalp=None, age=.7, freckles=.5, grime=0, seed=62), None


def zenobia(base, rest):
    """Aunt Zenobia, who was told as a girl that she lit up a room."""
    p = Person(base, rest, Body(base, 1.0, fat=.35, wide=.35, bust=.6, belly=.2, neck=.2, cheeks=.4, jaw=.2, nose_long=.5, hook=.4, brow=.3, sag=.45, lids=9, lips=.7, chin=.3), 63)
    hair = (.055, .046, .045); tealv = (.045, .20, .215)
    shoe(p, (.62, .46, .18)); n = len(p.parts); gown(p, "velvet", tealv, 1.13, .02, 14, .15, belt=None); hem_band(p, n, GOLD, .10); open_front(p, n, (.62, .43, .14), GOLD, .050, .13); p.belt(1.13, .042, .050, (.62, .46, .18), None); p.cloak("velvet", (.46, .07, .06), .03, 56, 1.12, lining=("linen", GOLD)); collar_of_beads(p, 4, (GOLD, TURQ, GOLD, MADDER))
    # A collar like a sunrise.
    s = p.J["upperarm_l"]
    for k in range(17):
        a = math.radians(-96 + 12 * k); q0 = np.array([math.sin(a) * .115, .050 + math.cos(a) * .050, s[2] + .075]); out = np.array([math.sin(a) * .235, .060 + math.cos(a) * .060, .300 * (1 - .30 * abs(math.sin(a)))])
        p.tube("gold", [q0, q0 + out * .5, q0 + out], [.0110, .0085, .0015], "spine_03", (1, 1, 1) if k % 2 else (.8, .72, .6), 6, .5); p.lathe("gem", [(0, -.007), (.006, 0), (0, .007)], q0 + out * .62 + (0, -.005, 0), "spine_03", [(.04, .16, .40), (.45, .03, .04)][k % 2], 8)
    mane(p, 620, .22, hair, .017, .10, puff=.008); c, w, d, t = head_shape(p); coronet(p, (0, 3), .016, .075, up=.062); p.now = "Crown"
    # And a small mirror, for indoors.
    f = c + (0, -d - .026, t + .036); p.lathe("steel", [(1, 0), (.7, .003), (0, .005)], f, "head", (1.0, .95, .85), 28, .030, .030, rot("x", 84)); p.lathe("gold", [(1.0, -.003), (1.16, 0), (1.0, .006)], f, "head", (1, 1, 1), 28, .030, .030, rot("x", 84))
    for k in range(12): a = math.tau * k / 12; u = np.array([math.sin(a), 0, math.cos(a)]); p.tube("gold", [f + u * .034, f + u * (.058 if k % 2 else .048)], [.0032, .0008], "head", (1, 1, 1), 5)
    p.now = "Body"; brows(p, hair, 80, .019, .006, .2); p.eyes((.17, .11, .05), .1); p.teeth((.86, .82, .74)); p.lathe("gold", [(0, .012), (.004, .008), (.014, -.012), (.015, -.020), (0, -.026)], (w + .010, -.012, 1.520), "head", (1, 1, 1), 12); p.lathe("gold", [(0, .012), (.004, .008), (.014, -.012), (.015, -.020), (0, -.026)], (-w - .010, -.012, 1.520), "head", (1, 1, 1), 12)
    return p, dict(tone=(.42, .275, .195), hair=hair, scalp=hair, age=.5, red=.35, lips=(.44, .09, .09), grime=0, seed=63), None


def casimir(base, rest):
    """Cousin Casimir, who polishes it, from behind."""
    p = Person(base, rest, Body(base, .15, wide=-.2, limbs=.1, hollow=.6, nose_long=.5, hook=.3, ears=1.1, lids=9, chin=.1), 64)
    hair = (.12, .085, .065); shirt_ = (.62, .52, .36)
    hose(p, (.24, .20, .17)); shoe(p, (.34, .23, .15), .08); n = len(p.parts); top(p, "linen", shirt_, tie=1.05); p.skirt("linen", 1.05, .56, .026, .08, 11, shirt_); apron(p, n, (.30, .21, .13), 1.29, .46, .72, .110, "leather"); p.belt(1.05, .038, .034, (.22, .15, .10))
    # Rags.
    for k, tint in enumerate((MADDER, CREAM, TURQ)): p.tube("linen", [(-.10 - .035 * k, -.150 + .020 * k, 1.06), (-.105 - .036 * k, -.165 + .020 * k, 1.0), (-.108 - .038 * k, -.158 + .020 * k, .90 - .02 * k)], [.010, .018, .024], "pelvis", tint, 7, .35)
    mop(p, 480, .055, hair, curl=.4); smoked(p); c, w, d, t = head_shape(p)
    p.lathe("leather", [(1.0, 0), (1.03, .002), (1.03, .020), (1.0, .022)], c + (0, 0, t - .086), "head", (.26, .17, .10), 40, w + .014, d + .014, rot("x", 2)); coronet(p, (-11, 7), .014, .032, up=.048); brows(p, hair, 60, .016, .005); p.eyes((.30, .26, .16), 1.2); p.teeth()
    return p, dict(tone=(.62, .43, .32), hair=hair, scalp=dim(hair, .6), stubble=.6, age=.15, red=1.2, grime=.7, seed=64), None


CAST = {f.__name__: f for f in (dinah, priscilla, leopold, cosmo, philippa, aurelio, balthazar, valentine, ottilie, thaddeus, rufus, rosalind, cordelia, isidore, hieronymus, ignatius, delphine, florian, beatrix, crispin, linus, basil, zenobia, casimir)}
