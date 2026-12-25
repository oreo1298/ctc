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

    # The dry countries.
    def dune(self, x, y, s):
        """Long on the windward side, short and sharp on the other, and dotted."""
        r = self.rng
        n = 30
        t = np.linspace(0, 1, n)
        crest = r.uniform(0.6, 0.7)
        up = np.where(t < crest, np.sin(np.clip(t / crest, 0, 1) * math.pi / 2) ** 1.7, np.cos(np.clip((t - crest) / (1 - crest), 0, 1) * math.pi / 2).clip(0) ** 0.8) * s * r.uniform(0.34, 0.46)
        xs = x + (t - 0.5) * s * 2.3
        top = np.stack([xs, y - up + 5 * np.sin(t * math.pi) ** 2], 1)
        self.blank(top)
        self.fill(top, (*self.wash["hill"], 110))
        self.stroke(top, 2.1)
        i = int(crest * n)
        # The slip face, and the ridge running down out of the crest.
        ridge = np.stack([np.linspace(xs[i], xs[i] - s * 0.34, 12), np.linspace(top[i, 1], y + 3, 12)], 1)
        ridge[:, 0] += np.sin(np.linspace(0, math.pi * 1.4, 12)) * s * 0.12
        self.stroke(ridge, 1.5, 0.85, 0.3)
        for k in range(int(s * 0.7)):
            u, v = r.random() ** 0.7, r.random()
            px = np.interp(u, np.linspace(0, 1, 12), ridge[:, 0])
            py = np.interp(u, np.linspace(0, 1, 12), ridge[:, 1])
            far = np.interp(py, top[i:, 1], xs[i:])
            q = px + (far - px) * v ** 1.6 * 0.9
            self.pen.ellipse([q * UP - 1.6, py * UP - 1.6, q * UP + 1.6, py * UP + 1.6], fill=int(230 * (1 - 0.5 * v)))
        for k in range(3):
            z = y - s * (0.05 + 0.06 * k)
            self.stroke([(x - s * (0.8 - 0.16 * k), z), (x - s * (0.35 - 0.05 * k), z - s * 0.05)], 0.9, 0.45, 0.6)

    def mesa(self, x, y, s):
        r = self.rng
        w, h = s * r.uniform(0.6, 0.9), s * r.uniform(0.6, 0.85)
        lip = [(x - w * 0.72, y - h * 0.9), (x - w * 0.3, y - h), (x + w * 0.35, y - h * 0.97), (x + w * 0.74, y - h * 0.86)]
        edge = [(x - w, y), (x - w * 0.8, y - h * 0.42), *lip, (x + w * 0.82, y - h * 0.4), (x + w * 1.05, y)]
        self.blank(edge)
        self.fill(edge, (*self.wash["rock"], 130))
        self.stroke(edge, 2.3, 1.0, 0.7)
        self.stroke([(x - w * 0.78, y - h * 0.62), (x - w * 0.1, y - h * 0.7), (x + w * 0.78, y - h * 0.6)], 1.2, 0.6, 0.7)
        self.stroke([(x - w * 0.86, y - h * 0.34), (x + w * 0.1, y - h * 0.42), (x + w * 0.86, y - h * 0.32)], 1.2, 0.6, 0.7)
        for k in np.linspace(0.1, 0.95, 9):
            px = x + w * k * 0.86
            self.stroke([(px, y - h * r.uniform(0.55, 0.8)), (px + w * 0.05, y - h * r.uniform(0.1, 0.3))], 1.3, 0.75, 0.4)

    def palm(self, x, y, s):
        r = self.rng
        lean = r.uniform(-0.3, 0.3) * s
        t = np.linspace(0, 1, 8)
        trunk = np.stack([x + lean * t ** 2, y - s * 0.72 * t], 1)
        self.stroke(trunk, 2.4, 0.95, 0.2)
        cx, cy = trunk[-1]
        for a in np.linspace(-2.9, -0.25, 7) + r.normal(0, 0.1, 7):
            u = np.linspace(0, 1, 9)
            fx = cx + math.cos(a) * s * 0.46 * u
            fy = cy + math.sin(a) * s * 0.3 * u + s * 0.34 * u ** 2.3
            self.fill([(cx, cy), *zip(fx, fy), (fx[-1], fy[-1] + 4), (cx, cy + 5)], (*self.wash["wood"], 170))
            self.stroke(np.stack([fx, fy], 1), 1.6, 0.95, 0.2)
            for k in (4, 6):
                self.stroke([(fx[k], fy[k]), (fx[k] - 1, fy[k] + s * 0.1)], 1.0, 0.8, 0.1)

    def dome(self, x, y, s, spire=False):
        w, h = s * 0.5, s * 0.5
        wall = [(x - w, y), (x - w, y - h), (x + w, y - h), (x + w, y)]
        self.blank(wall)
        self.stroke([*wall, wall[0]], 1.5, 0.95, 0.15)
        self.pen.rectangle([(x - 2) * UP, (y - h * 0.62) * UP, (x + 2) * UP, y * UP], fill=220)
        a = np.linspace(math.pi, math.tau, 14)
        cap = np.stack([x + np.cos(a) * w * 0.86, y - h + np.sin(a) * h * 0.95], 1)
        if spire or self.rng.random() < 0.45:
            self.blank(cap)
            self.fill(cap, (*self.wash["rose"], 130))
            self.stroke(cap, 1.6, 0.95, 0.1)
        if spire:
            q = [(x + w * 1.25, y), (x + w * 1.25, y - h * 2.6), (x + w * 1.6, y - h * 2.6), (x + w * 1.6, y)]
            self.blank(q)
            self.stroke([*q, q[0]], 1.5, 0.95, 0.1)
            a = np.linspace(math.pi, math.tau, 9)
            top = np.stack([x + w * 1.425 + np.cos(a) * w * 0.26, y - h * 2.6 + np.sin(a) * h * 0.7], 1)
            self.blank(top)
            self.fill(top, (*self.wash["rose"], 130))
            self.stroke(top, 1.4, 0.95, 0.1)

    def camel(self, x, y, s, way=1):
        """Side on, unimpressed."""
        p = lambda u, v: (x + u * s * way, y - v * s)
        body = [p(-0.52, 0.52), p(-0.44, 0.72), p(-0.2, 0.78), p(-0.02, 1.02), p(0.16, 0.78), p(0.34, 0.68), p(0.52, 0.66),
                p(0.66, 1.0), p(0.7, 1.08), p(0.92, 1.0), p(0.9, 0.93), p(0.76, 0.93), p(0.6, 0.5), p(0.36, 0.46), p(-0.4, 0.44)]
        for u, d in ((-0.42, -0.06), (-0.34, 0.06), (0.36, -0.05), (0.44, 0.06)):
            self.stroke([p(u, 0.5), p(u + d * 0.4, 0.24), p(u + d, 0.0)], 1.7, 0.95, 0.1)
        self.blank(body)
        self.fill(body, (*self.wash["road"], 190))
        self.stroke([*body, body[0]], 1.5, 0.95, 0.1)
        load = [p(-0.26, 0.5), p(-0.24, 0.84), p(0.2, 0.84), p(0.24, 0.5)]
        self.fill(load, (*self.wash["rose"], 200))
        self.stroke([*load, load[0]], 1.2, 0.9, 0.1)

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

    # The cold ones.
    def peak(self, x, y, s):
        """Snow down to the shoulders and rock below, with the wind from the left."""
        r = self.rng
        h = s * r.uniform(0.95, 1.3)
        w = s * r.uniform(0.72, 0.95)
        top = (x + r.uniform(-0.12, 0.12) * s, y - h)

        def flank(foot, side):
            t = np.linspace(0, 1, 13)
            q = np.stack([top[0] + (foot - top[0]) * t ** 1.12, top[1] + (y - top[1]) * t ** 0.92], 1)
            q[1:-1] += r.normal(0, s * 0.022, (11, 2))
            q[4, 0] += side * s * 0.05
            q[8, 0] += side * s * 0.06
            return q
        left, right = flank(x - w, -1), flank(x + w, 1)
        self.blank([*left[::-1], *right])
        self.fill([*left[::-1], *right], (*self.wash["hill"], 70))
        # The ridge comes down the middle, and one side of it is always in shadow.
        t = np.linspace(0, 1, 9)
        ridge = np.stack([top[0] + (x + w * 0.16 - top[0]) * t + s * 0.055 * np.where(np.arange(9) % 2, 1, -1) * (t > 0) * (t < 1), top[1] + (y - top[1]) * t * 0.93], 1)
        self.fill([*ridge, (x + w * 0.3, y), *right[::-1]], (*self.wash["rock"], 135))
        self.stroke(left, 2.5, 1.0, 0.4)
        self.stroke(right, 2.5, 1.0, 0.4)
        self.stroke(ridge[:7], 1.6, 0.9, 0.3)
        for k in np.linspace(0.16, 0.95, int(6 + s / 7)):
            a = np.array([np.interp(k, t, ridge[:, 0]), np.interp(k, t, ridge[:, 1])])
            b = np.array([np.interp(k, np.linspace(0, 1, 13), right[:, 0]), np.interp(k, np.linspace(0, 1, 13), right[:, 1])])
            self.stroke([a + (b - a) * 0.12, a + (b - a) * r.uniform(0.6, 0.92) + (0, s * 0.10)], 1.3, 0.78, 0.3)
        # Where the snow stops.
        for k, z in enumerate((0.40, 0.52, 0.46)):
            a = np.array([np.interp(z, np.linspace(0, 1, 13), left[:, 0]), np.interp(z, np.linspace(0, 1, 13), left[:, 1])])
            self.stroke([a + (s * 0.16 * k + 3, 0), a + (s * (0.16 * k + 0.07), s * 0.09), a + (s * (0.16 * k + 0.13), -s * 0.02)], 1.2, 0.7, 0.3)

    def fir(self, x, y, s):
        r = self.rng
        self.stroke([(x, y), (x, y - s * 0.2)], 2.0, 0.95, 0.1)
        edge = [(x, y - s)]
        for side in (1, -1):
            part = []
            for k in range(4):
                z = y - s * (0.80 - 0.205 * k)
                reach = s * (0.10 + 0.075 * k) * r.uniform(0.9, 1.15)
                part += [(x + side * reach, z), (x + side * reach * 0.5, z - s * 0.012)]
            edge += part[:-1] if side > 0 else [(x, y - s * 0.17)] + part[:-1][::-1]
        edge.append(edge[0])
        self.blank(edge)
        self.fill(edge, (*self.wash["wood"], 185))
        self.stroke(edge, 1.6, 0.95, 0.15)
        for k in range(3):
            z = y - s * (0.70 - 0.2 * k)
            self.stroke([(x + s * 0.02, z), (x + s * (0.09 + 0.06 * k), z + s * 0.05)], 1.1, 0.75, 0.1)

    def cabin(self, x, y, s, tall=False):
        """All roof. Smoke, if anybody is allowed a fire."""
        h = s * (1.35 if tall else 0.95)
        w = s * 0.62
        self.blank([(x - w, y), (x, y - h), (x + w, y)])
        self.fill([(x, y - h), (x + w, y), (x + w * 0.1, y)], (*self.wash["road"], 150))
        for q in ([(x - w * 1.08, y + 2), (x + w * 0.10, y - h - 5)], [(x + w * 1.08, y + 2), (x - w * 0.10, y - h - 5)], [(x - w * 0.8, y), (x + w * 0.8, y)]):
            self.stroke(q, 2.0, 1.0, 0.15)
        self.stroke([(x - w * 0.18, y), (x - w * 0.18, y - h * 0.3), (x + w * 0.18, y - h * 0.3), (x + w * 0.18, y)], 1.4, 0.95, 0.1)
        if tall:
            for z in (0.42, 0.66):
                self.stroke([(x - w * (1.25 - z), y - h * z), (x + w * (1.25 - z), y - h * z)], 1.8, 0.95, 0.1)
        else:
            t = np.linspace(0, 1, 14)
            self.stroke(np.stack([x + 4 + 9 * t + 5 * np.sin(t * 9), y - h - 4 - 26 * t], 1), 1.0, 0.55, 0.3)

    def deer(self, x, y, s):
        """Reindeer. Seen from the road, disapproving of it."""
        t = np.linspace(0, math.pi, 12)
        back = np.stack([x + np.cos(t[::-1]) * s * 0.42, y - s * 0.62 - np.sin(t) * s * 0.10], 1)
        body = [*back, (x + s * 0.40, y - s * 0.40), (x - s * 0.40, y - s * 0.42)]
        self.blank(body)
        self.fill(body, (*self.wash["road"], 190))
        self.stroke([*body, body[0]], 1.6, 1.0, 0.1)
        for k in (-0.36, -0.24, 0.26, 0.37):
            self.stroke([(x + k * s, y - s * 0.42), (x + (k + 0.03) * s, y)], 1.6, 1.0, 0.1)
        nx, ny = x + s * 0.58, y - s * 0.86
        self.stroke([(x + s * 0.38, y - s * 0.62), (nx, ny), (nx + s * 0.17, ny + s * 0.09), (nx + s * 0.05, ny + s * 0.11)], 1.9, 1.0, 0.1)
        for lean in (-0.04, 0.10):
            q = [(nx, ny), (nx - s * (0.12 - lean), ny - s * 0.22), (nx + s * (0.02 + lean), ny - s * 0.42)]
            self.stroke(q, 1.2, 0.95, 0.1)
            self.stroke([q[1], (q[1][0] - s * 0.10, q[1][1] - s * 0.12)], 1.0, 0.9, 0.1)

    def bear(self, x, y, s):
        """Nobody will say who drew this, or whether from life."""
        a = np.linspace(0, math.tau, 40)
        body = np.stack([x + np.cos(a) * s * 0.62, y - s * 0.52 + np.sin(a) * s * 0.33 - s * 0.05 * np.cos(a * 2)], 1)
        head = np.stack([x + s * 0.68 + np.cos(a) * s * 0.21, y - s * 0.70 + np.sin(a) * s * 0.19], 1)
        for k in (-0.46, -0.26, 0.24, 0.45):
            leg = [(x + (k - 0.09) * s, y - s * 0.36), (x + (k - 0.10) * s, y), (x + (k + 0.10) * s, y), (x + (k + 0.09) * s, y - s * 0.36)]
            self.blank(leg)
            self.fill(leg, (*self.wash["road"], 230))
            self.stroke(leg, 2.2, 1.0, 0.4)
        for part in (body, head):
            self.blank(part)
            self.fill(part, (*self.wash["road"], 230))
            self.stroke(part, 2.4, 1.0, 0.5)
        for k in (0.56, 0.78):
            ear = np.stack([x + s * k + np.cos(a[:22] + math.pi) * s * 0.06, y - s * 0.87 + np.sin(a[:22] + math.pi) * s * 0.07], 1)
            self.stroke(ear, 2.0, 1.0, 0.2)
        self.stroke([(x + s * 0.80, y - s * 0.68), (x + s * 0.95, y - s * 0.62), (x + s * 0.82, y - s * 0.57)], 2.0, 1.0, 0.2)
        self.stroke([(x + s * 0.68, y - s * 0.75), (x + s * 0.71, y - s * 0.75)], 3.0, 1.0, 0.0)
        for k in range(26):
            p = self.rng.uniform(-0.5, 0.45), self.rng.uniform(-0.24, 0.18)
            self.stroke([(x + p[0] * s, y - s * 0.52 + p[1] * s), (x + (p[0] - 0.06) * s, y - s * (0.47 - p[1]))], 1.0, 0.7, 0.2)

    # The wet ones.
    def reeds(self, x, y, s):
        """Every map has a sign for ground that will not hold you. This is it."""
        r = self.rng
        for k in range(3):
            w = s * (0.62 - 0.17 * k) * r.uniform(0.8, 1.15)
            z = y + k * s * 0.13
            self.stroke([(x - w, z), (x + w * r.uniform(0.7, 1), z)], 1.2, 0.72, 0.3)
        for k in range(int(r.integers(5, 9))):
            a = r.uniform(-0.55, 0.55)
            h = s * r.uniform(0.35, 0.72)
            b = x + a * s * 0.45
            tip = (b + a * h * 0.6, y - h)
            self.stroke([(b, y), (b + a * h * 0.2, y - h * 0.55), tip], 1.2, 0.85, 0.15)
            if k % 3 == 0:
                self.stroke([(tip[0], tip[1] + h * 0.22), tip], 3.2, 0.9, 0.1)

    def willow(self, x, y, s):
        """Cut back every winter, and every spring it does this."""
        r = self.rng
        lean = r.uniform(-0.12, 0.12) * s
        trunk = [(x - s * 0.09, y), (x - s * 0.07 + lean, y - s * 0.42), (x - s * 0.13 + lean, y - s * 0.52), (x + s * 0.13 + lean, y - s * 0.52), (x + s * 0.07 + lean, y - s * 0.42), (x + s * 0.09, y)]
        self.blank(trunk)
        self.fill(trunk, (*self.wash["road"], 170))
        self.stroke(trunk, 1.6, 0.95, 0.15)
        for a in np.linspace(-2.85, -0.3, 11) + r.normal(0, 0.07, 11):
            z = s * r.uniform(0.36, 0.52)
            o = (x + lean + math.cos(a) * s * 0.1, y - s * 0.52)
            self.stroke([o, (o[0] + math.cos(a) * z * 0.6, o[1] + math.sin(a) * z * 0.66), (o[0] + math.cos(a) * z, o[1] + math.sin(a) * z * 0.86)], 1.2, 0.85, 0.15)

    def mill(self, x, y, s):
        """It is not grinding anything. It is keeping next door out."""
        r = self.rng
        body = [(x - s * 0.24, y), (x - s * 0.14, y - s * 0.62), (x + s * 0.14, y - s * 0.62), (x + s * 0.24, y)]
        a = np.linspace(math.pi, math.tau, 10)
        cap = np.stack([x + np.cos(a) * s * 0.17, y - s * 0.62 + np.sin(a) * s * 0.17], 1)
        self.blank([*body, *cap])
        self.fill(body, (*self.wash["hill"], 150))
        self.fill(cap, (*self.wash["rose"], 160))
        self.stroke(body, 1.8, 1.0, 0.15)
        self.stroke([*cap, cap[0]], 1.7, 1.0, 0.1)
        self.stroke([(x - s * 0.2, y - s * 0.24), (x + s * 0.2, y - s * 0.24)], 1.3, 0.9, 0.1)
        self.pen.rectangle([(x - 2) * UP, (y - s * 0.14) * UP, (x + 3) * UP, y * UP], fill=220)
        hub = np.array([x, y - s * 0.68])
        turn = r.uniform(0.3, 1.2)
        for k in range(4):
            u = np.array([math.cos(turn + k * math.pi / 2), math.sin(turn + k * math.pi / 2)])
            v = np.array([-u[1], u[0]])
            q = [hub + u * s * 0.12, hub + u * s * 0.56, hub + u * s * 0.56 + v * s * 0.12, hub + u * s * 0.12 + v * s * 0.12]
            self.stroke([hub, q[1]], 1.8, 1.0, 0.1)
            self.stroke(q, 1.1, 0.85, 0.1)
            for t in (0.25, 0.4):
                self.stroke([hub + u * s * t, hub + u * s * t + v * s * 0.12], 0.9, 0.75, 0.1)

    def polder(self, x, y, s, turn):
        """Long wet strips with a ditch between every two, and a cow on one of them."""
        c, d = math.cos(turn), math.sin(turn)
        at = lambda u, v: (x + (u * c - v * d) * s, y + (u * d + v * c) * s * 0.55)
        edge = [at(-1.25, -0.7), at(1.25, -0.75), at(1.2, 0.72), at(-1.2, 0.68)]
        self.fill(edge, (*self.wash["field"], 110))
        self.stroke([*edge, edge[0]], 1.3, 0.75)
        for u in np.linspace(-1.0, 1.0, 7):
            q = [at(u, -0.7), at(u + 0.02, 0.68)]
            self.fill([at(u - 0.03, -0.7), at(u + 0.03, -0.7), at(u + 0.05, 0.68), at(u - 0.01, 0.68)], (*self.wash["water"], 220))
            self.stroke(q, 1.2, 0.8, 0.3)
        i, j = self.rng.uniform(-0.7, 0.7), self.rng.uniform(-0.3, 0.3)
        px, py = at(i, j)
        self.pen.rectangle([(px - 4) * UP, (py - 4) * UP, (px + 4) * UP, py * UP], fill=230)
        for k in (-3, 3):
            self.stroke([(px + k, py), (px + k, py + 4)], 1.0, 0.95, 0)

    def gable(self, x, y, s, spire=False):
        """Narrow, because the tax was on the width."""
        w, h = s * 0.32, s * 0.62
        up = [(x - w, y), (x - w, y - h)]
        for k in range(3):
            up += [(x - w * (1 - 0.3 * k), y - h - s * 0.13 * (k + 1)), (x - w * (0.7 - 0.3 * k), y - h - s * 0.13 * (k + 1))]
        q = up + [(2 * x - a, b) for a, b in up[::-1]]
        self.blank(q)
        self.fill(q, (*self.wash["rose"], 120))
        self.stroke([*q, q[0]], 1.5, 0.95, 0.1)
        for a, b in ((-0.45, 0.72), (0.35, 0.72), (-0.45, 0.42), (0.35, 0.42)):
            self.pen.rectangle([(x + a * w - 1.5) * UP, (y - h * b - 3) * UP, (x + a * w + 1.5) * UP, (y - h * b + 3) * UP], fill=210)
        if spire:
            t = [(x + w * 1.5, y), (x + w * 1.5, y - h * 1.6), (x + w * 2.1, y - h * 3.1), (x + w * 2.7, y - h * 1.6), (x + w * 2.7, y)]
            self.blank(t)
            self.fill(t, (*self.wash["hill"], 130))
            self.stroke([*t, t[0]], 1.6, 0.95, 0.1)
            self.stroke([(x + w * 2.1, y - h * 3.1), (x + w * 2.1, y - h * 3.5)], 1.3, 0.95, 0)

    def barge(self, x, y, s, chief=False):
        """In procession. The one in front has the guest of honour, or thinks so."""
        t = np.linspace(-1, 1, 15)
        top = np.stack([x + t * s, y - s * (0.16 + 0.28 * np.abs(t) ** 3)], 1)
        low = np.stack([x + t[::-1] * s * 0.78, y + s * 0.14 * (1 - t[::-1] ** 4)], 1)
        hull = [*top, *low]
        self.blank(hull)
        self.fill(hull, (*self.wash["rock"], 200))
        self.stroke([*hull, hull[0]], 1.7, 1.0, 0.1)
        if chief:
            box = [(x - s * 0.5, y - s * 0.18), (x - s * 0.42, y - s * 0.44), (x + s * 0.42, y - s * 0.44), (x + s * 0.5, y - s * 0.18)]
            self.blank(box)
            self.fill(box, (*self.wash["rose"], 220))
            self.stroke(box, 1.5, 1.0, 0.1)
            self.stroke([(x - s * 0.16, y - s * 0.44), (x - s * 0.16, y - s * 0.62), (x, y - s * 0.52), (x + s * 0.16, y - s * 0.62), (x + s * 0.16, y - s * 0.44)], 1.5, 1.0, 0.1)
        else:
            for k in (-0.4, 0.0, 0.42):
                self.stroke([(x + k * s, y - s * 0.17), (x + k * s, y - s * 0.40)], 3.0, 1.0, 0.1)
                self.pen.ellipse([(x + k * s - s * 0.08) * UP, (y - s * 0.58) * UP, (x + k * s + s * 0.08) * UP, (y - s * 0.40) * UP], fill=235)
        self.stroke([(x + s * 0.92, y - s * 0.4), (x + s * 0.92, y - s * 0.95)], 1.3, 0.95, 0.1)
        self.pen.ellipse([(x + s * 0.86) * UP, (y - s * 0.98) * UP, (x + s * 0.99) * UP, (y - s * 0.80) * UP], fill=235)
        for k in range(3):
            self.stroke([(x - s * (1.05 - 0.2 * k), y + s * (0.24 + 0.12 * k)), (x + s * (0.9 - 0.25 * k), y + s * (0.24 + 0.12 * k))], 1.0, 0.55, 0.4)

    def turtle(self, x, y, s):
        """The surveyor has written "island?" and gone home early."""
        a = np.linspace(math.pi, math.tau, 30)
        shell = np.stack([x + np.cos(a) * s * 0.8, y + np.sin(a) * s * 0.52], 1)
        head = [(x + s * 0.74, y), (x + s * 0.88, y - s * 0.22), (x + s * 1.06, y - s * 0.34), (x + s * 1.26, y - s * 0.30), (x + s * 1.34, y - s * 0.17), (x + s * 1.16, y - s * 0.10), (x + s * 1.02, y)]
        for q, c in ((head, "field"), ([*shell, shell[0]], "wood")):
            self.blank(q)
            self.fill(q, (*self.wash[c], 190))
            self.stroke(q, 2.3, 1.0, 0.4)
        for k in (-0.44, -0.02, 0.42):
            c = [(x + (k + i) * s * 0.9, y - s * (0.52 * math.sqrt(max(0, 1 - ((k + i) * 0.9 / 0.8) ** 2)) - j)) for i, j in ((-0.16, 0.10), (0.0, 0.06), (0.16, 0.10), (0.13, 0.27), (-0.13, 0.27), (-0.16, 0.10))]
            self.stroke(c, 1.5, 0.85, 0.3)
        self.pen.ellipse([(x + s * 1.14) * UP, (y - s * 0.26) * UP, (x + s * 1.19) * UP, (y - s * 0.21) * UP], fill=250)
        self.stroke([(x + s * 1.33, y - s * 0.17), (x + s * 1.14, y - s * 0.15)], 1.4, 0.95, 0.1)
        self.gable(x - s * 0.16, y - s * 0.49, s * 0.34, True)
        for k in range(3):
            self.stroke([(x - s * (1.0 - 0.1 * k), y + s * (0.05 + 0.08 * k)), (x + s * (1.25 - 0.2 * k), y + s * (0.05 + 0.08 * k))], 1.2, 0.7 - 0.12 * k, 0.6)

    # The ones above the weather.
    def curls(self, x, y, s, n=3, dark=0.9):
        """Cloud, as the monks did it: a row of curls with their backs to you."""
        r = self.rng
        xs = x + (np.arange(n) - (n - 1) / 2) * s * 0.78
        for k in np.argsort(-np.abs(xs - x)):
            c, z = xs[k], s * (0.62 - 0.13 * abs(k - (n - 1) / 2)) * r.uniform(0.9, 1.1)
            a = np.linspace(math.pi * 0.98, math.tau * 1.02, 18)
            top = np.stack([c + np.cos(a) * z, y + np.sin(a) * z * 0.86], 1)
            self.blank(top)
            self.fill(top, (*self.wash["cloud"], 215))
            self.stroke(top, 1.8, dark, 0.35)
            way = 1 if xs[k] <= x else -1
            t = np.linspace(0, 1, 26)
            b = math.pi * (1.15 if way > 0 else 1.85) + way * t * 7.4
            u = z * 0.70 * (1 - t) ** 0.8 + z * 0.05
            self.stroke(np.stack([c + np.cos(b) * u, y - z * 0.10 + np.sin(b) * u * 0.8], 1), 1.2, dark * 0.75, 0.2)

    def spire(self, x, y, s, hut=False):
        """Rock, for somebody who does not care for visitors."""
        r = self.rng
        w, h = s * r.uniform(0.26, 0.36), s * r.uniform(1.0, 1.35)
        t = np.linspace(0, 1, 9)
        edge = lambda sg: np.stack([x + sg * (w * (0.62 + 0.38 * t ** 1.6) + gaussian_filter(r.normal(0, s * 0.035, 9), 0.7)), y - h * (1 - t)], 1)
        a, b = edge(-1), edge(1)
        rim = [(x - w * 0.62, y - h), (x - w * 0.2, y - h - s * 0.05), (x + w * 0.3, y - h - s * 0.03), (x + w * 0.62, y - h)]
        q = [*a[::-1], *rim[1:-1], *b]
        self.blank(q)
        self.fill(q, (*self.wash["rock"], 170))
        shade = [*b, *(np.array(b[::-1]) - (w * 0.55, 0))]
        self.fill(shade, (*self.wash["hill"], 150))
        self.fill([*rim, (x, y - h + s * 0.10)], (*self.wash["wood"], 210))
        self.stroke(q, 2.0, 1.0, 0.35)
        for k in range(int(6 + s / 14)):
            u, v = r.uniform(-0.45, 0.62), r.uniform(0.1, 0.75)
            i = x + u * w
            self.stroke([(i, y - h * (1 - v)), (i + r.uniform(-3, 3), y - h * (1 - v - r.uniform(0.10, 0.24)))], 1.2, 0.8, 0.3)
        if hut:
            z = s * 0.24
            self.gable(x - w * 0.1, y - h - s * 0.02, z * 1.5)
            # A ladder. It was cheaper than a stair, and keeps the uncles off.
            for d in (-3, 3):
                self.stroke([(x - w * 0.42 + d, y - h + 4), (x - w * 0.5 + d, y - h * 0.18)], 1.2, 0.95, 0.1)
            for k in np.linspace(0.05, 0.8, 11):
                i = x - w * (0.42 + 0.08 * k)
                self.stroke([(i - 3, y - h * (1 - k)), (i + 3, y - h * (1 - k))], 1.0, 0.9, 0)
        self.curls(x, y + s * 0.10, s * 0.52, 3)

    def wisp(self, x, y, s, turn):
        for k in range(3):
            w = s * (1.0 - 0.22 * k)
            t = np.linspace(-1, 1, 16)
            q = np.stack([x + t * w + k * s * 0.24, y + k * s * 0.17 + np.sin(t * 3 + x) * s * 0.05], 1)
            self.fill([*(q - (0, s * 0.05)), *(q + (0, s * 0.06))[::-1]], (*self.wash["cloud"], 120))
            self.stroke(q, 1.1, 0.5, 0.4)
        b = np.linspace(0, 5.2, 18)
        u = s * 0.15 * (1 - b / 6.4)
        self.stroke(np.stack([x + s * 1.02 + np.sin(b) * u, y - s * 0.13 + np.cos(b) * u], 1), 1.1, 0.55, 0.2)

    def bird(self, x, y, s):
        z = s * 0.34
        self.stroke([(x - z, y - z * 0.35), (x - z * 0.5, y - z * 0.6), (x, y), (x + z * 0.5, y - z * 0.6), (x + z, y - z * 0.3)], 1.3, 0.9, 0.1)

    def balloon(self, x, y, s):
        """Moored. It is where they keep the relations who are not speaking."""
        cy, z = y - s * 0.95, s * 0.36
        a = np.linspace(0, math.tau, 34)
        egg = np.stack([x + np.cos(a) * z, cy + np.sin(a) * z * np.where(np.sin(a) > 0, 1.25, 1.0)], 1)
        self.blank(egg)
        self.fill(egg, (*self.wash["rose"], 150))
        for k in (-0.55, 0.0, 0.55):
            t = np.linspace(-0.5, 0.5, 12) * math.pi
            rib = np.stack([x + k * z * np.cos(t), cy + np.where(np.sin(t) > 0, 1.25, 1.0) * np.sin(t) * z], 1)
            self.stroke(rib, 1.0, 0.8, 0.1)
        self.stroke(egg, 1.8, 1.0, 0.15)
        b = [(x - z * 0.3, y - s * 0.30), (x + z * 0.3, y - s * 0.30), (x + z * 0.24, y - s * 0.16), (x - z * 0.24, y - s * 0.16)]
        for d in (-1, 1):
            self.stroke([(x + d * z * 0.75, cy + z * 0.78), (x + d * z * 0.28, y - s * 0.30)], 1.0, 0.9, 0.1)
        self.fill(b, (*self.wash["road"], 220))
        self.stroke([*b, b[0]], 1.5, 1.0, 0.1)
        self.stroke([(x, y - s * 0.16), (x + s * 0.05, y - s * 0.02), (x - s * 0.02, y + s * 0.10)], 1.0, 0.85, 0.3)
        self.curls(x, y + s * 0.18, s * 0.34, 2, 0.8)

    def basket(self, x, y, s, chief=False):
        """The ropeway. Second-class passengers are asked to hold on."""
        self.stroke([(x - s * 0.9, y - s * 0.98), (x + s * 0.9, y - s * 1.0)], 1.5, 1.0, 0.15)
        if chief:
            post = [(x + s * 0.55, y + s * 0.5), (x + s * 0.68, y - s * 1.2), (x + s * 0.86, y - s * 1.2), (x + s, y + s * 0.5)]
            self.blank(post)
            self.fill(post, (*self.wash["road"], 200))
            self.stroke([*post, post[0]], 1.6, 1.0, 0.1)
            self.curls(x + s * 0.78, y + s * 0.62, s * 0.6, 2, 0.8)
        q = [(x - s * 0.34, y - s * 0.42), (x + s * 0.34, y - s * 0.42), (x + s * 0.26, y), (x - s * 0.26, y)]
        self.stroke([(x - s * 0.3, y - s * 0.42), (x, y - s * 0.98), (x + s * 0.3, y - s * 0.42)], 1.1, 0.95, 0.1)
        self.pen.ellipse([(x - s * 0.12) * UP, (y - s * 0.74) * UP, (x + s * 0.12) * UP, (y - s * 0.50) * UP], fill=235)
        self.stroke([(x, y - s * 0.5), (x, y - s * 0.36)], 3.4, 1.0, 0.1)
        self.blank(q)
        self.fill(q, (*self.wash["field"], 220))
        self.stroke([*q, q[0]], 1.5, 1.0, 0.1)
        for k in (0.28, 0.14):
            self.stroke([(x - s * 0.29, y - s * k), (x + s * 0.29, y - s * k)], 0.9, 0.7, 0.1)

    def stork(self, x, y, s):
        """Drawn from life, at a run."""
        black = (34, 28, 34, 255)
        wing = lambda sg, k: [(x - s * 0.10, y - s * 0.05), (x - s * (0.30 + 0.1 * k), y - s * 0.62), (x - s * (0.10 + 0.2 * k), y - s * 1.0), (x + s * 0.10 * sg, y - s * 0.94), (x + s * 0.20, y - s * 0.55), (x + s * 0.24, y - s * 0.02)]
        for sg, k in ((-1, 2.9), (1, -0.6)):
            q = np.array(wing(sg, k))
            self.blank(q)
            self.fill(q, (238, 236, 228, 255))
            tip = [q[1], q[2], q[3], q[3] * 0.4 + q[4] * 0.6, q[2] * 0.45 + q[4] * 0.2 + q[1] * 0.35]
            self.fill(tip, black)
            self.stroke([*q], 2.0, 1.0, 0.3)
            for j in np.linspace(0.15, 0.85, 6):
                f = q[1] * (1 - j) + q[3] * j
                self.stroke([f, f * 0.55 + q[4] * 0.45], 1.0, 0.8, 0.2)
        a = np.linspace(0, math.tau, 26)
        body = np.stack([x + np.cos(a) * s * 0.36, y + np.sin(a) * s * 0.15 - np.cos(a) * s * 0.05], 1)
        neck = [(x + s * 0.26, y - s * 0.14), (x + s * 0.50, y - s * 0.22), (x + s * 0.72, y - s * 0.20), (x + s * 0.74, y - s * 0.10), (x + s * 0.52, y - s * 0.09), (x + s * 0.28, y + s * 0.04)]
        for q in (body, neck):
            self.blank(q)
            self.fill(q, (240, 238, 230, 255))
            self.stroke([*q, q[0]], 1.9, 1.0, 0.2)
        bill = [(x + s * 0.72, y - s * 0.19), (x + s * 1.16, y - s * 0.09), (x + s * 0.73, y - s * 0.10)]
        self.blank(bill)
        self.fill(bill, (*self.wash["rose"], 255))
        self.stroke([*bill, bill[0]], 1.5, 1.0, 0.1)
        self.pen.ellipse([(x + s * 0.64) * UP, (y - s * 0.18) * UP, (x + s * 0.675) * UP, (y - s * 0.145) * UP], fill=255)
        for d in (0.0, 0.05):
            self.stroke([(x - s * 0.30, y + s * (0.05 + d)), (x - s * 0.66, y + s * (0.10 + d)), (x - s * 0.98, y + s * (0.07 + 1.6 * d))], 2.2, 0.95, 0.2)
        # Not a baby. It is about nine stone, and it was on its way to somebody else.
        c = (x + s * 1.06, y + s * 0.34)
        cloth = [(x + s * 1.10, y - s * 0.10), (c[0] - s * 0.17, c[1] - s * 0.04), (c[0] - s * 0.13, c[1] + s * 0.14), (c[0] + s * 0.02, c[1] + s * 0.20), (c[0] + s * 0.16, c[1] + s * 0.12), (c[0] + s * 0.18, c[1] - s * 0.05)]
        self.blank(cloth)
        self.fill(cloth, (232, 226, 212, 255))
        self.fill([(c[0] + math.cos(k) * s * 0.12, c[1] + s * 0.05 + math.sin(k) * s * 0.11) for k in np.linspace(0, 6.2, 14)], (*self.wash["hill"], 200))
        self.stroke([*cloth, cloth[0]], 1.7, 1.0, 0.2)
        for k in (-0.06, 0.05):
            self.stroke([(x + s * 1.10, y - s * 0.08), (c[0] + s * k, c[1] + s * 0.02)], 1.0, 0.8, 0.2)

    def windbag(self, x, y, s):
        """Every old map has one of these in the corner. This one is a cousin."""
        a = np.linspace(-0.62, math.pi * 1.52, 40)
        r = s * (0.52 + 0.05 * np.sin(a * 5))
        hair = np.stack([x - s * 0.12 + np.cos(a) * r * 1.02, y - s * 0.06 - np.sin(a) * r], 1)
        face = [(x - s * 0.34, y - s * 0.34), (x + s * 0.02, y - s * 0.46), (x + s * 0.28, y - s * 0.36), (x + s * 0.34, y - s * 0.20), (x + s * 0.60, y - s * 0.10), (x + s * 0.62, y + s * 0.02), (x + s * 0.46, y + s * 0.05), (x + s * 0.36, y + s * 0.07),
                (x + s * 0.50, y + s * 0.13), (x + s * 0.50, y + s * 0.20), (x + s * 0.40, y + s * 0.27), (x + s * 0.22, y + s * 0.42), (x - s * 0.08, y + s * 0.44), (x - s * 0.30, y + s * 0.26)]
        self.blank(hair)
        self.fill(hair, (*self.wash["cloud"], 235))
        self.stroke(hair, 1.9, 0.95, 0.3)
        for k in range(9):
            b = a[4 + 4 * k]
            t = np.linspace(0, 4.6, 14)
            u = s * 0.13 * (1 - t / 6)
            c = (x - s * 0.12 + math.cos(b) * s * 0.40, y - s * 0.06 - math.sin(b) * s * 0.40)
            self.stroke(np.stack([c[0] + np.cos(t + b) * u, c[1] + np.sin(t + b) * u], 1), 1.1, 0.75, 0.15)
        self.blank(face)
        self.fill(face, (226, 190, 164, 255))
        self.stroke([*face, face[0]], 2.1, 1.0, 0.15)
        cheek = [(x + s * 0.14 + math.cos(k) * s * 0.17, y + s * 0.15 + math.sin(k) * s * 0.15) for k in np.linspace(0, 6.2, 20)]
        self.fill(cheek, (*self.wash["rose"], 120))
        self.stroke(cheek[2:15], 1.4, 0.8, 0.1)
        self.stroke([(x + s * 0.12, y - s * 0.20), (x + s * 0.20, y - s * 0.24), (x + s * 0.27, y - s * 0.19)], 2.4, 1.0, 0.1)
        self.stroke([(x + s * 0.14, y - s * 0.10), (x + s * 0.20, y - s * 0.08), (x + s * 0.27, y - s * 0.10)], 1.6, 1.0, 0.1)
        ring = [(x - s * 0.36, y - s * 0.40), (x - s * 0.40, y - s * 0.62), (x - s * 0.22, y - s * 0.52), (x - s * 0.10, y - s * 0.74), (x + s * 0.02, y - s * 0.54), (x + s * 0.22, y - s * 0.64), (x + s * 0.18, y - s * 0.40)]
        self.blank(ring)
        self.fill(ring, (*self.wash["field"], 255))
        self.stroke([*ring, ring[0]], 1.7, 1.0, 0.1)
        for k, (d, n) in enumerate(((-0.10, 1.5), (0.02, 1.9), (0.14, 1.6), (0.26, 1.2))):
            t = np.linspace(0, 1, 20)
            self.stroke(np.stack([x + s * (0.60 + t * n), y + s * (0.17 + d * (0.35 + 1.1 * t) + 0.05 * np.sin(t * 7 + k))], 1), 1.5, 0.8, 0.4)

    # The ones that are never cold.
    def smoke(self, x, y, s, lean=1.0):
        """It all goes the same way. That way is called downwind, and is cheaper."""
        r = self.rng
        t = np.linspace(0, 1, 26)
        cx = x + lean * s * (0.15 * t + 1.15 * t ** 1.7)
        cy = y - s * (0.62 * t ** 0.8)
        w = s * (0.03 + 0.17 * t) * (1 + 0.30 * np.sin(t * 21 + r.uniform(0, 6)))
        a, b = np.stack([cx - w * 0.5, cy - w], 1), np.stack([cx + w * 0.5, cy + w], 1)
        self.fill([*a, *b[::-1]], (*INK, 46))
        for q, d in ((a, 0.62), (b, 0.5)):
            for i in range(0, 24, 5):
                self.stroke(q[i : i + 5], 1.1, d * (1 - 0.6 * t[i]), 0.4)
        for i in range(7, 24, 5):
            u = np.linspace(-2.2, 1.6, 9)
            self.stroke(np.stack([cx[i] + np.cos(u) * w[i] * 0.62, cy[i] + np.sin(u) * w[i] * 0.62], 1), 1.0, 0.5 * (1 - 0.6 * t[i]), 0.2)

    def heap(self, x, y, s):
        """What is left when they have taken out what they wanted. Some of it is still warm."""
        r = self.rng
        h, w = s * r.uniform(0.5, 0.74), s * r.uniform(0.62, 0.8)
        tip = s * r.uniform(0.10, 0.2)
        x += s * 0.2
        left = np.stack([np.linspace(x - w * 1.75, x - tip, 9), y - h * np.linspace(0, 1, 9) ** 1.02], 1)
        right = np.stack([np.linspace(x + tip, x + w, 9), y - h * np.linspace(1, 0, 9) ** 1.12], 1)
        for q in (left, right):
            q[1:-1] += r.normal(0, s * 0.012, (7, 2))
        right[1:-1, 0] -= s * 0.05 * np.sin(np.linspace(0.4, 2.7, 7))
        edge = [*left, *right]
        self.blank(edge)
        self.fill(edge, (*self.wash["hill"], 150))
        self.fill([(x + tip * 0.4, y - h), *right, (x + w * 0.24, y)], (*INK, 60))
        self.stroke(left, 2.2)
        self.stroke([left[-1], right[0]], 2.0)
        self.stroke(right, 2.4)
        # Scree: it runs straight down, because nobody has ever stopped it.
        for k in np.linspace(-0.82, 0.94, int(9 + s / 7)):
            a, b = r.uniform(0.04, 0.3), r.uniform(0.45, 0.98)
            top = np.array([x + tip * k, y - h])
            foot = np.array([x + w * k, y])
            self.stroke([top + (foot - top) * a, top + (foot - top) * b], 1.2, 0.78 if k > 0 else 0.4, 0.3)
        # The way up, and what it is for.
        for k in range(1, 9):
            a = np.array([np.interp(k / 9, np.linspace(0, 1, 9), left[:, 0]), np.interp(k / 9, np.linspace(0, 1, 9), left[:, 1])])
            self.stroke([a + (0, -4), a + (2, 1)], 1.1, 0.8, 0.0)
        self.stroke(left[1:] + (0, -4), 1.0, 0.75, 0.2)
        self.stroke([(x + tip * 0.2, y - h), (x + tip * 0.2, y - h - s * 0.17), (x + tip * 1.9, y - h - s * 0.13)], 1.7, 1.0, 0.1)
        self.stroke([(x + tip * 0.2, y - h - s * 0.17), (x - tip * 0.9, y - h)], 1.2, 0.9, 0.1)
        if r.random() < 0.3:
            # Just tipped.
            run = [(x + tip * 0.9, y - h), (x + tip * 1.5, y - h * 0.96), (x + w * 0.44, y - h * 0.62), (x + w * 0.5, y - h * 0.34), (x + w * 0.38, y - h * 0.5), (x + w * 0.27, y - h * 0.72)]
            self.fill(run, (*self.wash["rose"], 230))
            self.smoke(x + w * 0.3, y - h * 0.85, s * 0.45)

    def kiln(self, x, y, s):
        """Bottles, for giants, in brick. One does not lean on them."""
        for k, z in ((-0.42, 0.82), (0.36, 1.0)):
            cx, q = x + s * k, s * z
            t = np.linspace(0, 1, 12)
            half = q * np.interp(t, [0, 0.12, 0.3, 0.5, 0.68, 0.82, 0.96, 1.0], [0.33, 0.36, 0.355, 0.27, 0.15, 0.098, 0.09, 0.105])
            edge = [*np.stack([cx - half, y - q * t], 1), *np.stack([cx + half, y - q * t], 1)[::-1]]
            self.blank(edge)
            self.fill(edge, (*self.wash["rock"], 165))
            self.fill([*np.stack([cx + half * 0.25, y - q * t], 1), *np.stack([cx + half, y - q * t], 1)[::-1]], (*INK, 55))
            self.stroke([*edge, edge[0]], 1.9, 1.0, 0.2)
            for j in range(1, 9):
                b = float(np.interp(j / 9, t, half))
                self.stroke([(cx - b * 0.9, y - q * j / 9), (cx + b * 0.9, y - q * j / 9 + 1)], 0.9, 0.5, 0.2)
            a = np.linspace(math.pi, math.tau, 9)
            self.pen.polygon([((cx + math.cos(i) * q * 0.11) * UP, (y - q * 0.02 + math.sin(i) * q * 0.2) * UP) for i in a], fill=225)
            self.smoke(cx, y - q, q * 0.75)

    def stack(self, x, y, s):
        """An engine house, and the chimney that tells everybody it is in."""
        w, h = s * 0.42, s * 0.34
        house = [(x - w, y), (x - w, y - h), (x - w * 0.5, y - h * 1.55), (x, y - h), (x + w * 0.5, y - h * 1.55), (x + w, y - h), (x + w, y)]
        top = s * 1.18
        flue = [(x + w * 1.12, y), (x + w * 1.2, y - top), (x + w * 1.46, y - top), (x + w * 1.56, y)]
        for q in (flue, house):
            self.blank(q)
            self.fill(q, (*self.wash["rock"], 150))
            self.stroke([*q, q[0]], 1.7, 1.0, 0.15)
        self.stroke([(x + w * 1.14, y - top * 0.95), (x + w * 1.52, y - top * 0.95)], 1.5, 0.95, 0.1)
        for k in (-0.6, -0.1, 0.4):
            self.fill([(x + w * k, y - h * 0.62), (x + w * (k + 0.22), y - h * 0.62), (x + w * (k + 0.22), y - h * 0.18), (x + w * k, y - h * 0.18)], (*self.wash["rose"], 240))
            self.stroke([(x + w * k, y - h * 0.18), (x + w * k, y - h * 0.62), (x + w * (k + 0.22), y - h * 0.62), (x + w * (k + 0.22), y - h * 0.18)], 1.2, 0.9, 0.1)
        self.smoke(x + w * 1.33, y - top, s * 0.85)

    def terrace(self, x, y, s, turn):
        """Eleven front doors. They have been told which is theirs."""
        n = 8
        c, d = math.cos(turn * 0.5), math.sin(turn * 0.5)
        at = lambda u, v: (x + u * s * c, y + u * s * d - v * s)
        wall = [at(-1.15, 0), at(-1.15, 0.22), at(1.15, 0.22), at(1.15, 0)]
        roof = [at(-1.18, 0.22), at(-1.12, 0.42), at(1.12, 0.42), at(1.18, 0.22)]
        self.blank(wall); self.blank(roof)
        self.fill(roof, (*self.wash["hill"], 170))
        self.fill(wall, (*self.wash["rock"], 110))
        self.stroke([*wall, wall[0]], 1.4, 0.95, 0.15)
        self.stroke([*roof, roof[0]], 1.5, 0.95, 0.15)
        for k in range(n):
            u = -1.0 + 2.0 * k / (n - 1)
            self.stroke([at(u, 0.0), at(u, 0.14)], 2.2, 0.95, 0.0)
            if k % 2 == 0:
                q = [at(u + 0.1, 0.40), at(u + 0.1, 0.56), at(u + 0.2, 0.56), at(u + 0.2, 0.40)]
                self.blank(q)
                self.fill(q, (*self.wash["rock"], 170))
                self.stroke(q, 1.2, 0.95, 0.1)

    def truck(self, x, y, s, horse=False):
        """Full on the way up and empty on the way down, or the other way about."""
        self.stroke([(x - s * 0.95, y + 1), (x + s * 0.95, y + 1)], 1.3, 0.8, 0.2)
        for k in (-0.6, 0.0, 0.6):
            self.stroke([(x + s * k - 3, y + 5), (x + s * k + 2, y - 1)], 1.3, 0.7, 0.1)
        if horse:
            self.pony(x, y, s)
            return
        q = [(x - s * 0.62, y - s * 0.72), (x - s * 0.46, y - s * 0.2), (x + s * 0.46, y - s * 0.2), (x + s * 0.62, y - s * 0.72)]
        load = [(x - s * 0.56, y - s * 0.7), (x - s * 0.3, y - s * 0.95), (x, y - s * 1.02), (x + s * 0.34, y - s * 0.9), (x + s * 0.56, y - s * 0.7)]
        self.blank([*q]); self.blank(load)
        self.fill(load, (*self.wash["rose"], 190))
        self.fill(q, (*self.wash["road"], 200))
        self.stroke(load, 1.4, 0.95, 0.3)
        self.stroke([*q, q[0]], 1.6, 1.0, 0.1)
        a = np.linspace(0, math.tau, 12)
        for k in (-0.28, 0.28):
            self.stroke(np.stack([x + s * k + np.cos(a) * s * 0.13, y - s * 0.1 + np.sin(a) * s * 0.13], 1), 1.5, 1.0, 0.0)

    def pony(self, x, y, s):
        """A pony. It knows the way, and would like it known that it knows."""
        p = lambda u, v: (x + u * s, y - v * s)
        for u, d in ((-0.4, -0.05), (-0.3, 0.05), (0.3, -0.05), (0.38, 0.05)):
            self.stroke([p(u, 0.5), p(u + d, 0.0)], 1.8, 0.95, 0.1)
        body = [p(-0.5, 0.5), p(-0.46, 0.8), p(0.3, 0.8), p(0.5, 1.12), p(0.6, 1.2), p(0.84, 0.98), p(0.8, 0.88), p(0.62, 0.92), p(0.46, 0.5)]
        self.blank(body)
        self.fill(body, (*self.wash["hill"], 220))
        self.stroke([*body, body[0]], 1.6, 1.0, 0.1)
        self.stroke([p(-0.48, 0.76), p(-0.66, 0.6), p(-0.64, 0.3)], 2.0, 0.95, 0.1)
        self.stroke([p(0.34, 0.86), p(0.46, 1.12), p(0.56, 1.2)], 2.6, 0.95, 0.2)

    def dragon(self, x, y, s):
        """From a drawing in the shop. There are rivets on it, if one looks."""
        t = np.linspace(0, 1, 40)
        # Tail on the left, neck up on the right: one long S, thick in the middle.
        px = np.interp(t, [0, 0.12, 0.3, 0.45, 0.62, 0.74, 0.84, 0.93, 1.0], [-1.35, -1.12, -0.72, -0.25, 0.3, 0.62, 0.68, 0.60, 0.78])
        py = np.interp(t, [0, 0.12, 0.3, 0.45, 0.62, 0.74, 0.84, 0.93, 1.0], [0.42, 0.12, 0.10, 0.42, 0.42, 0.62, 0.98, 1.26, 1.42])
        px, py = gaussian_filter(px, 2.2, mode="nearest"), gaussian_filter(py, 2.2, mode="nearest")
        spine = np.stack([x + px * s, y - py * s], 1)
        half = s * np.interp(t, [0, 0.3, 0.5, 0.64, 0.8, 1.0], [0.015, 0.09, 0.27, 0.24, 0.12, 0.10])
        d = np.gradient(spine, axis=0)
        n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
        up, low = spine - n * half[:, None], spine + n * half[:, None]
        # The far wing, a leg or two, then the body in front of them.
        def wing(ox, oy, k, dark):
            root = np.array([x + ox * s, y - oy * s])
            ends = [root + np.array([a, -b]) * s * k for a, b in ((-0.35, 1.05), (-0.85, 0.85), (-1.12, 0.42), (-0.98, 0.05))]
            q = [root]
            for i, e in enumerate(ends):
                if i:
                    m = (ends[i - 1] + e) / 2 * 0.72 + root * 0.28
                    q += [ends[i - 1] * 0.25 + m * 0.75, e * 0.25 + m * 0.75]
                q.append(e)
            self.blank(q)
            self.fill(q, (*self.wash["rose"], dark))
            self.stroke([*q, q[0]], 2.0, 1.0, 0.3)
            for e in ends:
                self.stroke([root, e], 1.7, 1.0, 0.3)
        wing(0.12, 0.60, 0.82, 120)
        for k in (-0.34, 0.26):
            leg = [(x + (k - 0.10) * s, y - 0.34 * s), (x + (k - 0.12) * s, y), (x + (k + 0.16) * s, y), (x + (k + 0.05) * s, y - 0.10 * s), (x + (k + 0.12) * s, y - 0.34 * s)]
            self.blank(leg)
            self.fill(leg, (*self.wash["wood"], 220))
            self.stroke(leg, 2.0, 1.0, 0.3)
        body = [*up, *low[::-1]]
        self.blank(body)
        self.fill(body, (*self.wash["wood"], 220))
        self.stroke([*body, body[0]], 2.4, 1.0, 0.3)
        for i in range(5, 38, 3):
            self.stroke([low[i], low[i] * 0.55 + up[i] * 0.45], 1.1, 0.8, 0.1)
            tip = up[i] - n[i] * s * 0.09
            self.stroke([up[i - 1], tip, up[i + 1]], 1.7, 1.0, 0.1)
        hx, hy = spine[-1]
        jaw = [(hx - 0.14 * s, hy - 0.10 * s), (hx + 0.08 * s, hy - 0.20 * s), (hx + 0.50 * s, hy - 0.10 * s), (hx + 0.52 * s, hy - 0.02 * s), (hx + 0.18 * s, hy - 0.01 * s), (hx + 0.42 * s, hy + 0.14 * s), (hx + 0.12 * s, hy + 0.17 * s), (hx - 0.12 * s, hy + 0.12 * s)]
        self.blank(jaw)
        self.fill(jaw, (*self.wash["wood"], 220))
        self.stroke([*jaw, jaw[0]], 2.2, 1.0, 0.2)
        for k in (0.0, 0.09):
            self.stroke([(hx - (0.06 + k) * s, hy - 0.13 * s), (hx - (0.26 + k) * s, hy - (0.34 - k) * s)], 2.4, 1.0, 0.2)
        self.pen.ellipse([(hx + 0.08 * s - 3) * UP, (hy - 0.11 * s - 3) * UP, (hx + 0.08 * s + 3) * UP, (hy - 0.11 * s + 3) * UP], fill=250)
        fire = [(hx + 0.46 * s, hy + 0.04 * s), (hx + 0.78 * s, hy - 0.09 * s), (hx + 0.74 * s, hy + 0.0 * s), (hx + 1.06 * s, hy + 0.02 * s), (hx + 0.80 * s, hy + 0.09 * s), (hx + 0.94 * s, hy + 0.24 * s), (hx + 0.62 * s, hy + 0.15 * s)]
        self.blank(fire)
        self.fill(fire, (*self.wash["rose"], 255))
        self.stroke([*fire, fire[0]], 1.7, 0.95, 0.3)
        wing(-0.02, 0.58, 1.0, 190)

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
    def finish(self, strong=1.0, folds=(3, 2)):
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
        a = np.clip(col[..., 3] * (0.62 + 0.3 * self.noise(30)) * strong, 0, 0.95)[..., None]
        rgb = rgb * (1 - a) + rgb * (col[..., :3] ** 0.8) * 1.35 * a
        k = np.clip(ink * (0.86 + 0.24 * self.noise(6) + 0.10 * self.noise(60)), 0, 1)[..., None]
        rgb = rgb * (1 - k) + (np.array(INK) / 255) * k
        return Image.fromarray((np.clip(rgb, 0, 1) * 255).astype(np.uint8))


