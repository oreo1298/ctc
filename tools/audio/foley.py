#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Every sound that is not music or a voice.

    python3 tools/audio/foley.py RAW_DIR OUT [--only NAME,...]

RAW_DIR holds the CC0 recordings listed in CREDITS.md. Each effect is built in
layers, the way a film mixer would: a transient you hear, a body, a falling sine
you feel, and a tail of debris and open air.
"""
from __future__ import annotations

import argparse
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

import dsp
from dsp import SR, band, cut, fade, mix, noise, secs, soft, speed, sub

RAW = Path()
AIR = ROOM = CAVE = None
FOLDERS = {"bfh1_": "x/bfh", "keys_": "x/mw", "hammer_": "x/mw", "wood_": "x/mw", "metal_": "x/mw", "misc_": "x/mw", "chain_": "x/rpg", "stones_": "x/rpg",
           "item_": "x/rpg", "spell_": "x/rpg", "book_": "x/rpg", "creature_": "x/rpg", "bang_": "x/bang", "cannon_": "x/bang",
           "fw_": "x/bang", "shot_": "x/bang", "crack": "x/wood/wood_impact", "impactwood": "x/wood/wood_impact",
           "impactcrunch": "x/crunch/impcrunch", "splash_": "x/splash", "slime_": "x/splash", "bubble_": "x/splash",
           "loop_": "x/splash", "swish-": "x/swish/swishes", "winch": "x/winch", "sfx100v2_": "x/sfx2", "gong_": "x/gong"}


def src(name: str, frames: int = -1) -> np.ndarray:
    whole = RAW / "raw" / name / "dl"
    if whole.exists():
        return dsp.load(whole, frames)
    folder = next((v for k, v in FOLDERS.items() if name.startswith(k)), "x/sfx1")
    for tail in (".ogg", ".wav", ".mp3.flac"):
        f = RAW / folder / (name + tail)
        if f.exists():
            return dsp.load(f)
    raise SystemExit(f"missing recording: {name}")


def hit(name: str, ratio: float = 1.0, before: float = 0.012, length: float = 9.0) -> np.ndarray:
    """The recording from just before its loudest moment, at full scale."""
    x = src(name)
    e = np.convolve((x ** 2).mean(axis=1), np.ones(256) / 256, "same")
    i = int(np.argmax(e > e.max() * 0.35))
    x = x[max(0, i - secs(before)):][:secs(length)]
    x = x / max(np.abs(x).max(), 1e-6)
    return fade(speed(x, ratio), 0.001, 0.04)


def air(x: np.ndarray, wet: float = -14.0) -> np.ndarray:
    return dsp.reverb(x, AIR, wet)


def done(x: np.ndarray, level: float, tail: float = 0.3) -> np.ndarray:
    x = band(x, 28.0)
    x = dsp.trim(x, -60.0, 0.0005)
    return dsp.limit(fade(dsp.loud(x, level), 0.0005, tail), -1.0)


def scatter(names: list[str], count: int, over: float, seed: int, lo: float = 0.7, hi: float = 1.3,
            curve: float = 2.0) -> np.ndarray:
    """Bits raining down: many small sounds, thinning out."""
    rng = np.random.default_rng(seed)
    out = np.zeros((secs(over + 1.5), 2))
    for _ in range(count):
        t = over * rng.random() ** curve
        x = hit(names[int(rng.integers(len(names)))], float(rng.uniform(lo, hi)), length=0.7)
        x = dsp.pan(x, float(rng.uniform(-0.8, 0.8))) * rng.uniform(0.15, 0.7) * (1.0 - 0.75 * t / over)
        i = secs(t)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out


STONES = [f"bfh1_rock_falling_0{i}" for i in (2, 4, 5, 6, 7, 8)] + ["stones_04", "item_stone_02", "sfx100v2_stones_01", "sfx100v2_stones_03"]
SPLINTERS = [f"wood_falling_0{i}" for i in (1, 3, 6)] + ["bfh1_wood_falling_02", "wood_hit_03", "wood_hit_06"]
SHARDS = [f"bfh1_glass_falling_0{i}" for i in (1, 3, 4)] + ["dishes_02", "dishes_03", "dishes_04"]
R: dict[str, tuple] = {}


def recipe(name: str, count: int = 1, quality: float = 0.4, mono: bool = False):
    def wrap(f):
        R[name] = (f, count, quality, mono)
        return f
    return wrap


# ------------------------------------------------------------------- stone
@recipe("stone_small", 4)
def stone_small(k: int) -> np.ndarray:
    a = hit(["bfh1_rock_falling_08", "bfh1_rock_falling_02", "bfh1_rock_falling_04", "stones_04"][k], [0.9, 0.8, 0.75, 0.85][k])
    b = hit(["bfh1_wood_hit_03", "bfh1_hit_06", "wood_hit_08", "sfx100v2_footstep_wood_03"][k], 0.8)
    return done(air(mix((0, 0, a), (0, -7, band(b, None, 900))), -20), -22, 0.1)


@recipe("stone_medium", 4)
def stone_medium(k: int) -> np.ndarray:
    a = hit(["bfh1_rock_breaking_01", "bfh1_rock_falling_01", "bfh1_rock_falling_03", "rock"][k], [0.7, 0.72, 0.65, 0.9][k])
    b = hit(["slam_03", "bfh1_hit_07", "slam_02", "wood_slam_04"][k], [0.75, 0.8, 0.7, 0.75][k])
    x = mix((0, 0, a), (0, -2, band(b, None, 1500)), (0, -9, sub(95, 48, 0.25)), (0.05, -16, scatter(STONES, 7, 0.5, k)))
    return done(air(x, -18), -18, 0.2)


@recipe("stone_large", 4, 0.45)
def stone_large(k: int) -> np.ndarray:
    a = hit(["bfh1_rock_breaking_01", "impactcrunch05", "bfh1_rock_breaking_02", "impactcrunch04"][k], [0.5, 0.62, 0.5, 0.6][k])
    b = hit(["cannon_01", "slam_02", "cannon_04", "bfh1_hit_02"][k], [0.6, 0.5, 0.55, 0.55][k])
    x = mix((0, 0, a), (0, 1, band(soft(b, 1.6), None, 1400)), (0, -2, sub(110, 36, 0.5)), (0.08, -11, scatter(STONES, 22, 1.3, 40 + k, 0.55, 1.1)))
    return done(air(x, -14), -14, 0.5)


@recipe("stone_break", 5, 0.45)
def stone_break(k: int) -> np.ndarray:
    """A block gives way: crack, then grit."""
    c = hit(["bfh1_rock_breaking_03", "shot_01", "bfh1_breaking_02", "crack04", "bfh1_breaking_03"][k], [0.8, 0.7, 0.7, 0.85, 0.65][k], length=0.6)
    a = hit(["bfh1_rock_breaking_01", "bfh1_rock_breaking_02", "impactcrunch03", "impactcrunch02", "bfh1_rock_falling_03"][k], [0.72, 0.65, 0.7, 0.55, 0.6][k])
    x = mix((0, 0, c), (0.015, 0, a), (0, -5, sub(130, 45, 0.3)), (0.05, -8, scatter(STONES, 18, 0.9, 70 + k, 0.7, 1.4)))
    return done(air(x, -17), -16.5, 0.3)


@recipe("rubble", 4, 0.45)
def rubble(k: int) -> np.ndarray:
    """What keeps coming down after a wall has gone."""
    big = scatter(["bfh1_rock_breaking_01", "bfh1_rock_falling_01", "bfh1_rock_falling_03", "bfh1_rock_breaking_02", "stones_03"], 11, 1.9, 90 + k, 0.45, 0.8, 1.5)
    small = scatter(STONES, 70, 3.0, 95 + k, 0.6, 1.5, 1.7)
    bed = speed(src("cave"), 0.8)[: secs(3.4)]
    bed = dsp.pan(bed, [-0.3, 0.3, -0.1, 0.1][k])
    x = mix((0, 0, big), (0.1, -4, small), (0, -8, fade(bed, 0.2, 1.4)))
    return done(air(x, -15), -19, 1.2)


# -------------------------------------------------------------------- wood
@recipe("wood_small", 4)
def wood_small(k: int) -> np.ndarray:
    a = hit(["wood_hit_04", "wood_hit_08", "wood_hammer_01", "wooden_03"][k], [0.95, 0.9, 0.85, 0.8][k])
    return done(air(a, -20), -23, 0.08)


@recipe("wood_medium", 4)
def wood_medium(k: int) -> np.ndarray:
    a = hit(["wood_slam_03", "wood_slam_01", "wood_close_01", "wood_slam_02"][k], [0.75, 0.7, 0.75, 0.65][k])
    b = hit(["impactwood14", "impactwood23", "impactwood14", "impactwood11"][k], [0.95, 1.0, 0.8, 0.9][k], length=0.7)
    return done(air(mix((0, 0, a), (0, -5, b), (0, -12, sub(120, 60, 0.2))), -18), -19, 0.15)


@recipe("wood_large", 4, 0.45)
def wood_large(k: int) -> np.ndarray:
    a = hit(["impactwood02", "impactwood03", "impactwood24", "impactwood15"][k], [0.85, 0.85, 0.8, 0.85][k])
    x = mix((0, 0, a), (0, -5, sub(100, 42, 0.4)), (0.1, -14, scatter(SPLINTERS, 8, 0.8, 120 + k)))
    return done(air(x, -16), -15, 0.4)


@recipe("wood_break", 5, 0.45)
def wood_break(k: int) -> np.ndarray:
    c = hit(["crack01", "crack03", "crack04", "crack06", "crack09"][k], [0.95, 0.9, 0.95, 0.9, 1.0][k], length=1.6)
    s = hit(["bfh1_wood_breaking_03", "wood_breaking_01", "wood_cracking_02", "wood_cracking_04", "bfh1_wood_breaking_04"][k], 0.85)
    x = mix((0, 0, c), (0, -4, s), (0, -9, sub(140, 60, 0.2)), (0.08, -11, scatter(SPLINTERS, 9, 0.7, 130 + k, 0.8, 1.4)))
    return done(air(x, -18), -17, 0.3)


@recipe("timber", 3, 0.45)
def timber(k: int) -> np.ndarray:
    """A roof or a floor comes down."""
    a = hit(["impactwood06", "impactwood05", "impactwood09"][k], [0.8, 0.8, 0.8][k])
    x = mix((0, 0, a), (0.0, -6, hit("crack08", 0.7)), (0.05, -4, sub(90, 34, 0.6)), (0.3, -12, scatter(SPLINTERS, 26, 2.2, 140 + k, 0.7, 1.3)))
    return done(air(x, -14), -15, 1.0)


@recipe("creak", 5)
def creak(k: int) -> np.ndarray:
    """A load that would rather not be there."""
    start, length, r = [(0.0, 1.5, 0.55), (1.2, 1.4, 0.5), (2.4, 1.6, 0.6), (0.6, 1.0, 0.42), (3.0, 1.2, 0.48)][k]
    x = speed(cut(src("hinge"), start, length, 0.2), r)
    x = mix((0, 0, dsp.shelf(band(x, 90, 4200), 1200, -5)), (0.1, -10, hit("wood_squeak_01", 0.5)))
    return done(air(x, -14), -25, 0.4)


# ------------------------------------------------------------------- metal
@recipe("metal_small", 3)
def metal_small(k: int) -> np.ndarray:
    a = hit(["bfh1_metal_hit_04", "metal_hit_03", "metal_sheet_05"][k], [0.8, 0.8, 0.75][k])
    return done(air(a, -18), -24, 0.1)


@recipe("metal_large", 3)
def metal_large(k: int) -> np.ndarray:
    a = hit(["metal_slam_01", "bfh1_metal_hit_05", "bfh1_metal_hit_02"][k], [0.6, 0.6, 0.55][k])
    b = hit(["metal_sheet_03", "metal_sheet_06", "gong_02"][k], [0.6, 0.65, 0.8][k])
    return done(air(mix((0, 0, a), (0.01, -5, b), (0, -7, sub(120, 55, 0.3))), -14), -17, 0.4)


@recipe("chain", 4)
def chain(k: int) -> np.ndarray:
    a = hit(["chain_01", "chain_02", "chain_03", "metal_falling_01"][k], [0.55, 0.6, 0.5, 0.6][k])
    return done(air(mix((0, 0, a), (0.02, -8, hit("keys_03", 0.55))), -17), -23, 0.2)


@recipe("bell", 3, 0.45)
def bell(k: int) -> np.ndarray:
    """Cast bronze, badly tuned, as a village would have it."""
    f0 = 196.0
    t = np.arange(secs(5.0)) / SR
    x = np.zeros((len(t), 2))
    rng = np.random.default_rng(5)
    hard = [1.0, 0.7, 0.45][k]
    for r, a, d in [(0.5, 0.55, 5.0), (1.0, 0.8, 3.4), (1.19, 0.75, 2.6), (1.5, 0.35, 2.0), (2.0, 0.9, 1.9), (2.52, 0.35, 1.1),
                    (2.67, 0.3, 1.0), (3.01, 0.45, 0.8), (4.1, 0.35, 0.5), (5.43, 0.25, 0.3), (6.8, 0.18, 0.2), (8.2, 0.12, 0.14)]:
        for c in range(2):
            beat = 1.0 + rng.uniform(-0.0012, 0.0012)
            x[:, c] += a * np.sin(2 * np.pi * f0 * r * beat * t + rng.uniform(0, 6)) * np.exp(-t * 2.4 / d) * hard ** (0.35 * r)
    x *= np.clip(t / 0.001, 0, 1)[:, None]
    clapper = band(hit("metal_hit_03", 0.7), 800, 7000)
    return done(air(mix((0, 0, x * 0.4), (0, -9 - 4 * k, clapper)), -13), -17 - 3 * k, 2.0)


# -------------------------------------------------------- thatch, pots, bodies
@recipe("thatch", 3)
def thatch(k: int) -> np.ndarray:
    a = band(speed(src(["paper_03", "paper_04", "book_03"][k]), 0.5), 200, 5200)
    a = a / np.abs(a).max()
    b = hit(["impactwood14", "bfh1_hit_07", "impactwood23"][k], 0.7, length=0.6)
    return done(air(mix((0, 0, a), (0, -5, band(b, None, 700)), (0.1, -14, scatter(SPLINTERS, 6, 0.6, 160 + k, 1.0, 1.7))), -20), -21, 0.3)


@recipe("crockery", 3)
def crockery(k: int) -> np.ndarray:
    a = hit(["bfh1_glass_breaking_03", "bfh1_glass_breaking_04", "bfh1_glass_breaking_01"][k], 0.8)
    return done(air(mix((0, 0, band(a, None, 8000)), (0.04, -6, scatter(SHARDS, 12, 0.8, 170 + k, 0.7, 1.2))), -18), -21, 0.3)


@recipe("body", 4)
def body(k: int) -> np.ndarray:
    """Padded with ermine."""
    a = hit(["bfh1_hit_02", "wood_hit_09", "bfh1_wood_hit_02", "bfh1_hit_07"][k], [0.9, 0.8, 0.8, 0.9][k])
    b = band(speed(src("paper_02"), 0.6), 300, 3500)
    return done(air(mix((0, 0, band(a, None, 1600)), (0.0, -9, b / np.abs(b).max())), -22), -20, 0.1)


@recipe("armour", 3)
def armour(k: int) -> np.ndarray:
    a = hit(["metal_falling_01", "bfh1_metal_falling_01", "metal_falling_02"][k], [0.8, 0.75, 0.6][k])
    b = hit(["pot_02", "pot_01", "dishes_01"][k], 0.6)
    return done(air(mix((0, 0, band(a, 150, 7500)), (0, -3, b), (0.18, -8, hit("bfh1_metal_hit_04", 0.7)), (0.31, -12, hit("metal_hit_03", 0.9))), -17), -20, 0.3)


@recipe("boing", 3)
def boing(k: int) -> np.ndarray:
    a = hit(["spring_01", "spring_02", "spring_07"][k], [0.8, 0.75, 0.6][k])
    return done(air(a, -18), -23, 0.2)


@recipe("fly", 3)
def fly(k: int) -> np.ndarray:
    """A relative leaves the castle."""
    n = secs([0.95, 1.1, 0.85][k])
    t = np.arange(n) / SR
    d = n / SR
    f = np.interp(t, [0, d * 0.25, d], [[500, 1250, 300], [620, 1400, 260], [420, 980, 240]][k])
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.012 * np.sin(2 * np.pi * 7 * t))) / SR
    s = (np.sin(ph) + 0.18 * np.sin(2 * ph)) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.6
    breath = band(noise(d, 7 + k)[:n], 900, 3600) * np.sin(np.pi * t / d)[:, None]
    return done(air(np.repeat(s[:, None], 2, axis=1) * 0.5 + breath * 0.9, -14), -25, 0.1)


# ------------------------------------------------------------------ powder
@recipe("powder", 3, 0.5)
def powder(k: int) -> np.ndarray:
    """The keg. Big and loud was the order."""
    crack = hit(["cannon_03", "bang_05", "cannon_05"][k], 0.75)
    blast = hit("boom", [0.8, 0.72, 0.88][k], length=6.0)
    thump = hit("can1", [0.8, 0.7, 0.9][k], length=3.0)
    x = mix((0, 1, crack), (0, 3, soft(blast, 2.2)), (0, 1, soft(thump, 2.0)), (0, 2, sub(85, 24, 1.3, 4.0)), (0.02, -3, hit("bang_03", 0.55)),
            (0.35, -9, scatter(STONES + SPLINTERS, 60, 2.6, 190 + k, 0.5, 1.2, 1.4)),
            (0.12, -7, fade(speed(src("cave"), 0.6), 0.05, 2.5)))
    x = soft(x / np.abs(x).max() * 1.5, 1.5)
    return done(dsp.reverb(x, CAVE, -11), -8.5, 2.0)


@recipe("far_boom", 1, 0.4)
def far_boom(_k: int) -> np.ndarray:
    """It comes back off the hills."""
    x = band(speed(hit("boom", 0.6, length=6.0), 0.9), 30, 420)
    return done(dsp.reverb(x, CAVE, -4), -21, 2.5)


@recipe("flames", 2)
def flames(k: int) -> np.ndarray:
    """A fire pot bursts."""
    a = hit(["spell_fire_05", "spell_fire_03"][k], [0.75, 0.7][k])
    return done(air(mix((0, 0, a), (0, -3, hit("bfh1_glass_breaking_04", 0.8)), (0, -4, sub(140, 40, 0.5)), (0, -5, hit("fw_05", 0.6))), -16), -16, 0.4)


@recipe("fuse", 1)
def fuse(_k: int) -> np.ndarray:
    n = 2.2
    x = band(noise(n, 3), 2200, 9000) * (0.6 + 0.4 * np.abs(band(noise(n, 4), None, 30)) * 8)
    c = scatter(["item_stone_03", "bfh1_hit_10"], 40, 2.0, 200, 1.2, 2.0, 1.0)
    return done(mix((0, 0, fade(x, 0.05, 0.3)), (0, -14, c)), -27, 0.3)


@recipe("hiss", 2)
def hiss(k: int) -> np.ndarray:
    """Water meets fire."""
    n = secs(1.6)
    t = np.arange(n) / SR
    x = band(noise(1.6, 20 + k)[:n], 1500, 9000) * (np.exp(-t * 3.2) * np.clip(t / 0.03, 0, 1))[:, None]
    return done(air(x, -18), -24, 0.4)


@recipe("whirl", 1)
def whirl(_k: int) -> np.ndarray:
    """The void flask, thinking."""
    n = secs(2.4)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for c in range(2):
        for j, f in enumerate((55, 82.6, 110.4, 165.8)):
            out[:, c] += np.sin(2 * np.pi * f * t * (1 - 0.18 * t / 2.4) + 3 * np.sin(2 * np.pi * (0.9 + j * 0.37) * t + c)) / (j + 1)
    out *= (np.sin(np.pi * t / 2.4) ** 0.7)[:, None]
    return done(dsp.reverb(out + band(noise(2.4, 9)[:n], 200, 900) * np.sin(np.pi * t / 2.4)[:, None], CAVE, -8), -19, 0.8)


# ------------------------------------------------------------------- water
@recipe("splash_big", 3, 0.45)
def splash_big(k: int) -> np.ndarray:
    a = hit(["splash_07", "splash_01", "splash_05"][k], 0.6)
    b = hit("splash_04", [0.8, 0.7, 0.9][k])
    return done(air(mix((0, 0, a), (0, -2, b), (0, -7, sub(110, 50, 0.3)), (0.25, -8, hit("splash_11", 0.8))), -16), -16, 0.5)


@recipe("splash_small", 3)
def splash_small(k: int) -> np.ndarray:
    a = hit(["splash_08", "splash_12", "splash_15"][k], 0.8)
    return done(air(mix((0, 0, a), (0.03, -4, hit(["splash_09", "splash_10", "bubble_02"][k], 0.8))), -20), -23, 0.2)


# ------------------------------------------------------------------ engine
@recipe("ratchet", 4)
def ratchet(k: int) -> np.ndarray:
    """One tooth of the windlass."""
    a = hit(["winch - Marker #7", "winch - Marker #5", "winch - Region #1", "winch - Marker #6"][k], [0.75, 0.7, 0.8, 0.7][k], length=0.32)
    return done(air(mix((0, 0, band(a, 120, 5000)), (0, -5, hit("wooden_02", 0.7))), -20), -26, 0.1)


@recipe("strain", 1, 0.4)
def strain(_k: int) -> np.ndarray:
    """Loop: the arm and the rope under load. The game raises its pitch."""
    h = src("hinge")
    out = np.zeros((secs(7.5), 2))
    rng = np.random.default_rng(12)
    t = 0.0
    while t < 6.6:
        x = speed(cut(h, float(rng.uniform(0, 3.0)), 0.9, 0.3), float(rng.uniform(0.3, 0.46)))
        i = secs(t)
        x = fade(x, 0.25, 0.4)[: len(out) - i]
        out[i:i + len(x)] += dsp.pan(x, float(rng.uniform(-0.4, 0.4))) * rng.uniform(0.5, 1.0)
        t += float(rng.uniform(0.3, 0.6))
    rope = band(noise(7.5, 13), 160, 900) * (0.35 + 0.65 * np.abs(band(noise(7.5, 14), None, 9)) * 12)
    x = band(out, 70, 3800) + rope * 0.35
    return dsp.loud(dsp.loop(x, 6.0, 1.2), -24)


@recipe("swing", 2, 0.45)
def swing(k: int) -> np.ndarray:
    """Three tonnes of rubble pass on the way down."""
    n = secs(1.5)
    t = np.arange(n) / SR
    env = np.exp(-((t - 0.95) / [0.26, 0.3][k]) ** 2)
    w = band(noise(1.5, 30 + k)[:n], 90, 700) + 0.35 * band(noise(1.5, 34 + k)[:n], 700, 2600)
    a = src("whoosh")
    a = fade(a[secs(0.7):secs(2.2)], 0.3, 0.5)
    return done(mix((0, 0, w * env[:, None]), (0.1, -4, a / np.abs(a).max())), -20, 0.2)


@recipe("loose", 3, 0.5)
def loose(k: int) -> np.ndarray:
    """The best moment in the game: the sling lets go."""
    whip = hit(["shot_02", "bang_05", "shot_01"][k], [0.95, 1.1, 1.0][k], length=0.35)
    snap = hit(["wood_cracking_01", "bfh1_wood_breaking_01", "wood_cracking_03"][k], 0.8)
    thud = hit("impactwood02", 0.72, length=1.8)
    x = mix((0, 0, band(whip, 300)), (0.0, -2, snap), (0.012, 0, soft(thud, 1.5)), (0.0, -1, sub(150, 38, 0.55)),
            (0.0, -9, speed(src("sfx100v2_air_02"), 0.6)), (0.09, -8, hit("chain_03", 0.5)), (0.16, -9, hit("wood_slam_03", 0.6)))
    return done(air(x, -13), -12.5, 0.5)


@recipe("settle", 2)
def settle(k: int) -> np.ndarray:
    """The counterweight finds its place again."""
    a = hit(["impactwood15", "impactwood24"][k], 0.7)
    x = mix((0, 0, band(a, None, 1800)), (0.12, -8, hit("chain_01", 0.5)), (0.5, -7, band(hit("impactwood14", 0.6), None, 900)), (0.45, -14, speed(cut(src("hinge"), 0.4, 0.9, 0.3), 0.5)))
    return done(air(x, -17), -21, 0.5)


@recipe("wind", 1, 0.4)
def wind(_k: int) -> np.ndarray:
    """Loop: the air going past a shot. The game bends it with speed."""
    x = band(noise(5.2, 50), 220, 1500, 2) + 0.4 * band(noise(5.2, 51), 1500, 4500)
    x *= 0.75 + 0.25 * np.sin(np.arange(len(x)) / SR * 2 * np.pi * 3.5)[:, None]
    return dsp.loud(dsp.loop(x, 4.0, 1.0), -24)


# --------------------------------------------------------------- the crowd
@recipe("cheer", 2, 0.4)
def cheer(k: int) -> np.ndarray:
    c = fade(speed(src("clap")[secs(4 + 9 * k):secs(9 + 9 * k)], 1.05), 0.08, 2.4)
    v = fade(speed(src("crowd")[secs([18.5, 8.0][k]):secs([23.0, 12.5][k])], 1.12), 0.1, 2.2)
    return done(mix((0, 0, c / np.abs(c).max()), (0, 2, v / np.abs(v).max())), -20, 1.6)


# --------------------------------------------------------------- interface
@recipe("ui_press", 1, 0.4)
def ui_press(_k: int) -> np.ndarray:
    return done(mix((0, 0, hit("wooden_01", 0.95)), (0.03, -10, hit("wood_hit_05", 1.2))), -26, 0.05)


@recipe("ui_pick", 3, 0.4)
def ui_pick(k: int) -> np.ndarray:
    p = hit(["paper_03", "paper_04", "paper_01"][k], 1.3, length=0.3)
    return done(mix((0, -3, p), (0.02, 0, hit("wood_misc_08", 1.1))), -27, 0.05)


@recipe("ui_stone", 3, 0.4)
def ui_stone(k: int) -> np.ndarray:
    return done(air(mix((0, 0, hit(["stones_04", "bfh1_rock_falling_08", "item_stone_01"][k], 0.8)), (0, -5, hit("wood_hit_07", 0.7))), -22), -24, 0.06)


@recipe("ui_open", 1, 0.4)
def ui_open(_k: int) -> np.ndarray:
    return done(dsp.trim(src("mapo"), -40), -26, 0.15)


@recipe("ui_close", 1, 0.4)
def ui_close(_k: int) -> np.ndarray:
    return done(cut(dsp.trim(src("mapc"), -40), 0.3, 0.8, 0.2), -27, 0.15)


@recipe("ui_deny", 1, 0.4)
def ui_deny(_k: int) -> np.ndarray:
    a = hit("wood_hit_08", 0.75)
    return done(mix((0, 0, a), (0.09, -2, a)), -25, 0.05)


@recipe("stamp", 2, 0.45)
def stamp(k: int) -> np.ndarray:
    """The royal seal."""
    x = mix((0, 0, hit("wood_slam_04", [0.75, 0.85][k])), (0, -1, sub(130, 55, 0.18)), (0.0, -8, hit("paper_02", 1.0)), (0.02, -12, hit("slime_10", 0.8)))
    return done(dsp.reverb(x, ROOM, -18), -16, 0.2)


@recipe("curtain", 2, 0.4)
def curtain(k: int) -> np.ndarray:
    n = secs(1.7)
    t = np.arange(n) / SR
    env = np.exp(-((t - [0.6, 0.9][k]) / 0.42) ** 2)
    w = band(noise(1.7, 60 + k)[:n], 250, 2200) * env[:, None]
    rings = scatter(["metal_spring_02", "keys_03"], 12, 1.0, 210 + k, 0.8, 1.2, 1.0)
    return done(dsp.reverb(mix((0, 0, w * 3), (0.2, -20, rings)), ROOM, -14), -25, 0.3)


@recipe("quill", 1, 0.4)
def quill(_k: int) -> np.ndarray:
    n = secs(0.7)
    t = np.arange(n) / SR
    x = band(noise(0.7, 70)[:n], 2600, 8000) * np.clip(np.sin(2 * np.pi * 9 * t + np.sin(2 * np.pi * 2.3 * t)), 0, 1)[:, None]
    return done(x, -34, 0.1)


# ------------------------------------------------ mills, masons and churches
@recipe("mason", 4)
def mason(k: int) -> np.ndarray:
    """Two or three taps of a mallet on a chisel. Nobody is in a hurry."""
    tink = hit(["bfh1_metal_hit_04", "metal_hit_03", "bfh1_metal_hit_04", "metal_hit_03"][k], [1.25, 1.1, 1.35, 1.2][k], length=0.22)
    knock = hit(["wood_hit_08", "bfh1_wood_hit_03", "wooden_02", "wood_hit_08"][k], 1.05, length=0.2)
    grit = band(hit("stones_04", 1.2, length=0.3), 900, 9000)
    tap = mix((0, -8, band(tink, 900, 9000)), (0, 0, band(knock, 160, 4000)), (0.01, -10, grit))
    beats = [(0.0, 0.0), (0.27, -2.0), (0.55, -1.0)][: 2 + k % 2]
    return done(air(mix(*[(t + 0.02 * k, g, speed(tap, 1.0 + 0.03 * i)) for i, (t, g) in enumerate(beats)]), -15), -25, 0.2)


@recipe("rolling", 1, 0.4)
def rolling(_k: int) -> np.ndarray:
    """Loop: a full cask on its way downhill. The game sets speed and size."""
    low = band(noise(9.0, 41), 45, 240) * (0.55 + 0.45 * np.sin(2 * np.pi * 2.3 * np.arange(secs(9.0)) / SR))[:, None]
    slosh = band(noise(9.0, 42), 300, 900) * (0.4 + 0.6 * np.sin(2 * np.pi * 1.1 * np.arange(secs(9.0)) / SR + 1.0) ** 2)[:, None]
    bumps = scatter(["wooden_02", "wood_hit_08", "bfh1_wood_hit_03"], 46, 8.4, 77, 0.45, 0.7, 0.8)
    x = low * 1.0 + slosh * 0.16
    n = min(len(x), len(bumps))
    x[:n] += band(bumps[:n], 60, 2600) * 0.7
    return dsp.limit(dsp.loud(dsp.loop(x, 6.5, 1.5), -22), -3)


@recipe("sails", 1, 0.4)
def sails(_k: int) -> np.ndarray:
    """Loop: four arms going round, one of them without canvas."""
    length, cross, turn = 8.0, 1.0, 8.0
    t = np.arange(secs(length + cross)) / SR
    out = np.zeros((len(t), 2))
    for arm in range(4):
        swell = np.clip(np.cos(2 * np.pi * (t / turn - arm / 4.0)), 0, 1) ** 5
        swish = band(noise(length + cross, 60 + arm), 180, 1100 if arm != 2 else 500)
        out += swish * swell[:, None] * (1.0 if arm != 2 else 0.35)
    h = src("hinge")
    for arm in range(4):
        c = fade(speed(cut(h, 0.4 + 0.7 * arm, 0.9, 0.3), 0.4), 0.2, 0.5)
        i = secs(turn * arm / 4.0 + 0.7)
        c = c[: len(out) - i]
        out[i:i + len(c)] += band(c, 90, 2600) * 0.22
    return dsp.loud(dsp.loop(out, length, cross), -26)


@recipe("organ", 3, 0.45)
def organ(k: int) -> np.ndarray:
    """What an organ says when it is hit: everything at once, then less and less."""
    dur = [2.6, 3.4, 1.6][k]
    notes = [[130.8, 155.6, 185.0, 233.1, 311.1], [98.0, 103.8, 146.8, 174.6, 207.7, 277.2], [261.6, 277.2, 370.0]][k]
    t = np.arange(secs(dur)) / SR
    rng = np.random.default_rng(80 + k)
    x = np.zeros((len(t), 2))
    for f in notes:
        # The bellows run out: pitch and breath go together, not all pipes at once.
        die = rng.uniform(0.45, 0.95) * dur
        wind = np.clip(t / 0.05, 0, 1) * np.clip((die - t) / (die * 0.55), 0, 1)
        phase = 2 * np.pi * np.cumsum(f * (0.93 + 0.07 * wind)) / SR
        pipe = sum(a * np.sin(phase * h + rng.uniform(0, 6)) for h, a in [(1, 1.0), (2, 0.5), (3, 0.34), (4, 0.16), (5, 0.1), (6, 0.06)])
        x += dsp.pan(np.repeat((pipe * wind ** 0.7)[:, None], 2, axis=1), float(rng.uniform(-0.5, 0.5))) * 0.2
    breath = band(noise(dur, 90 + k), 500, 5000) * np.exp(-t / dur * 2.0)[:, None] * 0.12
    clank = band(hit("metal_sheet_03", 0.7, length=1.0), 200, 6000)
    return done(dsp.reverb(mix((0, 0, soft(x + breath, 1.4)), (0, -8, clank)), CAVE, -13), -19, 1.2)


@recipe("scales", 3)
def scales(k: int) -> np.ndarray:
    """A long beam changing its mind."""
    a = speed(cut(src("hinge"), [0.2, 1.5, 2.6][k], 1.3, 0.3), [0.72, 0.62, 0.8][k])
    links = scatter(["chain_01", "chain_02", "chain_03"], 7, 0.9, 130 + k, 0.55, 0.8, 0.5)
    return done(air(mix((0, 0, band(a, 120, 5200)), (0.08, -9, links)), -15), -24, 0.4)


# ----------------------------------------------------- the yellow wind
@recipe("awning", 3)
def awning(k: int) -> np.ndarray:
    """Canvas takes a boulder, thinks about it, and gives it back."""
    n = secs(0.7)
    t = np.arange(n) / SR
    slap = band(noise(0.7, 300 + k)[:n], 140, 2600) * (np.exp(-t * 26) * np.clip(t / 0.004, 0, 1))[:, None]
    f = [92.0, 78.0, 106.0][k]
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.5 * np.exp(-t * 14))) / SR
    skin = np.sin(ph + 0.7 * np.sin(ph * 2)) * np.exp(-t * 7.5) * np.clip(t / 0.006, 0, 1)
    ropes = speed(hit(["chain_01", "wood_cracking_01", "chain_02"][k], 0.7, length=0.5), 0.8)
    snap = band(noise(0.4, 310 + k), 900, 6000)
    ts = np.arange(len(snap)) / SR
    snap = snap * (np.exp(-ts * 40) * np.clip(ts / 0.002, 0, 1))[:, None]
    x = mix((0, 0, slap * 1.6), (0, 0, np.repeat(skin[:, None], 2, axis=1)), (0.03, -16, ropes), (0.17, -9, snap))
    return done(air(x, -16), -18, 0.2)


@recipe("rocket", 3, 0.45)
def rocket(k: int) -> np.ndarray:
    """A firework that has just been told which way is up. It was not listening."""
    d = [1.5, 1.8, 1.3][k]
    n = secs(d)
    t = np.arange(n) / SR
    u = t / d
    jet = band(noise(d, 320 + k)[:n], 320, 7500) * (np.clip(t / 0.03, 0, 1) * (1 - u) ** 0.8)[:, None]
    f = np.interp(u, [0, 0.12, 0.7, 1], [[700, 1500, 2300, 1900], [600, 1250, 2050, 1400], [820, 1800, 2700, 2500]][k])
    ph = 2 * np.pi * np.cumsum(f * (1 + 0.02 * np.sin(2 * np.pi * 23 * t))) / SR
    whistle = np.sin(ph + 0.6 * np.sin(2 * ph)) * np.sin(np.pi * np.clip(u, 0, 1)) ** 0.7
    cough = hit(["fw_05", "spell_fire_03", "fw_02"][k], 0.8, length=0.9)
    x = mix((0, 0, jet * 0.9), (0, -15, np.repeat(whistle[:, None], 2, axis=1)), (0, -3, cough), (0, -8, sub(120, 45, 0.3)))
    return done(air(x, -13), -18, 0.3)


@recipe("glare", 1, 0.4)
def glare(_k: int) -> np.ndarray:
    """Loop: sunlight, in quantity. A thin glassy ring and something frying."""
    length, cross = 7.0, 1.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    ring = np.zeros((n, 2))
    for j, f in enumerate((1318.5, 1975.5, 2637.0, 3951.1)):
        for c in range(2):
            ring[:, c] += np.sin(2 * np.pi * (f + c * 0.7) * t + j) * (0.6 + 0.4 * np.sin(2 * np.pi * (0.13 + 0.07 * j) * t + c)) / (j + 1.5)
    fry = band(noise(length + cross, 330), 2600, 9000)
    pops = np.clip(np.abs(band(noise(length + cross, 331), None, 45)), 0, None)
    fry = fry * (0.25 + 1.4 * (pops / pops.max()) ** 2)
    return dsp.loud(dsp.loop(dsp.reverb(ring * 0.05, ROOM, -10)[:n] + fry * 0.5, length, cross), -28)


@recipe("sand", 1, 0.4)
def sand(_k: int) -> np.ndarray:
    """Loop: a great deal of sand going somewhere."""
    length, cross = 6.0, 1.0
    n = secs(length + cross)
    hiss_ = band(noise(length + cross, 340)[:n], 1400, 7800)
    weight = band(noise(length + cross, 341)[:n], 90, 420)
    slow = np.abs(band(noise(length + cross, 342)[:n], None, 2.2))
    slow = 0.55 + 0.6 * slow / slow.max()
    return dsp.loud(dsp.loop((hiss_ * 0.7 + weight * 0.8) * slow, length, cross), -24)


@recipe("gust", 1, 0.4)
def gust(_k: int) -> np.ndarray:
    """Loop: the yellow wind with its shoulder to the canvas. Sand in it, too."""
    length, cross = 9.0, 1.5
    n = secs(length + cross)
    t = np.arange(n) / SR
    low = band(noise(length + cross, 350)[:n], 90, 520)
    grit = band(noise(length + cross, 351)[:n], 2600, 8500)
    howl = np.zeros((n, 2))
    for j, f in enumerate((310.0, 467.0)):
        sway = np.sin(2 * np.pi * (2 + j) / length * t + j)
        howl += band(noise(length + cross, 352 + j)[:n], f * 0.94, f * 1.06, 3) * (0.55 + 0.45 * sway)[:, None]
    flap = np.clip(np.sin(2 * np.pi * 6.0 * t + 2.2 * np.sin(2 * np.pi * 0.9 * t)), 0, 1) ** 5
    cloth = band(noise(length + cross, 356)[:n], 220, 1500) * flap[:, None]
    x = low * 0.8 + howl * 2.2 + grit * 0.12 + cloth * 0.35
    return dsp.loud(dsp.loop(x, length, cross), -24)


@recipe("desert", 1, 0.35)
def desert(_k: int) -> np.ndarray:
    """Nothing for miles, and all of it is moving. Insects; one distant goat bell."""
    length, cross = 26.0, 3.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    w = band(noise(length + cross, 360)[:n], 110, 640)
    slow = np.abs(band(noise(length + cross, 361)[:n], None, 0.3))
    w = w * (0.35 + 0.9 * slow / slow.max())
    grit = band(noise(length + cross, 362)[:n], 3000, 8000) * (0.2 + slow / slow.max())
    # Cicadas: a dry rattle that swells, stops, and is answered from the other side.
    bugs = np.zeros((n, 2))
    for j, (f, side, rate) in enumerate(((4300, -0.6, 3), (5100, 0.7, 2), (3700, 0.2, 5))):
        x = band(noise(length + cross, 363 + j)[:n], f * 0.93, f * 1.07, 3)
        x *= (np.clip(np.sin(2 * np.pi * (27 + 6 * j) * t), 0, 1) * np.clip(np.sin(2 * np.pi * rate / length * t + 1.9 * j), 0, 1) ** 0.6)[:, None]
        bugs += dsp.pan(x, side)
    x = w * 0.9 + grit * 0.1 + bugs * 0.55
    rng = np.random.default_rng(366)
    tin = band(hit("bfh1_metal_hit_04", 1.5, length=0.6), 900, 6000)
    for at in (4.1, 4.9, 5.4, 15.2, 16.3, 17.0, 17.4):
        i = secs(at + rng.uniform(-0.1, 0.1))
        x[i:i + len(tin)] += dsp.pan(tin, -0.45) * 0.02 * rng.uniform(0.6, 1.0)
    return dsp.loop(dsp.loud(dsp.limit(x, -6.0), -31), length, cross)


# ------------------------------------------------------------- the cold
def ping(freqs: list[float], length: float, decay: float, seed: int) -> np.ndarray:
    """What a slab of ice says about itself when it is tapped."""
    t = np.arange(secs(length)) / SR
    rng = np.random.default_rng(seed)
    out = np.zeros((len(t), 2))
    for j, f in enumerate(freqs):
        y = np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-t * decay * (1.0 + 0.45 * j))
        out += dsp.pan(np.stack([y, y], 1), float(rng.uniform(-0.5, 0.5))) / (1.0 + 0.6 * j)
    return fade(out, 0.0004, 0.02)


def sing(top: float, low: float, length: float, seed: int) -> np.ndarray:
    """A crack running through a frozen lake: the high notes get here first."""
    t = np.arange(secs(length)) / SR
    f = low + (top - low) * np.exp(-t * 26.0 / length)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(2 * np.pi * np.cumsum(f * 1.507) / SR + 1.0)
    y = y * np.exp(-t * 4.6 / length)
    x = np.stack([y, np.roll(y, secs(0.0004 + 0.0002 * (seed % 3)))], 1)
    return fade(x, 0.002, 0.05)


def crunch(length: float, count: int, seed: int, lo: float = 900.0, hi: float = 5200.0, curve: float = 1.0) -> np.ndarray:
    """Cold snow being stood on: a great many very small collapses."""
    rng = np.random.default_rng(seed)
    n = secs(length + 0.05)
    x = np.zeros((n, 2))
    for _ in range(count):
        i = secs(length * rng.random() ** curve)
        m = secs(rng.uniform(0.002, 0.008))
        g = rng.normal(0, 1, (m, 1)) * np.hanning(m)[:, None] * rng.uniform(0.2, 1.0) ** 2
        x[i:i + m] += g[: n - i] * [[rng.uniform(0.5, 1.0), rng.uniform(0.5, 1.0)]]
    return band(x, lo, hi)


def whump(length: float, seed: int, lo: float = 40.0, hi: float = 260.0) -> np.ndarray:
    t = np.arange(secs(length)) / SR
    x = band(noise(length, seed)[: len(t)], lo, hi)
    return x / np.abs(x).max() * (np.minimum(t / 0.012, 1.0) * np.exp(-t * 7.0 / length))[:, None]


@recipe("ice_small", 5)
def ice_small(k: int) -> np.ndarray:
    a = hit(SHARDS[k], [1.5, 1.7, 1.35, 1.6, 1.8][k], length=0.5)
    b = ping([[2310, 3870, 6100], [2750, 4420, 7050], [1980, 3240, 5230], [2540, 4010, 6630], [3050, 4900]][k], 0.35, 22.0, 500 + k)
    return done(air(mix((0, -4, band(a, 700)), (0, -9, b)), -17), -24, 0.1)


@recipe("ice_medium", 4)
def ice_medium(k: int) -> np.ndarray:
    a = hit(["bfh1_rock_falling_05", "bfh1_rock_falling_06", "stones_04", "bfh1_rock_falling_07"][k], [1.25, 1.35, 1.2, 1.3][k], length=0.7)
    b = ping([[870, 1490, 2380, 3700], [940, 1620, 2510], [790, 1310, 2260, 3420], [1010, 1730, 2840]][k], 0.6, 13.0, 510 + k)
    c = hit(SHARDS[(k + 2) % 6], 1.2, length=0.6)
    return done(air(mix((0, 0, band(a, 180)), (0.002, -8, b), (0.015, -11, band(c, 900))), -16), -20, 0.15)


@recipe("ice_large", 3)
def ice_large(k: int) -> np.ndarray:
    a = hit(["sfx100v2_stones_01", "bfh1_rock_falling_02", "sfx100v2_stones_03"][k], [0.95, 0.9, 1.0][k], length=1.2)
    b = ping([[410, 690, 1130, 1820], [370, 640, 1010, 1710], [450, 720, 1190]][k], 1.0, 8.0, 520 + k)
    return done(air(mix((0, 0, a), (0, -2, whump(0.5, 523 + k, 45, 180)), (0.003, -7, b), (0.05, -16, sing(3600, 420, 0.7, k))), -14), -17, 0.3)


@recipe("ice_break", 5)
def ice_break(k: int) -> np.ndarray:
    """A block of it lets go: the crack, the note, and then the washing-up."""
    a = band(hit(["wood_cracking_01", "bfh1_glass_breaking_01", "bfh1_rock_breaking_01", "wood_cracking_02", "bfh1_glass_breaking_02"][k], [1.5, 0.9, 1.3, 1.6, 0.85][k], length=0.8), 260)
    b = sing([5200, 4400, 6100, 4800, 5600][k], [620, 540, 700, 480, 590][k], 0.45, k)
    c = scatter(SHARDS, 16, 0.9, 530 + k, 1.1, 2.0)
    return done(air(mix((0, 0, a), (0, -16, b), (0.03, -4, band(c, 800)), (0, -5, whump(0.3, 535 + k, 70, 300))), -14), -18, 0.3)


@recipe("lake", 3)
def lake(k: int) -> np.ndarray:
    """The hand's thickness of ice reports on its situation."""
    a = sing([7200, 5600, 8400][k], [170, 130, 210][k], [2.0, 2.6, 1.7][k], k)
    b = sing([5200, 6900, 4800][k], [230, 190, 260][k], 1.4, k + 1)
    c = band(hit("bfh1_rock_falling_06", 0.6, length=1.0), 60, 2400)
    return done(dsp.reverb(mix((0, 0, a), (0.21 + 0.1 * k, -5, b), (0, -4, c)), CAVE, -9), -18, 0.8)


