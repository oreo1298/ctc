# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The island: what sticks out of it, sculpted like Bernard.

    blender -b --factory-startup --python-use-system-env \\
        --python tools/people/turtle.py -- game/art/people/turtle.glb

Neck, head, jaw, two eyelids, four legs and a tail; the shell is built by the
game (Fenwork). game/stage/turtle_view.gd moves them. It looks along -x, y is
up, the neck starts at the origin, and a metre is a metre: the head is nearly
two of them long.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from goat import Part, cone, egg, melt, noise, save, sculpt, unit  # noqa: E402

HIDE, FOLD, PALE, MOSS, BEAK = (.36, .355, .27), (.17, .165, .13), (.56, .53, .40), (.23, .30, .12), (.30, .27, .19)
EYE = np.array((-.98, .30, .43))


def hide(p, moss=0.0):
    """Grey-green, dark in the folds, and growing things on top."""
    k = noise(p, 1.7, 3) * .6 + noise(p, 5.0, 7) * .4
    c = np.asarray(HIDE) * (1 + .28 * k[:, None])
    pale = np.clip(-.1 - p[:, 1] * 1.1 + k * .3, 0, 1)[:, None] * .5
    c = c * (1 - pale) + np.asarray(PALE) * pale
    green = np.clip(p[:, 1] * 1.8 - .25 + k * 1.1 + moss, 0, 1)[:, None] * .75
    return c * (1 - green) + np.asarray(MOSS) * green


def folds(p, deep, tight=9.0):
    """Skin that was made for a larger animal."""
    wave = p[..., 0] * tight + 1.5 * noise(p, 1.4, 9) + .9 * np.abs(p[..., 2])
    return deep * (1 - np.abs(np.sin(wave)) ** .5) - deep * .35


def scales(p, size, deep):
    return deep * np.abs(noise(p, 1 / size, 4))


def neck(p):
    d = melt(.25, cone(p, (1.1, -.25, 0), (-.5, .15, 0), .86, .60, .95), cone(p, (-.5, .15, 0), (-2.15, 1.0, 0), .60, .47, .95),
             # The dewlap.
             cone(p, (-.4, -.38, 0), (-1.9, .52, 0), .26, .16, .5))
    return d + folds(p, .075) + scales(p, .09, .018)


def head(p):
    q = np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
    d = melt(.16, egg(p, (-.42, .16, 0), (.72, .50, .54)), egg(p, (.05, .05, 0), (.62, .46, .50)),
             cone(p, (-.85, .14, 0), (-1.42, .06, 0), .37, .235, .92),
             egg(q, (-.72, .40, .30), (.40, .15, .17)))
    # The beak turns down at the end, like his opinion of everything.
    d = melt(.06, d, cone(p, (-1.50, .10, 0), (-1.66, -.18, 0), .16, .045, .8))
    # Underneath is the jaw's business.
    d = -melt(.05, -d, (p[..., 1] + .10 + .06 * np.sin(p[..., 0] * 3.2)) * 1.0 + np.clip(p[..., 0] + .35, 0, 9) * 9)
    d = -melt(.05, -d, np.linalg.norm((q - EYE) / (1.25, .95, 1), axis=-1) - .155)
    d = -melt(.02, -d, np.linalg.norm(q - (-1.60, .17, .075), axis=-1) - .034)
    back = np.clip((p[..., 0] + 1.0) * 2, .1, 1)
    return d + folds(p, .035, 13.0) * np.clip(p[..., 0] * 2 + .6, 0, 1) + scales(p, .13, .03) * back


def jaw(p):
    d = melt(.10, cone(p, (.30, -.10, 0), (-1.05, -.13, 0), .40, .17, .98), egg(p, (.1, -.22, 0), (.6, .22, .34)))
    lid = p[..., 1] + .02 + .06 * np.sin((p[..., 0] - .35) * 3.2)
    return np.maximum(d, lid) + folds(p, .02, 12.0) * np.clip(p[..., 0] * 2 + .4, 0, 1)


def lid(p):
    d = np.abs(np.linalg.norm(p, axis=-1) - .172) - .018
    return np.maximum(d, -p[..., 1] - .01) + .010 * np.abs(np.sin(p[..., 1] * 60))


def leg(p):
    d = melt(.2, cone(p, (0, .3, 0), (.05, -.55, 0), .78, .56, .85), cone(p, (.05, -.55, 0), (-.05, -1.35, 0), .55, .50, .95))
    return np.maximum(d, -1.55 - p[..., 1]) + folds(p[..., [1, 0, 2]], .05, 8.0) + scales(p, .14, .03)


