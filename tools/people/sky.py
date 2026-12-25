# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's own side. They all have the nose, and none of them has forgotten anything.

Dressed for weather, by people who live above it. Used by `cast.py`.
"""
import math

import numpy as np

from body import Body, smooth
import cast
import relatives
import saffron
from cast import AND, SUM, beard, brows, crown, flat_ears, head_shape, hose, mane, moustache, mop, rot, shoe
from fen import cuffs, dim, front_of, gown, ruff, tall_hat, top
from frost import braid, bun, fur_collar, shawl, strip
from relatives import apron, coronet, fringe, kerchief, mantle, purse, round_neck, since
from wardrobe import finer, grid, unit
from works import goggles, hot_hat, plaid, rolled, tool

PLUM, NAVY, OILSKIN, RUST = (.30, .205, .275), (.095, .125, .190), (.44, .33, .11), (.36, .165, .085)
BONE, INK, MOSS, CRIMSON = (.70, .66, .57), (.080, .078, .092), (.150, .185, .125), (.33, .050, .060)
RED, FADED, GONE = (.50, .20, .07), (.52, .33, .22), (.66, .60, .54)
NOSE = dict(nose_long=.7, nose_wide=.5, bulb=.6, hook=.3)


class Person(relatives.Person):
    pass


# -------------------------------------------------------------- shared pieces ---
def wrong(k=1.0, **more):
    """The nose, as handed down."""
    return {**{a: b * k for a, b in NOSE.items()}, **more}


def lozenges(p, n, z, tint, tall=.030, teeth=26, odd=0):
    """A row of diamonds round everything sewn since part `n`."""
    def f(v):
        a = np.arctan2(v[:, 0], -(v[:, 1] - .01)) / math.tau * teeth + odd * .5; return tall * (1 - abs((a % 1) * 2 - 1) * 1.25) - abs(v[:, 2] - z)
    for q in list(since(p, n)):
        if not len(q["v"]) or not q["v"][:, 2].min() < z < q["v"][:, 2].max(): continue
        t = q["t"].reshape(-1, 3); t = t[(abs(q["v"][t][:, :, 2] - z) < tall + .03).any(1)]; d = [q[k] for k in ("v", "n", "uv", "w", "c")]
        for _ in range(2): t, *d = finer(t, *d)
        p.overlay({**q, "t": t, **dict(zip(("v", "n", "uv", "w", "c"), d))}, f, .0050, tint)


def card(p, at, bone, turn, suit="red", size=(.034, .050)):
    """The ace, usually."""
    at = np.asarray(at, float); w, h = size; p.box("linen", at, (w, .0016, h), bone, (.86, .84, .78), turn=turn); ink = (.45, .03, .03) if suit == "red" else (.03, .03, .035)
    for x, z, s in ((0, 0, .30), (-.34, .36, .13), (.34, -.36, .13)): p.box("linen", at + turn @ np.array((x * w, -.0014, z * h)), (s * w, .0010, s * w), bone, ink, turn=turn @ rot("y", 45))


def buttons(p, x, low, high, count, r=.0085, mat="gold", tint=(1, .95, .8)):
    for z in np.linspace(low, high, count): p.lathe(mat, [(0, -.004), (r, -.001), (r, .002), (0, .006)], (x, front_of(p, x, z, .02) - .004, z), "spine_03" if z > 1.16 else "spine_02", tint, 12, 1, 1, rot("x", 84))


def chain(p, points, bone="spine_02", tint=(1, .9, .7), r=.0032):
    """Hangs from one point to the next, on whatever is behind it."""
    for a, b in zip(points, points[1:]): p.tube("gold", [(x, front_of(p, x, z, .02) - .006, z) for x, z in ((a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k - .16 * abs(b[0] - a[0]) * 4 * k * (1 - k)) for k in np.linspace(0, 1, 12))], r, bone, tint, 6)


# -------------------------------------------------------------------- people ---
def mother(base, rest):
    """Mother. She has the crown. He may have it when he is older."""
    p = Person(base, rest, Body(base, 1.0, **wrong(.75), wide=.35, fat=.85, belly=.6, bust=1.0, limbs=.2, neck=.1, cheeks=.9, double=.8, jaw=-.1, chin=.55, brow=.1, sag=1.0, lids=5, lips=-.35), 111)
    hair = (.60, .47, .38)
    shoe(p, (.17, .12, .10)); n = len(p.parts); gown(p, "velvet", PLUM, 1.11, .07, 14, .14); apron(p, n, BONE, 1.33, .19, .80, .150); p.belt(1.11, .036, .026, dim(BONE, .95), None); rolled(p, dim(BONE, .95))
    round_neck(p, (.60, .56, .48), .020, .054, "linen", .052)
    # The wooden spoon. It has seen more of him than the crown has.
    y = front_of(p, .150, 1.02, .04) - .014; p.tube("wood", [(.150, y, .86), (.153, y - .003, 1.02), (.158, y - .006, 1.16)], [.0070, .0065, .0070], "pelvis", (.56, .40, .24), 9); p.lathe("wood", [(0, -.034), (.016, -.024), (.023, 0), (.018, .024), (.006, .036)], (.160, y - .006, 1.190), "pelvis", (.56, .40, .24), 16, 1, .42)
    # And the keys to everything he thinks he owns.
    a = np.linspace(0, math.tau, 24); x = -.150; y = front_of(p, x, 1.0, .04) - .010; p.tube("iron", [(x + math.sin(q) * .030, y, 1.010 + math.cos(q) * .030) for q in a], .0030, "pelvis", (.62, .60, .58), 6)
    for k in range(5):
        u = x + .040 * (k - 2) * .55; p.tube("iron", [(u, y - .004, .982), (u + (k - 2) * .006, y - .006, .905 - .012 * (k % 3))], .0036, "pelvis", dim((.62, .56, .48), .8 + .1 * (k % 3)), 6); p.box("iron", (u + (k - 2) * .006 + .007, y - .006, .912 - .012 * (k % 3)), (.013, .003, .012), "pelvis", (.6, .56, .5))
    line = lambda q: q[:, 2] - (1.622 - 1.15 * np.clip(q[:, 1] + .09, 0, .1)); p.hair(lambda q: smooth(-.016, .0, line(q)) * smooth(.018, .0, line(q)) * (q[:, 1] < -.01), 190, .055, .011, lambda q: (np.sign(q[0]), .25, -.5), .3, .25, 5, hair, group="Body")
    kerchief(p, BONE, 1.40, 80)
    # Full size, and straight.
    was, p.now = p.now, "Crown"; c, w, d, t = head_shape(p); crown(p, c + (0, .012, t - .042), d + .024, (w + .028) / (d + .024), 1.02, rot("x", 5), .066, (1.05, 1, .92)); p.now = was
    brows(p, dim(hair, .8), 50, .013, .0045, .2); p.eyes((.32, .44, .36), .2); p.teeth((.78, .70, .56))
    return p, dict(tone=(.80, .575, .48), hair=hair, scalp=(.44, .32, .24), age=.95, grime=.05, red=1.5, lips=(.58, .28, .26), seed=111), None


def ruprecht(base, rest):
    """Uncle Ruprecht, who is not standing on anything."""
    p = Person(base, rest, Body(base, **wrong(1.3), wide=-.5, limbs=-.5, hollow=.8, neck=-.5, chin=.6, jaw=.2, sag=.4, lids=9, brow=.3, ears=.4), 112)
    hair = (.44, .20, .09); coat = (.105, .150, .125)
    hose(p, (.14, .13, .15)); shoe(p, INK, .10); n = len(p.parts); gown(p, "wool", coat, 1.10, .16, 9, .04); saffron.open_front(p, n, (.34, .30, .24), (.42, .32, .14), .030, .03)
    # Lengthwise stripes. They help.
    for q in since(p, n):
        v = q["v"]; a = np.arctan2(v[:, 0], -(v[:, 1] - .01)); k = np.clip((np.abs((a * 5.0) % 1 - .5) - .40) * 24, 0, 1) * .55; q["c"][:, :3] = q["c"][:, :3] * (1 - k[:, None]) + np.array((.40, .33, .18)) * k[:, None]
    p.belt(1.10, .030, .026, (.16, .11, .08), "gold"); buttons(p, .0, 1.16, 1.38, 7); cuffs(p, BONE, .040); round_neck(p, BONE, .022, .068, "linen", .066)
    # A tape. One never knows when somebody may doubt it.
    z = np.linspace(1.40, .78, 26); path = np.stack([.070 + .016 * np.sin(z * 9), [front_of(p, .075, q, .035) - .010 for q in z], z], 1); strip(p, path, .0125, (.62, .54, .30), "spine_02", .0014, "linen")
    for k in range(1, 26, 1): x, y, h = path[k]; p.box("linen", (x - .004, y - .0022, h), (.012 if k % 5 else .022, .0008, .0016), "spine_02", INK)
    at, hw, hd, turn = tall_hat(p, (.085, .11, .10), .330, .034, (-1, 0), (.40, .31, .14), True); p.tube("linen", [at + turn @ np.array(q) for q in ((hw * .9, .02, .05), (hw * 1.0, .03, .22), (hw * .72, .05, .40), (hw * .2, .09, .50))], [.004, .012, .017, .004], "head", (.62, .56, .46), 9, .25); coronet(p, (0, 0), .030, .040, up=.044)
    fringe(p, 260, .055, hair, 1.630, 1.49, .1); moustache(p, 120, .075, hair, -.2, .009, .25); beard(p, 130, .075, hair, .008, .05, .15, .004); brows(p, dim(hair, .8), 60, .015, .005, .1); p.eyes((.32, .44, .36), .2); p.teeth()
    return p, dict(tone=(.79, .57, .46), hair=hair, beard=hair, scalp=(.28, .12, .05), age=.55, grime=.05, red=.9, seed=112), None


def walburga(base, rest):
    """Aunt Walburga. She has five aces. He has counted them."""
    p = Person(base, rest, Body(base, .95, **wrong(.7), wide=.0, limbs=.0, bust=.7, belly=.2, cheeks=.7, chin=.4, hollow=.3, sag=.5, lids=11, lips=.4, brow=-.2), 113)
    hair = (.42, .13, .05)
    shoe(p, INK, .03); n = len(p.parts); gown(p, "velvet", CRIMSON, 1.11, .05, 14, .14)
    for k, z in enumerate((.17, .25)): lozenges(p, n, z, INK if k else (.62, .57, .48), .034, 24, k)
    p.belt(1.11, .034, .030, INK, "gold"); cuffs(p, INK, .050); ruff(p, .070, 22, .014, (.68, .64, .56))
    # Up the sleeve, in the belt, in the hat: she calls it filing.
    for e, s in (("l", 1), ("r", -1)):
        a, b = p.J[f"lowerarm_{e}"], p.J[f"hand_{e}"]; d = unit(b - a); u = unit(np.cross(d, (0, 0, 1.0)))
        for k in range(2): card(p, b - d * (.085 + .010 * k) - np.array((0, .050 + .003 * k, 0)), f"lowerarm_{e}", rot("y", s * (62 + 18 * k)) @ rot("x", 6), "red" if k else "black")
    for k in range(3): x = -.115 + .020 * k; card(p, (x, front_of(p, x, 1.14, .03) - .007 - .002 * k, 1.150 + .006 * k), "spine_02", rot("y", -26 + 17 * k), ("red", "black", "red")[k])
    mane(p, 520, .06, hair, .015, .10, puff=.030, line=1.640); bun(p, hair, (0, .070, 1.700), .046, 320)
    c, w, d, t = head_shape(p)
    for k in range(4): a = math.radians(-34 + 22 * k); card(p, c + (.030 + .062 * math.sin(a), .010 + .003 * k, t + .038 + .050 * math.cos(a)), "head", rot("y", math.degrees(a)), ("black", "red", "black", "red")[k], (.042, .062))
    coronet(p, (-5, 3), .022, .036, up=.050); brows(p, dim(hair, .7), 50, .014, .0045); p.eyes((.32, .44, .36), .1); p.teeth()
    return p, dict(tone=(.82, .615, .52), hair=hair, scalp=(.26, .08, .03), age=.5, grime=0, red=1.2, lips=(.62, .14, .14), seed=113), None


def balduin(base, rest):
    """Cousin Balduin, aeronaut. Full of it, like the balloons."""
    p = Person(base, rest, Body(base, **wrong(.8), wide=.4, limbs=.3, neck=.2, cheeks=.6, chin=.9, jaw=.6, sag=.2, lids=1, brow=.2), 114)
    hair = (.55, .24, .08); hide = (.30, .195, .115)
    hose(p, (.36, .32, .23)); shoe(p, (.21, .14, .10), .34); n = len(p.parts); top(p, "leather", hide, .032, tie=1.04, loose=.028); p.skirt("leather", 1.04, .72, .032, .09, 7, hide, m=26); p.belt(1.04, .048, .050, (.19, .13, .09), "bronze"); buttons(p, .055, 1.12, 1.36, 5, .010, "bronze"); buttons(p, -.055, 1.12, 1.36, 5, .010, "bronze")
    fur_collar(p, (.44, .34, .24), .036, 1900, .028)
    # A silk scarf that has never once hung straight down.
    s = p.J["upperarm_l"]; k = np.linspace(0, 1, 18); round_neck(p, (.66, .60, .48), .020, .074, "linen", .070)
    for o, l in ((0, .52), (.035, .40)): path = np.stack([-.050 - k * l * .82, .085 + .10 * k + .020 * np.sin(k * 9 + o * 40), s[2] + .060 - .10 * k + .035 * np.sin(k * 7 + 1 + o * 30)], 1); R = [np.array([q + (0, .003, .034 + .02 * f), q + (0, -.003, .034 + .02 * f), q + (0, -.003, -.034 - .02 * f), q + (0, .003, -.034 - .02 * f)]) for q, f in zip(path, k)]; v, q, uv = grid(R); p.add("linen", v, q, uv, "spine_03", (.66, .60, .48)); q = p.parts[-1]; q["c"][:, :3] *= np.where(((-.050 - q["v"][:, 0]) / .42 * 5 % 1 > .5)[:, None], 1.0, (.72, .28, .20))
    # A sandbag at each side, in case of enthusiasm.
    for x in (-.170, .172): y = front_of(p, x, .96, .04) - .016; p.lathe("linen", [(0, -.066), (.034, -.058), (.042, -.026), (.034, .012), (.013, .028), (.020, .042), (0, .044)], (x, y, .940), "pelvis", (.40, .33, .22), 18, 1, .8); p.tube("linen", [(x, y, .966), (x * .97, y + .006, 1.030)], .0045, "pelvis", (.46, .38, .25), 6)
    fringe(p, 240, .05, hair, 1.560, 1.49, .3); hot_hat(p, (.25, .16, .10)); goggles(p, (.10, .15, .19), up=True); coronet(p, (-9, 5), .030, .034, up=.042)
    moustache(p, 200, .105, hair, -.35, .012, .22); brows(p, dim(hair, .85), 90, .022, .007, .7); p.eyes((.32, .44, .36), .4); p.teeth((.84, .80, .70))
    return p, dict(tone=(.78, .53, .41), hair=hair, beard=None, scalp=(.34, .14, .05), stubble=.15, age=.3, grime=.25, red=2.1, seed=114), None


def kunigunde(base, rest):
    """Aunt Kunigunde, postmistress. She has read it. It is only bills."""
    p = Person(base, rest, Body(base, 1.0, **wrong(.6), wide=-.2, limbs=-.2, bust=.55, hollow=.25, chin=.25, jaw=-.2, neck=-.4, cheeks=.4, sag=.35, lids=8, lips=.1), 115)
    hair = (.40, .20, .11)
    shoe(p, INK, .06); n = len(p.parts); gown(p, "wool", NAVY, 1.10, .13, 11, .11); saffron.hem_band(p, n, (.44, .33, .13), .030); p.belt(1.10, .038, .040, INK, "gold")
    for x in (-.052, .052): buttons(p, x, 1.18, 1.35, 4)
    round_neck(p, (.44, .33, .13), .018, .058, "wool", .060); cuffs(p, (.44, .33, .13), .030)
    # The bag, with a flap, and some of it sticking out.
    k = np.linspace(0, 1, 16); path = np.array([(.150 - .300 * q, front_of(p, .150 - .300 * q, 1.40 - .42 * q, .03) - .006, 1.40 - .42 * q) for q in k]); strip(p, path, .020, (.24, .16, .10), "spine_03", .004, "leather")
    x, z = -.175, .930; y = front_of(p, x, z, .05) - .040; p.box("leather", (x, y, z), (.170, .070, .125), "pelvis", (.27, .18, .11)); p.box("leather", (x, y - .037, z + .030), (.174, .006, .080), "pelvis", (.22, .15, .09)); p.box("bronze", (x, y - .042, z + .004), (.022, .005, .020), "pelvis")
    r = np.random.default_rng(115)
    for q in range(6): p.box("linen", (x - .060 + .024 * q, y - .012 + .008 * (q % 3), z + .072 + .012 * r.random()), (.056, .0024, .060), "pelvis", (np.array((.80, .75, .64)) * r.uniform(.8, 1.05)).tolist(), turn=rot("y", r.uniform(-16, 16)))
    # The horn.
    x, z = .160, .955; y = front_of(p, x, z, .05) - .024; a = np.linspace(0, math.tau * 1.9, 60); p.tube("gold", [(x + math.sin(q) * .046, y - .0035 * q, z + math.cos(q) * .046) for q in a], .0062, "pelvis", (1, .86, .62), 9); e = np.array((x + math.sin(a[-1]) * .046, y - .0035 * a[-1], z + math.cos(a[-1]) * .046)); p.lathe("gold", [(.0062, 0), (.009, .022), (.015, .042), (.030, .058), (.033, .060), (.028, .058), (0, .030)], e, "pelvis", (1, .86, .62), 22, 1, 1, rot("y", 122))
    mane(p, 520, .06, hair, .014, .04, puff=.018, line=1.628); bun(p, hair, (0, .108, 1.570), .042, 320)
    # A cap with a peak, and a badge that nobody gave her.
    c, w, d, t = head_shape(p); at = c + (0, .002, t - .060); turn = rot("x", -4) @ rot("y", 3); p.lathe("wool", [(1.0, -.016), (1.04, -.010), (1.04, .022), (1.20, .046), (1.21, .054), (.90, .070), (0, .074)], at, "head", NAVY, 48, w + .010, d + .010, turn); p.lathe("wool", [(1.045, -.010), (1.055, -.006), (1.055, .016), (1.045, .020)], at, "head", (.44, .33, .13), 48, w + .010, d + .010, turn)
    b = np.linspace(-1.05, 1.05, 22); R = [np.stack([np.sin(b) * (w + .012 + g * .2), -np.cos(b) * (d + .010) - g * np.cos(b * .95), -.012 - g * .42 + 0 * b], 1) @ turn.T + at for g in (0, .020, .044, .048, .044, .020, 0)]; v, q, uv = grid(R, False); p.add("leather", v, q, uv, "head", INK)
    p.lathe("gold", [(0, -.002), (.015, 0), (.012, .004), (0, .006)], at + turn @ np.array((0, -(d + .010) * 1.10, .022)), "head", (1, .9, .7), 16, 1, 1, rot("x", 84)); coronet(p, (4, -3), .030, .032, up=.024)
    brows(p, dim(hair, .8), 46, .013, .0045); p.eyes((.32, .44, .36), .2); p.teeth()
    return p, dict(tone=(.80, .60, .505), hair=hair, scalp=(.25, .12, .06), freckles=.4, age=.55, grime=.05, red=.9, lips=(.62, .24, .23), seed=115), None


def eberhard(base, rest):
    """Uncle Eberhard, clocks. You are eleven seconds late."""
    p = Person(base, rest, Body(base, **wrong(1.0), wide=-.1, limbs=-.4, belly=.55, neck=-.3, hollow=.4, sag=.7, lids=3, brow=.5, ears=.9, chin=-.2), 116)
    hair = (.58, .42, .31); brown = (.215, .135, .085)
    hose(p, (.24, .21, .20)); shoe(p, (.16, .11, .09)); relatives.jerkin(p, "velvet", brown, BONE, 1.04); n = len(p.parts); p.skirt("velvet", 1.04, .62, .030, .06, 9, brown, m=28); p.belt(1.04, .036, .034, (.17, .11, .08), "gold"); buttons(p, 0, 1.10, 1.36, 7, .0075); rolled(p, BONE)
    # Three watches. They agree, or there is trouble.
    chain(p, ((-.120, 1.20), (-.010, 1.18), (.115, 1.20))); chain(p, ((-.095, 1.12), (.090, 1.12)))
    for x, z, r in ((-.066, 1.128, .021), (.062, 1.134, .024), (.005, 1.076, .019)):
        y = front_of(p, x, z, .03) - .010; turn = rot("x", 84); p.lathe("gold", [(0, -.006), (r, -.004), (r * 1.06, .002), (r * .9, .006), (r * .86, .004)], (x, y, z), "spine_02", (1, .9, .68), 24, 1, 1, turn); p.lathe("linen", [(r * .88, .003), (0, .0042)], (x, y, z), "spine_02", (.84, .80, .70), 24, 1, 1, turn)
        for a, l in ((40 + x * 900, .55), (-60 + x * 700, .75)): e = np.array((math.sin(math.radians(a)), 0, math.cos(math.radians(a)))); p.tube("iron", [np.array((x, y - .0062, z)), np.array((x, y - .0062, z)) + e * r * l], .0012, "spine_02", (.05, .05, .05), 5)
    # The key. It winds the house.
    x, z = .155, .92; y = front_of(p, x, z, .04) - .016
    for s in (-1, 1): p.tube("bronze", [(x + s * .030 + math.sin(q) * .027, y, z + .060 + math.cos(q) * .036) for q in np.linspace(0, math.tau, 22)], .0065, "pelvis", (1, .85, .6), 8)
    p.tube("bronze", [(x, y, z + .062), (x, y, z - .090)], [.010, .008], "pelvis", (1, .85, .6), 10); p.box("bronze", (x, y, z - .092), (.022, .022, .030), "pelvis", (1, .85, .6))
    fringe(p, 380, .085, hair, 1.622, 1.49, .45); brows(p, hair, 130, .028, .008, 1.1); moustache(p, 90, .050, hair, .5, .010, .15); beard(p, 160, .040, hair, .010, .2, .2, .006)
    c, w, d, t = head_shape(p)
    # What one gets for leaving a loupe on for forty years.
    v = p.b.eye["l"][0]; e = v.mean(0); y = v[:, 1].min(); p.lathe("bronze", [(.017, -.002), (.0195, .004), (.0215, .024), (.0205, .026), (.017, .010)], (e[0], y, e[2] - .002), "head", (1, .85, .6), 24, 1, 1, rot("x", 90)); p.lathe("gem", [(.0185, .018), (.011, .0215), (0, .023)], (e[0], y, e[2] - .002), "head", (.30, .38, .42), 20, 1, 1, rot("x", 90))
    a = np.linspace(math.radians(24), math.radians(336), 34); p.tube("leather", [c + (math.sin(q) * (w + .008), -math.cos(q) * (d + .008), e[2] + .020 * (1 - math.cos(q)) * .5) for q in a], .0036, "head", (.20, .13, .08), 6, .5)
    coronet(p, (6, -3), .004, .034, up=.052); p.eyes((.32, .44, .36), .3); p.teeth((.76, .68, .54))
    return p, dict(tone=(.81, .59, .49), hair=hair, beard=hair, scalp=None, age=.8, grime=.15, red=1.3, seed=116), None


def roswitha(base, rest):
    """Cousin Roswitha. Ssh. There is one behind you."""
    p = Person(base, rest, Body(base, 1.0, **wrong(.55), wide=-.45, limbs=-.4, bust=.05, hollow=.1, cheeks=.4, neck=-.5, chin=-.1, lids=-5, ears=.4, eyes=.4), 117)
    hair = (.56, .25, .09); shoe(p, (.26, .19, .12), .10); n = len(p.parts); gown(p, "wool", MOSS, 1.09, .18, 11, .11); p.belt(1.09, .034, .030, (.27, .18, .11)); round_neck(p, (.40, .36, .28), .024, .052)
    # Feathers. All of them were found, and all of them are labelled.
    r = np.random.default_rng(117)
    for k in range(34):
        a = math.radians(-155 + 310 * k / 33); s = p.J["upperarm_l"]; q = np.array((math.sin(a) * (s[0] + .004), .012 - math.cos(a) * .116, s[2] + .036 - .026 * max(0, math.cos(a)))); o = unit(np.array((math.sin(a), -math.cos(a) * .8, -1.15))); l = r.uniform(.075, .125); q = q + unit(q * (1, 1, 0)) * .022
        p.tube("linen", [q, q + o * l * .45 + (0, 0, .006), q + o * l], [.004, .0125, .003], "spine_03", [(.70, .67, .60), (.16, .15, .15), (.34, .26, .18), (.20, .27, .30)][k % 4], 7, .28)
    # The spyglass, and a bag of crumbs.
    x, z = .150, .96; y = front_of(p, x, z, .04) - .020; p.tube("bronze", [(x, y, z + .095), (x, y, z + .020)], .0145, "pelvis", (1, .85, .6), 14); p.tube("bronze", [(x, y, z + .024), (x, y, z - .070)], .0185, "pelvis", (.9, .7, .45), 14); p.lathe("leather", [(.019, -.02), (.020, -.02), (.020, .05), (.019, .05)], (x, y, z - .030), "pelvis", (.20, .13, .08), 16); purse(p, .99, -1, (.46, .38, .25))
    mane(p, 520, .16, hair, .015, .16, puff=.010); braid(p, (-.075, -.010, 1.520), (-1, -.115), .28, hair, .017, 8, MOSS)
    # A hat, until something moved in.
    c, w, d, t = head_shape(p); at = c + (0, .006, t - .058); turn = rot("x", -6) @ rot("y", 5)
    for k in range(11):
        f = k / 10; h = r.uniform(0, math.tau); a = np.linspace(0, math.tau, 40); rr = 1.05 + .22 * math.sin(math.pi * (.15 + .7 * f)); p.tube("linen", np.stack([np.sin(a) * (w * rr + .004 * np.sin(a * 5 + h)), -np.cos(a) * (d * rr + .004 * np.sin(a * 4 + h)), -.018 + .062 * f + .006 * np.sin(a * 3 + h)], 1) @ turn.T + at, r.uniform(.006, .009), "head", (np.array((.36, .27, .16)) * r.uniform(.6, 1.25)).tolist(), 6)
    for k in range(46):
        a, z0 = r.uniform(0, math.tau), r.uniform(-.015, .050); q = np.array((math.sin(a) * w * 1.20, -math.cos(a) * d * 1.20, z0)); o = np.array((math.cos(a), math.sin(a), 0)) * r.choice((-1, 1)) * .055 + np.array((math.sin(a), -math.cos(a), r.uniform(-.1, .5))) * .022; p.tube("linen", [at + turn @ q, at + turn @ (q + o * .5), at + turn @ (q + o)], [.0026, .0022, .0012], "head", (np.array((.40, .30, .18)) * r.uniform(.6, 1.2)).tolist(), 5)
    p.lathe("linen", [(0, .036), (.70, .038), (1.05, .050)], at, "head", (.20, .15, .10), 30, w, d, turn)
    for x, y, tint in ((-.030, -.020, (.50, .60, .62)), (.028, -.030, (.56, .64, .64)), (.002, .032, (.46, .57, .60))): p.lathe("bone", [(0, -.022), (.013, -.016), (.0185, -.004), (.016, .010), (.009, .020), (0, .024)], at + turn @ np.array((x, y, .062)), "head", tint, 14, 1, 1, rot("y", x * 700) @ rot("x", 20))
    coronet(p, (0, 0), .034, .030, up=.052); brows(p, dim(hair, .8), 44, .013, .0045); p.eyes((.32, .44, .36), .2); p.teeth()
    return p, dict(tone=(.83, .64, .55), hair=hair, scalp=(.34, .15, .06), freckles=1.0, age=.1, grime=.2, red=1.2, lips=(.64, .34, .31), seed=117), None


def leberecht(base, rest):
    """Great-Uncle Leberecht, the oldest. He remembers when all this was sky."""
    p = Person(base, rest, Body(base, **wrong(1.4), wide=-.6, limbs=-.9, hollow=1.3, neck=-.7, jaw=-.1, chin=-.2, sag=1.3, lids=14, brow=.6, ears=1.5), 118)
    white = (.78, .765, .73); robe = (.29, .16, .19)
    shoe(p, (.34, .22, .20)); p.parts[-1]["mat"] = "wool"; n = len(p.parts); gown(p, "wool", robe, 1.07, .06, 13, .10); saffron.open_front(p, n, BONE, (.40, .33, .22), .032, .05); saffron.sash(p, (.40, .33, .22), 1.07, .040); round_neck(p, (.40, .33, .22), .026, .050)
    # The blanket he was promised would be temporary.
    n = len(p.parts); shawl(p, (.24, .27, .22), 1.20, .12, .010); plaid(p, n, (.46, .36, .20), .060)
    beard(p, 1150, .56, white, .014, .06, .30, .008, 1.25); moustache(p, 130, .15, white, 1.1, .012, .1); brows(p, white, 150, .042, .008, 1.4); fringe(p, 300, .17, white, 1.605)
    # A nightcap: he is on his way to bed, and has been since the coronation before last.
    c, w, d, t = head_shape(p); tint = (.52, .47, .38); p.tight("wool", lambda q, W: AND(SUM(W, "head") - .5, q[:, 2] - 1.640 + 1.0 * np.clip(q[:, 1] + .09, 0, .10)), .010, tint, .002, calm=8, clip=flat_ears(p, .006)); p.lathe("wool", [(1.0, -.014), (1.09, -.010), (1.11, .004), (1.05, .013), (1.0, .010)], c + (0, .006, 1.646), "head", dim(robe, 1.2), 40, w + .008, d + .010, rot("x", -12))
    p.tube("wool", [c + q for q in ((0, .0, t - .045), (-.004, .006, t - .010), (-.026, .024, t + .030), (-.066, .046, t + .034), (-.104, .064, t - .004), (-.126, .074, t - .066), (-.132, .078, t - .130))], [.086, .078, .054, .038, .027, .018, .012], "head", tint, 16); p.lathe("wool", [(0, -.020), (.016, -.012), (.019, 0), (.015, .012), (0, .018)], c + (-.133, .079, t - .146), "head", dim(robe, 1.2), 12)
    coronet(p, (7, 5), .024, .036, up=.044); p.eyes((.40, .48, .46), .7); p.teeth((.66, .57, .40), {(True, 1), (True, -2), (False, 0), (False, 3)})
    return p, dict(tone=(.80, .625, .54), hair=white, beard=white, scalp=None, age=1.0, grime=.1, red=.9, seed=118), None


def adelbert(base, rest):
    """Cousin Adelbert, who came for the weekend. It was a coronation. Not this one."""
    p = Person(base, rest, Body(base, **wrong(.8), wide=-.3, limbs=-.3, belly=.3, cheeks=.3, neck=-.4, chin=-.6, jaw=-.2, sag=.5, lids=7, brow=-.3, ears=.9, lips=.2), 119)
    hair = (.44, .25, .13); coat = (.275, .245, .215)
    hose(p, (.31, .27, .24)); shoe(p, (.29, .21, .15)); n = len(p.parts); top(p, "wool", coat, .030, tie=1.03, loose=.034, folds=.010); p.skirt("wool", 1.03, .50, .028, .08, 10, coat, m=36)
    # Mended with whatever each of them could spare: he has all of the family's curtains on.
    r = np.random.default_rng(119)
    for x, z, w, h, tint in ((.070, 1.26, .034, .040, PLUM), (-.090, 1.17, .030, .030, NAVY), (.110, .84, .046, .056, MOSS), (-.070, .72, .050, .044, CRIMSON), (-.120, .92, .034, .046, (.42, .36, .20)), (.030, .66, .042, .034, (.24, .28, .30))):
        for q in list(since(p, n))[:2]:
            if not q["v"][:, 2].min() < z < q["v"][:, 2].max(): continue
            t = q["t"].reshape(-1, 3); t = t[(np.hypot(q["v"][t][:, :, 0] - x, q["v"][t][:, :, 2] - z) < w + h + .03).any(1)]; d = [q[k] for k in ("v", "n", "uv", "w", "c")]
            if not len(t): continue
            for _ in range(2): t, *d = finer(t, *d)
            a = r.uniform(-.2, .2); p.overlay({**q, "t": t, **dict(zip(("v", "n", "uv", "w", "c"), d))}, lambda v: np.minimum.reduce([w - abs((v[:, 0] - x) + a * (v[:, 2] - z)), h - abs((v[:, 2] - z) - a * (v[:, 0] - x)), .02 - v[:, 1]]), .0045, tint)
        for k in range(8): u = -1 + 2 * (k % 4 + .5) / 4; s = 1 if k < 4 else -1; q = np.array((x + u * w, 0, z + s * h)); q[1] = front_of(p, q[0], q[2], .02) - .003; p.tube("linen", [q + (0, 0, .006), q - (0, 0, .006)], .0012, "spine_02" if z > 1.03 else "pelvis", BONE, 4)
    p.belt(1.03, .038, .024, (.46, .38, .25), None); round_neck(p, (.34, .30, .20), .028, .054)
    # A carpet bag strapped on behind. One does not like to unpack.
    y = max(q["v"][(abs(q["v"][:, 0]) < .08) & (abs(q["v"][:, 2] - 1.22) < .08), 1].max() for q in p.parts if ((abs(q["v"][:, 0]) < .08) & (abs(q["v"][:, 2] - 1.22) < .08)).any()); p.tube("wool", [(-.155, y + .055, 1.250), (0, y + .062, 1.262), (.155, y + .055, 1.250)], [.052, .060, .052], "spine_03", (.38, .20, .15), 18)
    for x in (-.090, .090): p.tube("leather", [(x, y + .058 + math.cos(q) * .064, 1.257 + math.sin(q) * .064) for q in np.linspace(0, math.tau, 24)], .0065, "spine_03", (.22, .15, .10), 7, .5); s = np.linspace(0, 1, 12); path = np.array([(x * 1.05, front_of(p, x * 1.05, 1.415 - .30 * q, .025) - .003, 1.415 - .30 * q) for q in s]); strip(p, path, .0115, (.22, .15, .10), "spine_03", .003, "leather")
    mop(p, 460, .080, hair, .015, .18, line=1.642); brows(p, dim(hair, .85), 50, .015, .005); beard(p, 200, .022, hair, .009, .1, .3, .004); coronet(p, (-13, 9), .008, .028); p.eyes((.32, .44, .36), .6); p.teeth((.74, .67, .53), (1,))
    return p, dict(tone=(.79, .60, .50), hair=hair, beard=hair, scalp=(.28, .15, .07), stubble=.5, age=.45, grime=.35, red=1.4, seed=119), None


def irmgard(base, rest):
    """Aunt Irmgard. She said it would rain."""
    p = Person(base, rest, Body(base, 1.0, **wrong(.65), wide=-.1, fat=.35, limbs=-.2, bust=.6, cheeks=.7, double=.3, hollow=.2, chin=-.2, jaw=-.3, neck=-.3, sag=.9, lids=0, lips=-.1, brow=-.6), 120)
    hair = (.50, .36, .26)
    shoe(p, (.14, .12, .10), .20); n = len(p.parts); gown(p, "wool", (.205, .235, .245), 1.10, .10, 13, .15); lozenges(p, n, .20, (.36, .37, .34), .016, 40)
    m = len(p.parts); shawl(p, RUST, 1.14, .13, .010); shawl(p, OILSKIN, 1.22, .06, .008); p.parts[-1]["mat"] = "leather"
    # Two shawls, a cape over both, and she can still feel a draught.
    round_neck(p, (.46, .40, .30), .032, .062); round_neck(p, dim(RUST, 1.1), .024, .092, "wool", .052)
    p.belt(1.10, .046, .030, (.22, .16, .11))
    # The umbrella. It opens indoors, when she is upset.
    x, z = -.165, .86; y = front_of(p, x, z, .05) - .022; p.lathe("wool", [(.004, -.30), (.012, -.26), (.026, -.06), (.024, .10), (.014, .160), (.006, .166)], (x, y, z), "pelvis", INK, 14, 1, 1, rot("y", 5)); p.tube("wood", [(x + .014, y, z + .15), (x + .020, y, z + .225), (x + .012, y, z + .252), (x - .008, y, z + .256), (x - .018, y, z + .236)], .0085, "pelvis", (.46, .30, .17), 9)
    mane(p, 560, .10, hair, .015, .20, puff=.018); braid(p, (.080, -.020, 1.510), (1, -.125), .20, hair, .018, 6, RUST); braid(p, (-.080, -.020, 1.510), (-1, -.125), .20, hair, .018, 6, RUST)
    # A sou'wester, tied under the chin twice.
    c, w, d, t = head_shape(p); at = c + (0, .006, t - .066); turn = rot("x", -9) @ rot("y", -3); w, d = w + .014, d + .014; b = np.linspace(0, math.tau, 61)[:-1]; R = []
    for f, h in ((1.0, .012), (1.10, .004), (1.42, -.016), (1.45, -.019), (1.42, -.021), (1.08, -.004), (.99, .004)): g = f + (f - 1) * 1.25 * np.maximum(0, -np.cos(b)) ** 1.5 - (f - 1) * .25; R.append(np.stack([np.sin(b) * w * (1 + (f - 1) * .62), -np.cos(b) * d * g, h - .055 * (f - 1) / .42 * np.maximum(0, -np.cos(b)) + .012 * np.sin(b * 2) ** 2 * (f - 1)], 1) @ turn.T + at)
    v, q, uv = grid(R); p.add("leather", v, q, uv, "head", OILSKIN); p.lathe("leather", [(1.0, .010), (.99, .040), (.90, .074), (.66, .100), (.34, .112), (0, .115)], at, "head", OILSKIN, 60, w, d, turn)
    for k in range(6): a = math.tau * k / 6; p.tube("leather", [at + turn @ np.array((math.sin(a) * w * r_, -math.cos(a) * d * r_, z_ + .002)) for r_, z_ in ((1.0, .012), (.99, .040), (.90, .074), (.66, .100), (.34, .112), (.02, .115))], .0030, "head", dim(OILSKIN, .7), 5)
    s = np.linspace(-1.45, 1.45, 24); p.tube("linen", [c + (math.sin(q) * (w - .002), -.022 - .040 * math.cos(q), 1.600 - .150 * math.cos(q) ** .7 if math.cos(q) > 0 else 1.600) for q in s], .0050, "head", (.46, .40, .30), 7, .5); coronet(p, (6, 3), .034, .034, up=.036)
    brows(p, dim(hair, .85), 46, .014, .005); p.eyes((.32, .44, .36), .5); p.teeth((.78, .71, .58))
    return p, dict(tone=(.82, .63, .55), hair=hair, scalp=(.36, .25, .17), freckles=.3, age=.75, grime=.1, red=1.5, lips=(.56, .32, .30), seed=120), None


CAST = {f.__name__: f for f in (mother, ruprecht, walburga, balduin, kunigunde, eberhard, roswitha, leberecht, adelbert, irmgard)}
