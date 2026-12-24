# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The lodger: a brown bear in its winter coat, sculpted like Bernard.

    blender -b --factory-startup --python-use-system-env \\
        --python tools/people/bear.py -- game/art/people/bear.glb

Made of parts that turn (body, neck and head, jaw, four legs in two pieces
each); game/stage/bear_view.gd moves them. It looks along -x, y is up, and it
is a metre and a third at the shoulder.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import goat  # noqa: E402
from goat import Part, cone, egg, melt, noise, save, sculpt, tube, unit  # noqa: E402

FUR, DEEP, TIP, SKIN = (.40, .305, .235), (.25, .19, .15), (.60, .505, .395), (.14, .12, .115)


def fur(p):
    """Dark at the feet and along the back, tipped with grey-gold above."""
    k = noise(p, 2.6, 2) * .6 + noise(p, 7.0, 5) * .4
    pale = np.clip(.28 + k * .55 + (p[:, 1] - .95) * .7, 0, 1)[:, None] * .8
    low = np.clip((.62 - p[:, 1]) * 1.9, 0, .85)[:, None]
    c = np.asarray(FUR) * (1 - pale) + np.asarray(TIP) * pale
    return c * (1 - low) + np.asarray(DEEP) * low


def trunk(p):
    return melt(.16, cone(p, (-.52, .92, 0), (.10, .86, 0), .40, .46, .84),
                cone(p, (.10, .86, 0), (.68, .90, 0), .46, .40, .88),
                # The hump.
                egg(p, (-.50, 1.18, 0), (.30, .22, .20)),
                cone(p, (-.62, 1.02, 0), (-.98, 1.10, 0), .33, .24, .86),
                egg(p, (.02, .60, 0), (.55, .24, .32)))


def head(p):
    q = np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
    d = melt(.07, egg(p, (-.13, .05, 0), (.235, .205, .20)),
             cone(p, (.12, .0, 0), (-.08, .02, 0), .235, .19, .9),
             cone(p, (-.26, .005, 0), (-.47, -.035, 0), .122, .082, .92),
             egg(q, (-.12, -.05, .13), (.14, .12, .08)))
    d = melt(.03, d, egg(q, (-.285, .118, .072), (.052, .026, .036)), egg(q, (-.505, -.002, .024), (.038, .036, .032)))
    for c, r in (((-.315, .082, .100), .027), ((-.543, -.002, .026), .012)):
        d = -melt(.014, -d, np.linalg.norm(q - c, axis=-1) - r)
    return d


def limb(name, parent, at, f, lo, hi, step, hairs, long_, claws=None, sole=0.0):
    leg = Part(name, parent, at)
    v, t, n = sculpt(f, lo, hi, step)
    base = WORLD[name]
    world = lambda p: fur(p + base)  # noqa: E731
    leg.add("wool", v, t, n, c=world(v) * .74, dirt=np.clip(-.2 - v[:, 1] * 1.2, 0, 1))
    leg.coat(v, t, n, world, hairs, long_, (.35, -1, 0), lift=.22, width=.042, sag=.45,
             where=lambda p: np.where(p[:, 1] < sole + .05, .15, 1.0))
    for z in claws or ():
        x0 = lo[0] + .085
        path = np.array([(x0 + .02, sole + .055, z), (x0 - .035, sole + .062, z), (x0 - .085, sole + .030, z), (x0 - .108, sole - .002, z)])
        cv, ct, cn, cu = tube(path, (.016, .0155, .010, .002), 8)
        leg.add("leather", cv, ct, cn, cu, (.34, .29, .23))
    return leg


FRONT, HIND = (-.50, .82), (.58, .84)
WORLD = {}