@recipe("snow_hit", 5)
def snow_hit(k: int) -> np.ndarray:
    a = whump(0.32, 540 + k, 60, [340, 300, 380, 320, 360][k])
    b = crunch(0.16, 90, 545 + k, curve=1.6)
    return done(mix((0, 0, a), (0.004, -5, b / np.abs(b).max())), -24, 0.08)


@recipe("snow_large", 3)
def snow_large(k: int) -> np.ndarray:
    """A mattress the size of a barn, dropped by somebody who meant it."""
    a = whump(1.0, 550 + k, 32, 210)
    b = crunch(0.7, 420, 553 + k, 500, 4200, 1.8)
    t = np.arange(secs(1.6)) / SR
    c = band(noise(1.6, 556 + k)[: len(t)], 500, 5200) * (np.minimum(t / 0.05, 1) * np.exp(-t * 3.4))[:, None]
    return done(air(mix((0, 0, a), (0.01, -7, b / np.abs(b).max()), (0.03, -21, c / np.abs(c).max() * 2.0)), -18), -17, 0.4)


@recipe("snow_crack", 1)
def snow_crack(_k: int) -> np.ndarray:
    """The slope has heard you."""
    a = band(hit("cannon_02", 0.55, length=2.4), 30, 900)
    b = band(hit("wood_cracking_01", 0.8, length=0.8), 300, 6000)
    c = whump(1.8, 560, 28, 130)
    return done(dsp.reverb(mix((0, -3, a), (0, -3, b), (0.09, -7, speed(b, 0.8)), (0.02, 0, c)), CAVE, -10), -15, 1.0)


