# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The king's wife's side. He has never married. They say it was a lovely service.

Black cloth, starch and clogs. Used by `cast.py`.
"""
import math

import numpy as np

from body import Body, smooth
import cast
import relatives
import saffron
from cast import AND, SUM, beard, brows, flat_ears, head_shape, hose, mane, moustache, mop, rot, shoe
from frost import braid, strip
from relatives import apron, coronet, felt_hat, fringe, kerchief, mantle, purse, round_neck, since, spectacles
from wardrobe import grid, unit

BLACK, SOOT, STARCH = (.085, .080, .090), (.130, .120, .125), (.76, .745, .70)
DELFT, OCHRE, MADDER, TAR = (.120, .185, .330), (.50, .345, .130), (.36, .100, .080), (.215, .165, .105)
dim = lambda c, k: tuple(np.array(c) * k)


class Person(relatives.Person):
    pass


def top(p, mat, tint, off=.026, **more):
    cast.top(p, mat, tint, off, **{"loose": .026, "folds": .008, **more})


def gown(p, mat, tint, waist=1.10, hem=.045, folds=13, flare=.12, belt=None, buckle=None, collar=1.40):
    top(p, mat, tint, .022, tie=waist, collar=collar); p.skirt(mat, waist, hem, .020, flare, folds, tint, m=50 if hem < .3 else 34)
    if belt: p.belt(waist, .032, .030, belt, buckle)


# -------------------------------------------------------------- shared pieces ---
def ruff(p, size=.105, pleats=26, amp=.017, tint=STARCH, drop=.0):
    """Six metres of linen and a pound of starch, to keep the head off the gravy."""
    s = p.J["upperarm_l"]; n = pleats * 10; a = np.linspace(0, math.tau, n + 1)[:-1]; R = []
    def row(k, z):
        x, y = .072 + size * k, .070 + size * 1.02 * k; g = amp * (.35 + .65 * k)
        return np.stack([np.sin(a + .035 * np.sin(a * pleats * 2) * k) * x, .010 - np.cos(a + .035 * np.sin(a * pleats * 2) * k) * y, s[2] + .073 - drop * k + z + g * np.sin(a * pleats) - .046 * k * np.maximum(0, np.cos(a)) + .016 * k * np.maximum(0, -np.cos(a))], 1)
    for k in np.linspace(0, 1, 7): R.append(row(k, 0))
    for k in np.linspace(1, 0, 7): R.append(row(k, .0045))
    v, q, uv = grid(R); p.add("linen", v, q, uv, "spine_03", tint)
    # A line of lace along the edge, to show that it could have been longer.
    p.tube("linen", np.concatenate([row(1.0, .002), row(1.0, .002)[:1]]), .0032, "spine_03", dim(tint, 1.08), 5)


def cuffs(p, tint=STARCH, long=.055):
    for e in "lr":
        a, b = p.J[f"lowerarm_{e}"], p.J[f"hand_{e}"]; d = unit(b - a); u = unit(np.cross(d, (0, 0, 1.0))); w = np.cross(d, u); t = np.linspace(0, math.tau, 40)[:-1]; R = []
        for k, r in ((0, .034), (.35, .043), (.8, .051), (1, .052), (1, .049), (.4, .040), (0, .032)): R.append(b - d * (.006 + long * k) + (np.outer(np.cos(t), u) + np.outer(np.sin(t), w)) * (r + .0015 * np.sin(t * 13) * k)[:, None])
        v, q, uv = grid(R); p.add("linen", v, q, uv, f"lowerarm_{e}", tint)


def cap(p, tint=STARCH, low=.0):
    """Close to the head, with every hair under it."""
    p.tight("linen", lambda c, W: AND(SUM(W, "head") - .5, c[:, 2] - 1.612 - low + 1.05 * np.clip(c[:, 1] + .09, 0, .115)), .011, tint, .002, calm=8, clip=flat_ears(p, .006), clear=.008)


def wings(p, out=.085, tall=.12, tint=STARCH):
    """The part of the cap that arrives before she does."""
    c, w, d, t = head_shape(p)
    for s in (-1, 1):
        R = []
        for k in np.linspace(0, 1, 13):
            a = -1.05 + 2.35 * k; mid = np.array([s * (w + .006) * math.sin(min(1.45, .20 + 1.55 * k)), -d * .86 + .062 * k, t - .012 - .165 * k ** 1.5]) + c
            way = np.array([s * (.45 + .55 * math.sin(math.pi * k * .9)), -.62 + .15 * k, .55 - 1.0 * k + .25 * math.sin(math.pi * k)]); way /= np.linalg.norm(way); l = out * (.55 + .75 * math.sin(math.pi * (.12 + .80 * k)))
            n = unit(np.cross(way, np.array([s * .3, .2, -1.0])))
            r = [mid + way * l * f + n * .010 * math.sin(f * 2.6) for f in np.linspace(0, 1, 6)]
            R.append(np.array(r + [x + n * .003 for x in r[::-1]]))
        v, q, uv = grid(R); p.add("linen", v, q, uv, "head", tint)
        p.tube("linen", [r[5] for r in R], .0034, "head", dim(tint, 1.06), 6)


def tall_hat(p, tint=BLACK, tall=.165, brim=.060, tilt=(-4, 2), band=(.30, .29, .30), buckle=True):
    c, w, d, t = head_shape(p); w, d = w + .013, d + .013; at = c + (0, .004, t - .070); turn = rot("x", tilt[0]) @ rot("y", tilt[1]); b = 1 + brim / d
    p.lathe("velvet", [(b, .010), (b + .02, .014), (b, .018), (1.10, .005), (1.0, .012), (.97, .040), (.86, .030 + tall * .6), (.80, .030 + tall * .94), (.74, .030 + tall), (0, .032 + tall)], at, "head", tint, 52, w, d, turn)
    p.lathe("velvet", [(1.0, .004), (b, .010)], at, "head", dim(tint, .6), 52, w, d, turn); p.lathe("linen", [(1.0, .013), (1.03, .015), (.99, .048), (.96, .049)], at, "head", band, 48, w, d, turn)
    if buckle: p.box("bronze", turn @ np.array([0, -d * 1.02, .031]) + at, (.034, .006, .030), "head", (1, 1, 1), hole=True, turn=turn)
    return at, w, d, turn


def clogs(p, tint=(.62, .46, .26)):
    """Poplar. One hears them coming, which is most of the point."""
    n = len(p.parts); shoe(p, tint)
    for q in p.parts[n:n + 2]:
        q["mat"] = "wood"; v = q["v"]; y = v[:, 1]; lo = y.min(); k = np.clip((lo + .055 - y) / .055, 0, 1); v[:, 2] += .034 * k ** 1.6; v[:, 1] -= .012 * k


def soot_veil(p, tint, hem=1.10, front=70, off=.030, over=(.024, .040), flare=.05):
    p.veil("linen", tint, hem, front, off, flare=flare, over=over)


def pin(p, at, bone, stone=(.02, .02, .025), r=.020):
    p.lathe("gold", [(0, -.004), (r, -.003), (r * 1.1, .002), (r * .72, .005), (0, .005)], at, bone, (1, 1, 1), 18, 1, 1.25, rot("x", 82)); p.lathe("gem", [(0, -.004), (r * .66, 0), (r * .4, .006), (0, .008)], np.asarray(at) + (0, -.004, 0), bone, stone, 12, 1, 1.25, rot("x", 82))


def front_of(p, x, z, wide=.035):
    """How far forward whatever is worn there comes."""
    return min(q["v"][(abs(q["v"][:, 0] - x) < wide) & (abs(q["v"][:, 2] - z) < wide), 1].min() for q in p.parts if ((abs(q["v"][:, 0] - x) < wide) & (abs(q["v"][:, 2] - z) < wide)).any())


# -------------------------------------------------------------------- people ---
def joost(base, rest):
    """Uncle Joost, who has built an ark, and would like it noted that nobody else did."""
    p = Person(base, rest, Body(base, wide=.7, limbs=.6, fat=.3, belly=.6, neck=.6, cheeks=.7, bulb=.9, nose_wide=.4, brow=.5, sag=.6, lids=6, ears=.5), 81)
    hair = (.72, .69, .62); oil = (.42, .315, .130)
    hose(p, (.16, .15, .16)); shoe(p, TAR, .30); n = len(p.parts); top(p, "leather", oil, .034, tie=1.02, loose=.040); p.skirt("leather", 1.02, .48, .030, .10, 9, oil, m=34, stiff=.7)
    y = front_of(p, 0, 1.2)
    for z in (1.33, 1.23, 1.13): p.tube("wood", [(-.030, front_of(p, 0, z) - .010, z), (.030, front_of(p, 0, z) - .010, z)], .0065, "spine_03", (.55, .40, .24), 8)
    p.belt(1.02, .046, .046, (.24, .17, .11), "iron"); round_neck(p, DELFT, .034, .054)
    # A shipper's beard: all round, and nothing on the lip, for the soup.
    beard(p, 900, .15, hair, .014, .20, .55, .016); fringe(p, 240, .09, hair, 1.600); brows(p, hair, 110, .028, .008, 1.0)
    c, w, d, t = head_shape(p); w, d = w + .016, d + .016; at = c + (0, .004, t - .078); turn = rot("x", -7) @ rot("y", 3)
    for prof, k in (([(1.62, -.020), (1.65, -.014), (1.62, -.008), (1.12, .006), (1.0, .014), (.97, .045), (.84, .082), (.52, .104), (0, .110)], 1.0), ([(1.0, .002), (1.12, -.002), (1.62, -.020)], .55)):
        p.lathe("leather", prof, at, "head", dim(oil, 1.12 * k), 52, w, d, turn); v = p.parts[-1]["v"]; q = (v - at) @ turn; back = np.clip(q[:, 1] / d - .75, 0, 2); q[:, 1] += .085 * back; q[:, 2] -= .085 * back ** 1.2; front = np.clip(-q[:, 1] / d - .95, 0, 1); q[:, 2] += .055 * front; p.parts[-1]["v"] = q @ turn.T + at
    coronet(p, (-8, 6), .024, .036, up=.040)
    # A pencil. Everything is measured twice, and then it floats or it does not.
    p.tube("wood", [(-w * .99, -.050, 1.592), (-w * 1.02, .062, 1.606)], .0042, "head", MADDER, 6)
    p.eyes((.34, .46, .52), .5); p.teeth((.70, .60, .44), (2,))
    return p, dict(tone=(.735, .515, .425), hair=hair, beard=hair, scalp=None, age=.9, grime=.4, red=1.6, seed=81), None


def griet(base, rest):
    """Aunt Griet, who has ironed all of this herself."""
    p = Person(base, rest, Body(base, .95, wide=.3, fat=.55, belly=.4, bust=.6, cheeks=.9, double=.6, bulb=.3, nose_long=.1, sag=.6, lids=5, lips=-.2, limbs=.2), 82)
    shoe(p, (.12, .10, .10)); n = len(p.parts); gown(p, "wool", BLACK, 1.10, .04, 15, .14); apron(p, n, dim(STARCH, .95), 1.10, .16, .62); p.belt(1.10, .032, .026, SOOT, None)
    cuffs(p); ruff(p, .118, 28, .018); cap(p); wings(p, .100); coronet(p, (-3, 5), .018, .036, up=.050)
    # The keys to the linen.
    for k in range(3):
        x = .150 + .010 * k; y = front_of(p, .15, 1.0) - .008; p.tube("iron", [(x, y, 1.085), (x + .003, y - .002, 1.02 - .008 * k), (x, y, .975 - .012 * k)], [.0025, .0025, .0045], "pelvis", (.55, .55, .55), 6)
    brows(p, (.42, .34, .26), 44, .012, .0045); p.eyes((.36, .46, .54), .25); p.teeth()
    return p, dict(tone=(.80, .625, .545), hair=(.45, .37, .29), scalp=(.45, .37, .29), age=.6, grime=0, red=1.0, lips=(.62, .30, .28), seed=82), None


def maarten(base, rest):
    """Cousin Maarten, painter. He has had to leave some of the family unfinished."""
    p = Person(base, rest, Body(base, wide=-.4, limbs=-.5, hollow=.7, nose_long=.7, hook=.3, chin=.2, neck=-.4, lids=5, brow=.2, ears=.4), 83)
    hair = (.28, .17, .09); smock = (.50, .45, .36)
    hose(p, (.20, .16, .15)); shoe(p, (.24, .17, .12), .04); n = len(p.parts); top(p, "linen", smock, .036, tie=1.02, loose=.046, folds=.012); p.skirt("linen", 1.02, .56, .032, .09, 12, smock, m=34)
    # He wipes them where he stands.
    r = np.random.default_rng(83); paints = [DELFT, MADDER, OCHRE, (.62, .58, .48), (.12, .20, .13), (.56, .34, .26)]
    for q in list(since(p, n)):
        for k in range(26):
            z = r.uniform(.62, 1.36); x = r.uniform(-.17, .17); w = r.uniform(.006, .022); l = r.uniform(.8, 2.6)
            if q["v"][:, 2].min() < z < q["v"][:, 2].max(): dye(q, paints[k % 6], x, z, w, l)
    mantle(p, "linen", STARCH, .84, -.004, .005); p.belt(1.02, .046, .030, (.22, .15, .10))
    for k in range(4):
        x = -.120 - .013 * k; y = front_of(p, -.13, 1.03) - .010; p.tube("wood", [(x, y, 1.00), (x - .004 * (k - 1.5), y - .006, 1.13 + .012 * k)], .0034, "pelvis", (.55, .38, .20), 6); p.tube("wool", [(x - .004 * (k - 1.5), y - .006, 1.13 + .012 * k), (x - .005 * (k - 1.5), y - .007, 1.158 + .012 * k)], [.0050, .0010], "pelvis", paints[k], 6)
    mane(p, 460, .15, hair, .015, .20, puff=.008); moustache(p, 90, .060, hair, .2, .009, .25); beard(p, 210, .075, hair, .010, .05, .05, .004, .4); brows(p, hair, 62, .016, .005)
    c, w, d, t = head_shape(p); at = c + (-.006, .010, t - .055); turn = rot("x", -12) @ rot("y", -13)
    p.lathe("velvet", [(1.0, -.012), (1.05, -.008), (1.05, .010), (1.02, .014), (1.42, .036), (1.50, .054), (1.36, .074), (.80, .082), (.30, .076), (0, .078)], at, "head", (.115, .100, .125), 52, w + .006, d + .006, turn); v = p.parts[-1]["v"]; a = np.arctan2(v[:, 0] - at[0], v[:, 1] - at[1]); k = np.clip(np.hypot(v[:, 0] - at[0], v[:, 1] - at[1]) / w - 1, 0, .5); v[:, 2] += (.012 * np.sin(a * 7) - .050 * np.clip(-np.sin(a), 0, 1)) * k * 2
    coronet(p, (-12, 8), .006, .032, up=.072)
    p.eyes((.30, .22, .12), .5); p.teeth((.72, .62, .46))
    return p, dict(tone=(.77, .59, .49), hair=hair, beard=hair, scalp=(.20, .12, .07), stubble=.3, age=.35, grime=.4, red=.8, seed=83), None


def dye(q, tint, x, z, w, l):
    """A wipe of paint at (x, z), on the front."""
    v = q["v"]; k = np.clip(1.6 - np.hypot((v[:, 0] - x) / w, (v[:, 2] - z) / (w * l)), 0, 1) * (v[:, 1] < 0); q["c"][:, :3] = q["c"][:, :3] * (1 - k[:, None]) + np.asarray(tint, float) * k[:, None]


def fenna(base, rest):
    """Cousin Fenna, eels. She sells them, catches them, and in that order."""
    p = Person(base, rest, Body(base, .95, wide=.1, limbs=.3, bust=.25, cheeks=.5, nose_long=.1, jaw=.3, lids=1, lips=.1), 84)
    hair = (.52, .25, .10); blue = (.175, .225, .290)
    hose(p, (.24, .20, .17)); clogs(p); n = len(p.parts); gown(p, "wool", blue, 1.09, .30, 12, .11); apron(p, n, TAR, 1.30, .36, .66, .125, "leather"); p.belt(1.09, .034, .032, (.28, .20, .13))
    mantle(p, "wool", MADDER, .92, .0, .010); round_neck(p, MADDER, .020, .050)
    # This morning's, over the shoulder and down the front.
    for k, x in enumerate((.075, .105, .135)):
        ys = [front_of(p, x, z) - .016 for z in np.linspace(1.36, .92, 9)]; path = [(x + .012 * math.sin(i * 1.1 + k * 2), y, z) for i, (y, z) in enumerate(zip(ys, np.linspace(1.36, .92 - .03 * k, 9)))]
        p.tube("leather", path, [.008, .012, .013, .013, .012, .011, .009, .007, .003], "spine_03", dim((.17, .185, .14), .85 + .15 * k), 9, .85)
    mane(p, 380, .10, hair, .015, .10, puff=.006); braid(p, (-.078, -.010, 1.520), (-1, -.135), .34, hair, .018, 8, DELFT); kerchief(p, (.55, .56, .54), 1.46, 80); coronet(p, (6, 5), .020, .032)
    brows(p, dim(hair, .7), 52, .014, .005); p.eyes((.28, .42, .30), .1); p.teeth((.78, .72, .60))
    return p, dict(tone=(.79, .59, .49), hair=hair, scalp=(.38, .18, .08), freckles=1.0, age=.05, grime=.5, red=1.3, lips=(.62, .32, .28), seed=84), None


def pieter(base, rest):
    """Cousin Pieter, miller. The mill was here first; the lake was his idea."""
    p = Person(base, rest, Body(base, wide=.8, limbs=.8, fat=.45, belly=.8, neck=.8, cheeks=.9, double=.5, bulb=.5, nose_wide=.5, jaw=.4, lids=3, sag=.2), 85)
    hair = (.58, .50, .38); flour = (.60, .575, .52)
    hose(p, (.36, .33, .29)); clogs(p); n = len(p.parts); top(p, "linen", flour, .030, tie=1.03, loose=.036); p.skirt("wool", 1.03, .72, .026, .06, 9, (.36, .33, .29), m=26); apron(p, n, STARCH, 1.28, .60, .74, .135); p.belt(1.03, .042, .040, (.30, .22, .15)); round_neck(p, DELFT, .024, .050)
    fringe(p, 220, .06, hair, 1.600); moustache(p, 170, .070, hair, .6, .012, .12); beard(p, 220, .018, hair, .010, .1, .8, .004); brows(p, (.66, .62, .55), 80, .020, .007, .5)
    c, w, d, t = head_shape(p); at = c + (0, .008, t - .060); turn = rot("x", -9) @ rot("y", 8)
    p.lathe("linen", [(1.0, -.016), (1.05, -.012), (1.05, .008), (1.03, .012), (1.16, .036), (1.12, .070), (.82, .094), (.40, .104), (0, .106)], at, "head", dim(STARCH, .92), 48, w + .008, d + .008, turn); v = p.parts[-1]["v"]; a = np.arctan2(v[:, 0], v[:, 1]); k = np.clip((v[:, 2] - at[2]) / .05, 0, 1); v += np.stack([np.sin(a), np.cos(a), 0 * a], 1) * (.005 * np.sin(a * 12) * k)[:, None]
    coronet(p, (-9, 7), .012, .034, up=.074)
    p.eyes((.34, .44, .50), .3); p.teeth((.76, .68, .54), (-1,))
    return p, dict(tone=(.80, .60, .51), hair=hair, scalp=None, age=.35, grime=.0, red=1.5, stubble=.3, seed=85), None


def cornelis(base, rest):
    """Uncle Cornelis, undertaker. He has your measurements."""
    p = Person(base, rest, Body(base, wide=-.4, limbs=-.6, hollow=1.3, nose_long=1.1, hook=.4, chin=.7, neck=-.6, brow=.5, sag=.9, lids=11, ears=.6, lips=-.3), 86)
    hair = (.16, .15, .15)
    hose(p, BLACK); shoe(p, (.10, .09, .09), .02); n = len(p.parts); top(p, "wool", BLACK, .026, tie=1.05); p.skirt("wool", 1.05, .34, .024, .08, 11, BLACK, m=40); p.belt(1.05, .034, .028, (.12, .10, .10), "steel")
    p.cloak("wool", dim(BLACK, .85), .10, 60, .95, lining=("wool", SOOT))
    y = 0
    for k in range(9):
        z = 1.35 - .034 * k; p.lathe("bronze", [(0, -.003), (.006, 0), (0, .004)], (.010, front_of(p, 0, z, .02) - .004, z), "spine_03", (.55, .52, .46), 9, 1, 1, rot("x", 80))
    # Two square tabs of white, which is all the cheer that is allowed.
    s = p.J["upperarm_l"]; round_neck(p, STARCH, .014, .058, "linen", .062)
    for e in (-1, 1): z = np.linspace(s[2] + .040, s[2] - .085, 9); strip(p, np.stack([0 * z + e * .024, np.array([front_of(p, e * .024, q, .02) for q in z]) - .006, z], 1), .019, STARCH, "spine_03", .003, "linen")
    # A tape measure, worn as other people wear a scarf.
    for e in (-1, 1):
        z = np.linspace(1.42, 1.02 + .05 * e, 22); x = e * (.070 + .035 * smooth(1.42, 1.25, z)); q = np.array([front_of(p, a, b, .02) for a, b in zip(x, z)]) - .007; strip(p, np.stack([x, q, z], 1), .0095, (.62, .52, .28), "spine_03", .0022, "linen")
    fringe(p, 200, .09, hair, 1.610); brows(p, hair, 74, .020, .006, .5); at, w, d, turn = tall_hat(p, BLACK, .190, .055)
    # Crêpe round the hat, and what is left over goes down the back.
    p.lathe("linen", [(.98, .050), (1.01, .052), (.93, .100), (.90, .101)], at, "head", SOOT, 48, w, d, turn)
    for e in (-1, 1): z = np.linspace(0, 1, 14); path = np.stack([.026 * e + .016 * e * z, d + .016 + .050 * np.sin(z * 2.2), .070 - .34 * z], 1) @ turn.T + at; strip(p, path, .024, SOOT, "head", .003, "linen")
    coronet(p, (-2, 3), .020, .034, up=.044)
    p.eyes((.40, .42, .42), .5); p.teeth((.68, .62, .48))
    return p, dict(tone=(.755, .610, .530), hair=hair, scalp=(.30, .27, .25), stubble=.55, age=.75, grime=0, red=.2, lips=(.52, .34, .32), seed=86), None


def lotte(base, rest):
    """Cousin Lotte, professional mourner. By the hour; Sundays extra."""
    p = Person(base, rest, Body(base, .95, wide=-.35, limbs=-.35, bust=.15, hollow=.2, cheeks=.3, nose_long=.3, chin=-.2, lids=6, brow=-.2, lips=.2, neck=-.3), 87)
    hair = (.20, .13, .09)
    shoe(p, (.10, .09, .09)); gown(p, "wool", BLACK, 1.11, .035, 15, .13); p.belt(1.11, .030, .026, SOOT, None); cuffs(p, SOOT, .045); ruff(p, .070, 22, .013, SOOT); purse(p, 1.02, -1, (.16, .13, .12))
    mane(p, 420, .10, hair, .014, .06, puff=.003); cap(p, dim(STARCH, .95), .020); soot_veil(p, (.100, .092, .105), 1.02, 64); coronet(p, (-7, 4), .034, .036, up=.060)
    # Her rates, on a card.
    y = front_of(p, .06, 1.22) - .012; p.box("linen", np.array((.066, y, 1.215)), (.062, .003, .046), "spine_03", (.70, .64, .50), turn=rot("y", 6) @ rot("x", -8))
    for k in range(3): p.box("linen", np.array((.066, y - .003, 1.228 - .012 * k)), (.046 - .010 * (k % 2), .001, .0028), "spine_03", (.10, .09, .09), turn=rot("y", 6) @ rot("x", -8))
    brows(p, hair, 50, .014, .0045); p.eyes((.36, .30, .20), 1.0); p.teeth()
    return p, dict(tone=(.80, .625, .555), hair=hair, scalp=(.15, .10, .07), age=.15, grime=0, red=1.7, lips=(.62, .30, .30), seed=87), None


def saskia(base, rest):
    """Aunt Saskia keeps the baths. She has seen everybody, and is not impressed."""
    p = Person(base, rest, Body(base, .95, wide=.35, fat=.5, belly=.35, bust=.55, limbs=.5, cheeks=1.0, double=.4, nose_long=.0, bulb=.2, lids=3, lips=.4), 88)
    robe = (.42, .50, .56)
    clogs(p, (.52, .38, .22)); n = len(p.parts); gown(p, "linen", robe, 1.10, .12, 13, .12, collar=1.425)
    # Striped, like everything that is hired out by the hour.
    for q in since(p, n):
        a = np.arctan2(q["v"][:, 0], -(q["v"][:, 1] - .01)); k = (np.sin(a * 14) > .35) * (q["v"][:, 2] < 1.085); k = np.where(q["v"][:, 2] > 1.085, np.sin(q["v"][:, 0] * 118) > .35, k) * 1.0; q["c"][:, :3] = q["c"][:, :3] * (1 - k[:, None]) + np.array(DELFT) * 1.15 * k[:, None]
    saffron.sash(p, STARCH, 1.10, .070, 1)
    # A towel round the neck, both ends in front, both damp.
    a = np.linspace(math.radians(38), math.radians(322), 30); s = p.J["upperarm_l"]; neck = [(math.sin(t) * (s[0] - .040), .014 - math.cos(t) * .096, s[2] + .052 - .020 * max(0, math.cos(t))) for t in a]; p.tube("linen", neck, .027, "spine_03", STARCH, 11, .8)
    for e in (-1, 1): z = np.linspace(s[2] + .042, 1.14 + .03 * e, 14); x = e * (.070 + .010 * smooth(1.40, 1.20, z)); strip(p, np.stack([x, np.array([front_of(p, u, v, .03) for u, v in zip(x, z)]) - .010, z], 1), .036, STARCH, "spine_03", .009, "linen")
    at, w, d = saffron.turban(p, STARCH, 1.15, 8, None, 0, (-9, 4)); saffron.on_turban(p, at, w, d, .034, .036)
    brows(p, (.36, .24, .14), 50, .014, .005); p.eyes((.30, .40, .34), .2); p.teeth()
    return p, dict(tone=(.82, .60, .53), hair=(.40, .27, .16), scalp=None, age=.35, grime=0, red=1.5, lips=(.68, .28, .27), seed=88), None


def huib(base, rest):
    """Uncle Huib, who can smell it from here, and has taken steps."""
    p = Person(base, rest, Body(base, wide=-.5, limbs=-.6, hollow=.5, nose_long=1.0, bulb=.5, chin=-.6, neck=-.5, sag=.4, lids=-3, ears=1.2, brow=-.2), 89)
    hair = (.50, .42, .32); brown = (.215, .165, .120)
    hose(p, (.20, .18, .16)); shoe(p, (.22, .16, .11), .03); n = len(p.parts); gown(p, "wool", brown, 1.05, .50, 10, .08); p.belt(1.05, .034, .032, (.18, .13, .09), "bronze"); cuffs(p, dim(STARCH, .85), .035)
    from frost import scarf
    scarf(p, (OCHRE, DELFT), 2, 1, .026, .40)
    # A bell, so that he can be found.
    y = front_of(p, .12, .98) - .022; p.lathe("bronze", [(.0, .030), (.010, .028), (.014, .010), (.022, -.010), (.024, -.014), (.021, -.014), (0, .008)], (.122, y, .990), "pelvis", (1, 1, 1), 18); p.lathe("iron", [(0, -.006), (.006, 0), (0, .006)], (.122, y, .974), "pelvis", (.4, .4, .4), 8)
    mop(p, 300, .055, hair, curl=.12, line=1.660, width=.013); brows(p, hair, 50, .015, .005); spectacles(p, (.32, .22, .12))
    # The peg.
    tip = p.b.co[(abs(p.b.C[:, 0]) < .004) & (p.b.C[:, 2] > 1.52) & (p.b.C[:, 2] < 1.57)]; k = tip[np.argmin(tip[:, 1])]
    for e in (-1, 1): p.box("wood", k + (e * .0195, -.006, .004), (.0065, .064, .012), "head", (.66, .52, .33), turn=rot("z", e * 9))
    p.tube("iron", [k + (-.022, .002, .004), k + (0, -.012, .012), k + (.022, .002, .004)], .0018, "head", (.45, .45, .45), 6)
    felt_hat(p, (.20, .17, .15), .050, .075, (-7, -5)); coronet(p, (-9, 7), .030, .034, up=.040)
    p.eyes((.42, .46, .44), .5); p.teeth((.72, .64, .50))
    return p, dict(tone=(.80, .63, .54), hair=hair, scalp=(.44, .36, .27), age=.55, grime=.1, red=1.0, stubble=.2, seed=89), None


def wilhelmina(base, rest):
    """Lady Wilhelmina, the King's widow. They have not met."""
    p = Person(base, rest, Body(base, .95, wide=-.3, limbs=-.4, bust=.3, hollow=.8, nose_long=.4, hook=.2, chin=.3, cheeks=.2, sag=.45, lids=8, lips=.1, neck=-.5), 90)
    hair = (.62, .59, .55); silk = (.075, .066, .082)
    shoe(p, (.09, .08, .09)); n = len(p.parts); gown(p, "velvet", silk, 1.12, .03, 17, .17); p.belt(1.12, .028, .024, (.10, .09, .10), None)
    # Lace at the hem, the wrists and the throat. The insurance was very generous.
    q = p.parts[-2]; v = q["v"]; a = np.arctan2(v[:, 0], -v[:, 1]); k = np.clip((.150 + .012 * abs(np.sin(a * 22)) - v[:, 2]) * 60, 0, 1) * (.55 + .45 * (np.sin(a * 66) * np.sin(v[:, 2] * 260) > 0)); q["c"][:, :3] = q["c"][:, :3] * (1 - .55 * k[:, None]) + np.array((.40, .38, .38)) * .55 * k[:, None]
    cuffs(p, STARCH, .070); ruff(p, .128, 32, .017)
    # His portrait, in a locket. It was done from a description.
    y = front_of(p, 0, 1.245) - .010; p.tube("gold", [(-.060, front_of(p, -.06, 1.34) - .004, 1.345), (-.030, front_of(p, -.03, 1.29) - .005, 1.285), (0, y, 1.262), (.030, front_of(p, .03, 1.29) - .005, 1.285), (.060, front_of(p, .06, 1.34) - .004, 1.345)], .0022, "spine_03", (1, 1, 1), 6); pin(p, (0, y - .002, 1.236), "spine_03", (.30, .10, .05), .019)
    mane(p, 440, .06, hair, .014, .03, puff=.010); cap(p, BLACK, .028)
    # The point of a widow's cap, and the veil that goes with it.
    c, w, d, t = head_shape(p); R = []
    for k in np.linspace(-1, 1, 17):
        a = k * 1.45; e = np.array([math.sin(a) * (w + .014), -math.cos(a) * (d + .014), 0]) + c; low = t - .062 - .030 * (1 - abs(k)) ** 1.5; R.append(np.array([e + (0, 0, low), e * (1.06, 1.06, 1) + (0, 0, low + .012), e * (1.03, 1.03, 1) + (0, 0, low + .040), e * (.96, .96, 1) + (0, 0, low + .042)]))
    v, q, uv = grid(R); p.add("linen", v, q, uv, "head", (.13, .12, .14)); soot_veil(p, (.090, .082, .098), .62, 66, .034, (.026, .044), .08); coronet(p, (-5, 3), .036, .052, up=.058)
    brows(p, dim(hair, .6), 48, .015, .0045); p.eyes((.44, .52, .58), .15); p.teeth()
    return p, dict(tone=(.815, .675, .605), hair=hair, scalp=(.50, .46, .42), age=.6, grime=0, red=.3, lips=(.55, .22, .24), seed=90), None


CAST = {f.__name__: f for f in (joost, griet, maarten, fenna, pieter, cornelis, lotte, saskia, huib, wilhelmina)}
