# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Draws the maps on the war table, in ink and thin colour on old vellum.

    python3 tools/ui/map.py game/data/campaign.json game/art/ui [realm …]

What stands where comes from the campaign file, so the road on the map always
goes past the castles. Everything is computed; nothing is copied.
"""
import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.interpolate import CubicSpline
from scipy.ndimage import gaussian_filter, zoom

W, H, UP = 2048, 1280, 2
INK = (52, 34, 22)


class Sheet:
    def __init__(self, seed, vellum, wash):
        self.rng = np.random.default_rng(seed)
        self.vellum, self.wash = vellum, wash
        self.size = (W * UP, H * UP)
        self.ink = Image.new("L", self.size, 0)
        self.pen = ImageDraw.Draw(self.ink)
        self.colour = Image.new("RGBA", self.size, (0, 0, 0, 0))
        self.brush = ImageDraw.Draw(self.colour)
        self.taken = []

    def noise(self, cell, h=H, w=W):
        g = self.rng.normal(size=(h // cell + 4, w // cell + 4))
        n = zoom(g, cell, order=3)[:h, :w]
        return n / (np.abs(n).max() + 1e-6)

    # A pen: never quite straight, never quite the same width.
    def stroke(self, pts, width=2.2, dark=1.0, shake=0.9):
        p = np.asarray(pts, float) * UP
        if len(p) < 2:
            return
        n = max(2, int(np.hypot(*np.diff(p, axis=0).T).sum() / 7))
        t = np.linspace(0, len(p) - 1, n)
        q = np.stack([np.interp(t, np.arange(len(p)), p[:, k]) for k in (0, 1)], 1)
        if n > 6:
            q += np.stack([gaussian_filter(self.rng.normal(0, shake * UP * 2.0, n), 3) for _ in range(2)], 1)
        press = 0.72 + 0.28 * np.abs(np.sin(np.linspace(0.2, 2.9, n))) + self.rng.normal(0, 0.04, n)
        for a, b, k in zip(q[:-1], q[1:], press):
            self.pen.line([*a, *b], fill=int(255 * min(1, dark * k)), width=max(1, round(width * UP * k)))

    def fill(self, pts, rgba):
        self.brush.polygon([(x * UP, y * UP) for x, y in pts], fill=rgba)

    def blank(self, pts):
        """Nothing behind this shows through it."""
        q = [(x * UP, y * UP) for x, y in pts]
        self.pen.polygon(q, fill=0)

    def free(self, x, y, r):
        return all((x - a) ** 2 + (y - b) ** 2 > (r + c) ** 2 for a, b, c in self.taken)

    # ------------------------------------------------------------- symbols ---
    def hill(self, x, y, s):
        r = self.rng
        n, lean = 26, r.uniform(-0.16, 0.16)
        t = np.linspace(0, 1, n)
        up = np.sin(t * math.pi) ** r.uniform(0.75, 1.05) * s * r.uniform(0.62, 0.8)
        up += gaussian_filter(r.normal(0, s * 0.035, n), 1.2) * np.sin(t * math.pi)
        xs = x + (t - 0.5) * s * 1.9 + lean * up
        top = np.stack([xs, y - up], 1)
        self.blank(top)
        self.fill(top, (*self.wash["hill"], 120))
        lit = top[: n // 2]
        self.fill([*lit, (x + lean * s * 0.3, y)], (*self.vellum, 60))
        self.stroke(top, 2.3)
        # Shade on the side away from the light.
        for k in np.linspace(0.54, 0.93, int(7 + s / 9)):
            i = k * (n - 1)
            px, py = np.interp(i, np.arange(n), top[:, 0]), np.interp(i, np.arange(n), top[:, 1])
            drop = (y - py) * r.uniform(0.45, 0.85)
            self.stroke([(px, py + 1), (px + drop * 0.28, py + drop * 0.55), (px + drop * 0.34, py + drop)], 1.3, 0.75, 0.3)

    def tree(self, x, y, s, bare=False):
        r = self.rng
        if bare:
            self.stroke([(x, y), (x + r.uniform(-1, 1), y - s * 0.6)], 1.7, 0.9, 0.3)
            for k in range(5):
                a = -math.pi / 2 + r.uniform(-1.1, 1.1)
                z = y - s * r.uniform(0.35, 0.62)
                self.stroke([(x, z), (x + math.cos(a) * s * 0.42, z + math.sin(a) * s * 0.5)], 1.2, 0.8, 0.3)
            return
        a = np.linspace(0, math.tau, 22)
        rad = s * 0.36 * (1 + gaussian_filter(r.normal(0, 0.32, 22), 0.8, mode="wrap"))
        crown = np.stack([x + np.cos(a) * rad, y - s * 0.62 + np.sin(a) * rad * 1.05], 1)
        crown[-1] = crown[0]
        self.stroke([(x, y), (x, y - s * 0.35)], 2.0, 0.95, 0.2)
        self.blank(crown)
        self.fill(crown, (*self.wash["wood"], 150))
        self.stroke(crown, 1.7, 0.95, 0.4)
        for k in range(4):
            z = y - s * r.uniform(0.45, 0.8)
            self.stroke([(x + s * 0.06, z), (x + s * 0.27, z + s * 0.06)], 1.0, 0.7, 0.2)

    def field(self, x, y, s, turn):
        c, d = math.cos(turn), math.sin(turn)
        at = lambda u, v: (x + (u * c - v * d) * s, y + (u * d + v * c) * s * 0.55)
        edge = [at(-1, -0.6), at(1, -0.7), at(0.95, 0.65), at(-0.9, 0.6)]
        self.fill(edge, (*self.wash["field"], 95))
        self.stroke([*edge, edge[0]], 1.3, 0.7)
        for v in np.linspace(-0.5, 0.5, 8):
            self.stroke([at(-0.88, v), at(0.88, v)], 0.9, 0.5, 0.5)

    def house(self, x, y, s, spire=False):
        w, h = s * 0.5, s * 0.36
        wall = [(x - w, y), (x - w, y - h), (x + w, y - h), (x + w, y)]
        roof = [(x - w * 1.15, y - h), (x - w * 0.7, y - h * 2.1), (x + w * 0.9, y - h * 2.1), (x + w * 1.2, y - h)]
        self.blank([*wall]); self.blank(roof)
        self.fill(roof, (*self.wash["rose"], 120))
        self.stroke([*wall, wall[0]], 1.5, 0.95, 0.15)
        self.stroke([*roof, roof[0]], 1.7, 0.95, 0.15)
        self.pen.rectangle([(x - 2) * UP, (y - h * 0.7) * UP, (x + 3) * UP, y * UP], fill=220)
        if spire:
            t = [(x - w * 1.6, y), (x - w * 1.6, y - h * 2.2), (x - w * 1.2, y - h * 4.6), (x - w * 0.8, y - h * 2.2), (x - w * 0.8, y)]
            self.blank(t)
            self.fill(t, (*self.wash["hill"], 120))
            self.stroke([*t, t[0]], 1.7, 0.95, 0.15)
            self.stroke([(x - w * 1.2, y - h * 4.6), (x - w * 1.2, y - h * 5.3)], 1.4, 0.95, 0)
            self.stroke([(x - w * 1.4, y - h * 5.0), (x - w * 1.0, y - h * 5.0)], 1.4, 0.95, 0)

    def spline(self, pts, n=400):
        p = np.asarray(pts, float) * (W, H)
        t = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
        s = CubicSpline(t, p)
        return s(np.linspace(0, t[-1], n))

    def river(self, pts, wide):
        q = self.spline(pts)
        d = np.gradient(q, axis=0)
        n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        w = wide * np.linspace(0.5, 1.35, len(q)) * (1 + 0.16 * gaussian_filter(self.rng.normal(0, 3, len(q)), 9))
        a, b = q + n * w[:, None], q - n * w[:, None]
        self.blank([*a, *b[::-1]])
        self.fill([*a, *b[::-1]], (*self.wash["water"], 170))
        self.stroke(a, 2.4)
        self.stroke(b, 2.4)
        for k in (-0.45, 0.05, 0.5):
            for i in range(6, len(q) - 26, 34):
                j = i + int(self.rng.integers(0, 14))
                self.stroke(q[j : j + 14] + n[j : j + 14] * (w[j : j + 14] * k)[:, None], 1.0, 0.5, 0.4)
        for x, y in q[::6]:
            self.taken.append((x, y, wide * 1.7))

    def sea(self, shore):
        q = self.spline(shore)
        out = [*q, (W + 40, H + 40), (-40, H + 40)]
        self.blank(out)
        self.fill(out, (*self.wash["water"], 170))
        self.stroke(q, 2.8)
        for k in range(1, 7):
            self.stroke(q + (0, 7.5 * k), 1.1, 0.62 - 0.08 * k, 0.8)
        for x, y in q[::6]:
            self.taken.append((x, y, 26))

    def rose(self, x, y, r):
        for k in range(32):
            a = math.tau * k / 32
            self.stroke([(x + math.cos(a) * r * 0.98, y + math.sin(a) * r * 0.98), (x + math.cos(a) * r * 1.06, y + math.sin(a) * r * 1.06)], 1.2, 0.8, 0)
        for rr in (0.98, 1.06, 0.34):
            a = np.linspace(0, math.tau, 80)
            self.stroke(np.stack([x + np.cos(a) * r * rr, y + np.sin(a) * r * rr], 1), 1.4, 0.85, 0.2)
        for k in range(16):
            a = math.tau * k / 16 - math.pi / 2
            far = r * (1.0 if k % 4 == 0 else 0.76 if k % 2 == 0 else 0.5)
            tip = (x + math.cos(a) * far, y + math.sin(a) * far)
            for sg in (-1, 1):
                b = a + sg * math.pi / 16
                foot = (x + math.cos(b) * r * 0.26, y + math.sin(b) * r * 0.26)
                if sg > 0:
                    self.fill([tip, foot, (x, y)], (*(self.wash["rose"] if k % 4 == 0 else INK), 210))
                self.stroke([tip, foot, (x, y)], 1.3, 0.95, 0.1)
        self.taken.append((x, y, r * 1.3))

    def frame(self):
        for inset, w in ((46, 3.4), (56, 1.2), (78, 1.6)):
            self.stroke([(inset, inset), (W - inset, inset)], w, 0.95, 0.4)
            self.stroke([(W - inset, inset), (W - inset, H - inset)], w, 0.95, 0.4)
            self.stroke([(W - inset, H - inset), (inset, H - inset)], w, 0.95, 0.4)
            self.stroke([(inset, H - inset), (inset, inset)], w, 0.95, 0.4)
        for k, x in enumerate(np.arange(78, W - 78, 48)):
            if k % 2:
                for y in (56, H - 78):
                    self.pen.rectangle([x * UP, y * UP, min(x + 48, W - 78) * UP, (y + 22) * UP], fill=205)
        for k, y in enumerate(np.arange(78, H - 78, 48)):
            if k % 2:
                for x in (56, W - 78):
                    self.pen.rectangle([x * UP, y * UP, (x + 22) * UP, min(y + 48, H - 78) * UP], fill=205)

    # -------------------------------------------------------------- finish ---
    def finish(self, folds=(3, 2)):
        ink = np.asarray(self.ink.resize((W, H), Image.LANCZOS), float) / 255
        col = np.asarray(self.colour.filter(ImageFilter.GaussianBlur(3 * UP)).resize((W, H), Image.LANCZOS), float) / 255
        blot = 0.5 * self.noise(170) + 0.32 * self.noise(52) + 0.2 * self.noise(13)
        fibre = gaussian_filter(self.rng.normal(size=(H, W)), (0.6, 2.6))
        y, x = np.mgrid[0:H, 0:W].astype(float)
        edge = np.minimum.reduce([x, y, W - 1 - x, H - 1 - y]) + 26 * self.noise(40)
        rim = np.exp(-np.clip(edge, 0, None) / 30) * 0.75 + np.exp(-np.clip(edge, 0, None) / 120) * 0.35
        base = np.array(self.vellum, float) / 255
        age = np.clip(0.16 * blot + 0.26 * fibre + rim, -0.25, 1)[..., None]
        rgb = base * (1 - age) + np.array((0.33, 0.21, 0.11)) * age
        # Rubbed along the folds, and dirty beside them.
        for k in range(1, folds[0]):
            d = np.abs(x - W * k / folds[0] + 5 * self.noise(90))
            rgb *= 1 - (0.22 * np.exp(-d / 9) - 0.18 * np.exp(-((d / 2.2) ** 2)))[..., None]
        for k in range(1, folds[1]):
            d = np.abs(y - H * k / folds[1] + 5 * self.noise(90))
            rgb *= 1 - (0.22 * np.exp(-d / 9) - 0.18 * np.exp(-((d / 2.2) ** 2)))[..., None]
        # Rings where a goblet stood.
        for cx, cy, r in ((0.63 * W, 0.12 * H, 74), (0.085 * W, 0.42 * H, 58)):
            d = np.abs(np.hypot(x - cx, y - cy) - r) + 2.5 * self.noise(24)
            rgb *= 1 - (0.34 * np.exp(-((d / 4.5) ** 2)) * (0.65 + 0.35 * self.noise(70)))[..., None]
        a = (col[..., 3] * (0.62 + 0.3 * self.noise(30)))[..., None]
        rgb = rgb * (1 - a) + rgb * (col[..., :3] ** 0.8) * 1.35 * a
        k = np.clip(ink * (0.86 + 0.24 * self.noise(6) + 0.10 * self.noise(60)), 0, 1)[..., None]
        rgb = rgb * (1 - k) + (np.array(INK) / 255) * k
        return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))


def draw(realm):
    m = realm["map"]
    s = Sheet(m["seed"], tuple(m["vellum"]), {k: tuple(v) for k, v in m["wash"].items()})
    sites = [(c["at"][0] * W, c["at"][1] * H) for c in realm["castles"]]
    for x, y in sites:
        s.taken.append((x, y, 92))
    if "sea" in m:
        s.sea(m["sea"])
    for r in m.get("rivers", []):
        s.river(r["path"], r["wide"])
    s.rose(m["rose"][0] * W, m["rose"][1] * H, 92)
    # The road, before the hills so that hills stand in front of it.
    road = s.spline(m["road"])
    d = np.gradient(road, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.hypot(*d.T)[:, None]
    s.fill([*(road + n * 6), *(road - n * 6)[::-1]], (*s.wash["road"], 150))
    for sg in (-1, 1):
        i = 0
        while i < len(road) - 8:
            k = int(s.rng.integers(9, 26))
            s.stroke(road[i : i + k] + n[i : i + k] * 6 * sg, 1.7, 0.85, 0.25)
            i += k + 1
    for x, y in road[::4]:
        s.taken.append((x, y, 15))
    things = []
    rng = s.rng
    lump = zoom(rng.normal(size=(9, 14)), 30, order=3)
    for kind, count, size, gap in (("hill", m["hills"], (46, 104), 0.58), ("field", m["fields"], (44, 66), 1.0), ("tree", m["trees"], (24, 40), 0.30)):
        for _ in range(count * 40):
            if count <= 0:
                break
            x, y = rng.uniform(100, W - 100), rng.uniform(130, H - 105)
            here = lump[int(y / H * 260) % lump.shape[0], int(x / W * 400) % lump.shape[1]]
            if kind == "hill" and here < 0.05 or kind == "tree" and here > -0.15:
                continue
            z = rng.uniform(*size)
            if not s.free(x, y - z * 0.3, z * gap):
                continue
            s.taken.append((x, y - z * 0.3, z * (0.44 if kind == "hill" else 0.95 if kind == "field" else 0.16)))
            things.append((y, kind, x, z))
            count -= 1
    for _ in range(m["villages"] * 60):
        x, y = rng.uniform(160, W - 160), rng.uniform(170, H - 150)
        if m["villages"] <= sum(t[1] == "village" for t in things):
            break
        if s.free(x, y, 46):
            s.taken.append((x, y, 48))
            things.append((y, "village", x, 0))
            for k in range(int(rng.integers(3, 6))):
                a = math.tau * k / 5
                things.append((y + math.sin(a) * 20, "church" if k == 0 else "house", x + math.cos(a) * 34, rng.uniform(20, 26)))
    for y, kind, x, z in sorted(things):
        if kind == "hill":
            s.hill(x, y, z)
        elif kind in ("house", "church"):
            s.house(x, y, z, kind == "church")
        elif kind == "village":
            pass
        elif kind == "tree":
            s.tree(x, y, z, rng.random() < m.get("bare", 0.3))
        else:
            s.field(x, y, z, rng.uniform(-0.4, 0.4))
    s.frame()
    return s.finish()


def main(data: Path, out: Path, only) -> None:
    for realm in json.loads(data.read_text())["realms"]:
        if only and realm["id"] not in only:
            continue
        path = out / f"map_{realm['id']}.webp"
        draw(realm).save(path, quality=88)
        print(path)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3:])