@recipe("avalanche", 1, 0.4)
def avalanche(_k: int) -> np.ndarray:
    """Loop: the hill, on its way to have a word."""
    length, cross = 8.0, 1.5
    n = secs(length + cross)
    slow = np.abs(band(noise(length + cross, 563)[:n], None, 1.6))
    slow = 0.6 + 0.6 * slow / slow.max()
    low = band(noise(length + cross, 564)[:n], 26, 130)
    mid = band(noise(length + cross, 565)[:n], 160, 900)
    top = band(noise(length + cross, 566)[:n], 1500, 7000)
    lumps = scatter(["bfh1_rock_falling_02", "sfx100v2_stones_01", "stones_04"], 70, length + 0.6, 567, 0.3, 0.55, 1.0)[:n]
    x = low / low.std() * 1.0 + mid / mid.std() * 0.42 + top / top.std() * 0.13
    x = x * slow
    x[: len(lumps)] += band(lumps, 40, 700) / lumps.std() * 0.35
    return dsp.limit(dsp.loud(dsp.loop(x, length, cross), -20), -2)


@recipe("sledge", 1, 0.4)
def sledge(_k: int) -> np.ndarray:
    """Loop: a house going south. Two runners, dry snow, and a sideboard."""
    length, cross = 7.0, 1.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    a = band(noise(length + cross, 570)[:n], 700, 5200) * (0.75 + 0.25 * np.sin(2 * np.pi * 3 / length * t))[:, None]
    b = band(noise(length + cross, 571)[:n], 60, 260) * (0.6 + 0.4 * np.sin(2 * np.pi * 13 / length * t) ** 2)[:, None]
    c = scatter(["wooden_02", "wood_hit_08", "bfh1_wood_hit_03"], 30, length + 0.4, 572, 0.6, 1.0, 1.0)[:n]
    d = scatter(["dishes_02", "dishes_03"], 14, length, 573, 0.8, 1.1, 1.0)[:n]
    x = a / a.std() * 0.5 + b / b.std() * 0.7
    x[: len(c)] += c / c.std() * 0.22
    x[: len(d)] += d / d.std() * 0.05
    h = src("hinge")
    for j, at in enumerate((0.8, 2.9, 5.1)):
        q = band(fade(speed(cut(h, 0.4 + 0.7 * j, 0.8, 0.3), 0.55), 0.1, 0.3), 120, 2200)
        x[secs(at): secs(at) + len(q)] += q / q.std() * 0.16
    return dsp.limit(dsp.loud(dsp.loop(x, length, cross), -22), -3)