def draw(realm):
    m = realm["map"]
    dry = m.get("land") == "desert"
    cold = m.get("land") == "snow"
    wet = m.get("land") == "marsh"
    works = m.get("land") == "works"
    high = m.get("land") == "crags"
    s = Sheet(m["seed"], tuple(m["vellum"]), {k: tuple(v) for k, v in m["wash"].items()})
    sites = [(c["at"][0] * W, c["at"][1] * H) for c in realm["castles"]]
    for x, y in sites:
        s.taken.append((x, y, 92))
    if "sea" in m:
        s.sea(m["sea"])
    for r in m.get("rivers", []):
        s.river(r["path"], r["wide"])
    for x, y, r in m.get("pools", []):
        a = np.linspace(0, math.tau, 40)
        rad = r * (1 + 0.16 * np.sin(a * 2 + x * 9) + 0.07 * np.sin(a * 5 + y * 9))
        q = np.stack([x * W + np.cos(a) * rad, y * H + np.sin(a) * rad * 0.5], 1)
        s.blank(q)
        s.fill(q, (*s.wash["water"], 180))
        s.stroke(q, 2.2)
        if cold:
            # Skated on. Somebody can do a figure of eight, and somebody cannot.
            for k in range(3):
                t = np.linspace(0, math.tau, 40)
                cx, cy = x * W + s.rng.uniform(-0.4, 0.4) * r, y * H + s.rng.uniform(-0.16, 0.16) * r
                s.stroke(np.stack([cx + np.sin(t) * r * 0.3, cy + np.sin(t * 2) * r * 0.09], 1), 0.9, 0.5, 0.3)
            a0 = s.rng.uniform(0, 3)
            crack = [(x * W + math.cos(a0) * r * k, y * H + math.sin(a0) * r * 0.42 * k + s.rng.uniform(-4, 4)) for k in np.linspace(-0.85, 0.8, 9)]
            s.stroke(crack, 1.5, 0.85, 0.5)
        else:
            s.stroke(q * (1, 1) * 0.72 + np.array([x * W, y * H]) * 0.28, 1.0, 0.5)
        s.taken.append((x * W, y * H, r * 0.9))
    s.rose(m["rose"][0] * W, m["rose"][1] * H, 92)
    # The road, before the hills so that hills stand in front of it.
    road = s.spline(m["road"])
    d = np.gradient(road, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.hypot(*d.T)[:, None]
    s.fill([*(road + n * 6), *(road - n * 6)[::-1]], (*s.wash["road"], 150))
    if high:
        # There is no road. There is a bridge, and it is a long one.
        run = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(road, axis=0).T))])
        for at in np.arange(6, run[-1], 11.0):
            i = min(int(np.searchsorted(run, at)), len(road) - 1)
            if s.rng.random() > 0.05:
                s.stroke([road[i] + n[i] * 6, road[i] - n[i] * 6], 1.3, 0.8, 0.1)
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
    for x, y, z in m.get("bears", []):
        things.append((y * H, "bear", x * W, z))
        s.taken.append((x * W + z * 0.1, y * H - z * 0.5, z))
        if high:
            s.taken.append((x * W + z * 1.0, y * H + z * 0.3, z * 0.7))
    for x, y, n in m.get("caravans", []):
        for k in range(n):
            step = 66 if wet else 54 if works or high else 50
            # On rails they keep in line. It is most of the point of rails.
            things.append((y * H + (0.01 * k if works or high else 7 * math.sin(k * 1.7)), "camel", x * W + k * step, 28 if k < n - 1 and works or k and not works else 31))
            s.taken.append((x * W + k * step, y * H - 14, 32))
    for x, y, z in m.get("winds", []):
        things.append((y * H, "wind", x * W, z))
        for k in (0.0, 1.0, 1.9):
            s.taken.append((x * W + z * k, y * H, z * 0.72))
    # Palms only grow where there is something to drink.
    for x, y, r in m.get("pools", []):
        for k in range(int(r / 3.4)):
            a = rng.uniform(0, math.tau)
            px, py = x * W + math.cos(a) * r * rng.uniform(1.1, 1.5), y * H + math.sin(a) * r * rng.uniform(0.62, 1.0)
            if wet and all(math.hypot(px - i, py - j) > 78 for i, j in sites):
                things.append((py, "reeds", px, rng.uniform(26, 40)))
                s.taken.append((px, py - 8, 12))
            elif not cold and not works and all(math.hypot(px - i, py - j) > 78 for i, j in sites):
                things.append((py, "palm", px, rng.uniform(34, 52)))
                s.taken.append((px, py - 14, 13))
    lump = zoom(rng.normal(size=(9, 14)), 30, order=3)
    for kind, count, size, gap in (("hill", m["hills"], (58, 120) if dry else (54, 128) if cold else (64, 132) if high else (46, 104), 0.62 if dry or high else 0.58), ("mesa", m.get("mesas", 0), (58, 104), 0.9), ("mill", m.get("mills", 0), (58, 78), 0.62), ("field", m["fields"], (44, 66), 1.0), ("tree", m["trees"], (24, 40), 0.30)):
        for _ in range(count * 40):
            if count <= 0:
                break
            x, y = rng.uniform(100, W - 100), rng.uniform(130, H - 105)
            here = lump[int(y / H * 260) % lump.shape[0], int(x / W * 400) % lump.shape[1]]
            if kind == "hill" and here < 0.05 or kind == "tree" and here > -0.15:
                continue
            z = rng.uniform(*size)
            if (dry or cold or wet or works or high) and not 88 + z * 1.2 < x < W - 88 - z * 1.2 or (cold or wet or works or high) and y - z * (1.75 if works or high else 1.3) < 84:
                continue
            if not s.free(x, y - z * 0.3, z * gap):
                continue
            s.taken.append((x, y - z * 0.3, z * (0.44 if kind == "hill" else 0.8 if kind == "mesa" else 0.5 if kind == "mill" else 0.95 if kind == "field" else 0.16)))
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
            (s.dune if dry else s.peak if cold else s.heap if works else s.spire if high else s.hill)(x, y, z)
        elif kind == "mesa":
            (s.kiln if works else s.curls if high else s.mesa)(x, y, z)
        elif kind == "camel" and works:
            s.truck(x, y, z, z > 30)
        elif kind == "camel" and high:
            s.basket(x, y, z, z > 30)
        elif kind == "wind":
            s.windbag(x, y, z)
        elif kind == "camel" and wet:
            s.barge(x, y, z, z > 30)
        elif kind == "camel":
            (s.deer if cold else s.camel)(x, y, z)
        elif kind == "bear":
            (s.turtle if wet else s.dragon if works else s.stork if high else s.bear)(x, y, z)
        elif kind == "reeds":
            s.reeds(x, y, z)
        elif kind == "mill":
            (s.stack if works else s.balloon if high else s.mill)(x, y, z)
        elif kind == "tree" and wet:
            (s.reeds if rng.random() < 0.62 else s.willow)(x, y, z * 1.15)
        elif kind == "tree" and high:
            s.bird(x, y, z)
        elif kind == "village" and high:
            s.spire(x, y + 40, 104, True)
        elif kind in ("house", "church") and high:
            pass
        elif kind == "tree" and cold:
            s.fir(x, y, z)
        elif kind == "palm" or kind == "tree" and dry:
            s.palm(x, y, z)
        elif kind in ("house", "church"):
            z *= 1.35 if wet else 1.0
            (s.dome if dry else s.cabin if cold else s.gable if wet else s.house)(x, y, z, kind == "church")
        elif kind == "village":
            pass
        elif kind == "tree":
            s.tree(x, y, z, rng.random() < m.get("bare", 0.3))
        else:
            (s.polder if wet else s.terrace if works else s.wisp if high else s.field)(x, y, z, rng.uniform(-0.4, 0.4))
    s.frame()
    return s.finish(m.get("strong", 1.0))


def main(data: Path, out: Path, only) -> None:
    for realm in json.loads(data.read_text())["realms"]:
        if only and realm["id"] not in only:
            continue
        path = out / f"map_{realm['id']}.webp"
        draw(realm).save(path, quality=88)
        print(path)


if __name__ == "__main__":
    main(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3:])
