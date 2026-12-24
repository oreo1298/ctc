# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Bernard, the royal goat: sculpted from round cones, combed, and given a rug.

    blender -b --factory-startup --python-use-system-env \\
        --python tools/people/goat.py -- game/art/people/goat.glb

He is made of parts that turn (body, head, jaw, tail, four legs) instead of a
skeleton; game/stage/goat_view.gd moves them. Axes are the game's: he looks
along -x, y is up.
"""
import sys
from pathlib import Path

import numpy as np
import openvdb

sys.path.insert(0, str(Path(__file__).resolve().parent))
from rig import Glb  # noqa: E402

STEP = 0.006
CREAM, UMBER, DARK, HORN = (.80, .74, .64), (.40, .31, .24), (.17, .13, .11), (.44, .38, .30)
PLUM = (.25, .175, .23)
rng = np.random.default_rng(11)


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def noise(p, freq, seed=0):
    """Smooth value noise in 3D, about -1 to 1."""
    p = np.asarray(p) * freq + seed * 17.31
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for c in np.ndindex(2, 2, 2):
        h = ((i + c) * (73856093, 19349663, 83492791)).sum(-1)
        h = (h ^ (h >> 13)) * 1274126177
        v = ((h ^ (h >> 16)) & 0xFFFF) / 32767.5 - 1
        out = out + v * np.prod(np.where(np.array(c) == 1, f, 1 - f), -1)
    return out


# ------------------------------------------------------------- sculpting ---
def cone(p, a, b, ra, rb, flat=1.0):
    """Distance to a tapering limb; `flat` narrows it from side to side."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    q = (p - a) / (1, 1, flat)
    d = b - a
    t = np.clip((q @ d) / max(d @ d, 1e-9), 0, 1)
    return (np.linalg.norm(q - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)) * min(1, flat)


def egg(p, c, r):
    r = np.asarray(r, float)
    return (np.linalg.norm((p - c) / r, axis=-1) - 1) * r.min()


def melt(k, *ds):
    out = ds[0]
    for d in ds[1:]:
        h = np.clip(.5 + .5 * (d - out) / k, 0, 1)
        out = d * (1 - h) + out * h - k * h * (1 - h)
    return out


def sculpt(f, lo, hi, step=STEP):
    """Skin the zero surface of `f` with quads."""
    lo = np.asarray(lo, float)
    n = np.ceil((np.asarray(hi) - lo) / step).astype(int) + 1
    g = np.stack(np.meshgrid(*(np.arange(k) * step + o for k, o in zip(n, lo)), indexing="ij"), -1)
    vol = openvdb.FloatGrid(step * 4)
    vol.copyFromArray(np.clip(f(g), -step * 3.9, step * 3.9).astype(np.float32))
    v, q = vol.convertToQuads(0.0)
    v = v * step + lo
    e = step * .5
    grad = np.stack([f(v + d) - f(v - d) for d in np.eye(3) * e], -1)
    nrm = unit(grad)
    face = np.cross(v[q[:, 2]] - v[q[:, 0]], v[q[:, 3]] - v[q[:, 1]])
    if (face * nrm[q[:, 0]]).sum() < 0:
        q = q[:, ::-1]
    return v, np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]), nrm


def tube(path, radius, n=12):
    """A bar along a path; `radius` per point."""
    P = np.asarray(path, float)
    T = unit(np.gradient(P, axis=0))
    s = unit(np.cross(T, (.13, .31, .94)))
    u = np.cross(s, T)
    a = 2 * np.pi * np.arange(n + 1) / n
    ring = np.cos(a)[None, :, None] * s[:, None] + np.sin(a)[None, :, None] * u[:, None]
    v = P[:, None] + ring * np.asarray(radius, float)[:, None, None]
    along = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))])
    uv = np.stack(np.broadcast_arrays(along[:, None], a[None] * np.mean(radius)), -1)
    return strip(v, ring, uv)