@recipe("drip", 5)
def drip(k: int) -> np.ndarray:
    t = np.arange(secs(0.16)) / SR
    f0 = [720, 910, 640, 1060, 820][k]
    f = f0 * (1.0 + 1.1 * np.clip((t - 0.012) / 0.06, 0, 1) ** 1.5)
    y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 42.0) * np.minimum(t / 0.002, 1)
    tick = crunch(0.01, 6, 580 + k, 2500, 9000)
    return done(air(mix((0, 0, np.stack([y, y], 1)), (0, -10, tick / max(np.abs(tick).max(), 1e-6))), -12), -30, 0.05)


@recipe("dig", 4)
def dig(k: int) -> np.ndarray:
    """In goes the shovel. Out comes some of it."""
    t = np.arange(secs(0.42)) / SR
    a = band(noise(0.45, 590 + k)[: len(t)], 900, [5200, 4600, 5600, 5000][k]) * (np.clip(t / 0.09, 0, 1) ** 1.5 * np.exp(-np.clip(t - 0.09, 0, 9) * 16))[:, None]
    b = crunch(0.3, 160, 594 + k)
    tin = band(hit("bfh1_metal_hit_04", 0.9 + 0.1 * k, length=0.2), 700, 5000)
    return done(air(mix((0, 0, a / np.abs(a).max()), (0, -5, b / np.abs(b).max()), (0.05, -25, tin), (0.55, -8, whump(0.25, 598 + k, 70, 420)), (0.56, -14, crunch(0.2, 70, 599 + k) * 3)), -20), -23, 0.1)


@recipe("gong", 2, 0.45)
def gong(k: int) -> np.ndarray:
    """It was hung there so that nobody would ever hit it."""
    x = src(["gong_f", "gong_fff"][k])[: secs(7.0)]
    return done(air(x / np.abs(x).max(), -18), -17, 3.0)


def beast(ratio: float, grit: float, seed: int) -> np.ndarray:
    """The bear is played by the same sheep, from much further down."""
    x = speed(src("baa"), ratio)
    x = x / np.abs(x).max()
    t = np.arange(len(x)) / SR
    rattle = 0.6 + 0.4 * np.clip(np.sin(2 * np.pi * (23 + seed % 5) * t + 1.5 * np.sin(2 * np.pi * 3.1 * t)), -0.6, 1)
    e = np.sqrt(np.convolve((x ** 2).mean(1), np.ones(2048) / 2048, "same"))[:, None]
    breath = band(noise(len(x) / SR + 0.05, seed)[: len(x)], 160, 1500)
    x = dsp.soft(x * (1.0 + grit), 1.6) * rattle[:, None] + breath / breath.std() * e * 0.4
    return band(x, 45, 3600) + 0.8 * band(x, 45, 190)


@recipe("bear_grumble", 3)
def bear_grumble(k: int) -> np.ndarray:
    """Asleep, and would like to stay that way."""
    return done(air(band(beast([0.24, 0.2, 0.27][k], 1.0, 610 + k), 40, 1300), -14), -21, 0.4)


@recipe("bear_roar", 2)
def bear_roar(k: int) -> np.ndarray:
    a = beast([0.42, 0.36][k], 5.0, 614 + k)
    b = beast([0.31, 0.28][k], 4.0, 616 + k)
    return done(dsp.reverb(mix((0, 0, a), (0.05, -3, b)), CAVE, -14), -15, 0.6)


@recipe("bear_snore", 1, 0.35)
def bear_snore(_k: int) -> np.ndarray:
    """Loop: rent."""
    length, cross = 9.0, 1.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    beat = (t % 4.5) / 4.5
    in_ = np.sin(np.pi * np.clip(beat / 0.36, 0, 1)) ** 1.5
    out_ = np.sin(np.pi * np.clip((beat - 0.46) / 0.4, 0, 1)) ** 1.5
    flap = np.clip(np.sin(2 * np.pi * np.cumsum(24 + 9 * in_) / SR), 0, 1) ** 3
    a = band(noise(length + cross, 620)[:n], 110, 720) * (flap * in_)[:, None]
    b = band(noise(length + cross, 621)[:n], 260, 1700) * out_[:, None] * 0.32
    return dsp.loud(dsp.loop(a + b, length, cross), -27)


@recipe("snowfield", 1, 0.35)
def snowfield(_k: int) -> np.ndarray:
    """Wind with nothing to stop it, a lake thinking aloud, and once, something else."""
    length, cross = 30.0, 3.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    slow = np.abs(band(noise(length + cross, 630)[:n], None, 0.25))
    slow = slow / slow.max()
    x = band(noise(length + cross, 631)[:n], 90, 480) * (0.3 + 0.9 * slow)
    for j, f in enumerate((262.0, 392.0, 523.0)):
        sway = 0.5 + 0.5 * np.sin(2 * np.pi * (2 + j) / length * t + 2.1 * j)
        x += band(noise(length + cross, 632 + j)[:n], f * 0.965, f * 1.035, 3) * (sway * slow[:, 0] ** 0.7)[:, None] * (1.9 - 0.4 * j)
    x += band(noise(length + cross, 636)[:n], 4200, 9500) * 0.05 * (0.3 + slow)
    x = x / x.std()
    far = np.zeros((n + secs(6.0), 2))
    for at, top, low, side in ((5.2, 5200, 190, -0.6), (5.9, 4100, 240, -0.4), (19.4, 6100, 160, 0.7)):
        q = dsp.pan(sing(top, low, 1.9, int(at)), side)
        far[secs(at): secs(at) + len(q)] += q * 0.5
    # A long way off, and only being sociable.
    m = secs(3.4)
    u = np.arange(m) / m
    f = 330 + 190 * np.clip(u / 0.22, 0, 1) ** 0.6 - 70 * np.clip((u - 0.6) / 0.4, 0, 1) ** 1.5 + 5 * np.sin(2 * np.pi * 5.2 * u * 3.4)
    ph = 2 * np.pi * np.cumsum(f) / SR
    howl = (np.sin(ph) + 0.25 * np.sin(2 * ph) + 0.08 * np.sin(3 * ph)) * np.sin(np.pi * u ** 0.8) ** 0.8
    howl = np.stack([howl, howl], 1)
    far[secs(12.6): secs(12.6) + m] += dsp.pan(howl, 0.35) * 0.7
    k = speed(howl, 1.12)
    far[secs(14.4): secs(14.4) + len(k)] += dsp.pan(k, 0.6) * 0.35
    far = dsp.reverb(far, dsp.room(3.2, 0.06, 1900.0, 9), -1)[:n]
    x += band(far, 120, 3000) * 1.1
    return dsp.loop(dsp.loud(dsp.limit(x * 0.05, -9.0), -31), length, cross)


# ----------------------------------------------------------------- the fen
SLIME = [f"slime_{i:02d}" for i in range(1, 15)]


def blub(length: float, count: int, seed: int, lo: float, hi: float, size: float = 1.0) -> np.ndarray:
    """Gas coming up through something thick: each bubble is a short rising note with a wet edge."""
    rng = np.random.default_rng(seed)
    out = np.zeros((secs(length + 0.6), 2))
    for i in range(count):
        n = secs(float(rng.uniform(0.05, 0.16)) * size)
        t = np.arange(n) / SR
        f = float(rng.uniform(lo, hi)) * np.exp(np.linspace(0, float(rng.uniform(0.5, 1.1)), n))
        x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * (26 / size)) * np.minimum(t / 0.004, 1)
        x = np.repeat(x[:, None], 2, axis=1) + band(noise(n / SR + 0.01, seed * 50 + i)[:n], lo * 2, hi * 5) * np.exp(-t * 60)[:, None] * 0.18
        at = secs(length * float(rng.random()) ** 1.3)
        out[at:at + n] += dsp.pan(x, float(rng.uniform(-0.5, 0.5))) * float(rng.uniform(0.35, 1.0))
    return out


@recipe("gas", 3)
def gas(k: int) -> np.ndarray:
    """The bog, excusing itself."""
    x = mix((0, 0, blub(1.5, [16, 11, 20][k], 700 + k, 60, 210, 1.7)), (0.05, -5, hit(["bubble_01", "bubble_03", "slime_04"][k], 0.45)),
            (0.1, -17, fade(band(noise(1.6, 704 + k), 300, 1500), 0.4, 0.9)))
    return done(air(x, -14), -22, 0.6)


@recipe("whoomp", 2, 0.45)
def whoomp(k: int) -> np.ndarray:
    """It was not going to say so twice. Blue flame: all shove and no crack."""
    n = secs(1.7)
    t = np.arange(n) / SR
    swell = np.minimum(t / 0.07, 1) * np.exp(-t * 2.6)
    roar = band(noise(1.71, 710 + k)[:n], 50, 620) * (swell * (1 + 0.35 * np.sin(2 * np.pi * (17 - 4 * t) * t)))[:, None]
    x = mix((0, 0, roar / np.abs(roar).max()), (0.02, 0, sub([92, 80][k], 27, 1.1)), (0.03, -5, band(hit(["cannon_04", "cannon_01"][k], 0.42), None, 700)),
            (0.15, -9, fade(speed(src("fire")[secs(1):secs(3.2)], 0.7), 0.1, 1.6)), (0.5, -13, blub(1.4, 14, 712 + k, 70, 240, 1.6)))
    return done(dsp.reverb(soft(x, 1.3), CAVE, -15), -13.5, 0.9)


