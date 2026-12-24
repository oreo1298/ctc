# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""One person's body: shape, face, expressions, and painted skin.

All masks are written in the canonical man's coordinates (metres, -y is the
front, x > 0 his left), so they fit every body with the same topology.
"""
import os

import cv2
import numpy as np

import rig

G = lambda d, s: np.exp(-(d / s) ** 2)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------- noise ---
def _hash(i, seed):
    h = (i[..., 0] * 73856093) ^ (i[..., 1] * 19349663) ^ (i[..., 2] * 83492791) ^ (seed * 2654435761 & 0x7FFFFFFF)
    h = (h ^ (h >> 13)) * 1274126177 & 0x7FFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0


def noise(p, freq, seed=0):
    """Value noise, 0 to 1."""
    p = np.asarray(p, float) * freq + 1000.0
    i = np.floor(p).astype(np.int64); f = p - i; f = f * f * (3 - 2 * f)
    out = 0.0
    for c in range(8):
        d = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
        out = out + _hash(i + d, seed) * np.prod(np.where(d, f, 1 - f), -1)
    return out


def fbm(p, freq, seed=0, octaves=3):
    return sum(noise(p, freq * 2 ** o, seed + o) * 0.5 ** o for o in range(octaves)) / sum(0.5 ** o for o in range(octaves))


# -------------------------------------------------------------------- body ---
class Body:
    def __init__(self, base, woman=0.0, **shape):
        s = dict(fat=0, belly=0, wide=0, bust=1, neck=0, limbs=0, head=0, nose_long=0, nose_wide=0, hook=0, bulb=0, brow=0, hollow=0, cheeks=0, jaw=0, chin=0, double=0, lips=0, ears=0, sag=0, lids=12, eyes=0)
        assert not set(shape) - set(s), set(shape) - set(s)
        s |= shape; self.s = s; self.base = base
        self.C = C = base["male"].astype(float); self.Q = base["quad"]; self.fs = base["fs"]; self.W = base["weights"].astype(float)
        W = self.W; n = {b: i for i, b in enumerate(rig.NAMES)}
        self.trunk = sum(W[:, n[b]] for b in ("pelvis", "spine_01", "spine_02", "spine_03"))
        self.armw = {e: sum(W[:, i] for b, i in n.items() if b.endswith("_" + e) and b.split("_")[0] in ("upperarm", "lowerarm", "hand", *rig.FINGERS)) for e in "lr"}
        self.headw = W[:, n["head"]]
        co = C + (base["female"].astype(float) - C) * woman
        self.J = rig.joints(base, co)
        self.eye = {}
        for e, k in (("l", "L"), ("r", "R")):
            v = base[f"male_eye_{k}"] * (1 - woman) + base[f"female_eye_{k}"] * woman
            c = v.mean(0) + (0, .0008, 0)
            self.eye[e] = [v, c, C]
        self.co = self._face(self._bulk(co))
        self.normals()
        self.shapes = self._shapes()

    def normals(self):
        a = self.co[self.Q]; f = np.cross(a[:, 2] - a[:, 0], a[:, 3] - a[:, 1]); t = self.Q[:, 2] == self.Q[:, 3]
        f[t] = np.cross(a[t, 1] - a[t, 0], a[t, 2] - a[t, 0])
        n = np.zeros_like(self.co)
        for k in range(4): np.add.at(n, self.Q[:, k], f)
        self.n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    def _bulk(self, co):
        s, C, W = self.s, self.C, self.W; n = {b: i for i, b in enumerate(rig.NAMES)}
        x, y, z = C.T
        ax = np.array([0, .01, 0]); r = co - ax; r[:, 2] = 0
        ring = G(z - 1.03, .17)
        co = co + r * (self.trunk * (s["fat"] * (.10 + .34 * ring) + s["wide"] * .05 * G(z - 1.28, .14)))[:, None]
        front = smooth(.02, -.10, y) * self.trunk
        co = co + np.outer(front * G(z - 1.045, .115) * G(x, .17) * s["belly"], (0, -.15, -.012))
        co[:, 0] *= 1 + self.trunk * s["belly"] * .28 * G(z - 1.04, .12)
        # Breadth and arms: out from the bone.
        for e, sg in (("l", 1), ("r", -1)):
            m = self.armw[e] + W[:, n["clavicle_" + e]] * .5
            co[:, 0] += sg * m * s["wide"] * .022 + sg * self.armw[e] * (s["fat"] * .03 + s["belly"] * .012)
            for a, b in ((f"upperarm_{e}", f"lowerarm_{e}"), (f"lowerarm_{e}", f"hand_{e}"), (f"thigh_{e}", f"calf_{e}"), (f"calf_{e}", f"foot_{e}")):
                p, d = self.J[a], self.J[b] - self.J[a]; t = np.clip(((co - p) @ d) / (d @ d), 0, 1); q = p + t[:, None] * d
                co = co + (co - q) * (W[:, n[a]] * (s["limbs"] * .12 + s["fat"] * .20))[:, None]
        nk = W[:, n["neck_01"]] * smooth(1.47, 1.42, z)
        co = co + r * (nk * (s["neck"] * .16 + s["fat"] * .20))[:, None]
        return co

    def _face(self, co):
        s, C, H = self.s, self.C, self.headw
        x, y, z = C.T; ax = np.abs(x); sg = np.sign(x); f = smooth(-.05, -.10, y) * H
        d = np.zeros_like(co)
        add = lambda w, v: d.__iadd__(np.outer(w, v))
        tip = G(ax, .017) * G(z - 1.541, .017) * smooth(-.128, -.152, y) * H
        bridge = G(ax, .013) * G(z - 1.562, .016) * smooth(-.125, -.142, y) * H
        wing = G(ax - .016, .010) * G(z - 1.536, .012) * smooth(-.12, -.14, y) * H
        add(tip * s["nose_long"], (0, -.014, -.005)); add(tip * s["hook"], (0, -.003, -.010)); add(bridge * s["hook"], (0, -.008, .001))
        d[:, 0] += x * (tip + wing) * (s["nose_wide"] * .30 + s["bulb"] * .45); add(tip * s["bulb"], (0, -.007, .001))
        add(G(ax - .024, .026) * G(z - 1.603, .011) * f * s["brow"], (0, -.008, -.002))
        hollow = G(ax - .050, .020) * G(z - 1.505, .026) * smooth(-.02, -.08, y) * H
        d[:, 0] -= sg * hollow * (s["hollow"] * .009 - s["cheeks"] * .010); d[:, 1] += hollow * (s["hollow"] * .007 - s["cheeks"] * .009)
        bone = G(ax - .054, .018) * G(z - 1.549, .014) * smooth(-.03, -.09, y) * H
        d[:, 0] += sg * bone * (s["hollow"] * .003 + s["cheeks"] * .005); d[:, 1] -= bone * s["cheeks"] * .005
        jaw = G(z - 1.475, .030) * smooth(.035, .06, ax) * smooth(.03, -.02, y) * H
        d[:, 0] += sg * jaw * s["jaw"] * .010
        add(G(ax, .028) * G(z - 1.460, .018) * smooth(-.09, -.125, y) * H * s["chin"], (0, -.010, -.006))
        under = G(ax, .055) * G(z - 1.425, .026) * smooth(.0, -.05, y) * G(y + .085, .055)
        add(under * s["double"], (0, -.020, -.020))
        lip = np.isin(np.arange(len(C)), np.unique(self.Q[np.isin(self.fs, (7, 22, 17))])) * G(ax, .024) * G(z - 1.503, .009) * smooth(-.138, -.146, y)
        add(lip * s["lips"], (0, -.004, 0))
        ear = np.isin(np.arange(len(C)), np.unique(self.Q[np.isin(self.fs, (4, 5))]))
        d[:, 0] += sg * ear * smooth(-.06, -.02, y) * s["ears"] * .012; d[:, 2] += ear * (z - 1.555) * s["ears"] * .35
        # Age: jowls, bags, the fold from nose to mouth.
        jowl = G(ax - .043, .014) * G(z - 1.468, .014) * smooth(-.04, -.09, y) * H
        add(jowl * s["sag"], (0, -.004, -.009)); d[:, 0] += sg * jowl * s["sag"] * .004
        fold = self.fold(ax, y, z) * H
        d[:, 1] += fold * s["sag"] * .0035
        add(G(ax - .033, .014) * G(z - 1.553, .006) * f * s["sag"], (0, -.0025, -.002))
        co = co + d
        # Bigger or smaller all over, about the top of the neck.
        p = self.J["head"]; k = 1 + s["head"]
        co = co + (co - p) * (H * s["head"])[:, None]
        for q in ("head", "crown"): self.J[q] = p + (self.J[q] - p) * k
        for e, q in self.eye.items(): q[0], q[1] = p + (q[0] - p) * k, p + (q[1] - p) * k
        # The lids as they rest.
        return co + self._lid(co, s["lids"], s["lids"] * .45)

    @staticmethod
    def fold(ax, y, z):
        """The crease from the wing of the nose to outside the mouth."""
        t = np.clip((1.540 - z) / .050, 0, 1); cx = .021 + .016 * t ** .8
        return G(ax - cx, .0045) * smooth(1.545, 1.535, z) * smooth(1.480, 1.492, z) * smooth(-.09, -.11, y)

    def _lid(self, co, upper, lower):
        """Swing the lids about the eyeball: degrees down, degrees up."""
        d = np.zeros_like(co)
        for e, (_, c, _) in self.eye.items():
            c0 = np.array([.03285 * (1 if e == "l" else -1), -.12138, 1.57369])
            p = self.C - c0; phi = np.degrees(np.arctan2(p[:, 2], -p[:, 1])); r = np.linalg.norm(p, axis=1)
            near = smooth(.024, .0165, r) * smooth(.0155, .010, abs(p[:, 0]))
            for ang, w in ((-upper, near * smooth(120, 48, phi) * (phi > 0)), (lower, near * smooth(-120, -62, phi) * (phi <= 0))):
                a = np.radians(ang) * w; q = co - c; cs, sn = np.cos(a), np.sin(a)
                # Elevation goes from -y towards +z.
                ny = q[:, 1] * cs + q[:, 2] * sn; nz = q[:, 2] * cs - q[:, 1] * sn
                d[:, 1] += np.where(w > 0, ny - q[:, 1], 0); d[:, 2] += np.where(w > 0, nz - q[:, 2], 0)
        return d

    # ------------------------------------------------------------ expressions ---
    def _shapes(self):
        C, co, H = self.C, self.co, self.headw; x, y, z = C.T; ax = abs(x); sg = np.sign(x)
        sel = lambda *f: np.isin(np.arange(len(C)), np.unique(self.Q[np.isin(self.fs, f)]))
        f = smooth(-.03, -.08, y) * H
        lower = sel(22, 8) & ~(sel(17) | sel(7))
        # Below the ear the jaw still belongs partly to the neck.
        w = lower * smooth(.03, -.035, y) * smooth(1.425, 1.45, z + np.clip(-.1 - y, 0, .1) * .2)
        seam = (sel(17) & sel(22)); w = np.maximum(w, seam * .45 * smooth(-.02, -.06, y))
        near = G(ax - .036, .014) * G(z - 1.497, .014) * f * (~lower)
        w = np.maximum(w, near * .35 * (~sel(7)))
        h = self.J["head"] + (0, -.022, .030); a = np.radians(15) * w; q = co - h
        S = {}
        cs, sn = np.cos(a), np.sin(a)
        S["jaw"] = np.stack([np.zeros(len(C)), q[:, 1] * (cs - 1) - q[:, 2] * sn, q[:, 2] * (cs - 1) + q[:, 1] * sn], 1)
        corner = G(ax - .026, .011) * G(z - 1.503, .010) * f
        cheek = G(ax - .046, .018) * G(z - 1.530, .016) * f
        S["smile"] = np.outer(corner, (0, .004, .0095)) + np.outer(cheek, (0, -.0045, .0055)) + self._lid(co, 0, 9); S["smile"][:, 0] += sg * corner * .0065
        S["frown"] = np.outer(corner, (0, .001, -.0095)) + np.outer(G(ax, .02) * G(z - 1.475, .012) * f, (0, -.002, .004)); S["frown"][:, 0] += sg * corner * .002
        brow = smooth(1.584, 1.597, z) * smooth(1.655, 1.612, z) * smooth(.066, .05, ax) * f
        inner, outer = G(ax - .013, .014), G(ax - .048, .017)
        S["brow_up"] = np.outer(brow, (0, 0, .0095)) + self._lid(co, -5, 0)
        S["brow_down"] = np.outer(brow * (.35 + inner), (0, -.0025, -.0085)) + np.outer(brow * outer, (0, 0, .003)); S["brow_down"][:, 0] -= sg * brow * inner * .0045
        S["brow_sad"] = np.outer(brow * inner, (0, 0, .0095)) - np.outer(brow * outer, (0, 0, .0045))
        S["blink"] = self._lid(co, 66 - self.s["lids"], 14)
        S["wide"] = self._lid(co, -14, -7) + np.outer(brow, (0, 0, .003))
        S["squint"] = self._lid(co, 10, 20) + np.outer(cheek, (0, -.001, .003))
        lips = G(ax, .032) * G(z - 1.503, .014) * f
        S["pucker"] = np.outer(lips, (0, -.006, 0)); S["pucker"][:, 0] -= x * lips * .42
        return S

    def follow(self, roots):
        """How things growing from skin vertices move with the face."""
        return {k: v[roots] for k, v in self.shapes.items()}


# --------------------------------------------------------------------- skin ---
def islands(Q, uv):
    """Group faces whose corners share both vertex and uv."""
    key = {}; par = list(range(len(Q)))

    def find(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for i, (q, u) in enumerate(zip(Q.tolist(), np.round(uv, 4).tolist())):
        for v, w in zip(q, u):
            k = (v, w[0], w[1])
            if k in key: par[find(i)] = find(key[k])
            else: key[k] = i
    return np.array([find(i) for i in range(len(Q))])


def raster(size, tri, *attrs):
    """Fill triangles (pixels) with interpolated corner values."""
    h, w = size; on = np.zeros((h, w), bool); out = [np.zeros((h, w, a.shape[-1]), "f4") for a in attrs]
    lo = np.clip(np.floor(tri.min(1) - 1).astype(int), 0, [w - 1, h - 1]); hi = np.clip(np.ceil(tri.max(1) + 1).astype(int), 0, [w - 1, h - 1])
    for i, t in enumerate(tri):
        d = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
        if abs(d) < 1e-9: continue
        X, Y = np.meshgrid(np.arange(lo[i, 0], hi[i, 0] + 1) + .5, np.arange(lo[i, 1], hi[i, 1] + 1) + .5)
        b = ((X - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (Y - t[0, 1])) / d
        c = ((t[1, 0] - t[0, 0]) * (Y - t[0, 1]) - (X - t[0, 0]) * (t[1, 1] - t[0, 1])) / d
        a = 1 - b - c; m = (a > -.02) & (b > -.02) & (c > -.02)
        if not m.any(): continue
        yy, xx = np.nonzero(m); yy += lo[i, 1]; xx += lo[i, 0]; on[yy, xx] = True
        for o, v in zip(out, attrs): o[yy, xx] = a[m][:, None] * v[i, 0] + b[m][:, None] * v[i, 1] + c[m][:, None] * v[i, 2]
    return on, out


WIDE = int(os.environ.get("SKIN", 2048))


def unwrap(body, faces, width=WIDE):
    """Repack the islands the visible skin uses. Head large, the rest small."""
    Q, uv = body.Q[faces], body.base["uv"][faces]; C = body.C
    isl = islands(Q, uv); fresh = np.zeros_like(uv); boxes = []
    for k in np.unique(isl):
        m = isl == k; p, u = C[Q[m]], uv[m]
        area = lambda a: np.linalg.norm(np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0]), axis=-1).sum() if a.shape[-1] == 3 else abs((a[:, 1, 0] - a[:, 0, 0]) * (a[:, 2, 1] - a[:, 0, 1]) - (a[:, 2, 0] - a[:, 0, 0]) * (a[:, 1, 1] - a[:, 0, 1])).sum()
        head = body.headw[Q[m]].mean() > .5; mouth = np.isin(body.fs[faces][m], (7, 8)).mean() > .5
        W = body.W[Q[m]].mean((0, 1)); limb = sum(W[i] for i, b in enumerate(rig.NAMES) if b.split('_')[0] in ('hand', 'foot', 'ball', *rig.FINGERS)) > .5
        k2 = np.sqrt(area(p) / max(area(u), 1e-12)) * (500 if mouth else 5200 if head else 1500 if limb else 500) * width / 2048   # pixels per uv unit
        lo = u.reshape(-1, 2).min(0); boxes.append([m, (u - lo) * k2, (u.reshape(-1, 2).max(0) - lo) * k2, k2])
    for shrink in (1, .92, .85, .78, .7, .62, .55, .48, .42, .36, .3):
        x = y = 4; row = 0; ok = []
        for m, u, wh, k2 in sorted(boxes, key=lambda b: -b[2][1]):
            w, h = wh * shrink + 8
            if x + w > width: x, y, row = 4, y + row, 0
            ok.append((m, u * shrink + (x, y), w)); x += w; row = max(row, h)
        if y + row <= width // 2 and all(w < width for *_, w in ok): break
    else: raise ValueError('the skin does not fit its picture')
    for m, u, _ in ok: fresh[m] = u
    print('SKIN at', shrink)
    return fresh / (width, width // 2)


def paint(body, faces, uv, look, width=WIDE):
    """Colour and normal maps for the visible skin. `look` holds the tones."""
    L = dict(tone=(.74, .55, .45), red=.5, stubble=0, hair=(.3, .2, .14), scalp=None, beard=None, freckles=0, age=0, grime=.25, seed=1, lips=(.58, .32, .29), wet=0)
    assert not set(look) - set(L), set(look) - set(L)
    L |= look; Q = body.Q[faces]; C = body.C; h, w = width // 2, width
    T = np.concatenate([Q[:, [0, 1, 2]], Q[:, [0, 2, 3]]]); U = np.concatenate([uv[:, [0, 1, 2]], uv[:, [0, 2, 3]]]) * (w, h)
    ok = T[:, 1] != T[:, 2]; T, U = T[ok], U[ok]; inside = np.repeat(np.isin(body.fs[faces], (7, 8))[None], 2, 0).reshape(-1)[ok]
    on, (P, inn) = raster((h, w), U, C[T], np.repeat(inside[:, None, None], 3, 1).astype("f4"))
    yy, xx = np.nonzero(on); p = P[yy, xx].astype(float); inn = inn[yy, xx, 0]
    x, y, z = p.T; ax = abs(x); seed = L["seed"]; age = L["age"]
    front = smooth(-.05, -.10, y) * (z > 1.42); head = z > 1.43
    c = np.tile(np.array(L["tone"], float), (len(p), 1))
    mix = lambda c, col, k: c + (np.array(col) - c) * np.clip(k, 0, 1)[:, None]
    big, mid, fine = fbm(p, 22, seed), fbm(p, 90, seed + 5), fbm(p, 420, seed + 9, 2)
    red = np.array(L["tone"]) * (1.0, .66, .62)
    flush = G(ax, .018) * G(z - 1.541, .017) + .8 * G(ax - .047, .019) * G(z - 1.538, .017) + .55 * smooth(1.585, 1.60, z) * G(z - 1.62, .03) * G(ax, .06) * .4
    ear = (abs(y + .035) < .03) & (ax > .066) & (z > 1.52) & (z < 1.60); flush = flush * front + ear * .6
    knuckle = np.zeros(len(p))
    for e in "lr":
        for f in rig.FINGERS:
            for i in (1, 2): knuckle += G(np.linalg.norm(p - rig.joints(body.base, C)[f"{f}_0{i}_{e}"], axis=1), .010)
    c = mix(c, red, (flush + knuckle * .5) * L["red"] * (.6 + .8 * mid))
    c = mix(c, red * .92, smooth(.55, .8, big) * .25 * L["red"])
    c = mix(c, (.62, .52, .36), smooth(.62, .85, noise(p, 38, seed + 21)) * .12)       # sallow patches
    sock = G(ax - .033, .019) * G(z - 1.560, .011) + .6 * G(ax - .020, .007) * G(z - 1.578, .010)
    c = mix(c, np.array(L["tone"]) * (.55, .42, .46), sock * front * (.35 + .35 * age))
    # Lashes, or at least the dark line they make from any distance.
    q = np.stack([ax - .03285, y + .12138, z - 1.57369], 1); r = np.linalg.norm(q, axis=1); phi = np.degrees(np.arctan2(q[:, 2], -q[:, 1])); rim = smooth(.0158, .0130, r) * (q[:, 1] < 0) * (1 - inn)
    c = mix(c, np.array(L["hair"]) * .16 + .02, rim * np.maximum(smooth(16, 24, phi) * smooth(46, 34, phi), .5 * smooth(-32, -38, phi) * smooth(-56, -46, phi)))
    c = mix(c, np.array(L["tone"]) * (.50, .36, .36), rim * smooth(30, 48, phi) * smooth(80, 56, phi) * .55)
    lipsk = np.maximum(G(z - 1.508, .0052) * smooth(.028, .020, ax), G(z - 1.4955, .0062) * smooth(.026, .016, ax)) * smooth(-.137, -.143, y)
    c = mix(c, L["lips"], lipsk * .85); c = mix(c, (.20, .06, .06), G(z - 1.5024 - .10 * (ax - .012) ** 2, .0016) * smooth(.029, .024, ax) * smooth(-.135, -.140, y) * .9)
    c = mix(c, np.array(L["tone"]) * (.45, .30, .28), G(ax - .0085, .004) * G(z - 1.5305, .0035) * smooth(-.14, -.148, y) * .9)     # nostrils
    if L["freckles"]:
        k = smooth(.70, .78, noise(p, 300, seed + 31)) * G(z - 1.545, .03) * front + smooth(.74, .80, noise(p, 230, seed + 33)) * .5
        c = mix(c, np.array(L["tone"]) * (.78, .55, .42), k * L["freckles"])
    spots = smooth(.80, .86, noise(p, 120, seed + 41)); c = mix(c, np.array(L["tone"]) * (.70, .56, .48), spots * age * .5)
    veins = smooth(.06, .0, abs(noise(p, 260, seed + 51) - .5)) * flush; c = mix(c, (.55, .20, .20), veins * age * .55)
    # Hair at the roots.
    strand = .55 + .9 * noise(p * (900, 900, 160), 1, seed + 61)
    zones = {}
    zones["beard"] = smooth(.008, -.008, z - 1.512 - ax * .45 - .25 * np.clip(y + .06, -.03, .06) * 1.6) * smooth(1.405, 1.43, z) * smooth(.012, -.004, y) * (1 - .97 * smooth(.024, .018, ax) * smooth(1.483, 1.488, z) * smooth(1.516, 1.510, z)) * (1 - .8 * G(ax, .010) * G(z - 1.483, .006))
    hairline = 1.632 - 1.05 * np.clip(y + .10, -.03, .05) + .012 * smooth(.02, .05, ax) * -1
    zones["scalp"] = np.maximum(smooth(-.004, .010, z - hairline), smooth(-.012, .008, y + .012)) * smooth(1.46, 1.50, z) * (1 - ear)
    for name, z0 in zones.items():
        col = L[name]
        if col is not None: c = mix(c, np.array(L["hair"] if col is True else col) * 1.0, z0 * (.80 + .2 * strand))
    if L["stubble"]:
        c = mix(c, np.array(L["hair"]) * .55 + .16, zones["beard"] * L["stubble"] * (.25 + .75 * smooth(.45, .62, noise(p, 1300, seed + 71))))
    dirt = smooth(.50, .75, fbm(p, 16, seed + 81)) * .6 + smooth(.55, .7, mid) * .3 + (~head) * .25
    c = mix(c, (.30, .23, .17), dirt * L["grime"])
    c *= (.90 + .20 * fine)[:, None] * (.94 + .12 * mid)[:, None]
    c = np.where(inn[:, None] > .5, np.array([.34, .10, .10]) * (.7 + .5 * mid)[:, None] * smooth(-.075, -.140, y)[:, None], c)
    # Height, in millimetres.
    pore = -np.clip(.5 - noise(p, 1050, seed + 91), 0, 1) * .10 * (.4 + 1.2 * front)
    H = pore + (fine - .5) * .10 + (mid - .5) * .16
    wob = (fbm(p, 40, seed + 95) - .5) * .010
    H -= age * .55 * smooth(.45, .95, np.sin((z + wob + ax * ax * 1.3) * 2 * np.pi / .0095)) * smooth(1.612, 1.622, z) * smooth(1.662, 1.648, z) * smooth(.062, .045, ax) * front
    a, r = np.arctan2(z - 1.572, ax - .046), np.hypot(z - 1.572, ax - .046)
    H -= age * .42 * smooth(.35, .95, np.sin(a * 11 + wob * 60)) * smooth(.004, .009, r) * smooth(.030, .016, r) * (ax > .046) * smooth(-.04, -.07, y)
    H -= (.25 + age) * .7 * body.fold(ax, y, z)
    H -= age * .5 * G(np.hypot((ax - .033) / 1.35, z - 1.572) - .0155, .0016) * smooth(1.566, 1.558, z) * front
    H -= age * .45 * (G(ax - .0055 + wob * .15, .0013)) * smooth(1.590, 1.598, z) * smooth(1.622, 1.610, z) * front
    H -= .10 * smooth(.3, .9, np.sin(ax * 2 * np.pi / .0022 + mid * 4)) * lipsk
    for e in "lr":
        J = rig.joints(body.base, C)
        for f in rig.FINGERS[1:]:
            q = p - J[f"{f}_02_{e}"]; d = np.linalg.norm(q, axis=1)
            H -= .22 * smooth(.2, .9, np.sin(q[:, 2] * 2 * np.pi / .0022)) * G(d, .007)
    img, hm = np.zeros((h, w, 3), "f4"), np.zeros((h, w), "f4"); img[yy, xx] = np.clip(c, 0, 1); hm[yy, xx] = H
    # Bleed over the seams.
    _, lab = cv2.distanceTransformWithLabels((~on).astype("u1"), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    first = np.zeros(lab.max() + 1, int); idx = np.flatnonzero(on.ravel()); first[lab.ravel()[idx]] = idx
    src = first[lab]; img = img.reshape(-1, 3)[src]; hm = hm.ravel()[src]
    dens = np.sqrt(on.sum() / max(1e-9, .5 * np.linalg.norm(np.cross(C[T][:, 1] - C[T][:, 0], C[T][:, 2] - C[T][:, 0]), axis=1).sum())) / 1000   # px per mm, roughly
    gx, gy = cv2.Sobel(hm, cv2.CV_32F, 1, 0, ksize=3) / 8 * dens, cv2.Sobel(hm, cv2.CV_32F, 0, 1, ksize=3) / 8 * dens
    n = np.dstack([-gx, gy, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    return (img * 255 + .5).astype("u1"), ((n * .5 + .5) * 255 + .5).astype("u1")