def add(part, f, lo, hi, step, moss=0.0, tint=None):
    v, t, n = sculpt(f, lo, hi, step)
    c = hide(v, moss)
    # Dark where the skin turns inwards.
    inward = np.clip((f(v + n * step * 2.5) / (step * 2.5) - .72) * 3.2, 0, 1)[:, None]
    c = np.asarray(FOLD) * (1 - inward) * .9 + c * inward
    if tint is not None:
        c = tint(v, c)
    part.add("leather", v, t, n, c=c, dirt=np.clip(-.3 - v[:, 1] * .8, 0, .8))
    return v, t, n


def weed(part, v, t, n, count, long_, where):
    part.coat(v, t, n, lambda p: np.broadcast_to(np.array((.20, .27, .10)), (len(p), 3)), count, long_, (.2, -1, 0), lift=.12, width=.05, where=where, sag=.9)


def make():
    parts = []
    n_ = Part("Neck")
    v, t, n = add(n_, neck, (-2.9, -1.3, -1.0), (2.1, 1.7, 1.0), .054)
    weed(n_, v, t, n, 420, .30, lambda p: np.clip(p[:, 1] - .1 + .4 * p[:, 0] + .6, 0, 1) * (p[:, 0] > -2.0))
    parts.append(n_)

    h = Part("Head", "Neck", (-2.05, 1.0, 0))

    def bill(p, c):
        k = np.clip((-1.12 - p[:, 0]) * 4 + (-.02 - p[:, 1]) * 3, 0, 1)[:, None]
        return c * (1 - k) + np.asarray(BEAK) * k

    v, t, n = add(h, head, (-1.85, -.60, -.75), (.85, .85, .75), .030, .1, bill)
    weed(h, v, t, n, 300, .26, lambda p: np.clip(p[:, 1] * 3 - .9, 0, 1) * (p[:, 0] > -.75))
    for s in (-1, 1):
        c = EYE * (1, 1, s)
        v, t, n = sculpt(lambda p, c=c: np.linalg.norm(p - c, axis=-1) - .145, c - .2, c + .2, .02)
        # Amber, with a slot in it.
        to = unit(v - c)
        look = unit(np.array((-.45, .02, s * .9)))
        side = to - look * (to @ look)[:, None]
        iris = np.clip((to @ look - .80) * 30, 0, 1)[:, None]
        slot = np.clip((.10 - np.hypot(side[:, 0] * 1.0, side[:, 1] * .45)) * 40, 0, 1)[:, None]
        col = np.array((.20, .17, .12)) * (1 - iris) + np.array((.62, .40, .10)) * iris
        h.add("teeth", v, t, n, c=col * (1 - slot) + .01 * slot)
    parts.append(h)
    for i, s in enumerate((1, -1)):
        e = Part(f"Lid{i}", "Head", EYE * (1, 1, s))
        add(e, lid, (-.24, -.06, -.24), (.24, .24, .24), .016, -.4)
        parts.append(e)
    j = Part("Jaw", "Head", (-.35, -.08, 0))
    add(j, jaw, (-1.35, -.62, -.6), (.85, .25, .6), .034, -.3)
    parts.append(j)
    for i, (x, z) in enumerate(((2.9, 1.25), (2.9, -1.25), (18.6, 1.25), (18.6, -1.25))):
        g = Part(f"Leg{i}", None, (x, -.35, z))
        add(g, leg, (-1.0, -1.75, -.95), (1.0, 1.2, .95), .075, -.6)
        for k in (-.34, 0, .34):
            v, t, n = sculpt(lambda p, k=k: egg(p, (-.50, -1.47, k), (.17, .13, .13)), (-.75, -1.65, k - .2), (-.25, -1.3, k + .2), .025)
            g.add("teeth", v, t, n, c=np.asarray(BEAK) * .9)
        parts.append(g)
    tail = Part("Tail", None, (22.6, -.35, 0))
    add(tail, lambda p: cone(p, (-.6, .1, 0), (1.5, -.45, 0), .42, .07, .9) + folds(p, .04, 11.0), (-1.1, -.8, -.5), (1.7, .7, .5), .05)
    parts.append(tail)
    return parts


if __name__ == "__main__":
    save(make(), sys.argv[sys.argv.index("--") + 1], "Turtle")
