# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Who is in the game, and what they are wearing.

    blender -b --factory-startup -P tools/people/cast.py -- BASE.npz SKELETON.json OUT_DIR name …
"""
import json
import math
import sys
import time
from pathlib import Path

import bpy
import numpy as np

sys.path.insert(0, str(Path(__file__).parent))
import rig  # noqa: E402
from body import G, Body, fbm, noise, smooth  # noqa: E402
from wardrobe import Person, unit  # noqa: E402

N = {b: i for i, b in enumerate(rig.NAMES)}
SUM = lambda W, *names: sum(W[:, i] for b, i in N.items() if b.startswith(names))
ARMS = ("upperarm", "lowerarm", "hand", *rig.FINGERS)
# Where a garment is: above 0 inside, so that its edge is a clean line.
AND = lambda *a: np.minimum.reduce(np.broadcast_arrays(*a))
OR = lambda *a: np.maximum.reduce(np.broadcast_arrays(*a))
hands = lambda c, W: SUM(W, "hand", *rig.FINGERS) - .5
arms = lambda c, W: AND(SUM(W, *ARMS) - .5, -hands(c, W))
legs = lambda c, W: AND(SUM(W, "thigh", "calf") - .4, .93 - c[:, 2])
trunk = lambda c, W: SUM(W, "pelvis", "spine", "clavicle") - .5


def shirt(c, W, low, collar):
    """Trunk and arms in one piece: no seam where one becomes the other."""
    arm = SUM(W, *ARMS); whole = arm + SUM(W, "pelvis", "spine", "clavicle") - .5
    return AND(whole, -hands(c, W), OR(AND(c[:, 2] - low, collar - c[:, 2] - .10 * np.clip(-c[:, 1], 0, .2)), arm - .5))




def rot(axis, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[axis])


# ------------------------------------------------------------ shared pieces ---
def shoe(p, tint=(.42, .30, .21), tall=0.0):
    """A leather shoe on each foot; `tall` metres of boot above the ankle."""
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    b = p.b; W = b.W[b.Q].mean(1)
    for e, sg in (("l", 1), ("r", -1)):
        m = SUM(W, f"foot_{e}", f"ball_{e}") + W[:, N[f"calf_{e}"]] * (b.C[b.Q].mean(1)[:, 2] < .13) > .4; q = b.Q[m]; tree = BVHTree.FromPolygons(b.co.tolist(), [list(dict.fromkeys(x)) for x in q.tolist()])
        toe, ank = p.J[f"toe_{e}"], p.J[f"foot_{e}"]; d = unit((toe - ank) * (1, 1, 0)); side = np.array([-d[1], d[0], 0]); pts = b.co[np.unique(q)]; s = (pts - ank) @ d; lo, hi = s.min(), s.max(); R = []; n = 26
        for k in np.concatenate([[lo - .004], np.linspace(lo + .004, hi - .004, 17), [hi + .010]]):
            c = ank + d * k; c[2] = .040 if k < hi - .03 else .028; r = np.zeros(n)
            for i in range(n):
                a = 2 * math.pi * i / n; u = side * math.sin(a) + np.array([0, 0, 1.0]) * math.cos(a); h = tree.ray_cast(Vector(c + u * .2), Vector(-u), .2); r[i] = min((np.array(h[0]) - c) @ u, .062) if h[0] else .012
            for _ in range(3): r = np.maximum(r, (np.roll(r, 1) + np.roll(r, -1)) / 2)
            end = .35 if k in (lo - .004, hi + .010) else 1; a = 2 * np.pi * np.arange(n) / n; ring = c + (np.outer(np.sin(a), side) + np.outer(np.cos(a), [0, 0, 1.0])) * (r * end + .007)[:, None]; ring[:, 2] = np.maximum(ring[:, 2], -.004); R.append(ring)
        from wardrobe import grid
        R = [R[0].mean(0) * .95 + R[0] * .05] + R + [R[-1].mean(0) * .95 + R[-1] * .05]
        v, qd, uv = grid(R); w = p.cling(v, tree, q); p.add("leather", v, qd, uv, w, np.where(v[:, 2:] < .010, .35, 1) * np.array(tint), .8)
    p.hidden |= SUM(W, "foot", "ball") > .3
    p.tight("leather", lambda c, W: AND(SUM(W, "calf", "foot") - .5, .10 + tall - c[:, 2], c[:, 2] - .055), .010, tint, .003, calm=6, dirt=.7)


def hose(p, tint, mat="wool"):
    p.tight(mat, lambda c, W: AND(legs(c, W), c[:, 2] - .06), .006, tint, .004, dirt=lambda v: .6 * smooth(.45, .1, v[:, 2]))


def top(p, mat, tint, off=.020, sleeves=True, collar=1.40, folds=.006, low=.94, puff=None, wide=9.0, loose=.018, apart=None, tie=None, hull="all"):
    low = tie - .035 if tie else low
    pick = lambda c, W: shirt(c, W, low, collar) if sleeves else AND(trunk(c, W), c[:, 2] - low, collar - c[:, 2], wide - abs(c[:, 0]))
    if apart: pick = lambda c, W: AND(shirt(c, W, 1.12, collar), .025 - apart(c, W))
    p.tight(mat, pick, off, tint, folds, puff=puff, calm=24, loose=loose, tie=tie, hull=hull)


def surcoat(wide, waist):
    """No sleeves, and armholes that curve in towards the shoulder."""
    return lambda v: np.minimum(wide - .030 * smooth(1.22, 1.36, v[:, 2]) + .10 * np.clip(1.20 - v[:, 2], 0, .3) - abs(v[:, 0]), v[:, 2] - waist + .030)


def head_shape(p):
    """Centre, half width and half depth of the head at the brow, and its top."""
    v = p.b.co[(p.b.C[:, 2] > 1.60) & (p.b.C[:, 2] < 1.64) & (p.b.headw > .5)]
    return np.array([0, (v[:, 1].min() + v[:, 1].max()) / 2, 0]), v[:, 0].max(), (v[:, 1].max() - v[:, 1].min()) / 2, p.b.co[:, 2].max()


def crown(p, at, r, sx, sy, turn, tall=.052, gold=(1, 1, 1)):
    p.lathe("gold", [(r, 0), (r + .004, .003), (r + .004, .026), (r, .030), (r - .003, .028), (r - .003, 0)], at, "head", gold, 48, sx, sy, turn)
    for k in range(8):
        a = math.tau * k / 8; d = np.array([math.sin(a) * sx, -math.cos(a) * sy, 0]); s = unit(np.array([math.cos(a) * sx, math.sin(a) * sy, 0])); h = tall if k % 2 == 0 else tall * .62; nn = unit(d)
        pts = [(-.019, .026), (.019, .026), (.010, .038), (.014, h), (0, h + .012), (-.014, h), (-.010, .038)]
        ring = np.array([d * (r + .002) + s * u + (0, 0, v) + nn * v * .10 for u, v in pts]); back = ring - nn * .004; L = len(pts); V = np.concatenate([ring, back]) @ turn.T + at
        fan = [[0, i, i + 1] for i in range(1, L - 1)]; t = np.array(fan + [[L, L + i + 1, L + i] for i in range(1, L - 1)] + [x for i in range(L) for x in ([i, L + i, L + (i + 1) % L], [i, L + (i + 1) % L, (i + 1) % L])])
        V2 = V[t].reshape(-1, 3); f = unit(np.cross(V2[1::3] - V2[0::3], V2[2::3] - V2[0::3])); p.add("gold", V2, np.arange(len(V2)).reshape(-1, 3), V2[:, [0, 2]], "head", gold, n=np.repeat(f, 3, 0))
        c = (d * (r + .005) + nn * .001 + (0, 0, .015)) @ turn.T + at; a2 = 2 * np.pi * np.arange(9) / 9
        p.lathe("gem", [(0, -.0062), (.0045, -.0035), (.006, 0), (.0045, .0035), (0, .0062)], c, "head", (.50, .03, .05) if k % 2 == 0 else (.06, .14, .42), 9)


def beard(p, count, length, tint, width=.013, curl=.12, low=.3, puff=.010, fall=.55):
    """Down the cheeks and off the chin; leaves the mouth alone."""
    def where(c):
        ax = abs(c[:, 0]); z, y = c[:, 2], c[:, 1]
        k = smooth(.006, -.006, z - 1.512 - ax * .45 - .4 * np.clip(y + .06, -.03, .06)) * smooth(1.418, 1.432, z) * smooth(.006, -.006, y)
        return k * ~((ax < .026) & (z > 1.483) & (z < 1.516)) * ~((ax < .034) & (z > 1.493) & (z < 1.512))
    size = lambda c: length * (low + (1 - low) * smooth(.062, .0, abs(c[:, 0])) * smooth(1.52, 1.45, c[:, 2]))
    p.hair(where, count, size, width, lambda c: (np.sign(c[0]) * .06, -.16 if c[2] < 1.47 else -.03, -1), fall, curl, 6, tint, .003, puff)


def moustache(p, count, length, tint, droop=.6, width=.010, curl=.08):
    where = lambda c: smooth(.0285, .024, abs(c[:, 0])) * (c[:, 2] > 1.5115) * (c[:, 2] < 1.5265) * (c[:, 1] < -.138)
    p.hair(where, count, length, width, lambda c: (np.sign(c[0]) * 1.0, -.1, -.35), droop, curl, 5, tint, .0035, .003)


def brows(p, tint, count=70, length=.017, width=.006, bushy=.0):
    where = lambda c: smooth(.004 + bushy * .003, .001, abs(c[:, 2] - 1.5985 - .10 * np.clip(abs(c[:, 0]) - .012, 0, .02) + .35 * np.clip(abs(c[:, 0]) - .040, 0, 1))) * (abs(c[:, 0]) > .011) * (abs(c[:, 0]) < .055) * (c[:, 1] < -.08)
    p.hair(where, count, length, width, lambda c: (np.sign(c[0]), 0, .55 if abs(c[0]) < .025 else -.1), .05, .12, 3, tint, .0015, 0, away=.35 + bushy * .3)


def mane(p, count, length, tint, width=.016, curl=.05, back=.9, line=1.640, puff=.004, fall=1.1, part=0.0):
    """Hair combed back from the brow and down over the ears."""
    where = lambda c: np.maximum(smooth(-.002, .006, c[:, 2] - (line - 1.05 * np.clip(c[:, 1] + .10, -.03, .05))), smooth(-.010, .004, c[:, 1] + .012)) * (c[:, 2] > 1.475)
    p.hair(where, count, length, width, lambda c: (math.copysign(.45, c[0] - part) * min(1, abs(c[0] - part) / .03), back, -.1 - 2.4 * float(smooth(1.675, 1.585, c[2]))), fall, curl, 7, tint, .003, puff, away=.04, group="Body")


def mop(p, count, length, tint, width=.015, curl=.2, whorl=(.01, .045), line=1.632):
    """Cut round a bowl and slept on: every hair falls away from the crown."""
    where = lambda c: np.maximum(smooth(-.002, .006, c[:, 2] - (line - 1.05 * np.clip(c[:, 1] + .10, -.03, .05))), smooth(-.010, .004, c[:, 1] + .012)) * (c[:, 2] > 1.50)
    size = lambda c: length * (.75 + .5 * smooth(1.70, 1.64, c[:, 2]))
    p.hair(where, count, size, width, lambda c: (*(unit((c[0] - whorl[0], c[1] - whorl[1])) * (.35 + 1.4 * float(smooth(1.66, 1.71, c[2])))), -.8), .8, curl, 6, tint, .004, .010, away=.12, group="Body")


def face_hole(c, r=(.053, .068), at=1.538):
    return AND(1 - (c[:, 0] / r[0]) ** 2 - ((c[:, 2] - at) / r[1]) ** 2, (-.05 - c[:, 1]) * 20)


def flat_ears(p, extra=0.0):
    w = p.b.co[(p.b.C[:, 2] > 1.60) & (p.b.headw > .5), 0].max() + .006 + extra
    return lambda v, c: np.where((c[:, 2] > 1.47)[:, None], np.stack([np.clip(v[:, 0], -w, w), v[:, 1], v[:, 2]], 1), v)


# ------------------------------------------------------------------- people ---
def grumbold(base, rest):
    """A stout, furious king with a saucepan where his crown should be."""
    p = Person(base, rest, Body(base, fat=.55, belly=1.0, wide=1.0, neck=1.0, limbs=1.0, head=.05, nose_long=.7, nose_wide=.6, bulb=.7, hook=.3, brow=1.2, cheeks=.7, sag=.9, jaw=.6, lids=5, ears=.4), 3)
    red = (.50, .20, .07); plum = (.30, .205, .275)
    hose(p, (.24, .20, .20)); shoe(p, (.36, .24, .16), .24)
    top(p, "velvet", plum, .020, folds=.005, tie=1.045); p.skirt("velvet", 1.04, .42, .020, .10, 12, plum)
    p.belt(1.045, .032, .052, (.30, .20, .13), "gold")
    p.cloak("velvet", (.24, .155, .21), .05, 50, 1.10, lining=("wool", (.42, .34, .30)))
    s = p.J["upperarm_l"]; line = [(math.sin(a) * (s[0] + .005), .012 - math.cos(a) * .125 * (1.12 if math.cos(a) > 0 else .85), s[2] + .055 - .05 * max(0, math.cos(a)) ** 1.5 - .012 * abs(math.sin(a))) for a in np.radians(np.linspace(26, 334, 40))]
    p.fur(line, .046, 3600, .034, (.78, .75, .68), spots=.03, width=.010)
    p.lathe("gold", [(0, -.012), (.020, -.008), (.026, 0), (.020, .008), (0, .012)], np.array(line[0]) + (-.045, -.045, -.02), "spine_03", turn=rot("x", 80), n=20)
    beard(p, 900, .30, red, .017, .13, .42, .016); moustache(p, 90, .085, tuple(np.array(red) * 1.12), .55, .013); brows(p, tuple(np.array(red) * .85), 110, .026, .008, 1.0)
    mane(p, 420, .17, red, .018, .10, puff=.010)
    p.now = "Crown"; c, w, d, t = head_shape(p); crown(p, c + (.004, .010, t - .060), d + .010, (w + .014) / (d + .010), 1.02, rot("y", -7) @ rot("x", 4)); p.now = "Hat"
    c, w, d, topz = head_shape(p); tilt = rot("x", -7) @ rot("y", 6); at = c + (0, .008, topz - .068); r = max(w, d) + .012
    p.lathe("steel", [(r - .002, .002), (r + .005, .0), (r + .003, .006), (r, .050), (r - .002, .084), (r - .012, .094), (0, .096)], at, "head", (.42, .40, .39), 48, turn=tilt)
    h = at + tilt @ np.array([r * .85, r * .5, .014]); dr = tilt @ unit(np.array([.86, .5, .10])); p.tube("steel", [h + dr * t for t in np.linspace(0, .17, 8)], [.010, .009, .008, .008, .008, .009, .010, .006], "head", (.34, .32, .31), 10, .45)
    p.lathe("steel", [(0, -.003), (.010, -.002), (.011, .0), (.010, .002), (0, .003)], h + dr * .172, "head", (.34, .32, .31), 14); p.now = "Body"
    p.eyes((.32, .44, .36), .5); p.teeth((.74, .64, .46), {(False, 2), (True, -4)})
    return p, dict(tone=(.77, .53, .42), red=1.1, age=.85, beard=red, scalp=(.30, .11, .04), hair=red, grime=.45, seed=3), None


def knight(base, rest, v=0):
    look = [dict(shape=dict(wide=.6, limbs=.5, hollow=.5, brow=.6, jaw=.5, nose_long=.3, lids=4), tone=(.73, .54, .43), hair=(.24, .16, .10), stubble=.7, age=.35),
            dict(shape=dict(wide=.5, belly=.35, fat=.25, cheeks=.6, bulb=.7, nose_wide=.5, sag=.4, lids=3, ears=.8), tone=(.75, .55, .45), hair=(.42, .28, .14), stubble=0, age=.5),
            dict(shape=dict(wide=.3, hollow=1.0, hook=1.0, nose_long=.8, chin=.5, sag=.5, lids=8), tone=(.62, .43, .32), hair=(.10, .08, .07), stubble=.9, age=.6)][v]
    p = Person(base, rest, Body(base, **look["shape"]), 9 + v); steel = (.52, .53, .55); mail = (.55, .55, .57); red = (.40, .17, .14)
    hose(p, (.26, .21, .17)); shoe(p, (.38, .27, .19), .22)
    top(p, "mail", mail, .013, folds=.003, tie=1.05, loose=.010); p.overlay(p.parts[-1], surcoat(.150, 1.05), .009, red, "wool", .25)
    p.skirt("wool", 1.04, .62, .036, .095, 10, red); p.under("mail", p.parts[-1], .80, .075, tuple(np.array(mail) * .8)); p.belt(1.05, .038, .040, (.29, .20, .14))
    p.tight("leather", hands, .0035, (.44, .32, .22), 0, calm=1)
    p.tight("mail", lambda c, W: AND(c[:, 2] - 1.375, OR(SUM(W, "head", "neck") - .5, c[:, 2] - 1.40), -face_hole(c)), .012, mail, .002, calm=10, clip=flat_ears(p, .008))
    s = p.J["upperarm_l"]; a = 2 * np.pi * np.arange(56) / 56; R = [np.stack([np.sin(a) * x, .012 - np.cos(a) * y - .010 * (np.cos(a) > 0), 0 * a + z - .030 * np.maximum(0, np.cos(a)) * k], 1) for x, y, z, k in ((.082, .078, 1.435, 0), (.107, .102, 1.420, .3), (.155, .126, 1.404, .6), (.192, .145, 1.372, .9), (.210, .158, 1.322, 1.1), (.212, .159, 1.320, 1.1))]
    from wardrobe import grid
    vv, q, uv = grid(R); vv = np.where(vv[:, 2:] < 1.415, p.outside(vv, .040), vv); p.add("mail", vv, q, uv, p.relax(p.cling(vv), vv, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), 5), mail)
    c, w, d, t = head_shape(p); c = c + (0, -.002, 0)
    if v == 1:      # a kettle hat
        w, d = w + .024, d + .024
        p.lathe("steel", [(1.62, 1.592), (1.64, 1.595), (1.05, 1.625), (1.0, 1.640), (.94, 1.668), (.78, t + .004), (.45, t + .030), (0, t + .038)], c, "head", steel, 48, w, d)
        p.lathe("steel", [(1.0, 1.625), (1.62, 1.592)], c, "head", tuple(np.array(steel) * .6), 48, w, d)
    else:
        w, d = w + .020, d + .016; T = t + .026
        p.lathe("steel", [(1, 1.592), (1.0, 1.615), (.96, 1.645), (.86, T - .05), (.62, T - .018), (.3, T + .006), (0, T + .016)], c, "head", steel, 48, w, d)
        p.lathe("bronze", [(1, 1.586), (1.045, 1.588), (1.045, 1.609), (1, 1.611)], c, "head", (.8, .8, .8), 48, w, d)
        for k in range(12):
            g = math.tau * k / 12; p.lathe("steel", [(0, -.004), (.0045, -.002), (.0045, .002), (0, .004)], c + (math.sin(g) * w * 1.05, -math.cos(g) * d * 1.05, 1.5985), "head", steel, 8)
        y0 = c[1] - d * 1.045; tip = p.b.co[(abs(p.b.C[:, 0]) < .004) & (p.b.C[:, 2] > 1.53) & (p.b.C[:, 2] < 1.56), 1].min() - .003; q = np.array([(-.010, y0, 1.60), (.010, y0, 1.60), (.0145, tip, 1.532), (-.0145, tip, 1.532)]); q = np.concatenate([q, q + (0, .003, 0)])
        f = np.array([[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]])[:, ::-1]; V = q[f].reshape(-1, 3); nn = unit(np.repeat(np.cross(V[1::4] - V[0::4], V[2::4] - V[0::4]), 4, 0)); p.add("steel", V, np.arange(24).reshape(-1, 4), V[:, [0, 2]], "head", steel, n=nn)
    if v == 1: moustache(p, 90, .055, look["hair"], .9, .010); brows(p, look["hair"], 80, .020, .007, .5)
    else: brows(p, look["hair"], 70)
    p.eyes([(.30, .36, .40), (.26, .34, .24), (.16, .10, .06)][v], .3); p.teeth()
    return p, dict(tone=look["tone"], hair=look["hair"], stubble=look["stubble"], beard=None, age=look["age"], grime=.7, seed=9 + v), lambda cc, W: face_hole(cc, (.075, .088)) > 0


def wendel(base, rest):
    """Baron Wendel, in a crown that is not his."""
    p = Person(base, rest, Body(base, wide=.1, hollow=.9, hook=.8, nose_long=.9, brow=.4, chin=.4, sag=.35, lids=9, neck=-.2), 4)
    teal = (.18, .245, .25); dark = (.30, .215, .155)
    hose(p, (.20, .17, .16)); shoe(p, (.26, .17, .12))
    top(p, "wool", teal, .020, folds=.006, tie=1.05); p.skirt("wool", 1.05, .10, .018, .11, 12, teal, m=48)
    p.belt(1.05, .028, .036, (.28, .18, .12), "gold")
    p.cloak("velvet", (.31, .13, .14), .045, 52, 1.0, lining=("wool", (.36, .24, .16)))
    s = p.J["upperarm_l"]; line = [(math.sin(a) * (s[0] - .004), .012 - math.cos(a) * .110, s[2] + .055 - .03 * max(0, math.cos(a)) ** 1.5 - .012 * abs(math.sin(a))) for a in np.radians(np.linspace(30, 330, 36))]
    p.fur(line, .034, 2600, .032, (.34, .26, .20), width=.010)
    beard(p, 620, .115, dark, .013, .12, .34, .008); moustache(p, 70, .042, dark, .9); brows(p, tuple(np.array(dark) * .9), 60, .017, .005, .3); mane(p, 520, .21, dark, .017, .06, puff=.007)
    c, w, d, t = head_shape(p); p.now = "Crown"; crown(p, c + (.004, .006, t - .064), d + .006, (w + .012) / (d + .006), 1.02, rot("y", -9) @ rot("x", 5)); p.now = "Body"
    p.eyes((.24, .34, .38), .4); p.teeth((.78, .70, .54))
    return p, dict(tone=(.76, .58, .49), red=.6, hair=dark, beard=dark, scalp=(.17, .12, .085), age=.45, grime=.30, seed=4), None


def hortensia(base, rest):
    """Dowager Hortensia, at her bath, in a chemise like a decent person."""
    p = Person(base, rest, Body(base, 1.0, fat=.75, belly=.35, wide=.2, bust=.3, neck=.6, cheeks=1.0, double=.7, sag=.9, nose_long=.5, bulb=.5, lids=6, lips=.3), 6)
    top(p, "linen", (.70, .68, .62), .022, folds=.007, tie=1.17); p.skirt("linen", 1.17, .16, .022, .10, 14, (.70, .68, .62), m=52, dirt=.2)
    hair = (.62, .59, .55); c, w, d, t = head_shape(p)
    # Hair up in a wrapped towel.
    p.tight("linen", lambda cc, W: AND(SUM(W, "head") - .5, cc[:, 2] - 1.628 + 1.25 * np.clip(cc[:, 1] + .09, 0, .10)), .014, (.62, .30, .28), .003, calm=8, clip=flat_ears(p, .012))
    for k in range(5):
        a = np.linspace(0, math.tau, 26); f = k / 4; p.tube("linen", [c + (math.sin(x) * (w + .020 - .010 * f), -math.cos(x) * (d + .020 - .012 * f) + .010 * f, 1.640 + .030 * f + .018 * math.sin(x * 2 + k * 1.3) - .020 * math.cos(x) * -1) for x in a], .017 + .003 * math.sin(k * 2), "head", tuple(np.array((.62, .30, .28)) * (.9 + .05 * k)), 10, .8)
    p.tube("linen", [c + (x, y, z) for x, y, z in ((0, .02, t - .005), (.004, .0, t + .034), (-.010, -.030, t + .050), (.008, -.052, t + .036), (.0, -.050, t + .010))], [.052, .046, .036, .024, .010], "head", (.66, .33, .30), 12)
    p.hair(lambda q: smooth(-.010, .0, q[:, 2] - (1.618 - 1.2 * np.clip(q[:, 1] + .09, 0, .1))) * smooth(.012, .0, q[:, 2] - (1.618 - 1.2 * np.clip(q[:, 1] + .09, 0, .1))) * (q[:, 1] < -.02), 90, .04, .008, lambda q: (np.sign(q[0]), .2, -.4), .3, .25, 4, hair)
    brows(p, tuple(np.array(hair) * .7), 50, .015, .005); p.eyes((.34, .42, .50), .3); p.teeth()
    return p, dict(tone=(.82, .63, .55), red=1.0, hair=hair, scalp=hair, age=.8, grime=0, lips=(.62, .28, .28), seed=6), None


def pumble(base, rest):
    """Lord Pumble, asleep, and a great deal of him."""
    p = Person(base, rest, Body(base, fat=1.0, belly=1.5, wide=.5, neck=1.6, limbs=.8, head=.05, cheeks=1.6, double=1.6, bulb=1.0, nose_wide=.9, sag=1.0, lids=8, ears=.8), 7); grey = (.60, .57, .52); sheet = (.74, .71, .62)
    top(p, "linen", sheet, .024, folds=.007, tie=1.20); p.skirt("linen", 1.20, .30, .024, .06, 13, sheet, dirt=.2, m=46)
    c, w, d, t = head_shape(p); cap = (.35, .36, .36)
    p.tight("wool", lambda cc, W: AND(SUM(W, "head") - .5, cc[:, 2] - 1.625 + 1.0 * np.clip(cc[:, 1] + .09, 0, .10)), .010, cap, .002, calm=8, clip=flat_ears(p, .006))
    p.lathe("wool", [(1.0, -.016), (1.10, -.012), (1.12, .004), (1.06, .014), (1.0, .012)], c + (0, .006, 1.632), "head", (.30, .31, .31), 40, w + .008, d + .010, rot("x", -12))
    p.tube("wool", [c + q for q in ((0, .0, t - .045), (.004, .006, t - .014), (.022, .022, t + .022), (.056, .044, t + .030), (.094, .064, t + .004), (.117, .074, t - .046), (.123, .077, t - .088))], [.088, .080, .056, .040, .028, .018, .012], "head", cap, 16)
    p.lathe("wool", [(.012, -.045), (.010, -.020), (.006, -.004), (.008, .004), (.004, .012), (0, .014)], c + (.124, .078, t - .094), "head", (.46, .42, .34), 12)
    moustache(p, 170, .095, grey, 1.1, .013, .10); brows(p, grey, 90, .024, .008, .9)
    p.hair(lambda q: smooth(-.02, .0, q[:, 1]) * (q[:, 2] < 1.60) * (q[:, 2] > 1.50), 160, .05, .014, lambda q: (np.sign(q[0]), .3, -1), .5, .2, 4, grey, .004, .006)
    p.eyes((.36, .40, .42), .6); p.teeth((.72, .62, .44), {(True, 0)})
    return p, dict(tone=(.80, .56, .47), red=1.3, hair=grey, scalp=None, stubble=.25, age=.75, grime=.05, seed=7), None


def squire(base, rest):
    """The squire: sixteen, underpaid, carries the mallet."""
    p = Person(base, rest, Body(base, .30, wide=-.4, limbs=-.6, neck=-.8, head=.09, ears=1.3, bulb=.35, cheeks=.2, lids=-3), 8); hair = (.40, .24, .11); green = (.29, .29, .20)
    hose(p, (.33, .26, .19)); shoe(p, (.36, .26, .18), .10)
    top(p, "linen", (.60, .56, .47), .020, folds=.008, tie=1.02); p.overlay(p.parts[-1], surcoat(.138, 1.02), .008, green, "wool", .25); p.skirt("wool", 1.02, .66, .030, .10, 9, green); p.belt(1.02, .038, .030, (.30, .21, .15))
    # Hood down round the shoulders.
    s = p.J["upperarm_l"]; line = [(math.sin(a) * (s[0] - .035), .015 - math.cos(a) * .088, s[2] + .052 - .025 * max(0, math.cos(a))) for a in np.linspace(0, math.tau, 40)]; p.tube("wool", line, [.026 + .010 * (math.cos(a) < 0) + .004 * math.sin(a * 5) for a in np.linspace(0, math.tau, 40)], "spine_03", (.38, .27, .18), 12)
    mop(p, 620, .085, hair); brows(p, tuple(np.array(hair) * .8), 50, .014, .005)
    p.eyes((.30, .24, .14), .1); p.teeth()
    return p, dict(tone=(.80, .61, .50), red=.8, hair=hair, scalp=(.24, .145, .07), freckles=.9, age=0, grime=.7, seed=8), None


CAST = {"grumbold": grumbold, "wendel": wendel, "hortensia": hortensia, "pumble": pumble, "squire": squire, "knight_a": knight, "knight_b": lambda b, r: knight(b, r, 1), "knight_c": lambda b, r: knight(b, r, 2)}

if __name__ == "__main__":
    import relatives  # noqa: E402
    CAST |= relatives.CAST
    import saffron  # noqa: E402
    CAST |= saffron.CAST
    import frost  # noqa: E402
    CAST |= frost.CAST
    import fen  # noqa: E402
    CAST |= fen.CAST
    import works  # noqa: E402
    CAST |= works.CAST
    import sky  # noqa: E402
    CAST |= sky.CAST
    src, skel, out, *names = sys.argv[sys.argv.index("--") + 1:]
    base = dict(np.load(src)); rest = json.load(open(skel))
    for name in names or CAST:
        t0 = time.time(); bpy.ops.wm.read_factory_settings(use_empty=True)
        p, skin, see = CAST[name](base, rest); print(name, "dressed", round(time.time() - t0, 1)); p.save(f"{out}/{name}.glb", skin, see); print(name, "took", round(time.time() - t0, 1), "s")