def strip(v, nrm, uv):
    r, c = v.shape[:2]
    i = (np.arange(r - 1)[:, None] * c + np.arange(c - 1)).reshape(-1)
    t = np.concatenate([np.stack([i, i + 1, i + c], 1), np.stack([i + 1, i + c + 1, i + c], 1)])
    v, nrm = v.reshape(-1, 3), nrm.reshape(-1, 3)
    if (np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]) * nrm[t[:, 0]]).sum() < 0:
        t = t[:, ::-1]
    return v, t, nrm, uv.reshape(-1, 2)


# ------------------------------------------------------------------ goat ---
class Part:
    def __init__(self, name, parent=None, at=(0, 0, 0)):
        self.name, self.parent, self.at, self.bits = name, parent, np.asarray(at, float), {}

    def add(self, mat, v, t, n, uv=None, c=(1, 1, 1), dirt=0.0):
        if uv is None:
            # The weave is laid on from the side.
            uv = np.stack([v[:, 0] + v[:, 2] * .6, v[:, 1] + v[:, 2] * .4], 1)
        c = np.broadcast_to(np.asarray(c, float), (len(v), 3))
        rgba = np.concatenate([np.clip(c, 0, 1), np.broadcast_to(dirt, (len(v),))[:, None]], 1)
        self.bits.setdefault(mat, []).append((v, t, n, uv, rgba))

    def coat(self, v, t, n, colour, count, length, lie, lift=.35, width=.012, where=None, sag=.5):
        """Tufts of drawn hair, each two cards long, along `lie`."""
        A = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1)
        if where is not None:
            A = A * np.clip(where(v[t].mean(1)), 0, None)
        f = rng.choice(len(t), count, p=A / A.sum())
        b = rng.dirichlet((1, 1, 1), count)[..., None]
        p, m = (v[t[f]] * b).sum(1), unit((n[t[f]] * b).sum(1))
        L = (length(p) if callable(length) else np.full(count, length)) * rng.uniform(.7, 1.25, count)
        d = np.broadcast_to(lie(p) if callable(lie) else np.asarray(lie, float), p.shape) + rng.normal(0, .16, p.shape)
        d = unit(d - m * (d * m).sum(1, keepdims=True))
        rows, at, dirn = [p - m * .002], p, unit(d + m * lift)
        for _ in range(2):
            at = at + dirn * L[:, None] / 2
            rows.append(at)
            dirn = unit(dirn + np.array((0, -sag, 0)) - m * lift * .8)
        side = unit(np.cross(d, m)) * (width * rng.uniform(.7, 1.4, count))[:, None] / 2
        k = rng.integers(0, 4, count)
        c = colour(p) * rng.uniform(.78, 1.16, (count, 1))
        V, U, C = [], [], []
        for s, r in enumerate(rows):
            V += [r - side * (1 - .12 * s), r + side * (1 - .12 * s)]
            U += [np.stack([k / 4 + .01, 0 * k + .15 + .42 * s], 1), np.stack([k / 4 + .24, 0 * k + .15 + .42 * s], 1)]
            C += [c * (.66 + .22 * s)] * 2
        V, U, C = (np.stack(a, 1).reshape(count * 6, -1) for a in (V, U, C))
        i = np.arange(count)[:, None] * 6
        T = np.concatenate([i + (0, 1, 3), i + (0, 3, 2), i + (2, 3, 5), i + (2, 5, 4)])
        self.add("hair", V, T, np.repeat(unit(m + d * .15), 6, 0), U, C, .2)


def coat_colour(p):
    """Cream, with a brown saddle and shoulders that have seen some weather."""
    k = noise(p, 5.0, 2) * .6 + noise(p, 13.0, 5) * .3
    brown = np.clip((p[:, 0] - .02) * 5 + k * 1.6 + (p[:, 1] - .5) * 2.0, 0, 1)[:, None] * .85
    low = np.clip((.34 - p[:, 1]) * 4, 0, .8)[:, None]
    c = np.asarray(CREAM) * (1 + .08 * k[:, None])
    return (c * (1 - brown) + np.asarray(UMBER) * brown) * (1 - low) + np.asarray(DARK) * 1.5 * low


