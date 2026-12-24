# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Turn CC0 photographs into the game's painted surfaces (docs/DESIGN.md §2).

    python3 -I tools/textures/paint.py CACHE_DIR game/art/surfaces [name ...]

Each source goes through a generalised Kuwahara filter (flat, brush-shaped
patches that follow the form) and is stripped of its own colour: the result is
light and dark around mid grey, and the palette comes from the game. Output
per surface, tileable, 1024 px:

    <name>.webp         rgb = painted light/dark with a hint of hue, a = height
    <name>_n.webp       tangent-space normals, smoothed to match

Needs numpy, opencv-python and Pillow.
"""
import io
import sys
import urllib.request
import zipfile
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ACG = "https://ambientcg.com/get?file={0}_1K-JPG.zip"
# name: (ambientCG id, brush radius px, contrast, hue kept, normal strength)
SURFACES = {
    "stone": ("Rock030", 9, 1.15, 0.25, 0.9),
    "rubble": ("Rock051", 9, 1.1, 0.25, 1.0),
    "plaster": ("Plaster003", 7, 1.3, 0.1, 0.8),
    "wood": ("Wood066", 5, 1.25, 0.3, 0.8),
    "thatch": ("ThatchedRoof001A", 4, 1.15, 0.35, 1.0),
    "grass": ("Grass004", 6, 1.0, 0.3, 0.7),
    "earth": ("Ground054", 7, 1.1, 0.3, 0.9),
    "iron": ("Metal021", 6, 1.2, 0.15, 0.7),
    "cloth": ("Fabric030", 4, 0.9, 0.0, 0.8),
    "bark": ("Bark012", 6, 1.2, 0.25, 1.0),
}


def fetch(asset, cache):
    f = cache / f"{asset}.zip"
    if not f.exists():
        req = urllib.request.Request(ACG.format(asset), headers={"User-Agent": "texture-tool"})
        f.write_bytes(urllib.request.urlopen(req, timeout=60).read())
    out = {}
    with zipfile.ZipFile(io.BytesIO(f.read_bytes())) as z:
        for n in z.namelist():
            for key in ("Color", "NormalGL", "Displacement", "AmbientOcclusion"):
                if n.endswith(f"_{key}.jpg"):
                    out[key] = np.asarray(Image.open(io.BytesIO(z.read(n))).convert("RGB"),
                                          np.float32) / 255
    return out


def sectors(r, n=8, soft=2.2):
    y, x = np.mgrid[-r:r + 1, -r:r + 1].astype(np.float32)
    d = np.hypot(x, y)
    g = np.exp(-(d / (r * 0.55)) ** 2) * (d <= r)
    a = np.arctan2(y, x)
    ks = []
    for i in range(n):
        da = np.abs((a - i * 2 * np.pi / n + np.pi) % (2 * np.pi) - np.pi)
        k = g * np.clip(1 - da / (np.pi / n * soft), 0, 1)
        k[r, r] = g[r, r] / n
        ks.append(k / k.sum())
    return ks


def kuwahara(img, r, q=9.0):
    """Generalised Kuwahara: each pixel takes the calmest direction's mean."""
    p = r + 1
    src = np.pad(img, ((p, p), (p, p), (0, 0)), mode="wrap")
    num = np.zeros_like(src)
    den = np.zeros(src.shape[:2], np.float32)
    for k in sectors(r):
        m = cv2.filter2D(src, -1, k)
        s = cv2.filter2D(src * src, -1, k) - m * m
        sd = np.sqrt(np.maximum(s.sum(2), 0)) * 255
        w = 1 / (1 + sd ** (q / 2) / 40)
        num += m * w[..., None]
        den += w
    out = num / den[..., None]
    return out[p:-p, p:-p]


def blur_wrap(img, s):
    p = int(s * 3) + 1
    pad = ((p, p), (p, p)) + ((0, 0),) * (img.ndim - 2)
    return cv2.GaussianBlur(np.pad(img, pad, mode="wrap"), (0, 0), s)[p:-p, p:-p]


def paint(name, cache, out):
    asset, r, contrast, hue, nstr = SURFACES[name]
    t = fetch(asset, cache)
    c = t["Color"]
    ao = t.get("AmbientOcclusion")
    if ao is not None:
        c = c * (0.55 + 0.45 * ao)
    c = kuwahara(c, r)
    c = kuwahara(c, max(3, r // 2))
    lum = c @ np.array([0.3, 0.59, 0.11], np.float32)
    flat = lum / np.maximum(blur_wrap(lum, 160), 1e-3)     # even out large patches
    flat = flat / flat.mean()
    val = 0.5 + (flat - 1) * 0.5 * contrast * (0.16 / max(0.05, float(flat.std())))
    chroma = c / np.maximum(lum[..., None], 1e-3)
    chroma = chroma / chroma.mean((0, 1))
    rgb = np.clip(val[..., None] * (1 + (chroma - 1) * hue), 0, 1)
    h = t["Displacement"][..., 0] if "Displacement" in t else lum
    h = kuwahara(np.repeat(h[..., None], 3, 2), r)[..., 0]
    h = (h - h.min()) / max(1e-3, h.max() - h.min())
    n = t["NormalGL"] * 2 - 1
    n = kuwahara(n, r)
    n[..., :2] *= nstr * 1.35
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    rgba = np.dstack([rgb, h])
    Image.fromarray((rgba * 255 + 0.5).astype(np.uint8), "RGBA").save(
        out / f"{name}.webp", quality=88, method=6, exact=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(
        out / f"{name}_n.webp", quality=90, method=6)
    print(name, asset, f"{(out / f'{name}.webp').stat().st_size // 1024} KB")


if __name__ == "__main__":
    cache_dir, out_dir = Path(sys.argv[1]), Path(sys.argv[2])
    cache_dir.mkdir(parents=True, exist_ok=True)
    out_dir.mkdir(parents=True, exist_ok=True)
    for nm in sys.argv[3:] or SURFACES:
        paint(nm, cache_dir, out_dir)