@recipe("flood", 1, 0.45)
def flood(_k: int) -> np.ndarray:
    """A lake, on hearing that the gate is open."""
    length = 11.0
    n = secs(length)
    t = np.arange(n) / SR
    env = np.minimum(t / 0.35, 1) * (0.42 + 0.58 * np.exp(-t / 2.2)) * np.clip((length - t) / 5.0, 0, 1)
    slow = np.abs(band(noise(length + 0.1, 720)[:n], None, 2.2))
    slow = 0.6 + 0.7 * slow / slow.max()
    low = band(noise(length + 0.1, 721)[:n], 38, 190)
    mid = band(noise(length + 0.1, 722)[:n], 260, 1700)
    top = band(noise(length + 0.1, 723)[:n], 2200, 8000)
    x = (low / low.std() + mid / mid.std() * 0.5 + top / top.std() * 0.12) * slow * env[:, None] * 0.16
    w = np.resize(src("loop_water_02"), (n, 2)) * np.minimum(t / 1.5, 1)[:, None] * np.clip((length - t) / 3.0, 0, 1)[:, None]
    x = mix((0, 0, x), (0, -4, w / np.abs(w).max() * 0.5), (0.05, 0, hit("splash_07", 0.42)), (0.6, -5, hit("splash_01", 0.38)),
            (0.0, -2, sub(80, 30, 1.0)), (1.0, -9, scatter(SPLINTERS, 16, 6.0, 724, 0.5, 0.9, 1.2)), (3.0, -10, blub(6.5, 60, 725, 90, 400, 1.3)))
    return done(air(x, -13), -17, 2.2)


@recipe("kettle", 1)
def kettle(_k: int) -> np.ndarray:
    """Something under the floor is coming to the boil."""
    n = secs(2.2)
    t = np.arange(n) / SR
    up = (t / 2.2) ** 1.6
    steam = band(noise(2.21, 730)[:n], 1700, 7500) * (0.05 + 0.6 * up)[:, None]
    f = 620 + 420 * up + 14 * np.sin(2 * np.pi * 7 * t)
    note = np.sin(2 * np.pi * np.cumsum(f) / SR) * up ** 2 * 0.10
    x = mix((0, 0, steam), (0, 0, np.repeat(note[:, None], 2, axis=1)), (0, -3, blub(2.0, 44, 731, 90, 320, 1.1)), (0.9, -8, band(noise(1.3, 732), 40, 130) * np.linspace(0, 1, secs(1.3))[:, None]))
    return done(air(x, -16), -23, 0.12)


@recipe("geyser", 2, 0.45)
def geyser(k: int) -> np.ndarray:
    """On the hour."""
    n = secs(2.3)
    t = np.arange(n) / SR
    env = np.minimum(t / 0.03, 1) * np.where(t < 1.15, 1.0, np.exp(-(t - 1.15) * 3.4)) * (1 + 0.25 * np.sin(2 * np.pi * 11 * t))
    jet = band(noise(2.31, 740 + k)[:n], 420, 6800) * 0.5 + band(noise(2.31, 742 + k)[:n], 60, 300) * 1.5
    rain = scatter(["splash_08", "splash_12", "splash_15", "splash_09"], 34, 1.6, 744 + k, 0.8, 1.6, 0.8)
    x = mix((0, 0, jet / np.abs(jet).max() * env[:, None]), (0, -1, hit(["splash_05", "splash_07"][k], 0.55)), (0, -3, sub(120, 42, 0.5)), (0.9, -8, rain))
    return done(air(x, -14), -16, 0.7)


@recipe("bog", 3)
def bog(k: int) -> np.ndarray:
    """Something has gone in, and the bog is considering whether to keep it."""
    a = hit(["slime_02", "slime_07", "slime_11"][k], [0.42, 0.38, 0.45][k])
    b = hit(["splash_04", "splash_11", "splash_05"][k], 0.45)
    x = mix((0, 0, band(b, None, 1800)), (0.02, 0, a), (0, -4, sub(85, 38, 0.35)), (0.35, -6, blub(1.3, 14, 750 + k, 55, 190, 1.9)))
    return done(air(x, -16), -17.5, 0.5)


@recipe("going_under", 2, 0.45)
def going_under(k: int) -> np.ndarray:
    """A house goes down one step, with everything in it."""
    groan = speed(cut(src("hinge"), [0.0, 2.2][k], 1.5, 0.3), [0.3, 0.26][k])
    suck = hit(["slime_05", "slime_09"][k], 0.3)
    x = mix((0, 0, band(groan, 45, 1400)), (0.1, -3, suck), (0.3, -4, sub(62, 26, 1.8)), (0.4, -7, blub(2.4, 40, 760 + k, 50, 170, 2.1)),
            (0.2, -9, scatter(SPLINTERS + ["dishes_02", "dishes_03"], 14, 1.8, 762 + k, 0.6, 1.1)))
    return done(air(x, -14), -17, 0.9)


@recipe("paddle", 3)
def paddle(k: int) -> np.ndarray:
    """One foot, about the size of a barn door."""
    a = hit(["splash_01", "splash_05", "splash_07"][k], [0.42, 0.4, 0.45][k])
    x = mix((0, 0, sub(58, 24, 0.6)), (0.03, -2, band(a, None, 2600)), (0.1, -8, hit(["slime_03", "slime_08", "slime_12"][k], 0.4)), (0.0, -10, band(hit("slam_02", 0.35), None, 400)))
    return done(air(x, -13), -16.5, 0.6)


@recipe("turtle", 2)
def turtle(k: int) -> np.ndarray:
    """In goes the head. It has been doing this since before there was a king."""
    skin = speed(cut(src("hinge"), [1.0, 3.0][k], 0.9, 0.2), [0.24, 0.21][k])
    n = secs(1.5)
    t = np.arange(n) / SR
    puff = band(noise(1.51, 770 + k)[:n], 140, 900) * (np.sin(np.pi * np.clip(t / 1.4, 0, 1)) ** 2)[:, None]
    x = mix((0, -4, band(skin, 40, 700)), (0.1, 0, puff / np.abs(puff).max()), (0.55, -3, band(hit("wood_slam_02", 0.4), None, 600)))
    return done(dsp.reverb(x, CAVE, -13), -19, 0.5)


def frog(low: float, croaks: int, seed: int) -> np.ndarray:
    """A pulse train with a mouth round it. Nobody has complained about the likeness."""
    rng = np.random.default_rng(seed)
    out = np.zeros((secs(0.34 * croaks + 0.3), 2))
    for c in range(croaks):
        n = secs(0.17)
        t = np.arange(n) / SR
        rate = float(rng.uniform(62, 74)) * (1 + 0.25 * t / 0.17)
        pulse = np.clip(np.sin(2 * np.pi * np.cumsum(rate) / SR), 0, 1) ** 8
        x = pulse * (np.sin(2 * np.pi * low * t) + 0.55 * np.sin(2 * np.pi * low * 2.6 * t)) * np.sin(np.pi * t / 0.17) ** 0.6
        i = secs(0.34 * c + float(rng.uniform(0, 0.03)))
        out[i:i + n] += np.repeat(x[:, None], 2, axis=1)
    return out


@recipe("fen", 1, 0.35)
def fen(_k: int) -> np.ndarray:
    """Night on the water: frogs who have been told, a bittern who has not, and a bell under a lake."""
    length, cross = 32.0, 3.0
    n = secs(length + cross)
    rng = np.random.default_rng(780)
    slow = np.abs(band(noise(length + cross, 781)[:n], None, 0.22))
    slow = slow / slow.max()
    reeds = band(noise(length + cross, 782)[:n], 900, 4200) * (0.12 + 0.75 * slow ** 1.5)
    lap = np.resize(band(src("loop_water_01"), 120, 1500), (n, 2))
    x = reeds / reeds.std() * 0.24 + lap / lap.std() * 0.26 * (0.6 + 0.5 * slow)
    far = np.zeros((n, 2))
    # They answer one another across the lake, and stop when it is interesting.
    at = 0.6
    while at < length:
        if not 13.5 < at < 17.5:
            who = int(rng.integers(5))
            f = frog([340, 420, 510, 290, 620][who], int(rng.integers(2, 5)), int(rng.integers(1 << 30)))
            i = secs(at)
            far[i:i + len(f)] += dsp.pan(f, [-0.7, 0.5, 0.8, -0.3, 0.1][who])[: n - i] * float(rng.uniform(0.3, 1.0))
        at += float(rng.exponential(0.85))
    for t0 in (6.0, 7.6, 9.2, 24.5, 26.2):
        m = secs(0.75)
        t = np.arange(m) / SR
        boom = np.sin(2 * np.pi * np.cumsum(118 + 16 * np.sin(np.pi * t / 0.75)) / SR) * np.sin(np.pi * t / 0.75) ** 2
        far[secs(t0):secs(t0) + m] += dsp.pan(np.repeat(boom[:, None], 2, axis=1), -0.5) * 0.3
    for t0 in (15.0, 16.4):
        m = secs(4.0)
        t = np.arange(m) / SR
        bell = sum(a * np.sin(2 * np.pi * 174.6 * r * t) * np.exp(-t * d) for r, a, d in ((0.5, 0.5, 0.7), (1, 1, 0.9), (1.19, 0.7, 1.2), (1.5, 0.4, 1.5), (2, 0.5, 1.9), (2.74, 0.2, 3)))
        far[secs(t0):secs(t0) + m] += dsp.pan(np.repeat(band(bell[:, None], 60, 900), 2, axis=1), 0.3) * 0.28
    for t0 in (3.4, 11.8, 20.2, 29.0):
        b = blub(0.8, 5, int(t0 * 10), 80, 260, 1.5)
        far[secs(t0):secs(t0) + len(b)] += b[: n - secs(t0)] * 0.35
    far = far * 0.5 + dsp.reverb(far, dsp.room(2.6, 0.05, 2400.0, 13), -1)[:n]
    x += band(far, 70, 4200) * 1.5
    return dsp.loop(dsp.loud(dsp.limit(x * 0.05, -9.0), -30), length, cross)


# --------------------------------------------------------------- the works
def tin(length: float, seed: int, low: float = 90.0, count: int = 26) -> np.ndarray:
    """A great deal of sheet metal, being made to join in."""
    rng = np.random.default_rng(seed)
    t = np.arange(secs(length)) / SR
    out = np.zeros((len(t), 2))
    for _ in range(count):
        f = low * float(rng.uniform(1.0, 26.0)) ** 0.9
        a = float(rng.uniform(0.3, 1.0)) / (1.0 + f / 900.0)
        d = float(rng.uniform(2.0, 9.0)) * (1.0 + f / 2500.0)
        for c in range(2):
            out[:, c] += a * np.sin(2 * np.pi * f * (1 + rng.uniform(-0.002, 0.002)) * t + rng.uniform(0, 6)) * np.exp(-t * d)
    return out / np.abs(out).max()


@recipe("drop_hammer", 3, 0.45)
def drop_hammer(k: int) -> np.ndarray:
    """A hammer the size of a cow. After it, everything else in the building."""
    face = hit(["hammer_01", "hammer_03", "tools_05"][k], [0.42, 0.45, 0.4][k])
    slab = hit(["metal_slam_01", "bfh1_metal_hit_05", "bfh1_metal_hit_02"][k], 0.38)
    ring = band(tin(1.6, 800 + k, 150.0, 18), 180, 3600)
    x = mix((0, 1, face), (0, 0, soft(slab, 1.8)), (0, 2, sub(78, 26, 0.75, 5.0)), (0.0, -11, ring), (0.0, -4, hit("cannon_04", 0.5)),
            (0.09, -13, scatter(["dishes_02", "dishes_03", "keys_03", "metal_falling_01"], 22, 0.9, 804 + k, 0.8, 1.4, 1.2)), (0.05, -12, scatter(STONES, 16, 1.1, 808 + k, 0.6, 1.1)))
    return done(dsp.reverb(soft(x / np.abs(x).max() * 1.3, 1.3), CAVE, -14), -13, 0.8)


@recipe("catch", 2)
def catch(k: int) -> np.ndarray:
    """Somebody has let go of the hammer."""
    x = mix((0, 0, hit("winch - Marker #5", 0.55, length=0.3)), (0.02, -4, hit(["chain_01", "chain_03"][k], 0.45)), (0.06, -9, hit("swish-7", 0.35)))
    return done(air(x, -16), -22, 0.2)


@recipe("pour", 2, 0.45)
def pour(k: int) -> np.ndarray:
    """Half a ton of bronze goes to look at the floor below."""
    length = 3.6
    n = secs(length)
    t = np.arange(n) / SR
    env = np.minimum(t / 0.25, 1) * np.where(t < 1.7, 1.0, np.exp(-(t - 1.7) * 1.7))
    slow = np.abs(band(noise(length + 0.1, 820 + k)[:n], None, 7.0))
    roar = band(noise(length + 0.1, 822 + k)[:n], 45, 520) * (0.5 + slow / slow.max())
    fry = band(noise(length + 0.1, 824 + k)[:n], 2600, 9500) * np.clip((t - 0.5) / 0.6, 0, 1)[:, None]
    x = mix((0, 0, roar / np.abs(roar).max() * env[:, None]), (0, -13, fry / np.abs(fry).max() * env[:, None]), (0, -4, hit("chain_02", 0.4)),
            (0.15, -3, speed(cut(src("hinge"), 0.4, 1.0, 0.3), 0.28)), (0.35, -5, blub(2.2, 26, 826 + k, 45, 150, 2.2)), (0.5, -2, sub(66, 28, 1.6)),
            (0.5, -8, scatter(["spell_fire_03", "spell_fire_05"], 6, 1.8, 828 + k, 0.5, 0.8, 1.0)))
    return done(dsp.reverb(x, CAVE, -14), -15, 1.0)


@recipe("sizzle", 4)
def sizzle(k: int) -> np.ndarray:
    """Something hot has met something that was not."""
    n = secs(0.9)
    t = np.arange(n) / SR
    rng = np.random.default_rng(830 + k)
    pops = (rng.random((n, 1)) < 0.0016).astype(float) * rng.uniform(0.4, 1.0, (n, 1))
    fat = band(noise(0.91, 834 + k)[:n], 2400, 10000) * 0.5 + band(np.repeat(pops, 2, axis=1), 1500, 8000) * 5.0
    return done(air(mix((0, 0, fat * (np.exp(-t * 4.0) * np.minimum(t / 0.01, 1))[:, None]), (0, -12, sub(150, 70, 0.12))), -18), -26, 0.2)


@recipe("dough", 3)
def dough(k: int) -> np.ndarray:
    """It is coming up. The floor above is the first to hear."""
    n = secs(1.9)
    t = np.arange(n) / SR
    stretch = speed(cut(src("hinge"), [0.2, 1.6, 3.0][k], 1.2, 0.3), [0.34, 0.3, 0.38][k])
    hum = band(noise(1.91, 840 + k)[:n], 60, 240) * (np.sin(np.pi * t / 1.9) ** 0.8)[:, None]
    x = mix((0, 0, hum / np.abs(hum).max()), (0.05, -5, band(stretch, 60, 1500)), (0.15, -4, blub(1.4, 9, 843 + k, 70, 170, 2.6)), (0.3, -7, hit(["slime_06", "slime_10", "slime_13"][k], 0.4)))
    return done(air(x, -16), -21, 0.5)