def trunk(p):
    return melt(.07, cone(p, (-.23, .555, 0), (.02, .515, 0), .150, .183, .86),
                cone(p, (.02, .515, 0), (.25, .575, 0), .183, .138, .86),
                cone(p, (-.26, .60, 0), (-.345, .765, 0), .115, .072, .88),
                egg(p, (-.30, .50, 0), (.09, .11, .09)),
                cone(p, (-.18, .685, 0), (.26, .690, 0), .028, .026, .9))


def head(p):
    side = p * (1, 1, 1) - (0, 0, 0)
    q = np.stack([side[..., 0], side[..., 1], np.abs(side[..., 2])], -1)
    d = melt(.035, egg(p, (-.045, .095, 0), (.080, .078, .058)),
             cone(p, (-.08, .095, 0), (-.225, .032, 0), .052, .033, .84),
             cone(p, (-.07, .125, 0), (-.20, .067, 0), .030, .020, .9),
             cone(p, (.055, -.07, 0), (-.02, .06, 0), .070, .058, .86))
    d = melt(.016, d, egg(q, (-.088, .125, .044), (.034, .015, .017)), egg(q, (-.236, .045, .013), (.017, .020, .014)))
    # Eye sockets and nostrils are pressed in.
    for c, r in (((-.093, .108, .060), .016), ((-.256, .050, .019), .0065)):
        d = -melt(.008, -d, np.linalg.norm(q - c, axis=-1) - r)
    return d


