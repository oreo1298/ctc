# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Something very large that followed Cousin Roswitha home: a stork, sculpted
like Bernard and feathered one quill at a time.

    blender -b --factory-startup --python-use-system-env \\
        --python tools/people/stork.py -- game/art/people/stork.glb

Made of parts that turn (body, two lengths of neck, head, lower bill, tail,
two wings in two pieces each, and a pair of closed ones for sitting in);
game/stage/stork_view.gd moves them. She looks along -x, y is up, the origin
is the middle of her, and she is nine metres from tip to tip.
"""
import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
from goat import Part, cone, egg, melt, noise, save, sculpt, tube, unit  # noqa: E402

WHITE, CREAM, COAL, SHEEN = (.72, .71, .69), (.58, .545, .48), (.055, .055, .065), (.10, .12, .16)
RED, HORN, SKIN = (.62, .095, .045), (.30, .075, .05), (.05, .045, .05)
rng = np.random.default_rng(23)


def down(p):
    """White, a little less so underneath, where she sits on things."""
    k = noise(p, 3.0, 2) * .5 + noise(p, 9.0, 5) * .5
    low = np.clip((-.18 - p[:, 1]) * 1.6, 0, .7)[:, None]
    return (np.asarray(WHITE) * (1 - low) + np.asarray(CREAM) * low) * (1 + .07 * k[:, None])


def quill(part, root, tip, wide, up, base, end, cut=.62, sag=.05):
    """One flight feather: a cambered blade from `root` to `tip`, coloured from `base` to `end`."""
    root, tip, up = (np.asarray(a, float) for a in (root, tip, up))
    along = tip - root
    long_ = np.linalg.norm(along)
    d, up = along / long_, unit(up)
    side = unit(np.cross(d, up))
    up = np.cross(side, d)
    V, N, C, U = [], [], [], []
    n, m = 9, 5
    for i in range(n):
        t = i / (n - 1)
        w = wide * (.34 + .66 * min(t * 3.2, 1)) * (1 - max(t - cut, 0) ** 2 / (1 - cut) ** 2 * .93)
        for j in range(m):
            s = j / (m - 1) * 2 - 1
            # The leading web is the narrow one.
            off = s * w * (.36 if s < 0 else .64)
            at = root + d * long_ * t + side * off - up * (long_ * sag * t * t + abs(s) ** 1.5 * wide * .10)
            V.append(at)
            N.append(unit(up + side * s * .55))
            edge = .82 + .18 * (1 - abs(s)) + (.12 if j == 2 else 0)
            k = min(max((t - .35) * 3, 0), 1)
            C.append((np.asarray(base) * (1 - k) + np.asarray(end) * k) * edge)
            U.append((s * .2, t * long_))
    i = (np.arange(n - 1)[:, None] * m + np.arange(m - 1)).reshape(-1)
    T = np.concatenate([np.stack([i, i + 1, i + m], 1), np.stack([i + 1, i + m + 1, i + m], 1)])
    part.add("wool", np.array(V), T, np.array(N), np.array(U), np.array(C))


def trunk(p):
    return melt(.22, egg(p, (-.05, .0, 0), (1.02, .56, .54)), cone(p, (-.45, .10, 0), (-1.02, .36, 0), .44, .25, .92),
                cone(p, (.45, .06, 0), (1.16, .12, 0), .40, .17, .95))


def head(p):
    q = np.stack([p[..., 0], p[..., 1], np.abs(p[..., 2])], -1)
    d = melt(.06, egg(p, (-.05, .03, 0), (.255, .185, .165)), cone(p, (.16, -.02, 0), (.0, .02, 0), .14, .15),
             cone(p, (-.2, .0, 0), (-.42, -.03, 0), .115, .085, .8))
    return -melt(.02, -d, np.linalg.norm(q - (-.155, .075, .165), axis=-1) - .042)


def closed(part, s):
    """The wing she sits in: rows of coverts over a bundle of black."""
    for k in range(9):
        y = .30 - .055 * k
        x = .10 + .06 * k
        quill(part, (x - .1, y, s * (.535 - .010 * k)), (1.62 + .07 * k - .019 * k * k, .06 - .042 * k, s * (.40 - .012 * k)), .27, (0, .5, s), COAL, SHEEN, sag=.01)
    for row, (n, x0, long_, w) in enumerate(((9, -.02, .56, .20), (9, -.22, .50, .19), (8, -.46, .46, .18), (7, -.68, .42, .17))):
        for k in range(n):
            t = k / (n - 1)
            y = .42 - .72 * t
            out = .535 + .045 * np.sin(t * np.pi) + .012 * row
            bow = -.16 * (t - .5) ** 2 * 4
            quill(part, (x0 + bow, y, s * out), (x0 + bow + long_, y - .10 - .05 * t, s * (out - .045)), w, (0, .3, s), WHITE, np.asarray(WHITE) * .95, sag=.02)


def wing(s, i):
    """Out along s * z, feathers trailing back along +x."""
    arm = Part(f"Wing{i}", "Body", (-.30, .30, s * .40))
    bone = lambda p: melt(.08, cone(p, (0, 0, -s * .15), (-.10, .03, s * 1.05), .17, .11, .9), cone(p, (-.10, .03, s * 1.05), (-.16, .02, s * 2.05), .11, .075))  # noqa: E731
    lo, hi = sorted((-s * .4, s * 2.25))
    v, t, n = sculpt(bone, (-.45, -.25, lo), (.25, .28, hi), .035)
    arm.add("wool", v, t, n, c=np.asarray(WHITE) * .9)
    n_f = 17
    for k in range(n_f):
        t = k / (n_f - 1)
        z = s * (.12 + 1.98 * t)
        quill(arm, (-.02 - .10 * t, .0, z), (1.12 - .06 * t, -.10, z + s * .10 * t), .24, (0, 1, 0), COAL, SHEEN)
    for row, (x, long_, y) in enumerate(((.02, .62, .055), (-.05, .44, .095), (-.12, .30, .125))):
        for k in range(n_f):
            t = (k + .5 * (row % 2)) / (n_f - 1)
            z = s * (.06 + 2.02 * t)
            for lift, up in ((y, 1), (-y * .7, -1)):
                quill(arm, (x - .10 * t, lift, z), (x - .10 * t + long_, lift * .25, z + s * .05), .21, (0, up, 0), WHITE, WHITE, sag=.0)
    hand = Part(f"Hand{i}", f"Wing{i}", (-.16, .02, s * 2.08))
    lo, hi = sorted((-s * .12, s * .95))
    v, t, n = sculpt(lambda p: cone(p, (0, 0, 0), (.02, 0, s * .8), .08, .045), (-.14, -.12, lo), (.18, .12, hi), .03)
    hand.add("wool", v, t, n, c=np.asarray(WHITE) * .85)
    for k in range(11):
        t = k / 10
        a = .12 + t * 1.42
        long_ = 1.12 + 1.30 * np.sin(min(t * 1.25, 1) * np.pi / 2) - .25 * max(t - .8, 0) * 5
        root = np.array((.0 + .02 * t, 0, s * (.02 + .80 * t)))
        quill(hand, root, root + np.array((np.cos(a) * long_, -.06, s * np.sin(a) * long_)), .235, (0, 1, 0), COAL, SHEEN, cut=.72)
    for k in range(9):
        t = k / 8
        a = .10 + t * 1.2
        root = np.array((-.04, .06, s * (.0 + .82 * t)))
        quill(hand, root, root + np.array((np.cos(a) * .5, -.05, s * np.sin(a) * .5)), .2, (0, 1, 0), WHITE, np.asarray(COAL) * 2, sag=0)
        quill(hand, root - (0, .1, 0), root + np.array((np.cos(a) * .5, -.07, s * np.sin(a) * .5)), .2, (0, -1, 0), WHITE, np.asarray(COAL) * 2, sag=0)
    return arm, hand


def neck(name, parent, at, a, b, ra, rb, count):
    p_ = Part(name, parent, at)
    lo = np.minimum(a, b) - max(ra, rb) - .08
    hi = np.maximum(a, b) + max(ra, rb) + .08
    v, t, n = sculpt(lambda p: cone(p, a, b, ra, rb), lo, hi, .024)
    p_.add("wool", v, t, n, c=np.asarray(WHITE) * .85)
    d = unit(np.asarray(a, float) - np.asarray(b, float))
    p_.coat(v, t, n, lambda p: down(p + (0, .5, 0)), count, .20, tuple(d + (0, -.15, 0)), lift=.08, width=.085, sag=.12)
    return p_


def make():
    body = Part("Body")
    v, t, n = sculpt(trunk, (-1.45, -.75, -.72), (1.5, .75, .72), .036)
    body.add("wool", v, t, n, c=down(v) * .8)
    body.coat(v, t, n, down, 4200, .30, lambda p: np.stack([np.full(len(p), 1.0), -.2 - .3 * np.abs(p[:, 2]), 0 * p[:, 2]], 1), lift=.07, width=.15, sag=.10)
    # The long ones on her chest, for looking down past.
    body.coat(v, t, n, down, 420, .42, (.35, -1, 0), lift=.35, width=.07, sag=.5, where=lambda p: ((p[:, 0] < -.72) & (p[:, 1] < .34)) * 1.0)
    for i in range(9):
        a = (i - 4) * .15
        quill(body, (.98, .10 - .02 * abs(i - 4), a * .4), (1.74 - .05 * abs(i - 4), -.03, a * 1.15), .26, (0, 1, 0), WHITE, np.asarray(WHITE) * .95)
    parts = [body]
    for i, s in enumerate((1, -1)):
        fold = Part(f"Fold{i}", "Body")
        closed(fold, s)
        parts.append(fold)
        parts.extend(wing(s, i))

    # At rest the neck is straight up; the view bends it into whatever is wanted.
    parts.append(neck("Neck", "Body", (-.98, .34, 0), (0, -.10, 0), (0, .78, 0), .235, .135, 1200))
    parts.append(neck("Nape", "Neck", (0, .78, 0), (0, -.06, 0), (0, .74, 0), .140, .115, 900))
    top = Part("Head", "Nape", (0, .76, 0))
    v, t, n = sculpt(head, (-.58, -.24, -.26), (.36, .28, .26), .016)
    q = np.stack([v[:, 0], v[:, 1], np.abs(v[:, 2])], -1)
    dark = np.clip(1.6 - np.linalg.norm((q - (-.165, .07, .15)) / (.12, .07, .1), axis=1), 0, 1)[:, None]
    bare = np.clip((-.30 - v[:, 0]) * 14, 0, 1)[:, None]
    top.add("leather", v, t, n, c=(np.asarray(WHITE) * (1 - dark) + np.asarray(SKIN) * dark) * (1 - bare) + np.asarray(RED) * bare)
    top.coat(v, t, n, down, 700, .10, (1, -.25, 0), lift=.18, width=.045, sag=.2,
             where=lambda p: (np.linalg.norm((np.stack([p[:, 0], p[:, 1], np.abs(p[:, 2])], -1) - (-.165, .07, .15)) / (.13, .08, .1), axis=1) > 1) * (p[:, 0] > -.27))
    for s in (-1, 1):
        c = np.array((-.158, .074, s * .138))
        v, t, n = sculpt(lambda p: np.linalg.norm(p - c, axis=-1) - .036, c - .05, c + .05, .007)
        ring = np.linalg.norm((v - c)[:, :2], axis=1)[:, None] > .021
        top.add("teeth", v, t, n, c=np.where(ring, np.array((.22, .11, .05)), np.array((.012, .01, .012))))
    bill = [(-.33, .02, 0), (-.62, -.0, 0), (-1.05, -.05, 0), (-1.50, -.115, 0), (-1.60, -.132, 0)]
    cv, ct, cn, cu = tube(bill, (.100, .075, .050, .022, .004), 14)
    cv[:, 1] = np.maximum(cv[:, 1], np.interp(-cv[:, 0], [.33, .62, 1.05, 1.5, 1.6], [-.035, -.04, -.075, -.125, -.133]))
    top.add("leather", cv, ct, cn, cu, np.asarray(RED) * (1.1 - .35 * np.clip((-cv[:, :1] - .9) * 1.4, 0, 1)))
    parts.append(top)
    jaw = Part("Jaw", "Head", (-.30, -.06, 0))
    bill = [(.03, .0, 0), (-.32, -.012, 0), (-.75, -.04, 0), (-1.20, -.075, 0), (-1.28, -.075, 0)]
    cv, ct, cn, cu = tube(bill, (.075, .058, .040, .018, .003), 14)
    cv[:, 1] = np.minimum(cv[:, 1], np.interp(-cv[:, 0], [-.03, .32, .75, 1.2, 1.28], [.018, .012, -.015, -.063, -.072]))
    jaw.add("leather", cv, ct, cn, cu, np.asarray(RED) * .85)
    parts.append(jaw)
    for i, s in enumerate((1, -1)):
        # Seen only in the air, where they trail.
        leg = Part(f"Leg{i}", "Body", (.55, -.30, s * .20))
        v, t, n = sculpt(lambda p: cone(p, (0, 0, 0), (.55, -.05, 0), .17, .075), (-.25, -.25, -.25), (.7, .25, .25), .03)
        leg.add("wool", v, t, n, c=np.asarray(WHITE) * .85)
        leg.coat(v, t, n, lambda p: down(p + (0, .4, 0)), 340, .18, (1, -.1, 0), lift=.2, width=.07, sag=.2)
        cv, ct, cn, cu = tube([(.45, -.04, 0), (1.10, -.06, 0), (1.16, -.06, 0), (1.95, -.10, 0)], (.05, .042, .058, .036), 10)
        leg.add("leather", cv, ct, cn, cu, np.asarray(RED) * .9)
        for a in (-.35, 0, .35):
            cv, ct, cn, cu = tube([(1.92, -.10, 0), (2.10, -.16, a * .28), (2.28, -.20, a * .62)], (.032, .026, .006), 8)
            leg.add("leather", cv, ct, cn, cu, np.asarray(HORN))
        parts.append(leg)
    return parts


if __name__ == "__main__":
    save(make(), sys.argv[sys.argv.index("--") + 1], "Stork")