@recipe("loaf", 1, 0.45)
def loaf(_k: int) -> np.ndarray:
    """A crust, eleven feet across, making up its mind."""
    rng = np.random.default_rng(850)
    n = secs(2.8)
    out = np.zeros((n + secs(0.5), 2))
    for _ in range(150):
        i = secs(float(rng.random()) ** 1.5 * 2.6)
        m = secs(float(rng.uniform(0.004, 0.022)))
        c = band(noise(m / SR + 0.01, int(rng.integers(1 << 20)))[:m], float(rng.uniform(500, 1800)), 9000) * np.exp(-np.arange(m) / m * 5)[:, None]
        out[i:i + m] += dsp.pan(c, float(rng.uniform(-0.7, 0.7))) * float(rng.uniform(0.2, 1.0))
    t = np.arange(n) / SR
    steam = band(noise(2.81, 851)[:n], 900, 6500) * (np.minimum(t / 0.05, 1) * np.exp(-t * 1.8))[:, None]
    x = mix((0, 0, out / np.abs(out).max()), (0, -7, steam / np.abs(steam).max()), (0, -2, sub(90, 45, 0.6)), (0.02, -6, hit("bfh1_wood_breaking_01", 0.5)))
    return done(air(x, -15), -18, 0.7)


@recipe("pump", 4)
def pump(k: int) -> np.ndarray:
    """Down on this side, up on that one, and nobody say anything."""
    squeak = speed(src(["wood_squeak_01", "wood_squeak_02"][k % 2]), [0.5, 0.55, 0.45, 0.6][k])[: secs(0.5)]
    n = secs(0.62)
    t = np.arange(n) / SR
    gush = band(noise(0.63, 860 + k)[:n], 350, 3800) * (np.sin(np.pi * t / 0.62) ** 1.4)[:, None]
    x = mix((0, -9, fade(squeak / np.abs(squeak).max(), 0.02, 0.15)), (0.08, -5, gush / np.abs(gush).max()), (0.0, -3, hit(["wooden_02", "wood_hit_08", "wood_slam_02", "wooden_03"][k], 0.45)), (0.1, -10, blub(0.4, 4, 864 + k, 120, 400, 1.0)))
    return done(air(x, -17), -25, 0.15)


@recipe("pump_dry", 1)
def pump_dry(_k: int) -> np.ndarray:
    """It draws, and draws, and there is nobody there."""
    x = np.zeros((secs(3.0), 2))
    for i, at in enumerate((0.0, 0.75, 1.65)):
        n = secs(0.55)
        t = np.arange(n) / SR
        flap = 0.4 + 0.6 * np.clip(np.sin(2 * np.pi * (34 - 9 * i) * t * (1 - 0.35 * t)), 0, 1)
        suck = band(noise(0.56, 870 + i)[:n], 260, 2100) * (np.sin(np.pi * t / 0.55) ** 0.8 * flap)[:, None]
        x[secs(at):secs(at) + n] += suck / np.abs(suck).max() * (1 - 0.25 * i)
    x = mix((0, 0, x), (0, -7, speed(cut(src("hinge"), 0.2, 1.4, 0.3), 0.5)), (0.2, -8, blub(1.9, 10, 874, 90, 300, 1.4)), (2.4, -9, hit("bubble_02", 0.7)))
    return done(air(x, -16), -21, 0.4)


@recipe("bent", 3)
def bent(k: int) -> np.ndarray:
    """A cast-iron ball has been called away in the middle of something."""
    n = secs(0.9)
    t = np.arange(n) / SR
    f = np.array([190, 240, 160][k]) * (1 + 1.4 * np.minimum(t / 0.5, 1) ** 2) + 9 * np.sin(2 * np.pi * 11 * t)
    whine = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.4 * np.sin(4.02 * np.pi * np.cumsum(f) / SR)) * np.sin(np.pi * t / 0.9) ** 1.3
    x = mix((0, -3, np.repeat(whine[:, None], 2, axis=1)), (0.0, -8, band(tin(0.9, 880 + k, 130.0, 16), 200, 5000)), (0.02, -5, hit(["metal_spring_01", "metal_spring_02", "metal_sheet_02"][k], 0.6)))
    return done(air(x, -14), -20, 0.3)


@recipe("unmagnet", 1, 0.45)
def unmagnet(_k: int) -> np.ndarray:
    """It loses interest, all at once, in everything it was holding."""
    n = secs(1.8)
    t = np.arange(n) / SR
    f = 24 + 86 * np.exp(-t * 2.2)
    hum = sum(np.sin(2 * np.pi * np.cumsum(f * r) / SR) * a for r, a in ((1, 1.0), (2.01, 0.6), (3.0, 0.3), (5.02, 0.15))) * np.exp(-t * 1.7)
    x = mix((0, 0, np.repeat(hum[:, None], 2, axis=1) * 0.5), (0.03, -4, scatter(["metal_falling_01", "keys_03", "chain_01", "bfh1_metal_falling_02"], 26, 1.2, 884, 0.6, 1.1, 1.3)), (0, -4, hit("metal_slam_01", 0.5)))
    return done(air(x, -14), -17, 0.6)


@recipe("lodestone", 1, 0.4)
def lodestone(_k: int) -> np.ndarray:
    """Loop: a stone, wanting things."""
    length, cross = 10.0, 2.0
    t = np.arange(secs(length + cross)) / SR
    out = np.zeros((len(t), 2))
    for c in range(2):
        for f, a, w in ((49.0, 1.0, 0.31), (49.7, 0.9, 0.17), (98.4, 0.5, 0.41), (147.5, 0.28, 0.23), (246.0, 0.10, 0.53), (393.0, 0.05, 0.37)):
            out[:, c] += a * np.sin(2 * np.pi * f * t + c * 0.7) * (0.75 + 0.25 * np.sin(2 * np.pi * w * t + f))
    ticks = scatter(["keys_03", "metal_hit_03", "item_coins_02"], 34, 11.0, 888, 1.5, 2.6, 1.0)[: len(t)]
    out[: len(ticks)] += band(ticks, 2000, 9000) * 0.35
    return dsp.limit(dsp.loud(dsp.loop(out, length, cross), -25), -3)


@recipe("bellows", 4)
def bellows(k: int) -> np.ndarray:
    """In. Out. She is a big girl."""
    n = secs(1.05)
    t = np.arange(n) / SR
    u = t / 1.05
    wind_in = band(noise(1.06, 890 + k)[:n], 220, 1500) * (np.sin(np.pi * np.clip(u / 0.55, 0, 1)) ** 1.5)[:, None]
    out = band(noise(1.06, 894 + k)[:n], 90, 700) * (np.sin(np.pi * np.clip((u - 0.45) / 0.55, 0, 1)) ** 1.2)[:, None]
    hide = speed(cut(src("hinge"), 0.3 + 0.9 * k, 0.6, 0.2), 0.45)
    x = mix((0, -4, wind_in / np.abs(wind_in).max()), (0, 0, out / np.abs(out).max()), (0.05, -11, band(hide, 100, 1800)), (0.5, -10, band(hit("wood_slam_02", 0.4), None, 500)))
    return done(air(x, -15), -26, 0.25)


@recipe("dragon_breath", 2, 0.45)
def dragon_breath(k: int) -> np.ndarray:
    """Tin, bellows and lamp oil. From in front one would not think to ask."""
    n = secs(2.4)
    t = np.arange(n) / SR
    env = np.minimum(t / 0.06, 1) * np.where(t < 1.1, 1.0, np.exp(-(t - 1.1) * 3.0))
    flutter = 1 + 0.45 * np.sin(2 * np.pi * (23 - 5 * t) * t) * np.abs(np.sin(2 * np.pi * 3.1 * t))
    fire = band(noise(2.41, 900 + k)[:n], 55, 1500) * (env * flutter)[:, None]
    throat = np.zeros((n, 2))
    for f, q in ((118, 14), (236, 10), (410, 12), (760, 9)):
        throat += band(noise(2.41, 902 + k + f)[:n], f * (1 - 1 / q), f * (1 + 1 / q), 3) * env[:, None] * 3.0
    roar = speed(src(["creature_roar_01", "creature_roar_03"][k]), [0.42, 0.45][k])[: secs(2.0)]
    x = mix((0, 0, soft(fire / np.abs(fire).max(), 1.8)), (0, -5, throat / np.abs(throat).max()), (0, -4, fade(roar / np.abs(roar).max(), 0.03, 0.6)), (0, 0, sub(88, 30, 0.9)),
            (0.0, -14, tin(1.8, 906 + k, 70.0)), (0.05, -8, fade(speed(src("fire")[secs(1):secs(4)], 0.8), 0.1, 1.2)))
    return done(dsp.reverb(soft(x, 1.3), CAVE, -14), -12.5, 0.8)


@recipe("dragon_sneeze", 1, 0.45)
def dragon_sneeze(_k: int) -> np.ndarray:
    """She was left out in the cold. Everything not riveted comes along."""
    n = secs(0.5)
    t = np.arange(n) / SR
    ah = band(noise(0.51, 910)[:n], 300, 1900) * (t / 0.5)[:, None] ** 2
    m = secs(1.1)
    v = np.arange(m) / SR
    choo = band(noise(1.11, 911)[:m], 500, 7500) * (np.minimum(v / 0.006, 1) * np.exp(-v * 6.5))[:, None]
    nose = band(noise(1.11, 912)[:m], 150, 600) * (np.minimum(v / 0.01, 1) * np.exp(-v * 5.0))[:, None]
    x = mix((0, -9, ah / np.abs(ah).max()), (0.5, 0, choo / np.abs(choo).max()), (0.5, 0, nose / np.abs(nose).max()), (0.5, -2, sub(130, 48, 0.4)), (0.5, -7, tin(1.8, 913, 110.0)),
            (0.62, -8, scatter(["metal_falling_01", "keys_03", "dishes_03", "bfh1_metal_falling_02"], 20, 1.3, 914, 0.7, 1.2, 1.3)))
    return done(air(x, -14), -15, 0.6)


@recipe("dragon_puff", 1, 0.45)
def dragon_puff(_k: int) -> np.ndarray:
    """All of the frightening goes out of her at once. It takes a while."""
    n = secs(3.4)
    t = np.arange(n) / SR
    rate = 46 * np.exp(-t * 0.75) + 5
    flap = np.clip(np.sin(2 * np.pi * np.cumsum(rate) / SR), 0, 1) ** 1.6
    wheeze = band(noise(3.41, 920)[:n], 170, 1300) * ((0.25 + flap) * np.exp(-t * 0.75))[:, None]
    f = 300 * np.exp(-t * 0.55) + 6 * np.sin(2 * np.pi * 5 * t)
    whistle = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 0.9) * (0.4 + 0.6 * flap)
    x = mix((0, 0, wheeze / np.abs(wheeze).max()), (0, -13, np.repeat(whistle[:, None], 2, axis=1)), (0.1, -8, speed(cut(src("hinge"), 0.5, 1.6, 0.4), 0.33)), (2.7, -6, hit("metal_sheet_05", 0.5)), (2.75, -7, hit("wood_slam_02", 0.4)))
    return done(air(x, -14), -18, 0.6)


@recipe("pebble", 3)
def pebble(k: int) -> np.ndarray:
    """Tonk."""
    x = mix((0, 0, hit(["wooden_01", "wooden_03", "wood_hit_02"][k], [1.25, 1.1, 1.35][k])), (0.0, -6, hit("item_stone_03", 1.1)), (0.21, -12, hit("item_stone_01", 1.3)), (0.33, -18, hit("item_stone_01", 1.45)))
    return done(air(x, -17), -20, 0.1)


@recipe("forges", 1, 0.35)
def forges(_k: int) -> np.ndarray:
    """After dark in the slag country. Nobody has gone home: four smithies, none of them in time."""
    length, cross = 32.0, 3.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    slow = np.abs(band(noise(length + cross, 931)[:n], None, 0.3))
    slow = slow / slow.max()
    # Every furnace in the valley, breathing at its own pace.
    low = band(noise(length + cross, 932)[:n], 38, 150) * (0.55 + 0.45 * np.sin(2 * np.pi * 9 / length * t))[:, None]
    mid = band(noise(length + cross, 933)[:n], 160, 520) * (0.30 + 0.70 * slow)
    x = low / low.std() * 0.55 + mid / mid.std() * 0.33 + band(noise(length + cross, 934)[:n], 2500, 8000) * 0.02 * (0.4 + slow)
    c = np.resize(band(src("fire"), 900, 7000), (n, 2))
    x += c / c.std() * 0.05
    far = np.zeros((n + secs(4.0), 2))
    rng = np.random.default_rng(935)
    for who, (beat, first, rest, ratio, side, g) in enumerate(((0.62, 1.0, 9, 1.0, -0.7, 0.8), (0.47, 8.5, 6, 1.32, 0.6, 0.55), (0.90, 14.0, 7, 0.72, 0.2, 0.9), (0.55, 22.0, 8, 1.12, -0.3, 0.5))):
        for turn in range(3):
            at = first + turn * 11.3
            for j in range(rest):
                if at + 0.6 > length:
                    break
                q = hit(["hammer_02", "hammer_04", "metal_hit_03", "hammer_01"][who], ratio * float(rng.uniform(0.97, 1.03)), length=0.8)
                q = dsp.pan(q, side) * g * float(rng.uniform(0.6, 1.0)) * (0.45 if j % 2 else 1.0)
                i = secs(at)
                far[i:i + len(q)] += q
                at += beat * float(rng.uniform(0.96, 1.05)) * (0.6 if j % 2 else 1.0)
    # And the big one, over the hill, which you feel first.
    for at in (5.0, 10.0, 15.0, 20.0, 25.0, 30.0):
        q = mix((0, 0, sub(62, 27, 0.8)), (0, -8, band(hit("metal_slam_01", 0.4), None, 900)))
        i = secs(at)
        far[i:i + len(q)] += dsp.pan(q, 0.4) * 1.1
    far = far * 0.16 + dsp.reverb(far, dsp.room(3.0, 0.07, 1700.0, 14), -3)[: len(far)]
    x += band(far, 34, 2400)[:n] * 0.8
    return dsp.loop(dsp.loud(dsp.limit(x * 0.05, -9.0), -30), length, cross)


# ------------------------------------------------------------ up in the weather
def roll(length: float, seed: int, claps: int = 5, hi: float = 420.0, slow: float = 0.7) -> np.ndarray:
    """Thunder on its way round the hills: one push after another, each from further off."""
    rng = np.random.default_rng(seed)
    n = secs(length)
    t = np.arange(n) / SR
    env = np.zeros(n)
    at = 0.0
    for i in range(claps):
        rise, die = float(rng.uniform(0.03, 0.16)), float(rng.uniform(0.35, 1.0))
        u = t - at
        env += np.where(u > 0, np.minimum(u / rise, 1) * np.exp(-np.maximum(u - rise, 0) / die), 0) * (1.0 - 0.11 * i) * float(rng.uniform(0.5, 1.0))
        at += float(rng.uniform(0.18, slow))
    low = band(noise(length + 0.1, seed + 1)[:n], 24, 130)
    mid = band(noise(length + 0.1, seed + 2)[:n], 130, hi)
    x = low / low.std() * 0.5 + mid / mid.std() * 0.34 * np.exp(-t / (length * 0.33))[:, None]
    return fade(x * env[:, None], 0.004, length * 0.35)


