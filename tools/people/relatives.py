# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The king's relatives in Greenmantle: ordinary people who inherited things.

Every one of them wears a coronet, because every one of them has a claim.
Used by `cast.py`, which has the king, the squire and the Keep's household.
"""
import math

import numpy as np

import rig
from body import Body, smooth
from cast import (AND, OR, SUM, beard, brows, crown, face_hole, flat_ears, hands, head_shape, hose, legs, mane, mop,
                  moustache, rot, shirt, shoe, top, trunk)
import wardrobe
from wardrobe import unit


class Person(wardrobe.Person):
    sewn = True


LINEN, BONE = (.66, .63, .55), (.72, .69, .60)


# -------------------------------------------------------------- shared pieces ---
def dye(part, tint, where):
    """Colours part of a garment: an apron, a facing, a hem."""
    k = np.clip(np.asarray(where(part["v"]), float), 0, 1)[:, None]
    part["c"][:, :3] = part["c"][:, :3] * (1 - k) + np.asarray(tint, float) * k


def since(p, n):
    return p.parts[n:]


def apron(p, n, tint, high=1.30, hem=.30, half=.60, wide=.125, mat="linen"):
    """A second piece of cloth on the front of everything sewn since part `n`."""
    for q in list(since(p, n)):
        if q["v"][:, 2].min() > .85:
            if high > 1.12: p.overlay(q, lambda v: np.minimum.reduce([high - v[:, 2] - .5 * abs(v[:, 0]) ** 2, v[:, 2] - .9, wide + .18 * np.clip(1.16 - v[:, 2], 0, 1) - abs(v[:, 0]), .02 - v[:, 1]]), .006, tint, mat)
        else: p.overlay(q, lambda v: np.minimum(half - np.abs(np.arctan2(v[:, 0], -(v[:, 1] - .01))), (v[:, 2] - hem) * 3), .006, tint, mat)


def gown(p, mat, tint, waist=1.09, hem=.05, folds=13, flare=.12, off=.020, collar=1.40, sleeves=True, belt=(.28, .20, .14), buckle="bronze", low=.94):
    top(p, mat, tint, off, sleeves=sleeves, folds=.006, tie=waist, collar=collar)
    p.skirt(mat, waist, hem, off - .002, flare, folds, tint, m=50 if hem < .3 else 34)
    if belt:
        p.belt(waist, off + .012, .030, belt, buckle)


def mantle(p, mat, tint, size=1.0, drop=0.0, waves=.006):
    """Cloth lying round the neck and over the shoulders."""
    from wardrobe import grid
    a = 2 * np.pi * np.arange(72) / 72; ripple = np.sin(a * 9 + p.seed) * waves; up = p.J["upperarm_l"][2] - 1.375
    rows = ((.074, .072, 1.455, 0), (.086, .082, 1.440, .1), (.110, .104, 1.424, .35), (.158, .130, 1.406, .7), (.194, .150, 1.374, 1.0), (.212, .166, 1.330, 1.25), (.216, .172, 1.300, 1.35), (.214, .170, 1.298, 1.35))
    R = [np.stack([np.sin(a) * (x * size + ripple * k), .012 - np.cos(a) * (y * size + ripple * k) - .012 * (np.cos(a) > 0), 0 * a + z + up - drop * k - .030 * np.maximum(0, np.cos(a)) * k], 1) for x, y, z, k in rows]
    v, q, uv = grid(R); v = np.where(v[:, 2:] < 1.415 + up, p.outside(v, .042), p.outside(v, .014)); p.add(mat, v, q, uv, p.relax(p.cling(v), v, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), 5), tint)


def wimple(p, tint=BONE, veil=None, hole=(.064, .078), at=1.550, hem=1.27, size=1.0):
    """Linen round the face, the neck and the shoulders, and a veil over that."""
    p.tight("linen", lambda c, W: AND(c[:, 2] - 1.385, OR(SUM(W, "head", "neck") - .5, c[:, 2] - 1.41), -face_hole(c, hole, at)), .013, tint, .003, calm=10, clip=flat_ears(p, .008), clear=.009)
    mantle(p, "linen", tint, size)
    p.veil("linen", veil or tint, hem, 58, .026, over=(.020, .050))


def kerchief(p, tint, hem=1.43, front=78):
    """A cloth over the hair, falling behind the ears."""
    p.tight("linen", lambda c, W: AND(SUM(W, "head") - .5, c[:, 2] - 1.624 + 1.05 * np.clip(c[:, 1] + .09, 0, .12)), .012, tint, .003, calm=8, clip=flat_ears(p, .008), clear=.008)
    p.veil("linen", tint, hem, front, .024, flare=.012, tail=.05, over=(.019, .034))


def felt_hat(p, tint, brim=.075, tall=.085, tilt=(-5, 4), mat="wool"):
    c, w, d, t = head_shape(p); w, d = w + .016, d + .016; at = c + (0, .004, t - .075); turn = rot("x", tilt[0]) @ rot("y", tilt[1]); b = 1 + brim / d
    prof = [(b, .012), (b + .02, .016), (b, .020), (1.10, .004), (1.0, .010), (.98, .030), (.92, .030 + tall * .5), (.74, .030 + tall * .86), (.40, .030 + tall * .98), (0, .030 + tall)]
    p.lathe(mat, prof, at, "head", tint, 48, w, d, turn); p.lathe(mat, [(1.0, .004), (b, .012)], at, "head", tuple(np.array(tint) * .55), 48, w, d, turn)
    p.lathe("leather", [(1.0, .012), (1.025, .014), (1.015, .030), (.99, .031)], at, "head", (.24, .17, .11), 48, w, d, turn)


def coronet(p, tilt=(-6, 4), over=0.0, tall=.034, at=(.003, .006), up=.066, gold=(1, 1, 1)):
    was, p.now = p.now, "Crown"
    c, w, d, t = head_shape(p)
    crown(p, c + (at[0], at[1], t - up), d + .007 + over, (w + .012 + over) / (d + .007 + over), 1.02, rot("y", tilt[0]) @ rot("x", tilt[1]), tall, gold)
    p.now = was


def round_neck(p, tint, r=.030, z=.052, mat="wool", wide=.040):
    s = p.J["upperarm_l"]
    line = [(math.sin(a) * (s[0] - wide), .015 - math.cos(a) * .086, s[2] + z - .025 * max(0, math.cos(a))) for a in np.linspace(0, math.tau, 40)]
    p.tube(mat, line, [r + .006 * (math.cos(a) < 0) + .003 * math.sin(a * 5) for a in np.linspace(0, math.tau, 40)], "spine_03", tint, 12)


def fringe(p, count, length, tint, high=1.60, low=1.50, curl=.2):
    """What is left round the back and sides."""
    p.hair(lambda q: smooth(-.02, .0, q[:, 1]) * (q[:, 2] < high) * (q[:, 2] > low), count, length, .014, lambda q: (np.sign(q[0]) * .5, .3, -1), .6, curl, 5, tint, .004, .008)


def jerkin(p, mat, tint, linen, tie, off=.030):
    """A sleeveless coat over a shirt: the shirt is only there where it shows."""
    coat = lambda c, W: AND(trunk(c, W) - .12, 1.375 - c[:, 2] - .10 * np.clip(-c[:, 1], 0, .2), .165 - abs(c[:, 0]))
    p.tight("linen", lambda c, W: AND(shirt(c, W, 1.14, 1.41), .060 - coat(c, W)), .014, linen, .006, calm=20, loose=.014, hull="skin")
    p.tight(mat, lambda c, W: AND(coat(c, W), c[:, 2] - tie + .035), off, tint, .005, calm=30, loose=.018, tie=tie)


def purse(p, z=1.0, side=1, tint=(.34, .24, .15)):
    x = side * .165
    p.lathe("leather", [(0, -.060), (.030, -.052), (.040, -.030), (.032, -.004), (.016, .010), (.022, .020), (0, .022)], (x, -.085, z - .03), "pelvis", tint, 18, 1, .7)


def spectacles(p, tint=(.30, .22, .14)):
    """Two rings riveted together, which is as far as anybody has got."""
    for s, e in ((1, "l"), (-1, "r")):
        v = p.b.eye[e][0]; c = v.mean(0); y = v[:, 1].min() - .016
        ring = [(c[0] + math.cos(a) * .0205, y, c[2] - .003 + math.sin(a) * .0205) for a in np.linspace(0, math.tau, 26)]
        p.tube("wood", ring, .0024, "head", tint, 7)
    l, r = p.b.eye["l"][0].mean(0), p.b.eye["r"][0].mean(0); y = p.b.eye["l"][0][:, 1].min() - .017
    p.tube("wood", [(l[0] * k + r[0] * (1 - k), y - .004 * math.sin(math.pi * k), l[2] + .010 * math.sin(math.pi * k)) for k in np.linspace(.32, .68, 7)], .0026, "head", tint, 7)


# -------------------------------------------------------------------- people ---
def odo(base, rest):
    """Cousin Odo, who collects the toll and counts it twice."""
    p = Person(base, rest, Body(base, wide=-.35, limbs=-.4, hollow=.8, nose_long=1.2, hook=.35, chin=-.3, neck=-.4, sag=.5, lids=7, ears=.7), 21)
    green = (.255, .270, .205)
    hose(p, (.33, .20, .16)); shoe(p, (.30, .21, .15), .04)
    gown(p, "wool", green, 1.05, .46, 10, .08); purse(p, 1.0, 1); purse(p, .99, -1)
    round_neck(p, (.36, .20, .15), .024)
    hair = (.30, .22, .15); mop(p, 460, .070, hair, curl=.10, line=1.648); coronet(p, (-9, 6)); brows(p, hair, 60, .016, .005); p.eyes((.30, .34, .28), .3); p.teeth((.72, .64, .48))
    return p, dict(tone=(.76, .58, .47), hair=hair, scalp=hair, stubble=.6, age=.5, grime=.3, red=.5, seed=21), None


def sybil(base, rest):
    """Cousin Sybil, who writes the toll down."""
    p = Person(base, rest, Body(base, .95, wide=-.4, bust=.35, hollow=.6, nose_long=.5, hook=.3, chin=.3, sag=.35, lids=8, lips=-.2), 22)
    ink = (.170, .175, .205)
    shoe(p, (.20, .15, .12)); gown(p, "wool", ink, 1.10, .04, 13, .10, belt=(.22, .16, .12))
    wimple(p); coronet(p, (4, 5), .022)
    # Keys, and the reason nobody borrows them.
    for k in range(4):
        x = -.135 - .012 * k; p.tube("iron", [(x, -.105 + .004 * k, 1.075), (x - .003, -.108, 1.02 - .006 * k), (x, -.106, .985 - .010 * k)], [.0025, .0025, .004], "pelvis", (.5, .5, .5), 6)
    brows(p, (.24, .17, .12), 46, .014, .0045); p.eyes((.28, .30, .34), .2); p.teeth()
    return p, dict(tone=(.80, .64, .55), hair=(.24, .17, .12), age=.42, grime=.05, red=.45, seed=22), None


def edwin(base, rest):
    """Great-Uncle Edwin, who watches the stars and, on clear nights, the king."""
    p = Person(base, rest, Body(base, wide=-.3, limbs=-.6, hollow=1.1, nose_long=.8, nose_wide=.3, hook=.5, brow=.4, sag=1.1, lids=9, ears=1.0, neck=-.4), 23)
    night = (.150, .160, .205); white = (.74, .72, .67)
    shoe(p, (.28, .20, .15)); gown(p, "velvet", night, 1.08, .06, 13, .11, belt=(.34, .24, .14), buckle="gold")
    p.cloak("velvet", (.135, .115, .19), .10, 54, .95, lining=("wool", (.40, .36, .28)))
    round_neck(p, (.52, .46, .36), .022, mat="linen")
    beard(p, 760, .34, white, .015, .10, .30, .012, .75); moustache(p, 80, .080, white, .9); brows(p, white, 100, .030, .008, 1.1); fringe(p, 260, .13, white, 1.605)
    c, w, d, t = head_shape(p)
    p.tight("velvet", lambda cc, W: AND(SUM(W, "head") - .5, cc[:, 2] - 1.665 + .35 * np.clip(cc[:, 1] + .09, 0, .11)), .007, (.17, .12, .20), .001, calm=8)
    coronet(p, (8, 7), .002, .030); spectacles(p)
    p.eyes((.38, .46, .52), .5); p.teeth((.68, .60, .44), {(True, 2), (False, -1)})
    return p, dict(tone=(.80, .62, .53), red=.8, hair=white, beard=white, scalp=None, age=1.0, grime=.1, seed=23), None


def agnes(base, rest):
    """Dame Agnes, who moved out of the tower in good time."""
    p = Person(base, rest, Body(base, 1.0, fat=.45, belly=.2, bust=.4, cheeks=.6, double=.3, sag=.95, nose_wide=.4, bulb=.5, lids=6), 24)
    shoe(p, (.33, .24, .17)); n = len(p.parts)
    gown(p, "wool", (.330, .245, .190), 1.11, .07, 12, .13, belt=None); apron(p, n, (.60, .56, .47), 1.08, .16, .75)
    p.belt(1.11, .032, .020, (.56, .52, .43), None)
    # A shawl crossed over the front.
    round_neck(p, (.44, .27, .22), .034, .044, wide=.030)
    kerchief(p, (.50, .42, .35)); coronet(p, (-9, 6), .020)
    hair = (.60, .57, .53); p.hair(lambda q: smooth(-.012, .0, q[:, 2] - (1.616 - 1.15 * np.clip(q[:, 1] + .09, 0, .1))) * smooth(.012, .0, q[:, 2] - (1.616 - 1.15 * np.clip(q[:, 1] + .09, 0, .1))) * (q[:, 1] < -.02), 70, .035, .008, lambda q: (np.sign(q[0]), .2, -.4), .3, .3, 4, hair)
    brows(p, (.44, .40, .36), 46, .014, .005); p.eyes((.32, .28, .18), .3); p.teeth((.74, .66, .52), {(True, -1)})
    return p, dict(tone=(.80, .61, .51), red=1.0, hair=hair, scalp=hair, age=.95, grime=.15, seed=24), None


def tobias(base, rest):
    """Cousin Tobias, whom all of this is happening to on an empty stomach."""
    p = Person(base, rest, Body(base, fat=.25, belly=.45, wide=-.1, cheeks=.7, double=.3, bulb=.7, nose_wide=.4, sag=.6, lids=13, ears=.5, lips=.3), 25)
    hair = (.34, .24, .14)
    hose(p, (.30, .30, .33)); shoe(p, (.31, .22, .15), .06)
    jerkin(p, "wool", (.295, .185, .170), LINEN, 1.05)
    p.skirt("linen", 1.04, .60, .026, .07, 11, LINEN); p.belt(1.05, .038, .028, (.31, .21, .14))
    mop(p, 560, .105, hair, curl=.35); beard(p, 520, .045, hair, .012, .25, .5, .006, .4); moustache(p, 50, .026, hair, .7); brows(p, hair, 64, .018, .006, .3)
    round_neck(p, LINEN, .011, .046, "linen", .050); coronet(p, (15, -10), .010, .032); p.eyes((.34, .36, .26), 1.0); p.teeth()
    return p, dict(tone=(.80, .58, .48), red=1.6, hair=hair, beard=hair, scalp=(.20, .14, .085), age=.3, grime=.5, seed=25), None


def griselda(base, rest):
    """Aunt Griselda, whose thumb weighs four ounces."""
    p = Person(base, rest, Body(base, .85, fat=.55, belly=.45, wide=.55, limbs=.7, bust=.45, neck=.7, cheeks=.6, double=.5, jaw=.6, bulb=.4, nose_wide=.5, sag=.6, lids=6), 26)
    shoe(p, (.33, .25, .18), .03); n = len(p.parts)
    gown(p, "wool", (.265, .285, .310), 1.10, .10, 12, .13, belt=None); apron(p, n, (.71, .69, .63), 1.29, .18, .80, .115)
    p.belt(1.10, .032, .022, (.66, .63, .56), None)
    round_neck(p, (.60, .57, .50), .013, .046, "linen", .046); kerchief(p, (.60, .55, .46)); coronet(p, (7, 5), .020)
    hair = (.45, .27, .14); brows(p, hair, 60, .017, .006, .3); p.eyes((.30, .36, .40), .2); p.teeth()
    return p, dict(tone=(.81, .60, .50), red=1.4, hair=hair, scalp=hair, age=.6, freckles=.4, grime=.15, seed=26), None


def hob(base, rest):
    """Uncle Hob, who carries the sacks and does not discuss the thumb."""
    p = Person(base, rest, Body(base, fat=.35, belly=.7, wide=.3, limbs=.5, neck=.6, cheeks=.9, double=.6, bulb=1.1, nose_wide=.8, sag=.7, lids=3, ears=1.0), 27)
    hair = (.50, .44, .36); smock = (.64, .60, .50)
    hose(p, (.36, .30, .23)); shoe(p, (.36, .27, .19), .08)
    top(p, "linen", smock, .024, folds=.010, tie=1.02); p.skirt("linen", 1.02, .56, .028, .09, 12, smock); p.belt(1.02, .038, .030, (.33, .24, .16))
    round_neck(p, (.40, .30, .22), .026)
    fringe(p, 220, .050, hair, 1.615); moustache(p, 150, .070, hair, 1.0, .012, .10); brows(p, hair, 90, .022, .007, .8)
    coronet(p, (-5, 9), 0, .030); p.eyes((.34, .30, .20), .3); p.teeth((.74, .66, .50), {(True, 1)})
    return p, dict(tone=(.82, .60, .49), red=1.3, hair=hair, scalp=None, stubble=.35, age=.75, grime=.2, seed=27), None


def wilf(base, rest):
    """Cousin Wilf, sixteen, who can sleep on anything."""
    p = Person(base, rest, Body(base, .2, wide=-.6, limbs=-.8, neck=-.8, head=.08, ears=1.2, nose_long=.3, bulb=.3, hollow=.2, lids=14), 28)
    hair = (.56, .27, .10); smock = (.52, .47, .37)
    hose(p, (.28, .27, .22)); shoe(p, (.35, .26, .18), .04)
    top(p, "linen", smock, .024, folds=.010, tie=1.03); p.skirt("linen", 1.03, .62, .028, .08, 11, smock); p.belt(1.03, .036, .022, (.34, .25, .17), None)
    mop(p, 600, .095, hair, curl=.3, whorl=(-.015, .05)); brows(p, hair, 46, .013, .0045)
    round_neck(p, smock, .012, .046, "linen", .050); coronet(p, (-15, -10), .008, .030); p.eyes((.30, .40, .32), .3); p.teeth()
    return p, dict(tone=(.84, .66, .56), red=.9, hair=hair, scalp=(.34, .17, .07), freckles=1.0, age=0, grime=.35, seed=28), None


def barnaby(base, rest):
    """Uncle Barnaby, brewer, and his own best customer."""
    p = Person(base, rest, Body(base, fat=.75, belly=1.15, wide=.9, neck=1.2, limbs=.9, cheeks=1.3, double=1.2, bulb=1.4, nose_wide=.9, brow=.4, sag=.6, lids=4, ears=.5), 29)
    ginger = (.44, .215, .085); n = 0
    hose(p, (.29, .24, .19)); shoe(p, (.32, .22, .15), .16)
    top(p, "linen", (.58, .52, .41), .020, folds=.008, tie=1.045); n = len(p.parts)
    p.skirt("linen", 1.04, .44, .022, .10, 12, (.58, .52, .41)); apron(p, n - 1, (.27, .175, .105), 1.30, .10, .95, .135, "leather")
    p.belt(1.045, .034, .050, (.22, .14, .09), "gold"); round_neck(p, (.55, .50, .40), .014, .046, "linen", .046)
    beard(p, 760, .17, ginger, .016, .22, .45, .016); moustache(p, 130, .080, ginger, .7, .013, .14); brows(p, ginger, 100, .024, .008, .9); fringe(p, 230, .060, ginger, 1.62, curl=.35)
    coronet(p, (8, 8), 0, .034); p.eyes((.26, .38, .42), .7); p.teeth((.76, .68, .52), {(True, 0)})
    return p, dict(tone=(.82, .57, .46), red=1.8, hair=ginger, beard=ginger, scalp=None, age=.55, grime=.25, seed=29), None


def prudence(base, rest):
    """Aunt Prudence, who lives over a brewery and is against it."""
    p = Person(base, rest, Body(base, .9, wide=-.7, limbs=-.7, bust=.1, hollow=1.3, nose_long=1.1, hook=.8, chin=.7, sag=.7, lids=5, lips=-.6, neck=-.6), 30)
    black = (.085, .080, .085)
    shoe(p, (.12, .10, .09)); gown(p, "wool", black, 1.10, .03, 12, .08, belt=(.14, .11, .10), buckle=None)
    wimple(p, (.76, .74, .68), (.105, .100, .105), (.060, .074), hem=1.10); coronet(p, (0, 3), .022, .026)
    brows(p, (.20, .15, .12), 44, .013, .0042); p.eyes((.30, .32, .34), .1); p.teeth()
    return p, dict(tone=(.82, .68, .60), hair=(.20, .15, .12), age=.7, grime=0, red=.25, seed=30), None


def twin(base, rest, v=0):
    """Cousins Osbert and Osgar. Nobody has ever told them apart; they have scales for it."""
    p = Person(base, rest, Body(base, fat=.5, belly=.8, wide=.1, neck=.4, cheeks=1.1, double=.7, nose_long=.2, bulb=.6, sag=.2, lids=6, ears=.3), 31)
    a, b = [((.32, .150, .145), (.40, .335, .215)), ((.165, .235, .215), (.40, .335, .215))][v]; side = 1 if v == 0 else -1
    hose(p, (.24, .19, .18)); shoe(p, (.30, .20, .14), .02); n = len(p.parts)
    top(p, "velvet", a, .021, folds=.005, tie=1.04); p.skirt("velvet", 1.04, .55, .021, .10, 12, a)
    for q in list(since(p, n)): p.overlay(q, lambda c: c[:, 0] * side, .0015, b)
    p.belt(1.04, .034, .034, (.26, .17, .12), "gold")
    s = p.J["upperarm_l"]; line = [(math.sin(t) * (s[0] - .035), .015 - math.cos(t) * .094, s[2] + .050 - .030 * max(0, math.cos(t))) for t in np.linspace(0, math.tau, 40)]
    p.fur(line, .024, 1700, .024, (.30, .20, .13), width=.009)
    hair = (.20, .13, .085); mop(p, 560, .100, hair, curl=.06, line=1.640); moustache(p, 110, .050, hair, -.25, .010, .25); brows(p, hair, 70, .017, .006, .2)
    coronet(p, (-6 * side, 4), .012, .040); p.eyes((.24, .20, .12), .2); p.teeth()
    return p, dict(tone=(.82, .63, .53), red=1.0, hair=hair, scalp=(.13, .09, .06), age=.25, grime=.05, seed=31), None


def constance(base, rest):
    """Great-Aunt Constance, who knows which twin is heavier and will not say."""
    p = Person(base, rest, Body(base, .95, wide=-.5, limbs=-.7, bust=.1, hollow=1.2, nose_long=.7, hook=.5, chin=.4, sag=1.2, lids=10, lips=-.5, neck=-.5), 32)
    plum = (.235, .170, .205)
    shoe(p, (.18, .13, .11)); gown(p, "velvet", plum, 1.11, .03, 13, .10, belt=(.30, .22, .15), buckle="gold")
    p.cloak("velvet", (.18, .15, .19), .04, 50, 1.0, lining=("wool", (.46, .42, .38)))
    s = p.J["upperarm_l"]; line = [(math.sin(a) * (s[0] - .010), .012 - math.cos(a) * .106, s[2] + .055 - .03 * max(0, math.cos(a)) ** 1.5) for a in np.radians(np.linspace(28, 332, 36))]
    p.fur(line, .036, 2600, .030, (.74, .72, .67), spots=.03, width=.010)
    wimple(p, (.74, .71, .64), (.66, .63, .57)); coronet(p, (3, 5), .022, .046)
    brows(p, (.62, .60, .56), 44, .014, .0045); p.eyes((.40, .46, .50), .4); p.teeth((.72, .64, .48))
    return p, dict(tone=(.82, .68, .60), hair=(.62, .60, .56), age=1.1, grime=0, red=.35, seed=32), None


def humphrey(base, rest):
    """Lord Humphrey, who was promised the kitchen by Michaelmas. Not which."""
    p = Person(base, rest, Body(base, wide=-.4, limbs=-.6, hollow=1.2, nose_long=1.0, nose_wide=.5, bulb=.4, brow=.6, sag=1.3, lids=11, ears=1.2, neck=-.5), 33)
    grey = (.64, .62, .57); robe = (.290, .212, .150)
    shoe(p, (.27, .20, .14)); gown(p, "velvet", robe, 1.07, .07, 13, .10, belt=(.24, .17, .12), buckle="gold")
    s = p.J["upperarm_l"]; line = [(math.sin(a) * (s[0] - .020), .012 - math.cos(a) * .104, s[2] + .052 - .03 * max(0, math.cos(a)) ** 1.5) for a in np.radians(np.linspace(20, 340, 36))]
    p.fur(line, .032, 2000, .034, (.42, .36, .28), width=.011)
    beard(p, 900, .52, grey, .016, .10, .22, .014, .8); moustache(p, 90, .110, grey, 1.0); brows(p, grey, 110, .034, .009, 1.2); fringe(p, 300, .20, grey, 1.61)
    coronet(p, (-4, 10), 0, .050, gold=(.8, .8, .8)); p.eyes((.36, .40, .42), .6); p.teeth((.64, .56, .40), {(True, 0), (True, -2), (False, 1)})
    return p, dict(tone=(.80, .64, .55), red=.6, hair=grey, beard=grey, scalp=None, age=1.2, grime=.35, seed=33), None


def matilda(base, rest):
    """Dame Matilda, architect. It will be worth it when it is finished."""
    p = Person(base, rest, Body(base, .9, wide=.0, limbs=.2, bust=.25, hollow=.4, nose_long=.3, brow=.2, jaw=.3, chin=.3, sag=.2, lids=5), 34)
    hair = (.17, .115, .08)
    hose(p, (.24, .20, .17)); shoe(p, (.34, .24, .16), .20)
    jerkin(p, "wool", (.345, .250, .150), (.60, .55, .45), 1.06)
    p.skirt("wool", 1.05, .20, .026, .11, 12, (.345, .250, .150), m=44); p.belt(1.06, .040, .044, (.29, .20, .13)); purse(p, 1.03, -1)
    round_neck(p, (.20, .25, .27), .026)
    mane(p, 460, .16, hair, .016, .05, puff=.004); coronet(p, (-7, 6), .008, .032)
    # Compasses behind the ear, where other people keep a quill.
    c, w, d, t = head_shape(p)
    for k in (-.006, .006): p.tube("iron", [c + (w + .012, -.055, 1.585), c + (w + .013 + k, .035, 1.600 + k)], [.0022, .0012], "head", (.5, .5, .5), 6)
    brows(p, hair, 56, .015, .005); p.eyes((.26, .19, .10), .1); p.teeth()
    return p, dict(tone=(.70, .50, .39), hair=hair, scalp=(.12, .08, .06), age=.35, grime=.45, red=.6, seed=34), None


def mason(base, rest, v=0):
    look = [dict(shape=dict(wide=.7, limbs=.8, neck=.8, jaw=.6, brow=.6, nose_wide=.4, sag=.4, lids=5), tone=(.74, .54, .43), hair=(.28, .18, .11), wool=(.40, .22, .15)),
            dict(shape=dict(wide=.4, limbs=.5, hollow=.7, nose_long=.6, hook=.4, brow=.4, sag=.5, lids=6, ears=.6), tone=(.60, .42, .31), hair=(.10, .08, .07), wool=(.24, .28, .30))][v]
    p = Person(base, rest, Body(base, **look["shape"]), 35 + v); wool, hair = look["wool"], look["hair"]
    hose(p, (.34, .29, .23)); shoe(p, (.38, .29, .21), .14); n = len(p.parts)
    top(p, "wool", wool, .020, folds=.007, tie=1.03); p.skirt("wool", 1.03, .56, .024, .08, 10, wool); apron(p, n, (.44, .32, .21), 1.24, .30, .75, .11, "leather")
    p.belt(1.03, .036, .040, (.27, .19, .13)); round_neck(p, tuple(np.array(wool) * .7), .026)
    felt_hat(p, [(.30, .25, .19), (.20, .185, .165)][v], [.080, .060][v], [.075, .105][v]); fringe(p, 240, .075, hair, 1.63); beard(p, 420, .055 if v == 0 else .085, hair, .012, .22, .5, .008); moustache(p, 70, .040, hair, .8); brows(p, hair, 76, .019, .006, .5)
    p.eyes([(.30, .36, .40), (.16, .10, .06)][v], .3); p.teeth((.72, .64, .50))
    return p, dict(tone=look["tone"], hair=hair, beard=hair, age=.45, grime=1.0, red=.9, seed=35 + v), None


def ermintrude(base, rest):
    """Cousin Ermintrude, on what was going to be the happiest day of her life."""
    p = Person(base, rest, Body(base, .95, wide=-.2, bust=.3, cheeks=.4, nose_long=.2, bulb=.2, sag=0, lids=1, lips=.2), 37)
    cream = (.78, .73, .62); hair = (.58, .38, .17)
    shoe(p, (.70, .64, .52)); gown(p, "velvet", cream, 1.13, .02, 14, .15, belt=None); p.belt(1.13, .030, .026, (.80, .60, .25), "gold")
    round_neck(p, (.74, .58, .28), .012, .048, "velvet", .050)
    mane(p, 700, .34, hair, .017, .12, puff=.008)
    p.cloak("linen", (.84, .82, .76), .30, 74, .9)
    # Flowers, and a coronet on top of the flowers.
    c, w, d, t = head_shape(p); rg = np.random.default_rng(4)
    for k in range(26):
        a = math.tau * k / 26; at = c + (math.sin(a) * (w + .022), -math.cos(a) * (d + .022), t - .072 - .006 * math.cos(a) + rg.uniform(-.006, .006)); r = rg.uniform(.010, .015)
        p.lathe("linen", [(0, -r * .5), (r, 0), (r * .7, r * .5), (0, r * .3)], at, "head", [(.80, .78, .72), (.72, .36, .36), (.30, .36, .18)][k % 3], 7, turn=rot("z", math.degrees(a)) @ rot("x", 70))
    coronet(p, (-4, 3), .010, .036); brows(p, tuple(np.array(hair) * .7), 50, .014, .0045); p.eyes((.26, .38, .30), .1); p.teeth()
    return p, dict(tone=(.86, .69, .60), hair=hair, scalp=(.40, .26, .12), age=.02, grime=0, red=1.0, freckles=.5, lips=(.66, .30, .28), seed=37), None


def theobald(base, rest):
    """Bishop Theobald, who does weddings, and would like this noted."""
    p = Person(base, rest, Body(base, fat=.7, belly=1.0, wide=.2, neck=1.0, cheeks=1.2, double=1.3, bulb=.7, nose_wide=.4, sag=.8, lids=8), 38)
    alb, red, gold = (.76, .73, .65), (.40, .10, .11), (.66, .50, .20)
    shoe(p, (.42, .12, .12)); gown(p, "linen", alb, 1.08, .04, 14, .11, belt=None)
    p.cloak("velvet", red, .10, 40, 1.1, lining=("wool", (.60, .46, .22)))
    # The stole.
    n = len(p.parts); s = p.J["upperarm_l"]
    line = [(math.sin(a) * (s[0] - .030), .015 - math.cos(a) * .098, s[2] + .052 - .040 * max(0, math.cos(a))) for a in np.radians(np.linspace(14, 346, 40))]
    p.tube("velvet", line, .026, "spine_03", gold, 10, .5)
    c, w, d, t = head_shape(p); r = max(w, d) + .008
    # Two pointed boards and a band: a mitre.
    was, p.now = p.now, "Crown"
    p.lathe("gold", [(1, -.010), (1.03, -.008), (1.03, .020), (1, .022)], c + (0, .004, t - .070), "head", (.9, .9, .9), 40, w + .012, d + .012, rot("x", 6))
    for f in (-1, 1):
        rows = []
        for k in np.linspace(0, 1, 14):
            half = (w + .010) * (1.0 + .28 * math.sin(k * 2.2)) * (1 - max(0, k - .55) / .45) ** .8; xs = np.linspace(-1, 1, 15) * max(half, .002)
            dep = np.sqrt(np.clip(1 - (xs / (w + .034)) ** 2, .02, 1)) * (d + .008) * (1 - .78 * k); rows.append(np.stack([xs, f * dep, 0 * xs + .225 * k], 1))
        R = np.array(rows) @ rot("x", 6).T + c + (0, .004, t - .066); H, W = R.shape[:2]; i = np.arange(H * W).reshape(H, W); q = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4); q = q if f < 0 else q[:, ::-1]
        v = R.reshape(-1, 3); tint = np.where((abs(v[:, :1] - 0) < .012) | (v[:, 2:] < v[:, 2].min() + .02), gold, (.74, .70, .62)); p.add("velvet", v, q, v[:, [0, 2]] * 2, "head", tint); p.add("velvet", v - (0, f * .003, 0), q[:, ::-1], v[:, [0, 2]] * 2, "head", tint)
    p.now = was
    hair = (.55, .52, .48); fringe(p, 180, .040, hair, 1.60); brows(p, hair, 80, .020, .007, .7); p.eyes((.30, .36, .42), .4); p.teeth((.78, .72, .58))
    return p, dict(tone=(.84, .64, .55), red=1.4, hair=hair, scalp=None, age=.7, grime=0, seed=38), None


CAST = {f.__name__: f for f in (odo, sybil, edwin, agnes, tobias, griselda, hob, wilf, barnaby, prudence, constance, humphrey, matilda, ermintrude, theobald)}
CAST |= {"osbert": twin, "osgar": lambda b, r: twin(b, r, 1), "mason_a": mason, "mason_b": lambda b, r: mason(b, r, 1)}