def make():
    body = Part("Body")
    v, t, n = sculpt(trunk, (-.47, .27, -.2), (.44, .88, .2), .016)
    body.add("wool", v, t, n, c=coat_colour(v) * .55)
    back = lambda p: np.stack([np.full(len(p), .75), -.55 - 1.2 * np.abs(p[:, 2]) / .15, np.sign(p[:, 2]) * .15], 1)  # noqa: E731
    shag = lambda p: .055 + .06 * np.clip((.50 - p[:, 1]) * 8, 0, 1) + .03 * np.clip((-.2 - p[:, 0]) * 8, 0, 1)  # noqa: E731
    # None under the rug, or it would stand on end.
    bare = lambda p: 1.0 - ((p[:, 0] > -.15) & (p[:, 0] < .20) & (p[:, 1] > .50))  # noqa: E731
    body.coat(v, t, n, coat_colour, 4300, shag, back, where=bare)
    rug(body)

    tail = Part("Tail", "Body", (.355, .635, 0))
    v, t, n = sculpt(lambda p: cone(p, (-.03, -.02, 0), (.085, .055, 0), .032, .014, .8), (-.09, -.08, -.05), (.13, .11, .05), .012)
    pale = lambda p: np.broadcast_to(np.asarray(CREAM) * .95, (len(p), 3))  # noqa: E731
    tail.add("wool", v, t, n, c=np.asarray(UMBER) * .7)
    tail.coat(v, t, n, lambda p: pale(p) * (.55 + 4 * np.clip(p[:, :1], 0, .1)), 340, .055, (1, .55, 0), sag=.3)

    legs = []
    for i, (x, z) in enumerate(((-.215, .083), (-.215, -.083), (.245, .085), (.245, -.085))):
        leg = Part(f"Leg{i}", "Body", (x, .42, z))
        if x < 0:
            f = lambda p: melt(.022, cone(p, (.01, .07, 0), (.0, -.10, 0), .066, .031, .8), cone(p, (0, -.10, 0), (-.004, -.20, 0), .028, .024), egg(p, (-.008, -.195, 0), (.026, .030, .025)), cone(p, (-.002, -.21, 0), (.002, -.345, 0), .0185, .0165), egg(p, (.003, -.352, 0), (.023, .022, .021)))  # noqa: E731
        else:
            f = lambda p: melt(.025, cone(p, (-.02, .09, 0), (-.005, -.07, 0), .098, .045, .72), cone(p, (-.005, -.07, 0), (.050, -.185, 0), .036, .0235), egg(p, (.056, -.190, 0), (.026, .028, .021)), cone(p, (.053, -.20, 0), (.022, -.345, 0), .0195, .017), egg(p, (.022, -.352, 0), (.024, .022, .021)))  # noqa: E731
        v, t, n = sculpt(f, (-.15, -.40, -.11), (.13, .22, .11), .011)
        world = lambda p, o=leg.at: coat_colour(p + o)  # noqa: E731
        leg.add("wool", v, t, n, c=world(v) * np.where(v[:, 1:2] < -.12, .85, .6), dirt=np.clip(-.05 - v[:, 1] * 2.5, 0, 1))
        leg.coat(v, t, n, world, 700, lambda p: .022 + .055 * np.clip(p[:, 1] * 5 + .6, 0, 1), (.25, -1, 0), lift=.2, width=.010, where=lambda p: .35 + np.clip(p[:, 1] * 6 + 1, 0, 1))
        foot = .002 if x < 0 else .018
        for s in (-1, 1):
            g = lambda p, s=s: np.maximum(melt(.008, cone(p, (foot, -.368, s * .011), (foot - .022, -.408, s * .0135), .0155, .0185, .78)), -.418 - p[..., 1])  # noqa: E731
            v, t, n = sculpt(g, (foot - .06, -.43, -.05), (foot + .04, -.33, .05), .0065)
            leg.add("leather", v, t, n, c=np.asarray(DARK) * .8, dirt=.6)
        legs.append(leg)

    top = Part("Head", "Body", (-.34, .76, 0))
    v, t, n = sculpt(head, (-.30, -.17, -.1), (.16, .22, .1), .0075)
    face = lambda p: np.where(((p[:, 1] - .10 > (p[:, 0] + .11) * .5 + .035 * noise(p, 20, 3)) & (np.abs(p[:, 2]) < .04))[:, None], np.asarray(CREAM) * 1.05, np.asarray(UMBER) * 1.05 + (np.asarray(CREAM) - UMBER) * np.clip(p[:, :1] * 7 + .3, 0, .8))  # noqa: E731
    muzzle = np.clip((-.205 - v[:, :1]) * 25, 0, 1)
    top.add("wool", v, t, n, c=(face(v) * (1 - muzzle) + np.array((.30, .23, .21)) * muzzle) * .8)
    away = lambda p: unit(np.stack([np.full(len(p), 1.0), (p[:, 1] - .08) * 3 - .25, p[:, 2] * 4], 1))  # noqa: E731
    top.coat(v, t, n, face, 2100, lambda p: .018 + .045 * np.clip(p[:, 0] * 9 + .25, 0, 1), away, lift=.18, width=.009, where=lambda p: np.clip((p[:, 0] + .235) * 12, 0, 1), sag=.25)
    for s in (-1, 1):
        ear(top, s)
        horn(top, s)
        eye(top, s)
    bell(top)

    jaw = Part("Jaw", "Head", (-.08, .04, 0))
    v, t, n = sculpt(lambda p: melt(.02, cone(p, (.02, .0, 0), (-.125, -.022, 0), .036, .020, .85), egg(p, (-.128, -.020, 0), (.022, .015, .018))), (-.18, -.07, -.05), (.08, .06, .05), .008)
    low = lambda p: np.broadcast_to(np.asarray(UMBER) * 1.1, (len(p), 3))  # noqa: E731
    jaw.add("wool", v, t, n, c=low(v) * .8)
    jaw.coat(v, t, n, low, 320, .022, (1, -.3, 0), lift=.2, width=.008)
    # The beard.
    jaw.coat(v, t, n, pale, 170, lambda p: .10 + .55 * np.clip(-.02 - p[:, 0], 0, .1), (.35, -1, 0), lift=.1, width=.013, where=lambda p: ((p[:, 1] < -.02) & (p[:, 0] < -.035)) * 1.0, sag=.8)
    return [body, tail, *legs, top, jaw]