@recipe("thunder", 3, 0.5)
def thunder(k: int) -> np.ndarray:
    """It was looking for the highest thing standing."""
    rng = np.random.default_rng(1000 + k)
    n = secs(0.55)
    t = np.arange(n) / SR
    tear = np.zeros((n, 2))
    # The tear before the bang: a great many small cracks on their way down.
    for _ in range(70):
        i = int(n * rng.random() ** 1.6)
        m = min(n - i, secs(float(rng.uniform(0.004, 0.03))))
        if m > 32:
            g = rng.normal(size=(m, 2)) * np.exp(-np.linspace(0, 6, m))[:, None]
            tear[i:i + m] += dsp.pan(g, float(rng.uniform(-0.5, 0.5))) * float(rng.uniform(0.3, 1.0))
    tear = band(tear * np.exp(-t * 3.2)[:, None], 500, 9000)
    crack = hit(["shot_03", "bang_05", "cannon_05"][k], [0.85, 0.7, 0.8][k], length=1.2)
    x = mix((0, -2, tear / np.abs(tear).max()), (0.03, 0, soft(crack, 2.0)), (0.03, 3, sub(70, 22, 1.5, 4.0)),
            (0.08, 1, roll(5.2, 1010 + 7 * k, 7, 520.0)), (0.05, -4, soft(hit("boom", [0.7, 0.62, 0.78][k], length=5.0), 1.6)))
    x = soft(x / np.abs(x).max() * 1.4, 1.4)
    return done(dsp.reverb(x, CAVE, -9), -10.5, 2.5)


@recipe("brewing", 2, 0.4)
def brewing(k: int) -> np.ndarray:
    """The sky clears its throat. One has about a second and a half."""
    length = 2.6
    n = secs(length)
    t = np.arange(n) / SR
    x = roll(length, 1040 + 5 * k, 6, 300.0, 0.4)
    hair = band(noise(length + 0.1, 1050 + k)[:n], 3200, 9500) * (np.clip(t / 1.5, 0, 1) ** 3 * np.exp(-np.maximum(t - 1.5, 0) * 9))[:, None]
    return done(dsp.reverb(mix((0, 0, x), (0, -21, hair / np.abs(hair).max())), CAVE, -8), -20, 0.9)


@recipe("static", 3)
def static(k: int) -> np.ndarray:
    """Everybody's hair goes up, and it settles on somebody."""
    rng = np.random.default_rng(1060 + k)
    n = secs(0.5)
    x = np.zeros((n, 2))
    for _ in range(34):
        i = int(n * rng.random() ** 1.3 * 0.9)
        m = min(n - i, secs(float(rng.uniform(0.002, 0.009))))
        if m > 16:
            x[i:i + m] += rng.normal(size=(m, 2)) * np.exp(-np.linspace(0, 5, m))[:, None] * float(rng.uniform(0.2, 1.0))
    t = np.arange(n) / SR
    hum = np.repeat((np.sign(np.sin(2 * np.pi * 100 * t)) * np.sin(np.pi * t / 0.5) ** 2)[:, None], 2, axis=1)
    return done(air(mix((0, 0, band(x, 1700, 11000)), (0, -17, band(hum, 180, 2600))), -18), -29, 0.1)


@recipe("earthed", 2)
def earthed(k: int) -> np.ndarray:
    """Down the rod, down the chain, and into the ground without a word to anybody."""
    n = secs(0.9)
    t = np.arange(n) / SR
    f = np.interp(t, [0, 0.35, 0.9], [2600, 420, 180]) * (1.0 + 0.06 * k)
    ph = 2 * np.pi * np.cumsum(f) / SR
    zing = np.sin(ph + 1.8 * np.sin(ph * 1.41)) * np.exp(-t * 5.5)
    fizz = band(noise(0.91, 1070 + k)[:n], 1800, 9000) * np.exp(-t * 6.0)[:, None]
    links = scatter(["chain_01", "chain_02", "chain_03"], 8, 0.5, 1074 + k, 0.8, 1.5, 1.0)
    return done(air(mix((0, -9, np.repeat(zing[:, None], 2, axis=1)), (0, -4, fizz / np.abs(fizz).max()), (0.02, -5, links)), -15), -22, 0.3)


@recipe("post_in", 3)
def post_in(k: int) -> np.ndarray:
    """Thoop."""
    d = [0.5, 0.58, 0.46][k]
    n = secs(d)
    t = np.arange(n) / SR
    f = np.interp(t / d, [0, 0.22, 1], [[150, 420, 880], [130, 370, 760], [170, 470, 980]][k])
    ph = 2 * np.pi * np.cumsum(f) / SR
    lips = np.sin(ph + 0.5 * np.sin(2 * ph)) * np.exp(-t * 7) * np.clip(t / 0.006, 0, 1)
    draw = band(noise(d + 0.01, 1080 + k)[:n], 280, 3400) * (np.sin(np.pi * np.clip(t / d, 0, 1)) ** 0.6 * np.exp(-t * 3))[:, None]
    flap = hit(["metal_close_01", "pot_01", "pot_02"][k], 0.8, length=0.4)
    return done(air(mix((0, 0, np.repeat(lips[:, None], 2, axis=1)), (0, -3, draw / np.abs(draw).max()), (0.2, -9, flap)), -15), -20, 0.12)


@recipe("post_out", 3)
def post_out(k: int) -> np.ndarray:
    """Phut. Somebody's name is on it. And the little bell, for service."""
    n = secs(0.35)
    t = np.arange(n) / SR
    puff = band(noise(0.36, 1090 + k)[:n], 160, 3000) * (np.clip(t / 0.004, 0, 1) * np.exp(-t * 15))[:, None]
    ph = 2 * np.pi * np.cumsum(np.interp(t, [0, 0.12, 0.35], [520, 170, 90])) / SR
    pop = np.repeat((np.sin(ph) * np.exp(-t * 14))[:, None], 2, axis=1)
    ting = np.arange(secs(1.3)) / SR
    f0 = [2093.0, 2093.0, 1976.0][k]
    bell = sum(a * np.sin(2 * np.pi * f0 * r * ting) * np.exp(-ting * d) for r, a, d in ((1, 1.0, 4.0), (2.76, 0.5, 7.0), (5.4, 0.25, 12.0)))
    return done(air(mix((0, 1, puff / np.abs(puff).max()), (0, 0, pop), (0.16, -13, np.repeat(bell[:, None], 2, axis=1))), -14), -19, 0.4)


@recipe("post", 1)
def post(_k: int) -> np.ndarray:
    """Loop: thirty stone of granite, going round a bend at the speed of a letter."""
    length, cross = 3.0, 0.8
    n = secs(length + cross)
    t = np.arange(n) / SR
    rush = band(noise(length + cross + 0.1, 1100)[:n], 240, 2600)
    out = rush / rush.std() * 0.22 * (0.7 + 0.3 * np.sin(2 * np.pi * 4 / length * t))[:, None]
    rng = np.random.default_rng(1101)
    at = 0.0
    while at < length + cross - 0.3:
        q = hit(["pot_01", "metal_sheet_02", "metal_hit_04", "pot_02"][int(rng.integers(4))], float(rng.uniform(0.5, 0.85)), length=0.3)
        i = secs(at)
        m = min(len(q), n - i)
        out[i:i + m] += band(q, 140, 3600)[:m] * float(rng.uniform(0.35, 0.9))
        at += float(rng.uniform(0.07, 0.17))
    return dsp.limit(dsp.loud(dsp.loop(air(out, -14)[:n], length, cross), -22), -3)


@recipe("tock", 4)
def tock(k: int) -> np.ndarray:
    """Tick is the even ones."""
    x = mix((0, 0, hit(["wooden_02", "wooden_03", "wood_hit_08", "wooden_02"][k], [0.62, 0.55, 0.62, 0.52][k], length=0.25)), (0, -6, hit("keys_03", 0.5, length=0.2)),
            (0.0, -6, sub(130 if k % 2 == 0 else 105, 70, 0.12)), (0.045, -13, hit("winch - Marker #5", 0.9, length=0.12)))
    return done(air(x, -15), -25, 0.08)


@recipe("whirr", 1)
def whirr(_k: int) -> np.ndarray:
    """It is about to strike. It has to run up to it."""
    d = 1.5
    n = secs(d)
    t = np.arange(n) / SR
    out = np.zeros((n + secs(0.4), 2))
    rng = np.random.default_rng(1110)
    at = 0.0
    while at < d - 0.05:
        q = hit(["winch - Marker #5", "winch - Marker #6", "keys_03"][int(rng.integers(3))], float(rng.uniform(1.1, 1.4)), length=0.06)
        i = secs(at)
        out[i:i + len(q)] += q * (0.4 + 0.6 * at / d)
        at += 0.055 - 0.02 * at / d
    wheel = band(noise(d, 1111)[:n], 700, 2400) * (np.sin(np.pi * t / d) ** 0.5 * (0.6 + 0.4 * np.sin(2 * np.pi * 17 * t)))[:, None]
    return done(air(mix((0, 0, out), (0, -10, wheel / np.abs(wheel).max()), (1.38, -2, hit("tools_05", 0.7, length=0.3))), -16), -24, 0.15)


@recipe("strike", 3, 0.45)
def strike(k: int) -> np.ndarray:
    """The hour, more or less, from inside a case the size of a church."""
    f0 = [130.8, 116.5, 138.6][k]
    t = np.arange(secs(4.6)) / SR
    x = np.zeros((len(t), 2))
    rng = np.random.default_rng(1120 + k)
    # A coiled gong: low, close partials that beat against one another.
    for r, a, d in ((1.0, 0.9, 2.6), (1.52, 0.7, 2.2), (2.04, 1.0, 1.9), (2.93, 0.55, 1.4), (3.51, 0.5, 1.2), (4.77, 0.35, 0.8), (6.3, 0.25, 0.5), (8.9, 0.15, 0.3)):
        for c in range(2):
            wob = 1.0 + float(rng.uniform(-0.004, 0.004))
            x[:, c] += a * (np.sin(2 * np.pi * f0 * r * t) + 0.7 * np.sin(2 * np.pi * f0 * r * wob * t)) * np.exp(-t * 2.2 / d)
    x *= np.clip(t / 0.002, 0, 1)[:, None]
    return done(dsp.reverb(mix((0, 0, x / np.abs(x).max()), (0, -9, band(hit("hammer_01", 0.6), 200, 4000)), (0, -8, sub(90, 45, 0.5))), CAVE, -13), -17, 1.8)


@recipe("cuckoo", 2)
def cuckoo(k: int) -> np.ndarray:
    """Two bellows and two pipes. It has been getting this wrong for sixty years."""
    out = np.zeros((secs(1.7), 2))
    for i, (at, f0, d) in enumerate(((0.0, [659.0, 698.0][k], 0.32), (0.44, [523.0, 548.0][k], 0.55))):
        n = secs(d)
        t = np.arange(n) / SR
        env = np.clip(t / 0.03, 0, 1) * np.clip((d - t) / 0.07, 0, 1)
        # The second bellows has a hole in it.
        f = f0 * (1 - 0.03 * np.exp(-t * 30)) * (1.0 - (0.10 * np.clip((t - 0.25) / 0.3, 0, 1) ** 2 if i else 0.0))
        ph = 2 * np.pi * np.cumsum(f) / SR
        pipe = np.sin(ph) + 0.22 * np.sin(3 * ph) + 0.1 * np.sin(2 * ph)
        chiff = band(noise(d + 0.01, 1130 + 2 * k + i)[:n], f0 * 1.4, f0 * 5) * (env * (0.25 + np.exp(-t * 40)))[:, None]
        j = secs(at)
        out[j:j + n] += np.repeat((pipe * env)[:, None], 2, axis=1) * 0.5 + chiff * 0.5
        flap = hit("book_03", 1.3, length=0.2) * 0.25
        out[j:j + len(flap)] += flap
    return done(air(out, -12), -21, 0.2)


@recipe("run_down", 1)
def run_down(_k: int) -> np.ndarray:
    """The mainspring has waited for this. After that, nobody knows what time it is."""
    n = secs(1.7)
    t = np.arange(n) / SR
    rate = 14 + 46 * np.exp(-t * 1.5)
    twang = np.sin(2 * np.pi * np.cumsum(170 + 520 * np.exp(-t * 2.6) + 60 * np.sin(2 * np.pi * np.cumsum(rate) / SR)) / SR) * np.exp(-t * 2.1)
    bits = scatter(["keys_03", "metal_falling_01", "item_coins_02", "chain_01"], 16, 1.4, 1140, 0.7, 1.4, 1.2)
    x = mix((0, -5, hit("spring_01", 0.45)), (0.05, -3, np.repeat(twang[:, None], 2, axis=1)), (0.15, -5, bits), (0, -3, hit("metal_slam_01", 0.6)), (1.75, -6, hit("wooden_02", 0.5)), (2.5, -11, hit("wooden_03", 0.45)))
    return done(air(x, -14), -18, 0.4)


@recipe("doors", 3)
def doors(k: int) -> np.ndarray:
    """A small pair of painted doors. Whoever is behind them has been told to smile."""
    x = mix((0, -7, fade(speed(src(["wood_squeak_01", "wood_squeak_02", "wood_squeak_01"][k]), [0.9, 1.05, 0.8][k])[:secs(0.3)], 0.01, 0.1)), (0.16, 0, hit(["door_close_02", "door_close_03", "door_close_01"][k], 0.95, length=0.5)))
    return done(air(x, -16), -25, 0.12)


def beats(count: int, first: float, gain: float, seed: int, slow: float = 1.0, body: float = 1.0) -> np.ndarray:
    """Wings, nine feet of them: the air is shoved down, and complains."""
    rng = np.random.default_rng(seed)
    out = np.zeros((secs(first * count * 1.5 + 1.2), 2))
    at = 0.0
    for i in range(count):
        d = 0.34 * slow
        n = secs(d)
        t = np.arange(n) / SR
        env = np.clip(t / (0.09 * slow), 0, 1) * np.exp(-np.maximum(t - 0.09 * slow, 0) * 13 / slow)
        shove = band(noise(d + 0.01, seed + 3 * i)[:n], 90, 900) * env[:, None]
        quills = band(noise(d + 0.01, seed + 3 * i + 1)[:n], 1400, 5200) * (env * (0.6 + 0.4 * np.sin(2 * np.pi * 47 * t)))[:, None]
        q = shove / np.abs(shove).max() * body + quills / np.abs(quills).max() * 0.22
        j = secs(at)
        out[j:j + n] += dsp.pan(q, -0.3 + 0.6 * i / max(count - 1, 1)) * gain ** i
        at += first * float(rng.uniform(0.92, 1.08))
    return out


@recipe("wings", 3)
def wings(k: int) -> np.ndarray:
    """She does not leave the nest for just anything."""
    x = beats([3, 4, 3][k], [0.34, 0.3, 0.38][k], 0.8, 1150 + 20 * k)
    return done(air(x, -15), -19, 0.2)


