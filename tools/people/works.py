# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The side of the family that works for a living. They made the crown. It has not been paid for.

Flannel, leather, soot and a very tall hat. Used by `cast.py`.
"""
import math

import numpy as np

from body import Body, smooth
import cast
import relatives
import saffron
from cast import AND, SUM, beard, brows, flat_ears, head_shape, hose, mane, moustache, mop, rot, shoe
from fen import cap, clogs, cuffs, dim, front_of, gown, ruff, tall_hat, top
from frost import braid, shawl, strip
from relatives import apron, coronet, fringe, kerchief, mantle, purse, round_neck, since
from wardrobe import grid, unit

FLANNEL, SLATE, HIDE, SCORCHED = (.42, .085, .070), (.17, .19, .215), (.33, .215, .135), (.12, .095, .080)
BONE, BOTTLE, STRAW, PLUM = (.70, .66, .56), (.10, .25, .17), (.55, .42, .20), (.20, .10, .14)


class Person(relatives.Person):
    pass


# -------------------------------------------------------------- shared pieces ---
def plaid(p, n, tint, wide=.052, z0=0.0, line=.30):
    """Checks, both ways, on everything sewn since part `n`. It is always flannel."""
    for q in since(p, n):
        if q["mat"] != "wool": continue
        v = q["v"]; a = np.arctan2(v[:, 0], -(v[:, 1] - .01)) * .17; f = lambda x: np.clip((line - abs((x / wide) % 1 - .5) * 2 + (1 - line) * 0) * 8 + .2, 0, 1)
        k = np.maximum(f(a) * .62, f(v[:, 2] + z0) * .62); k = np.where((f(a) > .5) & (f(v[:, 2] + z0) > .5), .95, k); q["c"][:, :3] = q["c"][:, :3] * (1 - k[:, None]) + np.asarray(tint, float) * k[:, None]


def singe(p, parts, seed, count=22, low=.1, high=1.4):
    """Where the sparks landed. Each hole has a story, and it is the same one."""
    r = np.random.default_rng(seed)
    for q in parts:
        v = q["v"]
        for _ in range(count):
            x, z, w = r.uniform(-.19, .19), r.uniform(low, high), r.uniform(.004, .016); k = np.clip(1.5 - np.hypot(v[:, 0] - x, v[:, 2] - z) / w, 0, 1) * (v[:, 1] < .02); q["c"][:, :3] = q["c"][:, :3] * (1 - .9 * k[:, None]) + np.array((.03, .022, .02)) * .9 * k[:, None]


def rolled(p, tint):
    """Sleeves up. There is work on."""
    for e in "lr":
        a, b = p.J[f"lowerarm_{e}"], p.J[f"hand_{e}"]; d = unit(b - a); p.tube("linen", [a + d * k for k in (.030, .050, .072)], [.049, .056, .050], f"lowerarm_{e}", tint, 16)


def goggles(p, lens=(.05, .16, .09), up=False):
    """Two bottle ends and a strap. On the forehead they are only for show."""
    c, w, d, t = head_shape(p); e = p.b.eye["l"][0].mean(0); z = e[2] + (.062 if up else -.002)
    for s in (-1, 1):
        x = s * (.031 if up else abs(e[0])); y = min(front_of(p, x, z, .016), p.b.eye["l"][0][:, 1].min()) - (.004 if up else .006); turn = rot("x", 90 + (14 if up else 0)) @ rot("y", s * 10)
        p.lathe("leather", [(.026, -.014), (.028, 0), (.027, .008), (.021, .010)], (x, y + .006, z), "head", HIDE, 26, 1, 1, turn); p.lathe("bronze", [(.0245, .006), (.0250, .012), (.0200, .013), (.0195, .008)], (x, y + .006, z), "head", (1, 1, 1), 26, 1, 1, turn)
        p.lathe("gem", [(.0205, .008), (.014, .0105), (0, .012)], (x, y + .006, z), "head", lens, 20, 1, 1, turn)
    a = np.linspace(math.radians(32), math.radians(328), 36); p.tube("leather", [c + (math.sin(q) * (w + .012), -math.cos(q) * (d + .012), z - (.004 if up else .0) + .012 * max(0, -math.cos(q))) for q in a], .0075, "head", dim(HIDE, .7), 8, .45)


def hot_hat(p, tint=(.30, .23, .17), tilt=(-6, 4)):
    """A leather cap with a flap behind, for what comes down when one is looking up."""
    p.tight("leather", lambda c, W: AND(SUM(W, "head") - .5, c[:, 2] - 1.628 + 1.05 * np.clip(c[:, 1] + .09, 0, .11)), .013, tint, .002, calm=8, clip=flat_ears(p, .008), clear=.010)
    p.veil("leather", dim(tint, .85), 1.44, 84, .020, flare=.03, over=(.018, .030))


def tool(p, x, z, long, head, mat="iron", tint=(.7, .7, .7), wood=(.50, .36, .22), r=.0085):
    """Something in the belt, handle up."""
    y = front_of(p, x, z, .03) - .012; p.tube("wood", [(x, y, z - long * .35), (x + .004, y - .004, z + long * .65)], r, "pelvis", wood, 8)
    if head: p.box(mat, (x + .004, y - .005, z + long * .65), head, "pelvis", tint, turn=rot("y", 5))


def back_of(p, x, z, wide=.055):
    return max(q["v"][(abs(q["v"][:, 0] - x) < wide) & (abs(q["v"][:, 2] - z) < wide), 1].max() for q in p.parts if ((abs(q["v"][:, 0] - x) < wide) & (abs(q["v"][:, 2] - z) < wide)).any())


# -------------------------------------------------------------------- people ---
def dilys(base, rest):
    """Aunt Dilys, glass. She built the house herself, and can see you."""
    p = Person(base, rest, Body(base, .95, wide=-.1, limbs=.1, bust=.25, cheeks=1.1, nose_long=.4, hollow=.1, jaw=.2, lids=4, sag=.25, lips=.1), 101)
    hair = (.36, .19, .10); teal = (.115, .200, .190)
    shoe(p, (.20, .15, .11), .03); n = len(p.parts); gown(p, "wool", teal, 1.09, .10, 12, .11); apron(p, n, HIDE, 1.31, .26, .70, .130, "leather"); singe(p, since(p, n), 101, 16); p.belt(1.09, .036, .036, (.24, .17, .12)); rolled(p, BONE)
    # Beads of her own, no two of them a mistake.
    s = p.J["upperarm_l"]; at = []
    for k in range(21): a = math.radians(-78 + 7.8 * k); x, z = math.sin(a) * (s[0] - .055), s[2] + .040 - .088 * math.cos(a) ** 1.4; r = .0085 + .0045 * math.cos(a); at.append(((x, front_of(p, x, z, .022) - r * .6, z), r))
    for k, (c, r) in enumerate(at): p.lathe("gem", [(0, -r), (r * .7, -r * .7), (r, 0), (r * .7, r * .7), (0, r)], c, "spine_03", [BOTTLE, (.42, .20, .05), (.06, .14, .30), (.44, .42, .36)][k % 4], 12)
    # The blowing iron, through the belt behind, like a sword but useful.
    p.tube("iron", [(x, back_of(p, x, z) + .012, z) for x, z in ((.130, .70), (.105, .88), (.080, 1.06), (.050, 1.24), (.020, 1.42))], [.0095, .008, .0075, .008, .009], "spine_02", (.72, .68, .64), 9)
    mane(p, 420, .09, hair, .014, .12, puff=.006); braid(p, (.078, -.010, 1.520), (1, -.120), .26, hair, .017, 7, BOTTLE); kerchief(p, (.44, .40, .30), 1.45, 82); goggles(p, up=True); coronet(p, (6, 4), .030, .034, up=.036)
    brows(p, dim(hair, .8), 50, .014, .005); p.eyes((.28, .44, .36), .2); p.teeth()
    return p, dict(tone=(.79, .585, .490), hair=hair, scalp=(.26, .13, .07), freckles=.5, age=.45, grime=.45, red=1.7, lips=(.60, .29, .27), seed=101), None


def emlyn(base, rest):
    """Uncle Emlyn, who lives in a glass house, and has heard the saying."""
    p = Person(base, rest, Body(base, wide=.2, limbs=.5, belly=.35, nose_long=.6, hook=.5, brow=1.0, jaw=.5, chin=.3, sag=.4, lids=5, ears=.8), 102)
    hair = (.55, .27, .10); coat = (.27, .24, .16)
    hose(p, (.20, .17, .15)); shoe(p, (.26, .19, .13), .14); n = len(p.parts); top(p, "wool", coat, .028, tie=1.04, loose=.030); p.skirt("wool", 1.04, .60, .028, .10, 11, coat, m=34); plaid(p, n, (.36, .16, .09), .060); p.belt(1.04, .044, .044, (.25, .17, .11), "iron"); round_neck(p, FLANNEL, .030, .054)
    # A satchel of stones on one hip. He weighs them first.
    x, z = -.165, .93; y = front_of(p, x, z, .04) - .030
    p.lathe("leather", [(0, -.105), (.066, -.095), (.090, -.050), (.088, .010), (.074, .040), (.078, .046), (.070, .046), (.060, .010), (0, .000)], (x, y, z), "pelvis", (.30, .21, .13), 26, 1, .72)
    r = np.random.default_rng(102)
    for k in range(7):
        a = k * 2.4; q = .040 * (k > 0); p.lathe("bone", [(0, -.026), (.019, -.017), (.026, 0), (.020, .015), (0, .022)], (x + q * math.sin(a), y + q * .7 * math.cos(a), z + .040 + .014 * (k == 0)), "pelvis", (np.array((.36, .35, .34)) * r.uniform(.7, 1.15)).tolist(), 9, 1, r.uniform(.8, 1.1), rot("x", r.uniform(-40, 40)) @ rot("y", r.uniform(-40, 40)))
    strap = np.linspace(0, 1, 16); path = [(-.150 + .285 * k, 0, 1.02 + .40 * k) for k in strap]; strip(p, np.array([(a, front_of(p, a, c, .025) - .010, c) for a, _, c in path]), .017, (.26, .18, .11), "spine_03", .005, "leather")
    beard(p, 620, .060, hair, .013, .30, .5, .010); moustache(p, 120, .060, hair, .5, .010, .2); brows(p, dim(hair, .85), 120, .026, .008, 1.1); mop(p, 460, .070, hair, .015, .35)
    # A flat cap, with a view.
    c, w, d, t = head_shape(p); at = c + (0, -.004, t - .058); turn = rot("x", 9) @ rot("y", -8); p.lathe("wool", [(1.0, -.016), (1.06, -.010), (1.16, .012), (1.13, .030), (.80, .046), (.30, .050), (0, .051)], at, "head", (.23, .20, .15), 46, w + .010, d + .016, turn)
    p.lathe("wool", [(1.0, -.012), (1.34, -.016), (1.36, -.010), (1.0, -.002)], at + (0, -.014, 0), "head", (.17, .15, .11), 46, (w + .010) * .86, d + .010, turn); coronet(p, (8, 9), .018, .032, up=.040)
    p.eyes((.30, .42, .34), .5); p.teeth((.70, .60, .44), (1,))
    return p, dict(tone=(.77, .53, .43), hair=hair, beard=hair, scalp=(.36, .18, .07), freckles=.7, age=.6, grime=.35, red=1.9, seed=102), None


def blodwen(base, rest):
    """Aunt Blodwen, baker. She has been up since two, and so has the dough."""
    p = Person(base, rest, Body(base, .95, wide=.5, fat=.9, belly=.6, bust=.8, limbs=.7, cheeks=1.4, double=.8, neck=.3, bulb=.6, nose_long=-.1, lids=2, sag=.2, lips=.3), 103)
    hair = (.60, .52, .40)
    shoe(p, (.24, .18, .13)); n = len(p.parts); gown(p, "wool", FLANNEL, 1.11, .09, 14, .13); plaid(p, n, SCORCHED, .070); apron(p, n, BONE, 1.33, .20, .78, .145); p.belt(1.11, .034, .024, BONE, None); rolled(p, BONE)
    # Flour, to the elbow, and one hand's worth where she stands.
    for q in since(p, n):
        v = q["v"]; k = np.clip(1.4 - np.hypot((v[:, 0] - .06) / .055, (v[:, 2] - .98) / .070), 0, 1) * (v[:, 1] < 0) * .6; q["c"][:, :3] = q["c"][:, :3] * (1 - k[:, None]) + np.array((.80, .78, .72)) * k[:, None]
    shawl(p, (.50, .47, .40), 1.04, .02, .008)
    mane(p, 380, .05, hair, .014, .05, puff=.010); cap(p, BONE, .010)
    # The bag cap over it, risen.
    c, w, d, t = head_shape(p); at = c + (0, .022, t - .052); turn = rot("x", -20); p.lathe("linen", [(1.0, -.030), (1.08, -.022), (1.04, -.004), (1.22, .022), (1.25, .058), (1.02, .092), (.50, .108), (0, .110)], at, "head", BONE, 48, w + .004, d + .002, turn); v = p.parts[-1]["v"]; a = np.arctan2(v[:, 0] - at[0], v[:, 1] - at[1]); k = np.clip((v[:, 2] - at[2] + .01) / .05, 0, 1); v += np.stack([np.sin(a), np.cos(a), 0 * a], 1) * (.006 * np.sin(a * 11) * k)[:, None]; coronet(p, (-7, 5), .012, .034, up=.052)
    brows(p, hair, 46, .013, .005); p.eyes((.34, .46, .54), .3); p.teeth((.78, .70, .56), (3,))
    return p, dict(tone=(.84, .61, .53), hair=hair, scalp=(.44, .37, .28), age=.4, grime=0, red=2.2, lips=(.66, .28, .27), seed=103), None


def idris(base, rest):
    """Uncle Idris, smith. He made the crown. He can tell you what it cost."""
    p = Person(base, rest, Body(base, wide=1.2, limbs=1.6, fat=.3, belly=.5, neck=1.5, jaw=1.0, brow=1.1, bulb=.8, nose_wide=.8, chin=.4, lids=5, sag=.3, ears=.5), 104)
    black = (.085, .070, .062); shirt = (.36, .31, .25)
    hose(p, (.17, .14, .13)); shoe(p, (.18, .13, .10), .18); n = len(p.parts); top(p, "linen", shirt, .022, tie=1.02, loose=.030); p.skirt("linen", 1.02, .70, .024, .06, 9, dim(shirt, .8), m=26); singe(p, since(p, n), 104, 26); rolled(p, dim(shirt, .9))
    # An apron of iron plates on hide. It weighs what it looks like.
    m = len(p.parts); apron(p, n, HIDE, 1.34, .72, .80, .150, "leather")
    for z in np.arange(1.30, .74, -.062):
        for k in range(-2, 3):
            x = k * .058; y = front_of(p, x, z, .024) - .007; p.box("steel", (x, y, z), (.0535, .006, .068), "spine_03" if z > 1.16 else "spine_02" if z > 1.02 else "pelvis", dim((.62, .60, .60), 1 - .05 * abs(k)), turn=rot("z", k * 12) @ rot("x", 7)); p.lathe("bronze", [(0, -.003), (.0045, 0), (0, .003)], (x, y - .005, z + .022), "spine_03" if z > 1.16 else "spine_02" if z > 1.02 else "pelvis", (.9, .8, .6), 7, 1, 1, rot("x", 90))
    p.belt(1.03, .052, .050, (.20, .14, .10), "iron"); tool(p, -.150, .99, .20, (.070, .030, .030))
    # Crowns: the pattern pieces, on a ring, so that nobody can say he guessed.
    x, y = .160, front_of(p, .15, .96) - .020
    for k in range(3):
        r = .034 + .009 * k; a = np.linspace(0, math.tau, 26); p.tube("iron", [(x + math.sin(q) * r, y - .004 * k, .925 - r + math.cos(q) * r) for q in a], .0032, "pelvis", (.62, .60, .58), 6)
    beard(p, 900, .11, black, .015, .22, .65, .016); moustache(p, 150, .070, black, .8, .012, .1); brows(p, black, 130, .024, .009, 1.0); fringe(p, 200, .035, black, 1.590)
    # Sweat rag.
    c, w, d, t = head_shape(p); a = np.linspace(0, math.tau, 40); p.tube("linen", [c + (math.sin(q) * (w * .90), -math.cos(q) * (d * .93), 1.632 + .012 * max(0, -math.cos(q)) + .002 * math.sin(q * 5)) for q in a], .014, "head", dim(FLANNEL, .8), 9, .5); coronet(p, (-5, -6), .012, .036, up=.058)
    p.eyes((.22, .15, .09), .6); p.teeth((.74, .66, .52), (-1, 2))
    return p, dict(tone=(.68, .45, .35), hair=black, beard=black, scalp=None, stubble=.5, age=.5, grime=1.0, red=1.5, seed=104), None


def gethin(base, rest):
    """Uncle Gethin, fire brigade. He is quite calm. It is on fire, yes."""
    p = Person(base, rest, Body(base, wide=.5, limbs=.6, belly=.3, neck=.4, jaw=.7, chin=.5, nose_long=.3, cheeks=.3, lids=9, sag=.35, brow=.3), 105)
    grey = (.48, .46, .43); navy = (.085, .105, .150)
    hose(p, (.14, .14, .16)); shoe(p, (.12, .10, .09), .30); n = len(p.parts); top(p, "wool", navy, .030, tie=1.05, loose=.026); p.skirt("wool", 1.05, .66, .030, .09, 9, navy, m=30)
    for e in (-1, 1):
        for k in range(6):
            z = 1.36 - .050 * k; x = e * (.050 - .004 * k); p.lathe("gold", [(0, -.004), (.0095, -.001), (.0095, .002), (0, .006)], (x, front_of(p, x, z, .02) - .004, z), "spine_03", (1, .95, .8), 12, 1, 1, rot("x", 84))
    p.belt(1.05, .046, .056, (.62, .58, .48), "gold")
    # A coil of rope, slung, and an axe that has mostly been used on doors.
    k = np.linspace(0, 1, 22); u = np.array([.62, .78]); base_ = [(-.150 + .315 * f, 1.425 - .345 * f) for f in k]; Y = np.array([[front_of(p, x + j * .0165 * u[0], z + j * .0165 * u[1], .045) for x, z in base_] for j in range(-2, 3)])
    for j in range(-2, 3): p.tube("linen", [(x + j * .0165 * u[0] + .003 * math.sin(i * 1.9 + j), Y[j + 2, i] - .011, z + j * .0165 * u[1]) for i, (x, z) in enumerate(base_)], .0092, "spine_03", dim(STRAW, .85 + .06 * (j % 3)), 7)
    for f in (.30, .72): i = int(f * 21); x, z = base_[i]; p.tube("linen", [(x + e * .046 * u[0], Y[:, i].min() - .020 + .010 * abs(e), z + e * .046 * u[1]) for e in np.linspace(-1, 1, 7)], .0085, "spine_03", dim(STRAW, .75), 7)
    y = front_of(p, .16, .98) - .014; p.tube("wood", [(.165, y, .74), (.160, y - .006, 1.10)], .0095, "pelvis", (.46, .32, .19), 8); p.box("steel", (.172, y - .006, 1.085), (.075, .009, .046), "pelvis", (.60, .60, .62), turn=rot("y", 4)); round_neck(p, (.55, .53, .46), .020, .050, "linen")
    moustache(p, 200, .085, grey, .15, .013, .05); brows(p, grey, 90, .020, .007, .6); fringe(p, 220, .035, grey, 1.590)
    # Brass, polished every day, including the day it was needed.
    c, w, d, t = head_shape(p); w, d = w + .020, d + .020; at = c + (0, .0, t - .080); turn = rot("x", -4)
    p.lathe("gold", [(1.40, -.030), (1.43, -.026), (1.40, -.020), (1.06, .004), (1.0, .010), (1.0, .040), (.92, .074), (.68, .100), (.35, .112), (0, .115)], at, "head", (1.0, .90, .70), 56, w, d, turn); p.lathe("gold", [(1.0, .004), (1.40, -.030)], at, "head", (.5, .44, .34), 56, w, d, turn)
    R = []
    for k in np.linspace(-1.35, 1.75, 26): y0, z0 = math.sin(k) * d * 1.0, .010 + math.cos(k) * .108; o = .020 + .016 * math.sin((k + 1.35) / 3.1 * math.pi); u = np.array([0, math.sin(k), math.cos(k)]); q = np.array([0, y0, z0]); R.append(np.array([q + (-.007, 0, 0) - u * .01, q + (-.004, 0, 0) + u * o, q + (.004, 0, 0) + u * o, q + (.007, 0, 0) - u * .01]) @ turn.T + at)
    v, q, uv = grid(R); p.add("gold", v, q, uv, "head", (1.0, .92, .74)); coronet(p, (-3, 2), .030, .034, up=.052)
    p.eyes((.40, .48, .52), .2); p.teeth((.78, .71, .58))
    return p, dict(tone=(.77, .56, .46), hair=grey, beard=None, scalp=None, stubble=.35, age=.65, grime=.35, red=1.1, seed=105), None


def angharad(base, rest):
    """Aunt Angharad, hammer mill. WHAT?"""
    p = Person(base, rest, Body(base, .90, wide=.7, limbs=1.1, fat=.3, bust=.5, belly=.2, neck=.6, jaw=.9, cheeks=.5, chin=.5, nose_long=.2, nose_wide=.3, brow=.4, lids=0, sag=.35, lips=-.1), 106)
    hair = (.30, .28, .27); dun = (.235, .205, .165)
    hose(p, (.18, .16, .15)); clogs(p, (.36, .27, .17)); n = len(p.parts); gown(p, "wool", dun, 1.08, .34, 10, .10); plaid(p, n, SLATE, .080); apron(p, n, dim(HIDE, .8), 1.33, .40, .74, .140, "leather"); singe(p, since(p, n), 106, 18); p.belt(1.08, .044, .046, (.21, .15, .10), "iron"); rolled(p, FLANNEL); round_neck(p, FLANNEL, .026, .052); tool(p, .150, 1.02, .16, (.052, .028, .028))
    # The ear trumpet. It is for best.
    x, z = -.155, 1.00; y = front_of(p, x, z, .04) - .020; p.lathe("bronze", [(.006, .070), (.008, .040), (.014, .000), (.026, -.040), (.044, -.066), (.046, -.070), (.042, -.070), (.022, -.036), (0, -.020)], (x, y, z - .030), "pelvis", (1.0, .85, .65), 24, 1, 1, rot("y", 12)); p.tube("leather", [(x + .012, y, z + .040), (x + .006, y + .006, 1.085)], .0035, "pelvis", HIDE, 6)
    mane(p, 380, .06, hair, .014, .08, puff=.006); kerchief(p, (.36, .10, .08), 1.45, 84)
    # Wool in both ears, and a good deal of it.
    c, w, d, t = head_shape(p)
    for s in (-1, 1): p.lathe("wool", [(0, -.018), (.013, -.012), (.017, 0), (.012, .012), (0, .017)], c + (s * (w + .030), .006, 1.560), "head", (.74, .71, .64), 11, 1, 1, rot("y", 80 * s))
    coronet(p, (5, -4), .030, .034, up=.044); brows(p, hair, 80, .017, .007, .6); p.eyes((.32, .40, .46), .3); p.teeth((.74, .66, .52), (0,))
    return p, dict(tone=(.76, .55, .45), hair=hair, scalp=(.22, .20, .19), age=.65, grime=.75, red=1.5, lips=(.58, .31, .28), seed=106), None


def emrys(base, rest):
    """Uncle Emrys, bells and choir. That was an A flat."""
    p = Person(base, rest, Body(base, wide=.4, fat=.5, belly=1.0, limbs=.2, neck=.6, cheeks=.8, double=.6, nose_long=.3, bulb=.4, lids=5, sag=.3, lips=.4, chin=-.1), 107)
    white = (.74, .72, .68); wine = (.22, .060, .075)
    hose(p, (.14, .12, .13)); shoe(p, (.13, .10, .09)); n = len(p.parts); gown(p, "wool", wine, 1.08, .20, 13, .12); saffron.open_front(p, n, BONE, (.45, .36, .16), .042, .06); p.belt(1.08, .040, .034, (.22, .15, .10), "gold"); cuffs(p, BONE, .045); mantle(p, "linen", BONE, .97, -.006, .006)
    # Four hand bells at the belt, in thirds.
    for k in range(4):
        x = -.175 + .034 * k + (.24 if k > 1 else 0); r = .024 - .0025 * k; y = front_of(p, x, .98, .02) - .012 - r; p.lathe("bronze", [(0, .040), (.35, .036), (.52, .016), (.66, -.006), (1.0, -.028), (1.05, -.030), (.9, -.030), (0, -.006)], (x, y, .985), "pelvis", (1.05, .92, .70), 18, r, r); p.tube("leather", [(x, y, 1.022), (x, y + .008, 1.07)], .004, "pelvis", HIDE, 6)
    # The tuning fork, on a ribbon.
    y = front_of(p, 0, 1.22, .03) - .012
    for s in (-1, 1): p.tube("steel", [(0, y, 1.180), (s * .006, y, 1.196), (s * .0105, y, 1.212), (s * .0105, y - .002, 1.275)], .0030, "spine_03", (.75, .75, .78), 7)
    p.tube("steel", [(0, y, 1.182), (0, y + .002, 1.140)], .0036, "spine_03", (.75, .75, .78), 7)
    for s in (-1, 1): z = np.linspace(1.42, 1.19, 10); strip(p, np.array([(s * .055 * k, front_of(p, s * .055 * k, q, .02) - .008, q) for k, q in zip(np.linspace(1, .05, 10), z)]), .006, FLANNEL, "spine_03", .002, "linen")
    mane(p, 620, .17, white, .017, .22, puff=.022, line=1.650); beard(p, 420, .050, white, .013, .25, .5, .010); moustache(p, 130, .060, white, .5, .011, .2); brows(p, white, 110, .024, .008, 1.0)
    coronet(p, (-7, 3), .034, .038, up=.056); p.eyes((.36, .46, .54), .3); p.teeth((.78, .70, .56))
    return p, dict(tone=(.81, .585, .50), hair=white, beard=white, scalp=(.66, .60, .54), age=.7, grime=.15, red=1.9, seed=107), None


def myfanwy(base, rest):
    """Cousin Myfanwy, powder. She has had eyebrows, and did not rate them."""
    p = Person(base, rest, Body(base, .95, wide=-.3, limbs=-.3, bust=.1, cheeks=.4, nose_long=.2, hollow=.2, neck=-.3, lids=-4, brow=-.4, lips=.0, ears=.7, eyes=.3), 108)
    hair = (.24, .13, .07); ash = (.30, .285, .27)
    # Slippers. Felt. In this house one does not strike sparks.
    m = len(p.parts); shoe(p, FLANNEL)
    for q in p.parts[m:]: q["mat"] = "wool"
    n = len(p.parts); gown(p, "wool", ash, 1.09, .16, 11, .10); singe(p, since(p, n), 108, 40); apron(p, n, dim(BONE, .8), 1.31, .34, .66, .125); singe(p, since(p, n), 8, 18); p.belt(1.09, .034, .026, dim(FLANNEL, .8), None); round_neck(p, (.30, .24, .18), .024, .050)
    # A measuring horn, and not a buckle on her.
    x, z = .150, .98; y = front_of(p, x, z, .04) - .022; p.tube("bone", [(x - .010, y, z + .062), (x + .010, y - .012, z + .010), (x + .008, y - .014, z - .050), (x - .020, y - .006, z - .105)], [.030, .024, .015, .006], "pelvis", (.60, .47, .28), 14); p.lathe("wood", [(0, -.004), (.030, -.002), (.028, .010), (0, .014)], (x - .011, y + .001, z + .064), "pelvis", (.40, .28, .17), 16, 1, 1, rot("y", -20))
    # What is left of it stands up by itself.
    where = lambda c: smooth(-.002, .006, c[:, 2] - (1.640 - 1.05 * np.clip(c[:, 1] + .10, -.03, .05))) * (c[:, 2] > 1.50)
    p.hair(where, 620, lambda c: .050 + .060 * np.abs(np.sin(c[:, 0] * 160 + c[:, 1] * 90)), .012, lambda c: (c[0] * 9, c[1] * 7 + .1, .9), .15, .30, 6, hair, .004, .012, away=.10, group="Body")
    c, w, d, t = head_shape(p); a = np.linspace(0, math.tau, 44); p.tube("linen", [c + (math.sin(q) * (w + .014), -math.cos(q) * (d + .014), 1.640 + .022 * max(0, -math.cos(q)) + .002 * math.sin(q * 6)) for q in a], .015, "head", (.36, .33, .29), 9, .5)
    coronet(p, (9, 7), .022, .034, up=.040); p.eyes((.30, .24, .14), .5); p.teeth()
    return p, dict(tone=(.80, .60, .51), hair=hair, scalp=(.17, .09, .05), age=.2, grime=1.0, red=2.0, lips=(.60, .32, .30), seed=108), None


def ifor(base, rest):
    """Cousin Ifor, apprentice. To all of them, one after the other."""
    p = Person(base, rest, Body(base, .20, wide=-.4, limbs=-.5, neck=-.7, head=.08, ears=1.5, bulb=.3, nose_long=.2, cheeks=.1, chin=-.3, lids=-3, brow=-.2), 109)
    hair = (.46, .20, .08); shirt = (.52, .47, .38)
    hose(p, (.24, .19, .15)); shoe(p, (.25, .18, .12), .08); n = len(p.parts); top(p, "linen", shirt, .022, tie=1.02, loose=.040, folds=.010); p.skirt("wool", 1.02, .70, .026, .08, 9, (.24, .20, .16), m=26); apron(p, n, dim(HIDE, 1.1), 1.27, .54, .72, .120, "leather"); singe(p, since(p, n), 109, 34); p.belt(1.02, .040, .030, (.24, .17, .12), "iron"); rolled(p, shirt); round_neck(p, BOTTLE, .024, .050)
    # The spade he was told to bring, and a bandage from the time before.
    a, b = p.J["lowerarm_r"], p.J["hand_r"]; d = unit(b - a); u = unit(np.cross(d, (0, 0, 1.0))); w_ = np.cross(d, u); t = np.linspace(0, math.tau * 5, 90); p.tube("linen", [a + d * (.115 + .085 * k / t[-1]) + (u * math.cos(k) + w_ * math.sin(k)) * .034 for k in t], .0085, "lowerarm_r", BONE, 6, .5)
    tool(p, -.140, .98, .16, None); tool(p, -.115, .98, .13, (.026, .020, .040), "steel")
    mop(p, 520, .090, hair, .015, .42, line=1.645); goggles(p, (.20, .12, .03), up=True); coronet(p, (-11, 8), .030, .032, up=.032)
    # One eyebrow. The other is expected back.
    p.hair(lambda q: smooth(.004, .008, q[:, 0]) * smooth(.052, .044, q[:, 0]) * (abs(q[:, 2] - 1.600) < .006) * (q[:, 1] < -.03), 34, .013, .005, lambda q: (1, 0, .1), .2, .1, 4, dim(hair, .8), .003, group="Body")
    p.eyes((.28, .44, .36), .2); p.teeth((.82, .77, .66), (1,))
    return p, dict(tone=(.80, .59, .48), hair=hair, scalp=(.30, .13, .05), freckles=1.0, age=0, grime=1.0, red=1.1, seed=109), None


def bronwen(base, rest):
    """Great-Aunt Bronwen. She is the dragon. She has the bill with her."""
    p = Person(base, rest, Body(base, .90, wide=-.2, limbs=-.3, bust=.2, hollow=.9, nose_long=1.1, hook=1.0, chin=1.0, jaw=.2, neck=-.3, cheeks=.4, brow=.7, sag=.9, lids=5, lips=-.3, ears=.4), 110)
    white = (.76, .75, .72); black = (.075, .070, .078)
    shoe(p, (.10, .08, .08), .06); n = len(p.parts); gown(p, "wool", FLANNEL, 1.10, .06, 15, .14); plaid(p, n, black, .088, 0, .34); apron(p, n, black, 1.10, .16, .62, mat="wool"); p.belt(1.10, .034, .032, black, "gold"); cuffs(p, BONE, .040)
    shawl(p, (.33, .070, .060), 1.20, .10, .012); q = p.parts[-1]; v = q["v"]; k = (np.sin(v[:, 0] * 95) > .55) | (np.sin(v[:, 2] * 95 + v[:, 1] * 20) > .55); q["c"][:, :3] = np.where(k[:, None], np.array(black) * 1.3, q["c"][:, :3])
    # The bill. It goes on.
    x = .150; z = np.linspace(1.095, .60, 22); y = np.array([front_of(p, x, a, .03) for a in np.clip(z, .62, 2)]) - .012; path = np.stack([x + .004 * np.sin(z * 30), y - .006 * np.sin(z * 22), z], 1); strip(p, path, .040, (.80, .74, .60), "pelvis", .003, "linen")
    for a in np.arange(1.070, .640, -.0165):
        i = np.argmin(abs(z - a)); w = .044 if int(a * 1000) % 3 else .030; p.box("linen", (x - (.056 - w) * .4, path[i, 1] - .0035, a), (w, .0012, .0030), "pelvis", (.12, .09, .08))
    p.lathe("gem", [(0, -.002), (.015, 0), (.013, .005), (0, .006)], (x + .012, path[-1, 1] - .004, .625), "pelvis", (.42, .03, .02), 16, 1, 1, rot("x", 86))
    mane(p, 420, .07, white, .014, .05, puff=.012); cap(p, BONE, -.004)
    # Lace goffering round the face, under the hat, as her mother wore it.
    c, w, d, t = head_shape(p); a = np.linspace(math.radians(-118), math.radians(118), 210); R = []
    for k in np.linspace(0, 1, 5): f = .022 * k; R.append(np.stack([np.sin(a) * (w + .010 + f), -np.cos(a) * (d + .010) - .010 * k, 1.628 + .030 * np.cos(a) - .052 * np.clip(-np.cos(a) + .35, 0, 2) + .005 * k * np.sin(a * 46)], 1) + (c[0], c[1], 0))
    v, q, uv = grid([np.concatenate([r, r[::-1] + (0, .003, .002)]) for r in R]); p.add("linen", v, q, uv, "head", dim(BONE, 1.1))
    at, hw, hd, turn = tall_hat(p, black, .285, .070, (-3, -2), (.10, .09, .10), True); coronet(p, (2, -2), .026, .042, up=.036)
    brows(p, white, 80, .019, .006, .6); p.eyes((.30, .42, .40), .4); p.teeth((.68, .60, .44), (0, 3))
    return p, dict(tone=(.77, .575, .485), hair=white, scalp=(.62, .58, .53), age=1.0, grime=.15, red=1.0, lips=(.50, .27, .25), seed=110), None


CAST = {f.__name__: f for f in (dilys, emlyn, blodwen, idris, gethin, angharad, emrys, myfanwy, ifor, bronwen)}
