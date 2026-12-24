# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Makes the interface's paper, planks and ribbon (nine-patch textures).

    python3 tools/ui/paper.py game/art/ui

Everything is computed; the only picture read is the game's own painted wood.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom

rng = np.random.default_rng(7)


def noise(h, w, cell, amp=1.0):
    g = rng.normal(size=(h // cell + 3, w // cell + 3))
    n = zoom(g, cell, order=3)[:h, :w]
    return amp * n / (np.abs(n).max() + 1e-6)


def sheet(h, w, pad, wobble, corner):
    """Signed distance (px, inside positive) to a slightly ragged rectangle."""
    y, x = np.mgrid[0:h, 0:w].astype(float)
    qx = np.abs(x - (w - 1) / 2) - (w / 2 - pad - corner)
    qy = np.abs(y - (h - 1) / 2) - (h / 2 - pad - corner)
    d = np.hypot(np.maximum(qx, 0), np.maximum(qy, 0)) + np.minimum(np.maximum(qx, qy), 0) - corner
    return -d + noise(h, w, 9, wobble) + noise(h, w, 3, wobble * 0.45)


def shade(d, base, dark, h, w):
    """Paper colour: blotches, fibres, and a tea-brown rim."""
    blot = noise(h, w, 48, 1.0) * 0.5 + noise(h, w, 14, 1.0) * 0.3 + noise(h, w, 3, 1.0) * 0.28
    fibre = gaussian_filter(rng.normal(size=(h, w)), (0.5, 3.0)) * 1.6
    k = np.clip(0.10 * blot + 0.10 * fibre, -0.3, 0.3)
    rim = np.exp(-np.clip(d, 0, None) / 5.0) * 0.62 + np.exp(-np.clip(d, 0, None) / 22.0) * 0.2
    t = np.clip(rim + k, 0, 1)[..., None]
    return np.array(base) * (1 - t) + np.array(dark) * t


def save(path, rgb, d, h, w, shadow=0.42, drop=5, soft=6.0):
    a = np.clip(d + 0.5, 0, 1)
    sh = np.roll(gaussian_filter(np.clip(d + 0.5, 0, 1), soft), drop, axis=0) * shadow
    alpha = a + sh * (1 - a)
    ink = np.array([38, 24, 16], float)
    out = (rgb * a[..., None] + ink * (sh * (1 - a))[..., None]) / np.maximum(alpha, 1e-4)[..., None]
    img = np.dstack([np.clip(out, 0, 255), alpha * 255]).astype(np.uint8)
    Image.fromarray(img).save(path, quality=92)
    print(path)


def main(out: Path) -> None:
    out.mkdir(parents=True, exist_ok=True)
    n = 256
    d = sheet(n, n, 18, 1.8, 7)
    save(out / "paper.webp", shade(d, (246, 234, 207), (160, 116, 66), n, n), d, n, n)
    d = sheet(n, n, 18, 1.2, 14)
    save(out / "card.webp", shade(d, (238, 220, 184), (140, 98, 58), n, n), d, n, n, 0.36, 3, 4.0)
    d = sheet(n, n, 18, 1.2, 14)
    save(out / "card_on.webp", shade(d, (255, 240, 198), (214, 140, 30), n, n), d, n, n, 0.36, 3, 4.0)
    d = sheet(n, n, 18, 1.6, 16)
    save(out / "button.webp", shade(d, (182, 46, 40), (92, 18, 20), n, n), d, n, n, 0.45, 5, 5.0)
    d = sheet(n, n, 18, 1.6, 16)
    save(out / "button_plain.webp", shade(d, (226, 203, 160), (134, 92, 50), n, n), d, n, n, 0.45, 5, 5.0)

    # A plank to stand things on, from the game's own painted wood.
    h, w = 160, 768
    wood = Image.open("game/art/surfaces/wood.webp").convert("RGB")
    grain = np.asarray(wood.resize((w, w)), float)[200 : 200 + h].mean(axis=2) / 255.0
    grain = (grain - grain.mean()) / (grain.std() + 1e-6)
    d = sheet(h, w, 16, 1.4, 9)
    t = np.clip(0.42 + 0.17 * grain + 0.5 * np.exp(-np.clip(d, 0, None) / 4.0), 0, 1)[..., None]
    rgb = np.array((178, 116, 66)) * (1 - t) + np.array((74, 41, 24)) * t
    rgb[18:24] = rgb[18:24] * 0.6 + np.array((232, 178, 112)) * 0.4
    y, x = np.mgrid[0:h, 0:w].astype(float)
    for cx in (40, w - 41):
        for cy in (44, h - 46):
            r = np.hypot(x - cx, y - cy)
            m = np.clip(8.5 - r, 0, 1)[..., None]
            lit = np.clip(0.62 - ((x - cx) + (y - cy)) / 26.0, 0.2, 1.0)[..., None]
            rgb = rgb * (1 - m) + np.array((128, 122, 124)) * lit * m
            ring = np.exp(-((r - 9.5) ** 2) / 3.0)[..., None] * 0.5
            rgb = rgb * (1 - ring)
    save(out / "plank.webp", rgb, d, h, w, 0.5, 6, 7.0)

    for on in (False, True):
        # A slot in the card with a wax button that slides across it. Drawn at
        # twice the size it is shown at.
        h, w = 72, 128
        y, x = np.mgrid[0:h, 0:w].astype(float)
        slot = 23 - np.hypot(np.maximum(np.abs(x - 63.5) - 30, 0), y - 35.5) + noise(h, w, 9, 0.8)
        tone = ((116, 142, 74), (70, 92, 44)) if on else ((176, 150, 112), (112, 84, 54))
        ground = shade(slot, *tone, h, w)
        cx = 93.5 if on else 33.5
        r = np.hypot(x - cx, y - 34.0)
        knob = 27 + 1.1 * np.sin(np.arctan2(y - 34, x - cx) * 5 + 1) - r
        wax = shade(knob, (190, 48, 40), (108, 20, 22), h, w)
        ring = np.exp(-((r - 17.5) / 1.8) ** 2)[..., None]
        light = np.clip((34.0 - y + (cx - x) * 0.6) / 40.0, -1, 1)[..., None]
        wax = wax * (1 - 0.32 * ring) + 34 * light
        k = np.clip(knob + 0.5, 0, 1)[..., None]
        under = np.clip(gaussian_filter(np.clip(knob + 1, 0, 1), 3.0), 0, 1)[..., None]
        rgb = (ground * (1 - 0.45 * np.roll(under, 4, axis=0))) * (1 - k) + wax * k
        save(out / f"toggle_{'on' if on else 'off'}.webp", rgb, np.maximum(slot, knob), h, w, 0.34, 3, 2.5)
    # The mark on a drop-down list.
    h, w = 40, 48
    y, x = np.mgrid[0:h, 0:w].astype(float)
    d = np.minimum(28.0 - y - np.abs(x - 23.5) * 0.95 + noise(h, w, 5, 1.0), y - 9.0) * 0.8
    ink = np.broadcast_to(np.array([72.0, 40.0, 26.0]), (h, w, 3))
    save(out / "arrow.webp", ink, d, h, w, 0.0, 0, 1.0)
    # A plain white disc: cheaper to draw than a circle, and it batches.
    y, x = np.mgrid[0:96, 0:96].astype(float)
    a = np.clip(46.5 - np.hypot(x - 47.5, y - 47.5), 0, 1) * 255
    Image.fromarray(np.dstack([np.full((96, 96, 3), 255.0), a]).astype(np.uint8)).save(
        out / "disc.webp", lossless=True)

    # A ribbon with swallow tails for shouting on.
    h, w = 144, 768
    y, x = np.mgrid[0:h, 0:w].astype(float)
    bow = 5.0 * np.cos((x / w - 0.5) * np.pi)
    mid = h / 2 - 4 - bow
    half = 38.0
    edge = np.minimum(x - 14, w - 15 - x)
    notch = edge - (half - np.abs(y - mid)) * 0.62
    d = np.minimum(half - np.abs(y - mid), notch) + noise(h, w, 7, 0.7)
    fold = np.exp(-((np.minimum(x, w - x) - 92) ** 2) / 90.0) * 0.6
    weave = gaussian_filter(rng.normal(size=(h, w)), (2.5, 0.5)) * 0.35
    t = np.clip(0.2 + fold + weave * 0.4 + 0.45 * np.exp(-np.clip(d, 0, None) / 4.0)
                + 0.25 * (y - mid) / half, 0, 1)[..., None]
    rgb = np.array((206, 44, 42)) * (1 - t) + np.array((92, 12, 24)) * t
    for s in (-1, 1):
        m = np.exp(-((y - mid - s * (half - 8)) ** 2) / 2.2)[..., None] * 0.85
        rgb = rgb * (1 - m) + np.array((240, 196, 96)) * m
    save(out / "ribbon.webp", rgb, d, h, w, 0.45, 5, 5.0)


if __name__ == "__main__":
    main(Path(sys.argv[1]))