def make():
    parts = []
    body = Part("Body")
    v, t, n = sculpt(trunk, (-1.32, .22, -.52), (1.16, 1.52, .52), .032)
    body.add("wool", v, t, n, c=fur(v) * .74)
    back = lambda p: np.stack([np.full(len(p), .9), -.35 - 1.4 * np.abs(p[:, 2]) / .4, np.sign(p[:, 2]) * .2], 1)  # noqa: E731
    shag = lambda p: .15 + .13 * np.clip((.85 - p[:, 1]) * 2.4, 0, 1) + .04 * np.clip((p[:, 1] - 1.2) * 5, 0, 1)  # noqa: E731
    body.coat(v, t, n, fur, 10500, shag, back, lift=.34, width=.050, sag=.4)
    v, t, n = sculpt(lambda p: egg(p, (1.06, .98, 0), (.09, .08, .07)), (.92, .85, -.12), (1.2, 1.1, .12), .025)
    body.add("wool", v, t, n, c=fur(v) * .74)
    body.coat(v, t, n, fur, 260, .12, (.6, -1, 0), width=.04)
    parts.append(body)

    for i, z in enumerate((.245, -.245)):
        at = np.array((FRONT[0], FRONT[1], z))
        WORLD[f"Arm{i}"], WORLD[f"Paw{i}"] = at, at + (-.0, -.42, 0)
        parts.append(limb(f"Arm{i}", "Body", at, lambda p: melt(.09, cone(p, (.02, .14, 0), (.03, -.18, 0), .215, .150, .74), cone(p, (.03, -.18, 0), (0, -.46, 0), .150, .112, .9)), (-.3, -.64, -.24), (.3, .42, .24), .028, 2100, .135))
        parts.append(limb(f"Paw{i}", f"Arm{i}", (0, -.42, 0), lambda p: np.maximum(melt(.05, cone(p, (0, .06, 0), (.0, -.27, 0), .115, .098, .95), egg(p, (-.075, -.325, 0), (.175, .095, .125))), -.395 - p[..., 1]), (-.31, -.45, -.2), (.2, .24, .2), .022, 1500, .075, claws=(-.082, -.041, 0, .041, .082), sole=-.39))
    for i, z in enumerate((.25, -.25)):
        at = np.array((HIND[0], HIND[1], z))
        WORLD[f"Thigh{i}"], WORLD[f"Foot{i}"] = at, at + (.08, -.44, 0)
        parts.append(limb(f"Thigh{i}", "Body", at, lambda p: melt(.09, cone(p, (.02, .08, 0), (-.05, -.18, 0), .290, .200, .72), cone(p, (-.05, -.18, 0), (.08, -.46, 0), .185, .112, .85)), (-.4, -.64, -.27), (.42, .44, .27), .030, 2300, .14))
        parts.append(limb(f"Foot{i}", f"Thigh{i}", (.08, -.44, 0), lambda p: np.maximum(melt(.05, cone(p, (0, .06, 0), (.01, -.27, 0), .115, .095, .92), egg(p, (-.095, -.335, 0), (.205, .085, .120))), -.395 - p[..., 1]), (-.36, -.45, -.2), (.22, .24, .2), .022, 1500, .07, claws=(-.078, -.039, 0, .039, .078), sole=-.39))

    top = Part("Head", "Body", (-1.02, 1.12, 0))
    WORLD["Head"] = top.at
    v, t, n = sculpt(head, (-.60, -.30, -.28), (.42, .32, .28), .0165)
    nose = np.clip((-.485 - v[:, 0]) * 40, 0, 1)[:, None]
    lid = np.clip(1.5 - np.linalg.norm(np.stack([v[:, 0], v[:, 1], np.abs(v[:, 2])], -1) - (-.318, .085, .105), axis=1) / .028, 0, 1)[:, None]
    muzzle = lambda p: np.clip((-.25 - p[:, 0]) * 6, 0, 1)[:, None]  # noqa: E731
    face = lambda p: fur(p + top.at) * (1 - muzzle(p) * .6) + np.asarray(TIP) * .95 * muzzle(p) * .6  # noqa: E731
    dark = np.clip(nose + lid * .8, 0, 1)
    top.add("wool", v, t, n, c=face(v) * .8 * (1 - dark) + np.asarray(SKIN) * dark)
    away = lambda p: unit(np.stack([np.full(len(p), 1.0), p[:, 1] * 2.2 - .15, p[:, 2] * 3], 1))  # noqa: E731
    clear = lambda p: np.clip((p[:, 0] + .47) * 9, 0, 1) * (np.linalg.norm(np.stack([p[:, 0], p[:, 1], np.abs(p[:, 2])], -1) - (-.318, .085, .105), axis=1) > .036)  # noqa: E731
    top.coat(v, t, n, face, 4600, lambda p: .028 + .10 * np.clip(p[:, 0] * 2.4 + .75, 0, 1), away, lift=.22, width=.026, where=clear, sag=.25)
    for s in (-1, 1):
        ear = lambda p, s=s: np.maximum(egg(p, (.035, .225, s * .155), (.036, .078, .075)), -(egg(p, (-.012, .230, s * .160), (.034, .052, .050))))  # noqa: E731
        v, t, n = sculpt(ear, (-.05, .12, s * .155 - .1), (.11, .33, s * .155 + .1), .011)
        top.add("wool", v, t, n, c=fur(v + top.at) * .78)
        top.coat(v, t, n, lambda p: fur(p + top.at) * 1.1, 260, .042, (.3, 1, s * .3), width=.016, lift=.2, sag=.1)
        c = np.array((-.312, .083, s * .098))
        v, t, n = sculpt(lambda p: np.linalg.norm(p - c, axis=-1) - .0235, c - .034, c + .034, .005)
        top.add("teeth", v, t, n, c=(.030, .018, .012))
    # What it holds against people: two pairs of them.
    for z in (-.042, .042):
        cv, ct, cn, cu = tube([(-.47, -.075, z), (-.476, -.115, z * 1.06), (-.468, -.142, z * 1.08)], (.0125, .0095, .002), 8)
        top.add("teeth", cv, ct, cn, cu, (.78, .70, .54))
    parts.append(top)

    jaw = Part("Jaw", "Head", (-.13, -.085, 0))
    v, t, n = sculpt(lambda p: melt(.04, cone(p, (.05, -.01, 0), (-.27, -.035, 0), .095, .052, .95), egg(p, (-.29, -.035, 0), (.055, .036, .046))), (-.39, -.16, -.14), (.2, .12, .14), .0155)
    under = lambda p: fur(p + top.at + (-.13, -.085, 0)) * .9  # noqa: E731
    jaw.add("wool", v, t, n, c=np.where((v[:, 1:2] > .0) & (v[:, :1] < -.02), np.array((.30, .10, .10)), under(v) * .78))
    jaw.coat(v, t, n, under, 520, .06, (1, -.5, 0), lift=.2, width=.017, where=lambda p: (p[:, 1] < -.01) * 1.0)
    for z in (-.036, .036):
        cv, ct, cn, cu = tube([(-.285, -.01, z), (-.300, .035, z * 1.05), (-.292, .062, z * 1.05)], (.0115, .009, .002), 8)
        jaw.add("teeth", cv, ct, cn, cu, (.76, .68, .52))
    parts.append(jaw)
    return parts


if __name__ == "__main__":
    save(make(), sys.argv[sys.argv.index("--") + 1], "Bear")
