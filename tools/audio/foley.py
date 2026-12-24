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
FOLDERS = {"bfh1_": "x/bfh", "keys_": "x/mw", "wood_": "x/mw", "metal_": "x/mw", "misc_": "x/mw", "chain_": "x/rpg", "stones_": "x/rpg",
           "item_": "x/rpg", "spell_": "x/rpg", "book_": "x/rpg", "creature_": "x/rpg", "bang_": "x/bang", "cannon_": "x/bang",
           "fw_": "x/bang", "shot_": "x/bang", "crack": "x/wood/wood_impact", "impactwood": "x/wood/wood_impact",
           "impactcrunch": "x/crunch/impcrunch", "splash_": "x/splash", "slime_": "x/splash", "bubble_": "x/splash",
           "loop_": "x/splash", "swish-": "x/swish/swishes", "winch": "x/winch", "sfx100v2_": "x/sfx2"}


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
