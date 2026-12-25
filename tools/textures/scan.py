# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Pack CC0 scans and skies from Poly Haven for the realistic looks.

    python3 -I tools/textures/scan.py CACHE_DIR game/art/scans [name ...]

Surfaces: <name>.webp    rgb = colour with large-scale light removed, a = height
          <name>_n.webp  tangent-space normals (OpenGL)
Skies:    sky_<name>.webp  half a panorama, 180 x 60 degrees; the sky shader
          mirrors it for the other half.

Needs numpy, opencv-python and Pillow.
"""
import json
import sys
import urllib.request
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

API = "https://api.polyhaven.com/files/{0}"
HEADERS = {"User-Agent": "texture-tool"}
# name: (asset, quarter turns)
SURFACES = {
    "stone": ("rock_boulder_dry", 0),
    "rubble": ("lichen_rock", 0),
    "wood": ("rough_wood", 0),
    "thatch": ("thatch_roof_angled", 0),
    "plaster": ("grey_plaster_03", 0),
    "earth": ("brown_mud_02", 0),
    "mud": ("brown_mud_03", 0),
    "grass": ("withered_grass", 0),
    "bark": ("bark_brown_02", 0),
    "snow": ("snow_02", 0),
    "rust": ("rust_coarse_01", 0),
    "dune": ("sand_03", 0),
    "silt": ("coast_sand_01", 0),
    "adobe": ("sandstone_cracks", 0),
    "brick": ("medieval_red_brick", 0),
    "fen": ("brown_mud_leaves_01", 0),
    "cliff": ("cliff_side", 0),
    # What the people wear.
    "linen": ("rough_linen", 0),
    "wool": ("caban", 0),
    "velvet": ("velour_velvet", 0),
    "leather": ("brown_leather", 0),
}
# name: (asset, azimuth in the panorama that ends up behind the castle, how much
# of the way round to use, how much to deepen the clouds)
SKIES = {
    "gloom": ("overcast_soil_puresky", 0.30, 0.5, 1.9),
    "embers": ("the_sky_is_on_fire", 0.668, 0.38, 1.35),
    "tempest": ("kloppenheim_07_puresky", 0.55, 0.5, 1.5),
    "frost": ("mud_road_puresky", 0.45, 0.5, 2.2),
    "dust": ("kloofendal_misty_morning_puresky", 0.5, 0.5, 2.6),
    "fog": ("kloppenheim_02_puresky", 0.2, 0.5, 1.7),
}


def get(url, path):
    if not path.exists():
        req = urllib.request.Request(url, headers=HEADERS)
        path.write_bytes(urllib.request.urlopen(req, timeout=110).read())
    return path


def listing(asset, cache):
    return json.loads(get(API.format(asset), cache / f"{asset}.json").read_text())


def surface(name, cache, out):
    asset, turns = SURFACES[name]
    files = listing(asset, cache)
    img = {}
    for key in ("Diffuse", "nor_gl", "Displacement"):
        f = get(files[key]["1k"]["jpg"]["url"], cache / f"{asset}_{key}.jpg")
        pic = Image.open(f).convert("RGB")
        pic = pic if pic.size == (1024, 1024) else pic.resize((1024, 1024), Image.LANCZOS)
        img[key] = np.asarray(pic, np.float32) / 255
    c = img["Diffuse"]
    # Even out broad light and dark, so the tiling does not show from afar.
    size = c.shape[0]
    low = cv2.resize(c, (64, 64), interpolation=cv2.INTER_AREA)
    low = cv2.GaussianBlur(np.tile(low, (3, 3, 1)), (0, 0), 10)[64:128, 64:128]
    low = cv2.resize(low, (size, size), interpolation=cv2.INTER_CUBIC)
    c = np.clip(c * (0.35 + 0.65 * low.mean((0, 1)) / np.maximum(low, 0.02)), 0, 1)
    h = img["Displacement"].mean(2)
    lo, hi = np.percentile(h, (2, 98))
    h = np.clip((h - lo) / max(hi - lo, 1e-3), 0, 1)
    rgba = np.dstack([c, h])
    n = img["nor_gl"]
    if turns:
        rgba, n = np.rot90(rgba, turns), np.rot90(n, turns)
        n = np.dstack([1 - n[..., 1], n[..., 0], n[..., 2]]) if turns == 1 else n
    save = lambda a, f, m, q: Image.fromarray((a * 255 + 0.5).astype(np.uint8), m).save(f, quality=q, method=5, exact=True)
    # "exact" in save: WebP otherwise drops the colour where the height is 0.
    save(rgba, out / f"{name}.webp", "RGBA", 84)
    save(n, out / f"{name}_n.webp", "RGB", 88)
    print(name, asset, "mean", (c.mean((0, 1)) * 255).astype(int))


def sky(name, cache, out):
    asset, azimuth, span, punch = SKIES[name]
    f = get(listing(asset, cache)["hdri"]["8k"]["hdr"]["url"], cache / f"{asset}_8k.hdr")
    pano = cv2.cvtColor(cv2.imread(str(f), cv2.IMREAD_UNCHANGED), cv2.COLOR_BGR2RGB)
    h, w = pano.shape[:2]
    pano = np.roll(pano, w // 2 - int(azimuth * w), 1)
    # 180 degrees across, from the horizon to 60 above it.
    x0, x1 = int(w * (0.5 - span / 2)), int(w * (0.5 + span / 2))
    y0, y1 = int(h * (90 - 60) / 180), h // 2
    crop = pano[y0:y1, x0:x1]
    crop = cv2.resize(crop, (4096, 1365), interpolation=cv2.INTER_AREA)
    lum = np.maximum(crop.mean(2), 1e-5)
    small = cv2.resize(np.log(lum), (256, 85), interpolation=cv2.INTER_AREA)
    low = cv2.resize(cv2.GaussianBlur(small, (0, 0), 14), (4096, 1365), interpolation=cv2.INTER_CUBIC)
    c = crop * (np.exp(low + (np.log(lum) - low) * punch) / lum)[..., None]
    c = c * 0.36 / np.median(c.mean(2))
    c = c * (1 + c / 9) / (1 + c)
    c = np.clip(c * 1.25, 0, 1) ** (1 / 2.2)
    Image.fromarray((c * 255 + 0.5).astype(np.uint8)).save(out / f"sky_{name}.webp", quality=88, method=5)
    print("sky", name, asset, "sun at", np.unravel_index(pano.mean(2).argmax(), (h, w))[1] / w)


def main():
    cache, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[3:] or [*SURFACES, *(f"sky_{s}" for s in SKIES)]:
        if name.startswith("sky_"):
            sky(name[4:], cache, out)
        else:
            surface(name, cache, out)


main()
