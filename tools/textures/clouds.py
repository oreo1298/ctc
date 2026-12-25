# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Render the banks of cloud that Skyreach stands in.

    python3 -I tools/textures/clouds.py game/art/scans

A volume of billows is lit from above and marched from the front once, here,
so that the game only has to show a picture of it (stage/shaders/
cloud_bank.gdshader).

    clouds_<n>.webp   r = moonlight that gets there, g = light from the sky,
                      b = how much of it lightning shows, a = how thick

The picture tiles from left to right. The top of the bank lies half-way up.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image

W, H, D = 1024, 320, 176  # a voxel is 1/64 m times whatever the shader makes of it


def spline(n, cells, rng, wrap):
    """Smooth noise on a grid of `cells`, `n` samples long on each axis."""
    g = rng.random([c + (0 if w else 1) for c, w in zip(cells, wrap)], np.float32)
    for axis, (size, c, w) in enumerate(zip(n, cells, wrap)):
        t = np.arange(size, dtype=np.float32) * c / size
        i = np.floor(t).astype(int)
        f = t - i
        f = f * f * (3 - 2 * f)
        a, b = np.take(g, i % g.shape[axis], axis), np.take(g, (i + 1) % g.shape[axis], axis)
        shape = [1] * g.ndim
        shape[axis] = size
        f = f.reshape(shape)
        g = a * (1 - f) + b * f
    return g


def ball(field, x, y, z, r):
    """Puts a round head where it belongs: `field` is metres inside, at most."""
    n = int(r * 1.35) + 1
    ys = np.arange(max(0, int(y) - n), min(H, int(y) + n + 1))
    zs = np.arange(max(0, int(z) - n), min(D, int(z) + n + 1))
    if not len(ys) or not len(zs):
        return
    xs = np.arange(int(x) - n, int(x) + n + 1)
    far = np.sqrt(((xs - x) ** 2)[:, None, None] + ((ys - y) ** 2)[None, :, None] + ((zs - z) ** 2)[None, None, :])
    at = np.ix_(xs % W, ys, zs)
    field[at] = np.maximum(field[at], (r - far).astype(np.float32))


def bank(seed):
    """Heads on heads on heads, higher towards the back."""
    rng = np.random.default_rng(seed)
    field = np.full((W, H, D), -40.0, np.float32)
    slow = spline((W, D), (4, 2), rng, (True, False))
    grown = []
    for _ in range(150):
        x, z = rng.random() * W, rng.uniform(0.34, 1.0) * D
        r = rng.uniform(26, 58)
        y = H * (-0.17 + 0.57 * z / D) + (slow[int(x), min(int(z), D - 1)] - 0.5) * H * 0.34 - r * 0.45
        ball(field, x, y, z, r)
        grown.append((x, y, z, r))
    for share, lo, hi in ((7, 0.3, 0.5), (5, 0.34, 0.5)):
        young = []
        for x, y, z, r in grown:
            for _ in range(share):
                v = rng.normal(size=3)
                v /= np.linalg.norm(v)
                # Upwards and towards us: nobody sees the rest.
                v[1], v[2] = abs(v[1]), -abs(v[2]) if rng.random() < 0.7 else v[2]
                q = r * rng.uniform(lo, hi)
                p = (x + v[0] * r * 0.86, y + v[1] * r * 0.86, z + v[2] * r * 0.86, q)
                ball(field, *p)
                young.append(p)
        grown = young
    dens = field
    for cells, amp in (((61, 19, 9), 5.0), ((137, 43, 19), 3.6), ((311, 97, 43), 2.4)):
        dens += (spline((W, H, D), cells, rng, (True, False, False)) - 0.62) * 2 * amp
    dens = np.clip(dens / 7.0, 0, 1)
    # What reaches a voxel from the moon, high up and to the left, and from the
    # whole of the sky.
    sun, sky = np.empty_like(dens), np.empty_like(dens)
    a, b = np.zeros((W, D), np.float32), np.zeros((W, D), np.float32)
    for y in range(H - 1, -1, -1):
        a = np.roll(a, 1, 0) if y % 5 else np.roll(a, 0, 0)
        if y % 3 == 0:
            a = np.concatenate([a[:, :1] * 0, a[:, :-1]], 1)
        sun[:, y], sky[:, y] = a, b
        a = a + dens[:, y]
        b = b * 0.995 + dens[:, y]
        b = b * 0.6 + 0.1 * (np.roll(b, 5, 0) + np.roll(b, -5, 0) + np.roll(b, 11, 0) + np.roll(b, -11, 0))
    sun = np.exp(-sun * 0.15) + 0.22 * np.exp(-sun * 0.03)
    sky = np.exp(-sky * 0.028)
    seen = np.ones((W, H), np.float32)
    r, g, far = (np.zeros((W, H), np.float32) for _ in range(3))
    for z in range(D):
        got = seen * (1 - np.exp(-dens[:, :, z] * 0.16))
        r += got * sun[:, :, z]
        g += got * sky[:, :, z]
        far += got * z / D
        seen -= got
    alpha = 1 - seen
    safe = np.maximum(alpha, 1e-3)
    pic = np.stack([r / safe / 1.22, g / safe, 1 - far / safe, alpha], 2)
    # Nothing may show at the very top, and nothing through the bottom.
    low = np.clip((H * 0.3 - np.arange(H)) / (H * 0.16), 0, 1)[None, :]
    pic[:, :, 3] = np.maximum(pic[:, :, 3], low)
    pic[:, :, 3] *= np.clip((H - 1 - np.arange(H)) / 24, 0, 1)[None, :]
    return (np.clip(pic, 0, 1) * 255 + 0.5).astype(np.uint8).transpose(1, 0, 2)[::-1]


if __name__ == "__main__":
    out = Path(sys.argv[1])
    for n in range(3):
        Image.fromarray(bank(40 + n), "RGBA").save(out / f"clouds_{n}.webp", quality=90, method=6, exact=True)
        print(f"clouds_{n}")