def ear(part, s):
    u, w = np.meshgrid(np.linspace(0, 1, 12), np.linspace(-1, 1, 9), indexing="ij")
    wide = .034 * np.sin(np.pi * np.clip(u * .93 + .07, 0, 1)) ** .7
    mid = np.stack([.0 + .030 * u, .125 + .012 * u - .075 * u ** 2, s * (.048 + .125 * u)], -1)
    v = mid + np.stack([w * wide * .9, w * wide * .30 - (1 - w * w) * .010 * np.sin(np.pi * u), 0 * u], -1)
    n = np.broadcast_to(unit(np.array((-.25, .9, s * .35))), v.shape)
    v, t, n, uv = strip(v, n, np.stack([u * .15, w * .03], -1))
    tone = np.asarray(UMBER) * .8
    part.add("wool", v, t, n, uv, tone)
    part.add("wool", v - n * .003, t[:, ::-1], -n, uv, np.array((.50, .33, .30)))
    part.coat(v, t, n, lambda p: np.broadcast_to(tone * 1.2, (len(p), 3)), 150, .028, (.2, -.2, s), lift=.12, width=.009, sag=.2)


def horn(part, s):
    f = np.linspace(0, 1, 60)
    a = f * 2.5
    path = np.stack([.0 + .150 * (1 - np.cos(a)) * .8 + .02 * f, .155 + .170 * np.sin(a) * (1 - .1 * f), s * (.026 + .035 * f + .060 * f ** 2)], 1)
    r = .0265 * (1 - f) ** .72 + .0025
    ridge = 1 + .075 * np.maximum(0, np.sin(f * 95)) * (1 - f) ** .5
    v, t, n, uv = tube(path, r * ridge, 14)
    tone = np.asarray(HORN) * (1.1 - .55 * np.repeat(f, 15)[:, None]) * (1 + .15 * noise(v, 60, 9)[:, None])
    part.add("leather", v, t, n, uv, tone)


def eye(part, s):
    c = np.array((-.091, .1095, s * .0475))
    for r, tint, where in ((.0170, (.62, .42, .10), None), (.0172, (.02, .015, .01), "slot")):
        v, t, n = sculpt(lambda p: np.linalg.norm(p - c, axis=-1) - r, c - .024, c + .024, .0036)
        if where:
            look = unit(np.array((-.45, .05, s * .9)))
            along = np.cross((0, 1, 0), look)
            d = n[t].mean(1)
            keep = (d @ look > 0) & (np.abs(d @ np.array((0, 1, 0))) < .20) & (np.abs(d @ along) < .60)
            t = t[keep]
        part.add("teeth", v, t, n, c=tint)


def bell(part):
    f = np.linspace(-2.3, 2.3, 26)
    v, t, n, uv = tube(np.stack([.045 + .068 * np.cos(f) * .55 - .012, -.095 - .045 * np.cos(f), .078 * np.sin(f)], 1), np.full(26, .009), 8)
    part.add("leather", v, t, n, uv, np.array((.20, .13, .09)))
    prof = np.array([(0, .004), (.010, .003), (.016, -.004), (.021, -.022), (.028, -.040), (.031, -.043), (.027, -.043), (0, -.030)])
    a = 2 * np.pi * np.arange(25) / 24
    v = np.stack([.022 + prof[:, :1] * np.cos(a), -.150 + np.repeat(prof[:, 1:], 25, 1), prof[:, :1] * np.sin(a)], -1)
    n = unit(np.stack([np.broadcast_to(np.cos(a), v.shape[:2]), np.full(v.shape[:2], .25), np.broadcast_to(np.sin(a), v.shape[:2])], -1))
    v, t, n, uv = strip(v, n, np.stack([v[..., 0], v[..., 1]], -1))
    part.add("bronze", v, t, n, uv, (.9, .85, .8))


