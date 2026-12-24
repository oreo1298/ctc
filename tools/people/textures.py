# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Draw what no photograph is needed for: chainmail and strands of hair.

    python3 tools/people/textures.py OUT_DIR
"""
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

out = Path(sys.argv[1])


def relief(h, k):
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * k; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k
    n = np.dstack([-gx, gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); return ((n * .5 + .5) * 255 + .5).astype("u1")


def mail(size=512, rows=8):
    """Four-in-one: every row of rings leans the other way."""
    s = size / rows; y, x = np.mgrid[0:size, 0:size] + .5; best = np.zeros((size, size)); lean = np.zeros((size, size)); rng = np.random.default_rng(1)
    for r in range(-1, rows * 2 + 2):
        for c in range(-1, rows + 1):
            cx = (c + .5 * (r % 2) + .5) * s; cy = r * s / 2; g = 1 if r % 2 else -1; j = rng.uniform(-.02, .02, 2) * s if 0 < r < rows * 2 and 0 < c < rows - 1 else (0, 0)
            dx, dy = x - cx - j[0], (y - cy - j[1]) * 1.12; d = np.hypot(dx, dy); w = .15 * s; ring = np.clip(1 - ((d - .44 * s) / w) ** 2, 0, None) ** .5
            # Tilt, so that it passes over one neighbour and under the other.
            z = np.where(ring > 0, .55 * ring + .45 + .35 * g * dy / s, 0); m = z > best; best[m] = z[m]; lean[m] = g
    h = cv2.GaussianBlur(best, (0, 0), 1.0); shade = np.clip(.10 + .95 * h ** 1.3, 0, 1)
    rgba = np.dstack([shade * 255, shade * 252, shade * 246, np.clip(h, 0, 1) * 255]).astype("u1")
    Image.fromarray(rgba, "RGBA").save(out / "mail.webp", quality=90, method=5, exact=True); Image.fromarray(relief(h, 5.0)).save(out / "mail_n.webp", quality=90, method=5)


def hair(size=512):
    """Four locks side by side; roots at the top, tips at the bottom."""
    rng = np.random.default_rng(5); col = np.full((size, size), 110.0, "f4"); al = np.zeros((size, size), "f4"); q = size // 4; v = np.linspace(0, 1, 60)
    for k in range(4):
        for i in range([46, 34, 40, 26][k]):
            x0 = rng.uniform(.10, .90); clump = .5 + (x0 - .5) * (1 - .45 * v ** 1.5); x = clump + rng.normal(0, .02) * v + .03 * np.sin(v * rng.uniform(3, 8) + rng.uniform(0, 6)) * v
            end = rng.uniform(.62, 1.0); n = max(3, int(60 * end)); p = np.stack([(k + np.clip(x[:n], .03, .97)) * q, v[:n] * (size - 1)], 1); shade = float(rng.uniform(70, 230))
            for a in range(n - 1):
                w = max(1, int(round(4.2 * (1 - (v[a] / end) ** 2.5)))); c0, c1 = tuple(int(t) for t in p[a]), tuple(int(t) for t in p[a + 1])
                cv2.line(col, c0, c1, shade * (.8 + .2 * v[a]), w, cv2.LINE_AA); cv2.line(al, c0, c1, 255, w, cv2.LINE_AA)
    # Colour runs past the strands so that no light edge shows.
    fill = cv2.GaussianBlur(col * (al / 255), (0, 0), 4) / np.maximum(cv2.GaussianBlur(al / 255, (0, 0), 4), .02); col = np.where(al > 40, col, np.clip(fill, 60, 230)); c = col.astype("u1")
    Image.fromarray(np.dstack([c, c, c, al.astype("u1")]), "RGBA").save(out / "hair.webp", quality=90, method=5, exact=True)


mail(); hair()