@recipe("flown", 1)
def flown(_k: int) -> np.ndarray:
    """She has had enough, and takes her custom elsewhere."""
    return done(dsp.reverb(mix((0, 0, beats(11, 0.36, 0.83, 1210)), (0.1, -4, clack(2.0, 1240, 15.0))), CAVE, -13), -17, 0.8)


def clack(length: float, seed: int, rate: float = 17.0) -> np.ndarray:
    """A stork has no voice. It has two feet of beak, and opinions."""
    rng = np.random.default_rng(seed)
    out = np.zeros((secs(length + 0.3), 2))
    at = 0.0
    while at < length:
        u = at / length
        n = secs(0.03)
        t = np.arange(n) / SR
        f = 1050 * float(rng.uniform(0.93, 1.07)) * (1.0 + 0.35 * np.sin(np.pi * u))
        tap = (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 2.37 * t)) * np.exp(-t * 190)
        q = np.repeat(tap[:, None], 2, axis=1) + band(noise(0.031, int(rng.integers(1 << 30)))[:n], 1800, 7000) * np.exp(-t * 260)[:, None] * 1.2
        j = secs(at)
        out[j:j + n] += q * (0.35 + 0.65 * np.sin(np.pi * np.clip(u, 0.02, 0.98)) ** 0.5) * float(rng.uniform(0.75, 1.0))
        at += 1.0 / (rate * (0.6 + 0.8 * np.sin(np.pi * u))) * float(rng.uniform(0.93, 1.07))
    return out


@recipe("clatter", 3)
def clatter(k: int) -> np.ndarray:
    return done(air(clack([1.0, 1.4, 0.7][k], 1250 + k, [17.0, 19.0, 15.0][k]), -13), -23, 0.15)


@recipe("nest", 3)
def nest(k: int) -> np.ndarray:
    """Two tons of sticks, and one more thing on top."""
    x = mix((0, 0, scatter(["bfh1_wood_falling_02", "wood_cracking_01", "impactwood14", "bfh1_wood_breaking_01"], 22, 0.8, 1260 + k, 0.9, 1.7, 1.3)), (0, -2, hit(["wood_falling_01", "wood_falling_03", "wood_falling_06"][k], 0.7)), (0.05, -5, band(noise(0.7, 1264 + k), 1200, 5000) * np.exp(-np.arange(secs(0.7)) / SR * 6)[:, None]))
    return done(air(x, -16), -22, 0.3)


@recipe("pop", 3, 0.45)
def pop(k: int) -> np.ndarray:
    """A bedsheet, a great deal of hot air, and then only a bedsheet."""
    n = secs([1.1, 1.3, 1.0][k])
    t = np.arange(n) / SR
    bang = mix((0, 0, hit(["shot_01", "shot_02", "bang_02"][k], 0.7, length=0.6)), (0, 0, sub(120, 38, 0.45)))
    flap = band(noise(len(t) / SR + 0.01, 1270 + k)[:n], 130, 2600) * (np.exp(-t * 2.6) * (0.35 + 0.65 * np.clip(np.sin(2 * np.pi * np.cumsum(9 + 16 * np.exp(-t * 2)) / SR), 0, 1) ** 2))[:, None]
    sigh = band(noise(len(t) / SR + 0.01, 1274 + k)[:n], 500, 2300) * (np.clip(t / 0.05, 0, 1) * np.exp(-t * 3.2))[:, None]
    return done(air(mix((0, 1, soft(bang, 1.6)), (0.06, -3, flap / np.abs(flap).max()), (0.05, -9, sigh / np.abs(sigh).max())), -14), -16, 0.4)


@recipe("burner", 1)
def burner(_k: int) -> np.ndarray:
    """Loop: five spirit lamps holding up a house."""
    length, cross = 6.0, 1.2
    n = secs(length + cross)
    t = np.arange(n) / SR
    roar = band(noise(length + cross + 0.1, 1280)[:n], 90, 700)
    breath = 0.7 + 0.3 * np.sin(2 * np.pi * 2 / length * t) * np.sin(2 * np.pi * 5 / length * t)
    x = roar / roar.std() * 0.5 * breath[:, None] + band(noise(length + cross + 0.1, 1281)[:n], 1500, 6000) * 0.12
    ropes = speed(cut(src("hinge"), 0.2, 1.4, 0.3), 0.33)
    for at in (1.0, 4.1):
        i = secs(at)
        m = min(len(ropes), n - i)
        x[i:i + m] += ropes[:m] / np.abs(ropes).max() * 0.55
    return dsp.limit(dsp.loud(dsp.loop(x, length, cross), -26), -3)


@recipe("card", 5)
def card(k: int) -> np.ndarray:
    """A playing card, eleven feet high, meets another."""
    a = band(hit(["paper_01", "paper_02", "paper_03", "paper_04", "book_01"][k], [0.7, 0.75, 0.62, 0.7, 0.6][k], length=0.5), 160, 6500)
    n = secs(0.16)
    t = np.arange(n) / SR
    slap = band(noise(0.17, 1290 + k)[:n], 300, 3800) * np.exp(-t * 34)[:, None]
    return done(air(mix((0, 0, a / np.abs(a).max()), (0, -1, slap / np.abs(slap).max()), (0, -6, sub(150, 80, 0.1))), -16), -23, 0.12)


@recipe("shuffle", 3)
def shuffle(k: int) -> np.ndarray:
    """All fifty-two, on their way to the floor."""
    rng = np.random.default_rng(1300 + k)
    out = np.zeros((secs(2.2), 2))
    at = 0.0
    while at < 1.5:
        n = secs(float(rng.uniform(0.03, 0.07)))
        t = np.arange(n) / SR
        q = band(rng.normal(size=(n, 2)), float(rng.uniform(300, 900)), float(rng.uniform(2500, 5500))) * (np.exp(-t * 60) * np.clip(t / 0.002, 0, 1))[:, None]
        j = secs(at)
        out[j:j + n] += dsp.pan(q, float(rng.uniform(-0.6, 0.6))) * float(rng.uniform(0.4, 1.0)) * (1 - 0.4 * at)
        at += float(rng.uniform(0.018, 0.06)) * (1 + 0.9 * at)
    a = band(speed(src(["paper_03", "paper_04", "book_04"][k]), 0.5), 200, 5200)[:secs(1.4)]
    return done(air(mix((0, 0, out / np.abs(out).max()), (0, -7, fade(a / np.abs(a).max(), 0.02, 0.4))), -16), -21, 0.3)


@recipe("leaves", 3)
def leaves(k: int) -> np.ndarray:
    """Four generations of foliage, all at once."""
    n = secs([1.2, 1.5, 1.0][k])
    t = np.arange(n) / SR
    sway = np.abs(band(noise(len(t) / SR + 0.01, 1310 + k)[:n], None, 14.0))
    x = band(noise(len(t) / SR + 0.01, 1314 + k)[:n], 1500, 7500) * (0.25 + sway / sway.max()) * (np.clip(t / 0.05, 0, 1) * np.exp(-t * 3.0))[:, None]
    twigs = scatter(["bfh1_wood_breaking_01", "wood_cracking_01", "impactwood14"], 9, 0.6, 1318 + k, 1.2, 2.0, 1.0)
    return done(air(mix((0, 0, x / np.abs(x).max()), (0, -8, twigs)), -16), -24, 0.3)


@recipe("dinner_bell", 2)
def dinner_bell(k: int) -> np.ndarray:
    """She has not raised her voice since 1140. She has a bell."""
    out = np.zeros((secs(2.6), 2))
    f0 = 1245.0
    rng = np.random.default_rng(1320 + k)
    at = 0.0
    for i in range([5, 7][k]):
        n = secs(1.2)
        t = np.arange(n) / SR
        q = np.zeros((n, 2))
        for r, a, d in ((1, 1.0, 4.5), (2.0, 0.35, 5.5), (2.68, 0.6, 7.0), (4.15, 0.35, 11.0), (5.6, 0.2, 16.0)):
            for c in range(2):
                q[:, c] += a * np.sin(2 * np.pi * f0 * r * (1 + float(rng.uniform(-0.0015, 0.0015))) * t + float(rng.uniform(0, 6))) * np.exp(-t * d)
        q *= np.clip(t / 0.0008, 0, 1)[:, None]
        j = secs(at)
        out[j:j + n] += dsp.pan(q, -0.25 if i % 2 else 0.25) * (1.0 if i % 2 == 0 else 0.72)
        at += 0.115 * float(rng.uniform(0.94, 1.08))
    return done(air(band(out, 500, 9000), -13), -23, 0.5)


@recipe("get_up", 2)
def get_up(k: int) -> np.ndarray:
    """By the collar. Dusted. Put back."""
    dust = [hit(n, r, length=0.3) for n, r in (("impactwood23", 0.6), ("bfh1_hit_07", 0.6), ("impactwood23", 0.68))]
    haul = band(speed(src(["paper_03", "paper_04"][k]), 0.55), 200, 3600)[:secs(0.5)]
    return done(air(mix((0, -2, fade(haul / np.abs(haul).max(), 0.05, 0.2)), (0.42, 0, band(dust[0], None, 1500)), (0.62, -2, band(dust[1], None, 1500)), (0.80, -1, band(dust[2], None, 1500))), -17), -22, 0.15)


@recipe("tempest", 1, 0.35)
def tempest(_k: int) -> np.ndarray:
    """On top of the weather. The wind, the rain on the canvas, a shutter, and the rest of the storm, further down."""
    length, cross = 32.0, 3.0
    n = secs(length + cross)
    t = np.arange(n) / SR
    slow = np.abs(band(noise(length + cross, 1330)[:n], None, 0.22))
    slow = slow / slow.max()
    low = band(noise(length + cross, 1331)[:n], 45, 210) * (0.35 + 0.65 * slow)
    x = low / low.std() * 0.42
    # Three chimneys, each with its own idea of the note.
    for i, (f, q, side) in enumerate(((310.0, 26.0, -0.6), (455.0, 34.0, 0.5), (690.0, 46.0, 0.1))):
        gustiness = np.abs(band(noise(length + cross, 1332 + i)[:n], None, 0.35))[:, :1]
        gustiness = (gustiness / gustiness.max()) ** 1.7
        moan = band(noise(length + cross, 1336 + i)[:n], f - q, f + q)
        x += dsp.pan(moan / moan.std() * gustiness, side) * (0.30, 0.22, 0.12)[i]
    rain = band(noise(length + cross, 1340)[:n], 1800, 8500)
    x += rain / rain.std() * 0.05 * (0.5 + 0.9 * slow)
    drops = np.zeros((n, 2))
    rng = np.random.default_rng(1341)
    for _ in range(420):
        i = int(rng.integers(n - 2000))
        m = int(rng.integers(300, 1400))
        drops[i:i + m] += dsp.pan(rng.normal(size=(m, 2)) * np.exp(-np.linspace(0, 7, m))[:, None], float(rng.uniform(-0.8, 0.8))) * float(rng.uniform(0.2, 1.0))
    x += band(drops, 500, 3200) * 0.35
    far = np.zeros((n + secs(6.0), 2))
    for at, seed, g, side in ((3.5, 1345, 0.8, -0.4), (13.2, 1352, 1.0, 0.5), (24.6, 1359, 0.65, 0.0)):
        q = band(roll(5.5, seed, 7, 240.0), 30, 260)
        i = secs(at)
        far[i:i + len(q)] += dsp.pan(q / np.abs(q).max(), side) * g
    for at in (8.1, 8.9, 18.4, 28.0, 28.5):
        q = band(hit("wooden_03", 0.5, length=0.4), 80, 1500)
        i = secs(at)
        far[i:i + len(q)] += dsp.pan(q, 0.7) * 0.22
    far = far * 0.5 + dsp.reverb(far, dsp.room(3.4, 0.08, 1500.0, 15), -3)[: len(far)]
    x += far[:n] * 1.9
    return dsp.loop(dsp.loud(dsp.limit(x * 0.05, -9.0), -30), length, cross)


# --------------------------------------------------------------- open loops
@recipe("meadow", 1, 0.35)
def meadow(_k: int) -> np.ndarray:
    """Birds, a stream round the back, and wind in the wheat."""
    birds = band(src("birds", secs(48) * 48000 // SR), 1100, 9000)[:secs(38)]
    river = band(src("river", secs(48) * 48000 // SR), 300, 5200)[:secs(38)]
    n = min(len(birds), len(river))
    w = band(noise(n / SR + 0.1, 80)[:n], 120, 520)
    slow = np.abs(band(noise(n / SR + 0.1, 81)[:n], None, 0.25))
    slow = slow / slow.max()
    x = birds[:n] / np.sqrt((birds ** 2).mean()) * 0.55 + river[:n] / np.sqrt((river ** 2).mean()) * 0.16
    x += w / np.sqrt((w ** 2).mean()) * (0.15 + 0.6 * slow)
    x = dsp.limit(x * 0.05, -9.0)
    return dsp.loop(dsp.loud(x, -30), 30.0, 4.0)


@recipe("blaze", 1, 0.4)
def blaze(_k: int) -> np.ndarray:
    """Loop: something is on fire."""
    x = band(src("fire"), 240, 9000, 3)[: secs(14)]
    c = scatter(["bfh1_hit_10", "bfh1_wood_breaking_01", "wood_cracking_01"], 60, 12.0, 220, 0.7, 1.4, 1.0)[: len(x)]
    x = x / np.abs(x).max()
    x[: len(c)] += c * 0.25
    return dsp.limit(dsp.loud(dsp.loop(x, 11.0, 2.0), -24), -3)


@recipe("goat", 4)
def goat(k: int) -> np.ndarray:
    """Bernard is played by a sheep."""
    x = speed(src("baa"), [1.18, 1.32, 1.08, 1.45][k])
    if k == 3:
        x = mix((0, 0, x), (0.32, -1, speed(src("baa"), 1.6)), (0.6, -2, speed(src("baa"), 1.5)))
    return done(air(dsp.width(x, 0.4), -18), -20, 0.1)


def work(job: tuple[str, int, str, str]) -> str:
    global RAW, AIR, ROOM, CAVE
    name, k, raw, out = job
    RAW = Path(raw)
    if AIR is None:
        AIR = dsp.room(1.1, 0.03, 3800.0, 3)
        ROOM = dsp.room(0.5, 0.008, 6000.0, 4)
        CAVE = dsp.room(2.6, 0.045, 2600.0, 5)
    f, count, quality, mono = R[name]
    x = f(k)
    dsp.save(Path(out) / (f"{name}_{k + 1}.ogg" if count > 1 else f"{name}.ogg"), x, quality, mono)
    e = np.sqrt((x ** 2).mean())
    return f"{name}_{k + 1} {len(x) / SR:.2f}s rms {20 * np.log10(max(e, 1e-9)):.0f} peak {20 * np.log10(np.abs(x).max()):.1f}"


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("raw")
    p.add_argument("out")
    p.add_argument("--only", default="")
    a = p.parse_args()
    jobs = [(n, k, a.raw, a.out) for n, r in R.items() if not a.only or n in a.only.split(",") for k in range(r[1])]
    with ProcessPoolExecutor(4) as pool:
        print(" | ".join(pool.map(work, jobs, chunksize=3)))


if __name__ == "__main__":
    main()