def rug(part):
    """The royal caparison: plum velvet with a gold hem, slept in."""
    nx, na = 40, 72
    x, a = np.linspace(-.165, .215, nx), np.linspace(-1, 1, na)
    d = np.stack([np.zeros(na), np.cos(a * 1.72), np.sin(a * 1.72)], 1)
    v = np.zeros((nx, na, 3))
    for i in range(nx):
        c = np.array((x[i], .52, 0))
        r = np.full(na, .02)
        for _ in range(40):
            r -= trunk(c + d * r[:, None]) * .9
        p = c + d * (r[:, None] + .026)
        # Below the widest point it hangs instead of clinging.
        over = np.abs(a) > .74
        for s in (-1, 1):
            m = over & (np.sign(a) == s)
            if m.any():
                k = (np.abs(a[m]) - .74) / .26
                last = p[np.nonzero(~over & (np.sign(a) == s))[0][-1 if s > 0 else 0]]
                fold = np.sin(x[i] * 62 + s * 1.3) + .5 * np.sin(x[i] * 131 + 2)
                p[m] = np.stack([np.full(m.sum(), x[i]), last[1] - k * (.085 + .012 * np.sin(x[i] * 23 + s)), last[2] + s * (k * .022 + np.sqrt(k) * .014 * fold)], 1)
        v[i] = p
    n = unit(np.cross(np.gradient(v, axis=0), np.gradient(v, axis=1)))
    if n[nx // 2, na // 2, 1] < 0:
        n = -n
    uv = np.stack(np.broadcast_arrays(x[:, None], a[None] * .30), -1)
    V, t, N, U = strip(v, n, uv)
    mud = np.clip((.46 - V[:, 1]) * 9, 0, 1)
    part.add("velvet", V, t, N, U, np.asarray(PLUM) * (1 + .12 * noise(V, 30, 4)[:, None]), mud)
    part.add("velvet", V - N * .006, t[:, ::-1], -N, U, np.asarray(PLUM) * .4, mud)
    for line, r in ((v[:, 0], .0065), (v[:, -1], .0065), (v[0], .0055), (v[-1], .0055)):
        b, t, m, u = tube(line, np.full(len(line), r), 7)
        part.add("gold", b, t, m, u, (.62, .52, .38), .4)


def save(parts, path, name="Goat"):
    g = Glb()
    g.j["nodes"] = [{"name": name, "children": []}]
    at = {}
    for p in parts:
        prims = []
        for mat, bits in p.bits.items():
            if mat not in [m["name"] for m in g.j["materials"]]:
                g.j["materials"].append({"name": mat})
            off = np.cumsum([0] + [len(b[0]) for b in bits])
            cat = [np.concatenate([b[k] for b in bits]) for k in (0, 2, 3, 4)]
            tri = np.concatenate([b[1] + o for b, o in zip(bits, off)])
            prims.append({
                "attributes": {
                    "POSITION": g.add(cat[0].astype("f4"), "VEC3", 34962, bounds=True),
                    "NORMAL": g.add(unit(cat[1]).astype("f4"), "VEC3", 34962),
                    "TEXCOORD_0": g.add(cat[2].astype("f4"), "VEC2", 34962),
                    "COLOR_0": g.add((cat[3] * 255 + .5).astype("u1"), "VEC4", 34962, norm=True)},
                "indices": g.add(tri.astype("u4").reshape(-1), "SCALAR", 34963),
                "material": [m["name"] for m in g.j["materials"]].index(mat)})
        at[p.name] = len(g.j["nodes"])
        g.j["meshes"].append({"name": p.name, "primitives": prims})
        g.j["nodes"].append({"name": p.name, "mesh": len(g.j["meshes"]) - 1, "translation": p.at.tolist()})
        up = g.j["nodes"][at[p.parent] if p.parent else 0]
        up.setdefault("children", []).append(at[p.name])
    g.save(path)
    print("SAVED", path, sum(len(b[1]) for p in parts for x in p.bits.values() for b in x), "triangles")


if __name__ == "__main__":
    save(make(), sys.argv[sys.argv.index("--") + 1])
