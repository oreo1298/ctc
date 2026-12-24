# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Clothes, armour and hair for one body, and the finished file.

Cloth is cut as tubes around the figure and dropped onto it with Blender's
cloth simulation; tight things are the body's own surface, a little further out.
"""
import math

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

import rig
from body import G, Body, fbm, noise, paint, smooth, unwrap

UP = np.array([0, 0, 1.0])


def unit(a):
    a = np.asarray(a, float); return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def grid(rings, close=True):
    """Vertices, triangles and metric uvs of a stack of rings."""
    R = np.asarray(rings, float); m, n = R.shape[:2]; k = n if close else n - 1
    a = np.arange(m * n).reshape(m, n)
    if close:
        R = np.concatenate([R, R[:, :1]], 1); n += 1; a = np.arange(m * n).reshape(m, n)
    t = [[a[i, j], a[i, j + 1], a[i + 1, j + 1], a[i + 1, j]] for i in range(m - 1) for j in range(k)]
    girth = np.linalg.norm(np.diff(R, axis=1), axis=2).sum(1).max(); drop = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(R, axis=0), axis=2).mean(1))])
    uv = np.stack(np.broadcast_arrays(np.linspace(0, girth, n)[None], drop[:, None]), -1)
    return R.reshape(-1, 3), np.array(t), uv.reshape(-1, 2)


def tris(q):
    q = np.asarray(q)
    if q.shape[1] == 3: return q
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]]); return t[(t[:, 0] != t[:, 1]) & (t[:, 1] != t[:, 2]) & (t[:, 0] != t[:, 2])]


def weld(v, tol=1e-5):
    """Index of the first vertex at each place, for smooth seams."""
    _, first, inv = np.unique(np.round(v / tol).astype(np.int64), axis=0, return_index=True, return_inverse=True); return first[inv.ravel()]


def sound(n):
    """Unit normals, even where a surface comes to a point."""
    n = unit(n); n[np.linalg.norm(n, axis=1) < .5] = UP; return n


def finer(t, *data):
    """Split every triangle in four."""
    e = np.sort(np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]), 1); u, inv = np.unique(e, axis=0, return_inverse=True); n = len(data[0]); a, b, c = (inv.ravel() + n).reshape(3, -1); i, j, k = t.T
    return [np.concatenate([np.stack(x, 1) for x in ((i, a, c), (a, j, b), (c, b, k), (a, b, c))])] + [np.concatenate([d, (d[u[:, 0]] + d[u[:, 1]]) / 2]) for d in data]


def cut(t, f, data):
    """Keep the part of a mesh where f > 0, splitting triangles on the line."""
    k = (f[t] > 0).sum(1); keep = [t[k == 3]]; new = {}; A = []; first = len(f)

    def mid(i, j):
        e = (min(i, j), max(i, j))
        if e not in new: new[e] = first + len(new); A.append((*e, f[e[0]] / (f[e[0]] - f[e[1]])))
        return new[e]
    out = []
    for tri in t[(k == 1) | (k == 2)].tolist():
        up = [f[i] > 0 for i in tri]; one = up.index(True) if sum(up) == 1 else up.index(False); a, b, c = tri[one], tri[(one + 1) % 3], tri[(one + 2) % 3]; p, q = mid(a, b), mid(a, c)
        out += [[a, p, q]] if sum(up) == 1 else [[p, b, c], [p, c, q]]
    if A:
        i, j, x = (np.array(z) for z in zip(*A)); x = x[:, None]; data = [np.concatenate([d, d[i] * (1 - x) + d[j] * x]) for d in data]; keep.append(np.array(out))
    t = np.concatenate(keep); ids, inv = np.unique(t, return_inverse=True)
    return inv.reshape(-1, 3), [d[ids] for d in data]


def normals(v, t):
    n = np.zeros_like(v); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); w = weld(v)
    for k in range(3): np.add.at(n, w[t[:, k]], f)
    return unit(n[w])


class Person:
    # Shirts shaped rather than simulated: no cloth to slide down a raised arm.
    sewn = True

    def __init__(self, base, rest, body: Body, seed=1):
        self.base, self.rest, self.b, self.parts, self.seed = base, rest, body, [], seed
        self.rng = np.random.default_rng(seed); self.J = body.J
        self.tree = BVHTree.FromPolygons(body.co.tolist(), [list(dict.fromkeys(q)) for q in body.Q.tolist()])
        arm = np.maximum(body.armw["l"], body.armw["r"])[body.Q].mean(1); self.armface = arm
        keep = (arm < .35)
        self.tq = [list(dict.fromkeys(q)) for q in body.Q[keep].tolist()]; self.torso = BVHTree.FromPolygons(body.co.tolist(), self.tq); self.tw = body.Q[keep]
        self.hq = body.Q[body.headw[body.Q].mean(1) > .4]; self.skull = BVHTree.FromPolygons(body.co.tolist(), [list(dict.fromkeys(q)) for q in self.hq.tolist()])
        self.hidden = np.zeros(len(body.Q), bool); self.colliders = {}
        # Things that come off again (a hat, a crown) go into a mesh of their own.
        self.now = "Body"

    # ---------------------------------------------------------------- weights ---
    def cling(self, v, tree=None, quads=None):
        """Skin weights of the nearest skin."""
        tree, quads = (tree, quads) if tree else (self.tree, self.b.Q); W, co = self.b.W, self.b.co; out = np.zeros((len(v), W.shape[1]))
        for i, p in enumerate(v):
            loc, _, f, _ = tree.find_nearest(Vector(p)); q = quads[f]; d = 1 / (np.linalg.norm(co[q] - np.array(loc), axis=1) + 1e-4) ** 2
            out[i] = (W[q] * d[:, None]).sum(0) / d.sum()
        return out

    @staticmethod
    def relax(w, v, t, times):
        """Spread weights over the cloth, so legs do not tear it."""
        k = weld(v); e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); e = k[np.concatenate([e, e[:, ::-1]])]; e = np.unique(e, axis=0)
        deg = np.bincount(e[:, 0], minlength=len(v))[:, None]
        for _ in range(times):
            s = np.zeros_like(w); np.add.at(s, e[:, 0], w[e[:, 1]]); w = np.where(deg > 0, w * .4 + .6 * s / np.maximum(deg, 1), w)[k]
        return w

    def add(self, mat, v, t, uv, w, tint=(1, 1, 1), dirt=0.0, shapes=None, n=None, group="Body"):
        t = tris(t); v = np.asarray(v, float); tint = np.broadcast_to(np.asarray(tint, float), (len(v), 3)); dirt = np.broadcast_to(np.asarray(dirt, float), (len(v),))
        if isinstance(w, str): b = w; w = np.zeros((len(v), len(rig.NAMES) + 2)); w[:, (rig.NAMES + ["eye_l", "eye_r"]).index(b)] = 1
        group = self.now if group == "Body" else group
        if w.shape[1] == len(rig.NAMES): w = np.pad(w, ((0, 0), (0, 2)))
        self.parts.append(dict(mat=mat, v=v, t=t, uv=np.asarray(uv, float), w=w, c=np.column_stack([np.clip(tint, 0, 1), np.clip(dirt, 0, 1)]), s=shapes, n=normals(v, t) if n is None else n, group=group))
        return self.parts[-1]

    # ----------------------------------------------------------------- cutting ---
    def round(self, zs, n, off, tree=None, squeeze=.7, floor=.05, centre=None):
        """Rings around the trunk at the given heights."""
        tree = tree or self.torso; out = []
        for z in zs:
            c = np.array([0, .01, z]) if centre is None else np.array(centre(z)); r = np.zeros(n)
            for k in range(n):
                a = 2 * math.pi * k / n; d = np.array([math.sin(a), -math.cos(a), 0]); h = tree.ray_cast(Vector(c + d * .8), Vector(-d), .8)
                r[k] = np.dot(np.array(h[0]) - c, d) if h[0] else 0
            for _ in range(2): r = (np.roll(r, 1) + 2 * r + np.roll(r, -1)) / 4
            # Cloth spans hollows.
            r = np.maximum(r, squeeze * (np.roll(r, 3) + np.roll(r, -3)) / 2); o = off(z) if callable(off) else off
            a = 2 * np.pi * np.arange(n) / n; out.append(c + np.stack([np.sin(a), -np.cos(a), 0 * a], 1) * (np.maximum(r, floor) + o)[:, None])
        return np.array(out)

    def skirt(self, mat, top, hem, off=.02, flare=.08, folds=11, tint=(1, 1, 1), n=84, m=34, stiff=.4, pin=.05, frames=30, group="Body", dirt=.8, mass=.35, below=None, grow=.05):
        zs = np.linspace(top, hem, m); R = self.round(zs, n, off, floor=.04); ref = R[:max(2, m // 5)]
        c0 = np.array([0, .01, 0]); far = np.max([np.linalg.norm((q - c0)[:, :2], axis=1) for q in ref], 0)
        a = 2 * np.pi * np.arange(n) / n; ph = noise(np.stack([a * 1.7, 0 * a, 0 * a + self.seed], 1), 1) * 6
        for i, z in enumerate(zs):
            k = i / (m - 1); r = np.maximum(np.linalg.norm((R[i] - c0)[:, :2], axis=1), far * smooth(0, .25, k)); r = r + flare * k + np.sin(a * folds + ph) * .020 * k ** .7
            R[i] = np.stack([np.sin(a) * r, .01 - np.cos(a) * r, 0 * a + z], 1)
        v, q, uv = grid(R); v = self.drape(v, q, np.clip(1 - (top - v[:, 2]) / pin, 0, 1), frames, stiff, "legs", mass, grow)
        t = tris(q); w = self.relax(self.cling(v, self.torso, self.tw), v, t, 14); q = q if below is None else q[(v[q][:, :, 2] < below).all(1)]
        return self.add(mat, v, q, uv, w, tint, dirt * smooth(hem + .30, hem, v[:, 2]) ** 1.5, group=group)

    def under(self, mat, part, start, show, tint, inside=.013):
        """The hem of something worn beneath `part`: the same folds, longer."""
        v, t = part["v"], part["t"]; z = v[:, 2]; low = np.array([z[np.abs(np.arctan2(v[:, 0], -v[:, 1]) - a) < .2].min() for a in np.arctan2(v[:, 0], -v[:, 1])]); k = smooth(start, low, z)
        t = t[(z[t] < start).all(1)]; ids, inv = np.unique(t, return_inverse=True); q = (v - part["n"] * np.sign((part["n"] * v * [1, 1, 0]).sum(1).mean()) * inside - np.outer(k, (0, 0, show)))[ids]
        return self.add(mat, q, inv.reshape(-1, 3), part["uv"][ids] + np.outer(k[ids], (0, show)), part["w"][ids], tint, .2 * k[ids])

    def cloak(self, mat, tint, hem=.06, gap=48, spread=1.0, frames=40, n=66, m=46, lining=None, open_to=98):
        """Hangs from the shoulders and down the back; the arms are in front of it."""
        s = self.J["upperarm_l"]; top = s[2] + .070; rings = []
        for i, z in enumerate(np.linspace(top, hem, m)):
            k = (top - z) / (top - hem); g = gap + (open_to - gap) * smooth(.02, .22, k); a = np.radians(np.linspace(g, 360 - g, n)); d = np.stack([np.sin(a), -np.cos(a)], 1); h = smooth(0, .09, k)
            rad = (.095 + .125 * h + .13 * k) * spread; wide = 1 + (s[0] / .16 * 1.18 - 1) * h * (1 - .5 * k)
            rings.append(np.stack([d[:, 0] * rad * wide, d[:, 1] * rad * (.84 + .35 * k) + .030 + .02 * h + np.sin(np.arange(n) * .62) * .017 * k, 0 * a + z], 1))
        v, q, uv = grid(rings, False); v = self.drape(v, q, (v[:, 2] > top - .045).astype(float), frames, .15, "legs", .3)
        t = tris(q); z = v[:, 2]; W = np.zeros((len(v), len(rig.NAMES))); at = rig.NAMES.index; J = {b: self.J[b][2] for b in ("spine_03", "spine_02", "spine_01", "pelvis")}
        W[:, at("spine_03")] = smooth(J["spine_02"], J["spine_03"], z); W[:, at("spine_02")] = smooth(J["spine_01"], J["spine_02"], z) - W[:, at("spine_03")]; W[:, at("pelvis")] = 1 - smooth(J["spine_01"], J["spine_02"], z)
        for e, sg in (("l", 1), ("r", -1)):
            # It lifts a little with a raised arm, and swings a little with the legs.
            k = .35 * smooth(.45, 1.0, sg * v[:, 0] / s[0]) * smooth(s[2] - .22, s[2] - .02, z); W *= 1 - k[:, None]; W[:, at(f"clavicle_{e}")] += k * .6; W[:, at(f"upperarm_{e}")] += k * .4
            k = .28 * smooth(.0, .12, sg * v[:, 0]) * smooth(J["pelvis"], .35, z); W *= 1 - k[:, None]; W[:, at(f"thigh_{e}")] += k
        W = self.relax(W, v, t, 8); nn = normals(v, t); out = np.sign((nn * v * [1, 1, 0]).sum(1).mean()) or 1; d = smooth(hem + .35, hem, z) ** 1.5
        a, b = (q, q[:, ::-1]) if out > 0 else (q[:, ::-1], q)
        self.add(mat, v + nn * out * .004, a, uv, W, tint, d); self.add(lining[0] if lining else mat, v - nn * out * .004, b, uv, W, lining[1] if lining else np.array(tint) * .75, d)

    def tight(self, mat, pick, off, tint=(1, 1, 1), folds=0.0, puff=None, calm=3, clip=None, hem=.006, dirt=0.0, group="Body", shapes=False, loose=0.0, tie=None, hull="all", clear=0.0):
        """The body's own surface, further out, cut cleanly where `pick(canonical, weights)` falls below 0."""
        b = self.b; F = np.asarray(pick(b.C, b.W), float); m = (F[b.Q] > 0).any(1); q = b.Q[m]; used, inv = np.unique(q, return_inverse=True); q = inv.reshape(-1, 4)
        v = b.co[used].copy(); n = b.n[used]; c = b.C[used]; F = F[used]; core = used[F > .045]
        w = (fbm(c * (1, 1, 2.2), 17, self.seed) - .5) * 2 * folds; v += n * (off + w + (puff(c) if puff else 0))[:, None]
        t = tris(q); e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); ee = np.unique(np.concatenate([e, e[:, ::-1]]), axis=0); deg = np.bincount(ee[:, 0], minlength=len(v))[:, None]
        key, cnt = np.unique(np.sort(e, 1), axis=0, return_counts=True); hold = np.zeros(len(v), bool); hold[key[cnt == 1]] = True
        for _ in range(calm):
            s = np.zeros_like(v); np.add.at(s, ee[:, 0], v[ee[:, 1]]); v = np.where(hold[:, None], v, v * .5 + .5 * s / np.maximum(deg, 1))
        if clip is not None: v = clip(v, c)
        if clear: v = self.outside(v, clear)
        data = [v, normals(v, t), b.W[used]] + ([d[used] for d in b.shapes.values()] if shapes else [])
        if loose:
            # Too much cloth for the body it is on, which is what a fold is.
            t, F, *data = finer(t, F, *data); arm = data[2][:, [rig.NAMES.index(f"{x}_{e}") for x in ("upperarm", "lowerarm", "hand") for e in "lr"]].sum(1); data[0] = data[0] + data[1] * self.sleeve(data[0], data[1], arm)[:, None]; e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); key, cnt = np.unique(np.sort(e, 1), axis=0, return_counts=True); pin = np.clip(1 - (F - .004) / .010, 0, 1); pin[key[cnt == 1]] = 1
            if tie: pin = np.maximum(pin, np.clip(2 - abs(data[0][:, 2] - tie) / .012, 0, 1))
            # Gravity pulls a sleeve down a raised arm and tears it off the elbow.
            pin = np.maximum.reduce([pin, smooth(.10, .45, arm), smooth(1.14, 1.30, data[0][:, 2] - self.J["upperarm_l"][2] + 1.375)])
            if self.sewn: data[0] = data[0] + data[1] * (self.blouse(data[0], tie, loose) * (1 - smooth(.10, .5, arm)))[:, None]; data[0] = np.where(data[0][:, 2:] > (tie or 0) - .006, self.outside(data[0], off * .7), data[0]); data[1] = normals(data[0], t)
            else: data[0] = self.drape(data[0], t, pin, 18, 3.0, hull, .3, loose); data[0] = self.press(data[0], t, pin, 5); data[1] = normals(data[0], t)
        t, data = cut(t, F, data); v, nn, W = data[:3]
        e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); _, idx, cnt = np.unique(np.sort(e, 1), axis=0, return_index=True, return_counts=True); be = e[idx[cnt == 1]]; border = np.unique(be)
        # Turn the edge in, so that it has a thickness.
        at = np.full(len(v), -1); at[border] = len(v) + np.arange(len(border)); first = len(v); L = len(t)
        t = np.concatenate([t, np.stack([be[:, 1], be[:, 0], at[be[:, 0]]], 1), np.stack([be[:, 1], at[be[:, 0]], at[be[:, 1]]], 1)])
        v = np.concatenate([v, v[border] - nn[border] * hem * 1.6]); nn = np.concatenate([nn, nn[border]]); W = np.concatenate([W, W[border]]); sh = [np.concatenate([d, d[border]]) for d in data[3:]]
        # Cloth laid on from the front or from the side, whichever is squarer.
        f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); f[L:] = nn[t[L:, 0]]; side = (abs(f[:, 0]) > abs(f[:, 1])).astype(int)
        key = (t * 2 + side[:, None]).reshape(-1); ids, inv = np.unique(key, return_inverse=True); vi, s1 = ids // 2, (ids % 2).astype(bool); t = inv.reshape(-1, 3); v = v[vi]
        uv = np.where(s1[:, None], v[:, [1, 2]] + (.37, 0), v[:, [0, 2]]) * (1, -1)
        d = dirt(v) if callable(dirt) else dirt; tt = tint(v) if callable(tint) else tint
        self.add(mat, v, t, uv, W[vi], tt, d, shapes={k: x[vi] for k, x in zip(b.shapes, sh)} if shapes else None, n=nn[vi], group=group)
        inside = np.zeros(len(b.C), bool); inside[core] = True; self.hidden |= inside[b.Q].all(1)
        return self.parts[-1]

    def sleeve(self, v, n, arm):
        """How far a sleeve stands off the arm: slack underneath, gathered at the elbow and the wrist, creased across."""
        out = np.zeros(len(v))
        for e, sg in (("l", 1), ("r", -1)):
            a, b, c = (self.J[f"{x}_{e}"] for x in ("upperarm", "lowerarm", "hand")); m = (arm > .02) & (v[:, 0] * sg > 0); q = v[m]
            u, w = unit(b - a), unit(c - b); s1, s2 = (q - a) @ u, (q - b) @ w; low = s2 > 0; L1, L2 = np.linalg.norm(b - a), np.linalg.norm(c - b); s = np.where(low, L1 + s2, s1); r = q - np.where(low[:, None], b + w * s2[:, None], a + u * s1[:, None])
            bunch = .35 + np.exp(-((s - L1) / .045) ** 2) + .9 * np.exp(-((s - L1 - L2 + .045) / .035) ** 2)
            warp = fbm(q, 14, self.seed + 3) * .055; crease = np.abs(noise(np.column_stack([(s + warp) * 34, r[:, 1] * 9, r[:, 2] * 9 + self.seed]), 1) * 2 - 1); crease = 1 - np.sqrt(np.clip(crease, 0, 1))
            slack = .007 * smooth(.03, .10, s) * smooth(L1 + L2 - .005, L1 + L2 - .06, s) * (.5 + np.clip(-n[m][:, 2], 0, 1))
            out[m] = (slack + .0085 * bunch * crease) * smooth(.05, .5, arm[m])
        return out

    def blouse(self, v, tie, loose):
        """How far a shirt stands off the trunk: it spills over the belt and is gathered into it."""
        a = np.arctan2(v[:, 0], -(v[:, 1] - .01)); h = v[:, 2] - (tie or .98); warp = fbm(v * (1, 1, .5), 9, self.seed + 7)
        fold = lambda k, w, up: 1 - np.sqrt(np.clip(np.abs(noise(np.column_stack([np.sin(a) * k + warp * w, np.cos(a) * k, h * up + self.seed]), 1) * 2 - 1), 0, 1))
        out = .0060 * (fold(5.0, .5, 3.0) - .3) * smooth(.36, .10, h) + .0040 * (fbm(v * (1, 1, 1.6), 13, self.seed) - .5) * 2
        if not tie: return out + loose * .4 * smooth(.40, .05, h)
        out += loose * smooth(.0, .035, h) * smooth(.30, .04, h) + .0085 * fold(9.0, .4, 1.2) * smooth(.004, .02, h) * smooth(.16, .03, h)
        # What is tucked under the belt stays under the skirt.
        return np.where(h < 0, -.010 * smooth(0, -.02, h), out)

    def overlay(self, part, f, off, tint, mat=None, dirt=None):
        """A second piece of cloth over part of a garment, with an edge as straight as `f` = 0."""
        t, (v, n, uv, w, c) = cut(part["t"], np.asarray(f(part["v"]), float), [part["v"], part["n"], part["uv"], part["w"], part["c"]]); n = unit(n); side = np.sign((n * v * [1, 1, 0]).sum(1).mean()) or 1
        e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); _, idx, cnt = np.unique(np.sort(weld(v)[e], 1), axis=0, return_index=True, return_counts=True); be = e[idx[cnt == 1]]; border = np.unique(be)
        at = np.full(len(v), -1); at[border] = len(v) + np.arange(len(border)); t = np.concatenate([t, np.stack([be[:, 1], be[:, 0], at[be[:, 0]]], 1), np.stack([be[:, 1], at[be[:, 0]], at[be[:, 1]]], 1)])
        out = np.concatenate([v + n * off * side, v[border] - n[border] * .002 * side]); g = lambda x: np.concatenate([x, x[border]])
        return self.add(mat or part["mat"], out, t, g(uv), g(w), tint, g(c[:, 3]) if dirt is None else dirt, n=g(n), group=part["group"])

    def girth(self, R, clear=.004):
        """Pushes rings around the trunk outside everything sewn so far."""
        n = R.shape[1]; lo, hi = R[..., 2].min() - .012, R[..., 2].max() + .012; far = np.zeros(n); arms = [rig.NAMES.index(f"{x}_{e}") for x in ("upperarm", "lowerarm", "hand") for e in "lr"]
        for q in self.parts:
            m = (q["v"][:, 2] > lo) & (q["v"][:, 2] < hi) & (q["w"][:, arms].sum(1) < .3); d = q["v"][m] - (0, .01, 0)
            if len(d): np.maximum.at(far, np.round(np.arctan2(d[:, 0], -d[:, 1]) / math.tau * n).astype(int) % n, np.linalg.norm(d[:, :2], axis=1) + clear)
        far = np.maximum(far, np.maximum(np.roll(far, 1), np.roll(far, -1))); far = (np.roll(far, 1) + 2 * far + np.roll(far, -1)) / 4
        d = R - (0, .01, 0); r = np.linalg.norm(d[..., :2], axis=2); k = np.maximum(1, far[None] / r); return np.concatenate([d[..., :2] * k[..., None] + (0, .01), R[..., 2:]], 2)

    def belt(self, z, off=.03, tall=.042, tint=(1, 1, 1), buckle="bronze", n=72):
        R = self.round(np.array([z + tall / 2 - .002, z + tall / 2, z - tall / 2, z - tall / 2 + .002]), n, 0); c = R.mean(1, keepdims=True); u = unit((R - c) * (1, 1, 0)); R += u * np.array([off - .006, off, off, off - .006])[:, None, None]; R[1:3] = self.girth(R[1:3])
        v, q, uv = grid(R); w = self.relax(self.cling(v, self.torso, self.tw), v, tris(q), 6); self.add("leather", v, q, uv, w, tint)
        if buckle:
            p = R[1:3, 0].mean(0) + (0, -.004, 0); self.box(buckle, p, (.050, .006, tall + .016), "spine_01", hole=True)

    def box(self, mat, at, size, bone, tint=(1, 1, 1), hole=False, turn=None):
        x, y, z = np.array(size) / 2; bars = [(at, (x, y, z))] if not hole else [((at[0] + sx * (x - .004), at[1], at[2]), (.004, y, z)) for sx in (-1, 1)] + [((at[0], at[1], at[2] + sz * (z - .004)), (x, y, .004)) for sz in (-1, 1)]
        for c, h in bars:
            v = np.array([[sx, sy, sz] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]) * h; q = np.array([[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]])
            vv = v[q].reshape(-1, 3); vv = vv @ turn.T if turn is not None else vv; n = unit(np.repeat(np.cross(vv[1::4] - vv[0::4], vv[2::4] - vv[0::4]), 4, 0)); self.add(mat, vv + c, np.arange(24).reshape(-1, 4), vv[:, [0, 2]], bone, tint, n=n)

    def lathe(self, mat, prof, at, bone, tint=(1, 1, 1), n=40, sx=1.0, sy=1.0, turn=None, w=None, shapes=None, group="Body"):
        a = 2 * np.pi * np.arange(n) / n; R = np.array([np.stack([np.sin(a) * r * sx, -np.cos(a) * r * sy, 0 * a + z], 1) for r, z in prof])
        if turn is not None: R = R @ turn.T
        v, q, uv = grid(R + np.asarray(at, float)); flip = prof[0][1] < prof[-1][1]; q = q if not flip else q[:, ::-1]
        return self.add(mat, v, q, uv, bone if w is None else self.relax(self.cling(v, *w), v, tris(q), 4), tint, shapes=shapes, group=group)

    def tube(self, mat, path, r, bone, tint=(1, 1, 1), n=10, squash=1.0):
        P = np.asarray(path, float); r = np.broadcast_to(np.asarray(r, float), (len(P),)); T = unit(np.gradient(P, axis=0)); ref = np.array([0, 0, 1.0]) if abs(T[0, 2]) < .8 else np.array([1.0, 0, 0]); R = []
        for p, t, k in zip(P, T, r):
            x = unit(np.cross(ref, t)); y = np.cross(t, x); a = 2 * np.pi * np.arange(n) / n; R.append(p + (np.outer(np.cos(a), x) + np.outer(np.sin(a), y) * squash) * max(k, 1e-4))
        v, q, uv = grid(R); return self.add(mat, v, q, uv, bone, tint)

    # -------------------------------------------------------------- simulation ---
    def _hull(self, kind):
        if kind in self.colliders: return self.colliders[kind]
        b = self.b; q = b.Q if kind != "legs" else b.Q[self.armface < .35]; me = bpy.data.meshes.new(kind); me.from_pydata(b.co.tolist(), [], [list(dict.fromkeys(x)) for x in q.tolist()]); me.update()
        o = bpy.data.objects.new(kind, me); bpy.context.scene.collection.objects.link(o); d = o.modifiers.new("d", "DECIMATE"); d.ratio = .25
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me
        o.modifiers.new("c", "COLLISION"); o.collision.thickness_outer = {"legs": .012, "skin": .012, "veil": .010}.get(kind, .032); self.colliders[kind] = o
        return o

    def press(self, v, t, pin, times, off=.007):
        """Iron out the crumpling and keep the folds; never into the skin."""
        e = np.concatenate([t[:, [0, 1]], t[:, [1, 2]], t[:, [2, 0]]]); e = np.unique(np.concatenate([e, e[:, ::-1]]), axis=0); deg = np.bincount(e[:, 0], minlength=len(v))[:, None]
        for _ in range(times):
            s = np.zeros_like(v); np.add.at(s, e[:, 0], v[e[:, 1]]); v = v + (s / np.maximum(deg, 1) - v) * .55 * (1 - pin[:, None])
        return self.outside(v, off)

    def outside(self, v, off):
        """Nothing nearer to the skin than `off`."""
        v = v.copy(); off = np.broadcast_to(off, len(v))
        for i, p in enumerate(v):
            loc, nor, _, _ = self.tree.find_nearest(Vector(p)); h = np.dot(p - np.array(loc), nor)
            if h < off[i]: v[i] = p + np.array(nor) * (off[i] - h)
        return v

    def veil(self, mat, tint, hem=1.27, front=62, off=.012, frames=34, n=72, m=44, flare=.05, tail=0.0, over=None):
        """A cloth laid over the head that falls to the shoulders; the face is `front` degrees either way."""
        b = self.b; head = b.co[(b.headw > .5) & (b.C[:, 2] > 1.60)]; top = head[:, 2].max(); cy = (head[:, 1].max() + head[:, 1].min()) / 2; w = (head[:, 0].max() + off, (head[:, 1].max() - head[:, 1].min()) / 2 + off); rings = []
        for i, k in enumerate(np.linspace(0, 1, m)):
            # All the way round over the crown, then open at the face, then straight down.
            g = 1 + (front - 1) * smooth(.16, .32, k); a = np.radians(np.linspace(g, 360 - g, n)); d = np.stack([np.sin(a), -np.cos(a)], 1); f = max(0, (k - .30) / .70)
            if k < .30: q = math.pi / 2 * k / .30; z = top - .100 + (.100 + off) * math.cos(q); rx, ry = w[0] * math.sin(q) ** .8 + .002, w[1] * math.sin(q) ** .8 + .002
            else: z = top - .100 - (top - .100 - hem) * f; rx, ry = w[0] + flare * f, w[1] + flare * .8 * f
            low = np.zeros(n) if k < .30 else tail * f * np.maximum(0, -np.cos(a))
            rings.append(np.stack([d[:, 0] * rx * (1 + .03 * np.sin(np.arange(n) * .8) * k), d[:, 1] * ry + cy + .012 * f, 0 * a + z - low], 1))
        v, q, uv = grid(rings, False); v = self.outside(v, off * .7); v = self.drape(v, q, (v[:, 2] > top - .075).astype(float), frames, .3, "veil", .3); t = tris(q); v = self.outside(v, .006 if over is None else np.interp(v[:, 2], (1.40, 1.46), over[::-1]))
        # It moves with the head at the top and lies on the shoulders below.
        W = self.cling(v); at = rig.NAMES.index; k = smooth(1.40, 1.52, v[:, 2])[:, None]; H = np.zeros_like(W); H[:, at("head")] = 1; back = np.zeros_like(W); back[:, at("spine_03")] = 1; arm = sum(W[:, i] for i, x in enumerate(rig.NAMES) if x.split("_")[0] in ("upperarm", "lowerarm", "hand"))[:, None]
        W = W * (1 - np.clip(arm, 0, 1)) + back * np.clip(arm, 0, 1); W = W / W.sum(1, keepdims=True); W = self.relax(W * (1 - k) + H * k, v, t, 6); nn = normals(v, t); out = np.sign((nn * (v - v.mean(0)) * [1, 1, 0]).sum(1).mean()) or 1
        a, c = (q, q[:, ::-1]) if out > 0 else (q[:, ::-1], q); tint = np.array(tint)
        self.add(mat, v + nn * out * .002, a, uv, W, tint); return self.add(mat, v - nn * out * .002, c, uv, W, tint * .72)

    def drape(self, v, q, pin, frames, stiff, on, mass, grow=0.0):
        S = bpy.context.scene; hull = self._hull(on)
        for k, o in self.colliders.items(): o.collision.use = o is hull
        first = weld(v); used, inv = np.unique(first, return_inverse=True); me = bpy.data.meshes.new("cloth"); me.from_pydata(v[used].tolist(), [], inv[q].tolist()); me.update()
        o = bpy.data.objects.new("cloth", me); S.collection.objects.link(o); g = o.vertex_groups.new(name="pin")
        for i, k in enumerate(used):
            if pin[k] > 0: g.add([i], float(pin[k]), "REPLACE")
        m = o.modifiers.new("cloth", "CLOTH"); s = m.settings; s.quality = 5; s.mass = mass; s.vertex_group_mass = "pin"; s.pin_stiffness = 1; s.tension_stiffness = s.compression_stiffness = 18; s.shear_stiffness = 6; s.bending_stiffness = stiff; s.air_damping = 3; s.shrink_min = -grow
        m.collision_settings.distance_min = .005; m.collision_settings.use_self_collision = False; m.point_cache.frame_end = frames
        for f in range(1, frames + 1): S.frame_set(f)
        e = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data; x = np.zeros(len(e.vertices) * 3); e.vertices.foreach_get("co", x); x = x.reshape(-1, 3)[inv]
        bpy.data.objects.remove(o); S.frame_set(1)
        return x

    # -------------------------------------------------------------------- hair ---
    def roots(self, where, count, quads=None):
        b = self.b; Q = b.Q; c = b.C[Q].mean(1); m = np.nonzero((c[:, 2] > 1.36) & (b.headw[Q].mean(1) > .2))[0]; k = where(c[m]); area = np.linalg.norm(np.cross(b.co[Q[m, 2]] - b.co[Q[m, 0]], b.co[Q[m, 3]] - b.co[Q[m, 1]]), axis=1); p = np.clip(k, 0, 1) * area
        f = self.rng.choice(m, count, p=p / p.sum()); w = self.rng.dirichlet((1, 1, 1, 1), count); v = Q[f]
        return (b.co[v] * w[..., None]).sum(1), unit((b.n[v] * w[..., None]).sum(1)), (b.C[v] * w[..., None]).sum(1), v[np.arange(count), w.argmax(1)]

    def hair(self, where, count, length, width, comb, fall=.5, curl=.1, segs=5, tint=(.3, .2, .14), lift=.003, puff=0.0, vary=.25, away=.10, mat="hair", group="Face"):
        """Cards of strands. `comb(canonical root)` gives the lie of the hair."""
        P, N, C, near = self.roots(where, count); rg = self.rng; L = (length(C) if callable(length) else np.full(count, length)) * rg.uniform(.72, 1.12, count); D = unit(np.asarray([comb(c) for c in C], float)); D = unit(D - N * (D * N).sum(1, keepdims=True)); d = unit(D + N * away)
        q = P + N * lift * .4; rows = [q]; dirs = [d]; ns = [N]
        for s in range(segs):
            d = unit(d + np.array([0, 0, -1]) * fall / segs * 2 + rg.normal(0, curl, (count, 3)) * (1, 1, .5)); q = q + d * (L / segs)[:, None]; nn = np.empty_like(N)
            for i in range(count):
                loc, nor, _, dist = self.skull.find_nearest(Vector(q[i])); loc, nor = np.array(loc), np.array(nor); h = (q[i] - loc) @ nor
                want = lift * (1 + s * .5) + puff * math.sin(math.pi * min(1, (s + 1) / segs))
                if h < want: q[i] = q[i] + nor * (want - h)
                nn[i] = unit(nor * .6 + unit(q[i] - loc) * .4) if dist > 1e-4 else nor
            rows.append(q.copy()); dirs.append(d); ns.append(nn)
        V, U, NN, T, col = [], [], [], [], []; w0 = width * rg.uniform(.7, 1.25, count); c = rg.integers(0, 4, count); shade = np.array(tint) * rg.uniform(1 - vary, 1 + vary, (count, 1)); m = segs + 1
        for s in range(m):
            side = unit(np.cross(dirs[s], ns[s])); k = (w0 * (1 - .35 * (s / segs) ** 2))[:, None] / 2; f = s / segs
            V += [rows[s] - side * k, rows[s] + side * k]; U += [np.stack([c / 4 + .01, 0 * c + f], 1), np.stack([c / 4 + .24, 0 * c + f], 1)]; NN += [ns[s], ns[s]]; col += [shade * (.62 + .45 * f)] * 2
        V, U, NN, col = (np.stack(a, 1).reshape(count * m * 2, -1) for a in (V, U, NN, col))
        i = np.arange(count)[:, None] * m * 2; t = np.concatenate([np.concatenate([i + 2 * s, i + 2 * s + 1, i + 2 * s + 3, i + 2 * s + 2], 1) for s in range(segs)])
        r = np.repeat(near, m * 2); fade = np.repeat(np.linspace(1, .55, m), 2)[None].repeat(count, 0).reshape(-1, 1); W = np.zeros((len(V), len(rig.NAMES))); W[:, rig.NAMES.index("head")] = 1
        # Long hair rests on the shoulders.
        low = smooth(self.J["head"][2] - .05, self.J["neck_01"][2] - .06, V[:, 2])[:, None]; chest = np.zeros_like(W); chest[:, rig.NAMES.index("spine_03")] = 1; W = W * (1 - low * .75) + chest * low * .75
        return self.add(mat, V, t, U, W, col, shapes={k: x * fade for k, x in self.b.follow(r).items()} if group == "Face" else None, n=NN, group=group)

    def fur(self, line, r, count, length, tint, bone_from=None, spots=0.0, width=.010):
        """A roll of fur along a line, as short tufts of card."""
        P = np.asarray(line, float); seg = np.linalg.norm(np.diff(P, axis=0), axis=1); cum = np.concatenate([[0], np.cumsum(seg)]); rg = self.rng
        s = rg.uniform(0, cum[-1], count); i = np.clip(np.searchsorted(cum, s) - 1, 0, len(seg) - 1); f = ((s - cum[i]) / seg[i])[:, None]; c = P[i] * (1 - f) + P[i + 1] * f; T = unit(P[i + 1] - P[i])
        x = unit(np.cross(T, UP + 1e-3)); y = np.cross(T, x); a = rg.uniform(0, 2 * np.pi, count)[:, None]; N = np.cos(a) * x + np.sin(a) * y; q = c + N * r * rg.uniform(.6, 1, (count, 1)); d = unit(N * .7 + T * rg.normal(0, .5, (count, 1)) - UP * .8)
        side = unit(np.cross(d, N + rg.normal(0, .2, (count, 3)))) * width / 2; L = (length * rg.uniform(.6, 1.2, count))[:, None]; k = rg.integers(0, 4, count); dark = (rg.random(count) < spots)[:, None]; col = np.where(dark, .06, np.asarray(tint) * rg.uniform(.75, 1.1, (count, 1)))
        V = np.stack([q - side, q + side, q + d * L + side * .7, q + d * L - side * .7], 1).reshape(-1, 3); U = np.stack([np.stack([k / 4 + .01, 0 * k + .35], 1), np.stack([k / 4 + .24, 0 * k + .35], 1), np.stack([k / 4 + .24, 0 * k + 1.0], 1), np.stack([k / 4 + .01, 0 * k + 1.0], 1)], 1).reshape(-1, 2)
        w = self.cling(c); W = np.repeat(w, 4, 0); self.add("hair", V, np.arange(count * 4).reshape(-1, 4), U, W, np.repeat(col, 4, 0), n=np.repeat(unit(N + UP * .3), 4, 0), dirt=.2)
        a = 2 * np.pi * np.arange(10) / 10; R = [p + (np.outer(np.cos(a), xx) + np.outer(np.sin(a), yy)) * r * .72 for p, xx, yy in zip(P, *(lambda t: (unit(np.cross(t, UP + 1e-3)), np.cross(t, unit(np.cross(t, UP + 1e-3)))))(unit(np.gradient(P, axis=0))))]
        v, qd, uv = grid(R); self.add("wool", v, qd, uv, self.cling(v), np.asarray(tint) * .8)

    # ------------------------------------------------------------- eyes, teeth ---
    def eyes(self, iris=(.30, .40, .42), red=.2):
        cnt = self.base["eye_count"]; loops = self.base["eye_loops"]; st = np.concatenate([[0], np.cumsum(cnt)[:-1]]); t = np.concatenate([[[loops[s], loops[s + i], loops[s + i + 1]] for i in range(1, c - 1)] for s, c in zip(st, cnt)])
        for e in "lr":
            v, c, _ = self.b.eye[e]; p = unit(v - c); a = np.arccos(np.clip(-p[:, 1], -1, 1)) / math.pi; th = np.arctan2(p[:, 2], p[:, 0])
            # The eye picture is a polar map: straight ahead is its middle.
            self.add("eye", v, t, np.stack([.5 + np.cos(th) * a, .5 - np.sin(th) * a], 1), f"eye_{e}", iris, red, n=p, group="Face")

    def teeth(self, tint=(.80, .74, .62), gone=()):
        S = self.b.shapes["jaw"]; C = self.b.C; low = int(np.argmin(np.linalg.norm(C - (0, -.146, 1.486), axis=1)))
        for up in (True, False):
            for i in range(-4, 5):
                if (up, i) in gone: continue
                x = i * .0066 + (0 if up else .002); y = -.1335 + x * x * 26; z = 1.5085 if up else 1.4955; h = .0088 if up else .0078; a = math.atan(2 * x * 26)
                c0 = np.array([x, y, z]); k = int(np.argmin(np.linalg.norm(C - (x, -.146, 1.5126 if up else 1.4911), axis=1))); c0 = c0 + self.b.co[k] - C[k]
                r = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]); g = np.array([[sx * .0031, sy * .0022, sz * h / 2] for sx in (-1, 1) for sy in (-1, 1) for sz in (-1, 1)]); g[:, 0] *= np.where(g[:, 2] * (1 if up else -1) > 0, .8, 1); v = c0 + g @ r.T
                q = np.array([[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]); sh = {} if up else {"jaw": np.repeat(S[[low]], 8, 0)}
                self.add("teeth", v, q, v[:, [0, 2]], "head", np.array(tint) * self.rng.uniform(.8, 1.05), shapes=sh, group="Face")

    # -------------------------------------------------------------------- file ---
    def save(self, path, look, see=None):
        b = self.b; cen, Wf = b.C[b.Q].mean(1), b.W[b.Q].mean(1); show = ~self.hidden if see is None else see(cen, Wf); f = np.nonzero(show)[0]
        uv = unwrap(b, f); rgb, nor = paint(b, f, uv, look)
        from PIL import Image
        Image.fromarray(rgb).save(path[:-4] + "_skin.webp", quality=88, method=5); Image.fromarray(nor).save(path[:-4] + "_skin_n.webp", quality=88, method=5)
        q = b.Q[f]; key = np.concatenate([q.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 1e5)], 1).astype(np.int64); _, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); vi = q.reshape(-1)[first]
        self.add("skin", b.co[vi], inv.reshape(-1, 4), uv.reshape(-1, 2)[first], b.W[vi], shapes={k: d[vi] for k, d in b.shapes.items()}, n=b.n[vi], group="Face")
        local, bind, scale = rig.skeleton(self.rest, self.J); O = rig.Glb(); extra = []; hb = bind["head"]
        for e in "lr":
            m = np.eye(4); m[:3, :3] = hb[:3, :3].T; m[:3, 3] = hb[:3, :3].T @ (rig.up(b.eye[e][1]) - hb[:3, 3]); extra.append((f"eye_{e}", m, "head")); g = np.eye(4); g[:3, 3] = rig.up(b.eye[e][1]); bind[f"eye_{e}"] = g
        at = O.bones(local, extra); names = rig.NAMES + ["eye_l", "eye_r"]
        ibm = np.stack([np.linalg.inv(bind[n]).T for n in names]).astype("f4").reshape(-1, 16)
        O.j["skins"] = [{"joints": [at[n] for n in names], "inverseBindMatrices": O.add(ibm, "MAT4"), "skeleton": at["pelvis"]}]
        keys = list(b.shapes); mats = []
        for grp in dict.fromkeys(p["group"] for p in self.parts):
            prims = []
            for mat in dict.fromkeys(p["mat"] for p in self.parts if p["group"] == grp):
                ps = [p for p in self.parts if p["group"] == grp and p["mat"] == mat]; off = np.cumsum([0] + [len(p["v"]) for p in ps]); cat = lambda k: np.concatenate([p[k] for p in ps]); v = cat("v"); w = cat("w"); i4 = np.argsort(-w, 1)[:, :4]; w4 = np.take_along_axis(w, i4, 1); w4 /= w4.sum(1, keepdims=True); i4 = np.where(w4 > 0, i4, 0)
                t = np.concatenate([p["t"] + o for p, o in zip(ps, off)])
                pr = {"attributes": {"POSITION": O.add(rig.up(v).astype("f4"), "VEC3", 34962, bounds=True), "NORMAL": O.add(rig.up(sound(cat("n"))).astype("f4"), "VEC3", 34962), "TEXCOORD_0": O.add(cat("uv").astype("f4"), "VEC2", 34962), "COLOR_0": O.add((cat("c") * 255 + .5).astype("u1"), "VEC4", 34962, norm=True), "JOINTS_0": O.add(i4.astype("u1"), "VEC4", 34962), "WEIGHTS_0": O.add((w4 * 65535 + .5).astype("u2"), "VEC4", 34962, norm=True)}, "indices": O.add(t.astype("u4").reshape(-1), "SCALAR", 34963), "material": len(mats)}
                if grp == "Face": pr["targets"] = [{"POSITION": O.add(rig.up(np.concatenate([p["s"][k] if p["s"] and k in p["s"] else np.zeros_like(p["v"]) for p in ps])).astype("f4"), "VEC3", 34962, bounds=True)} for k in keys]
                mats.append({"name": mat}); prims.append(pr)
            me = {"name": grp, "primitives": prims}
            if grp == "Face": me |= {"weights": [0.0] * len(keys), "extras": {"targetNames": keys}}
            O.j["meshes"].append(me); O.j["nodes"][0]["children"].append(len(O.j["nodes"])); O.j["nodes"].append({"name": grp, "mesh": len(O.j["meshes"]) - 1, "skin": 0})
        O.j["materials"] = mats; O.j["scenes"][0]["extras"] = {"motion_scale": round(scale, 5), "tall": round(float(b.co[:, 2].max()), 4)}; O.j["nodes"][0]["extras"] = O.j["scenes"][0]["extras"]
        O.save(path); print("SAVED", path, "motion", round(scale, 3), "triangles", {p["mat"]: 0 for p in self.parts} and sum(len(p["t"]) for p in self.parts), "height", round(b.co[:, 2].max(), 3))
