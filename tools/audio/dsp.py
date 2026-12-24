# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Small audio workbench shared by band.py, foley.py and voices.py.

Everything is float64 stereo at 44.1 kHz, shaped (n, 2).
"""
from __future__ import annotations

from pathlib import Path

import numpy as np
import soundfile as sf
import soxr
from scipy.signal import butter, fftconvolve, sosfilt, sosfiltfilt

SR = 44100
_cache: dict[tuple, np.ndarray] = {}


def load(path: str | Path, frames: int = -1, start: int = 0) -> np.ndarray:
    key = (str(path), frames, start)
    if key not in _cache:
        x, sr = sf.read(str(path), frames=frames, start=start, always_2d=True)
        if x.shape[1] == 1:
            x = np.repeat(x, 2, axis=1)
        x = x[:, :2]
        if sr != SR:
            x = soxr.resample(x, sr, SR)
        _cache[key] = x
    return _cache[key].copy()


def save(path: str | Path, x: np.ndarray, quality: float = 0.5, mono: bool = False) -> None:
    path = Path(path)
    path.parent.mkdir(parents=True, exist_ok=True)
    if mono:
        x = x.mean(axis=1, keepdims=True)
    # libsndfile's vorbis encoder overflows its stack on long writes.
    with sf.SoundFile(str(path), "w", SR, x.shape[1], format="OGG", subtype="VORBIS",
                      compression_level=1.0 - quality) as f:
        for i in range(0, len(x), 16384):
            f.write(x[i:i + 16384])


def db(v: float) -> float:
    return 10.0 ** (v / 20.0)


def secs(t: float) -> int:
    return int(round(t * SR))


def silence(t: float) -> np.ndarray:
    return np.zeros((secs(t), 2))


def trim(x: np.ndarray, floor: float = -46.0, pre: float = 0.002) -> np.ndarray:
    """Drops the silence before the first sound."""
    env = np.abs(x).max(axis=1)
    hot = np.nonzero(env > env.max() * db(floor))[0]
    if len(hot) == 0:
        return x
    return x[max(0, hot[0] - secs(pre)):hot[-1] + 1]


def speed(x: np.ndarray, ratio: float) -> np.ndarray:
    """Like a tape: ratio 2 is an octave up and half as long."""
    if abs(ratio - 1.0) < 1e-4:
        return x
    return soxr.resample(x, SR, SR / ratio)


def fade(x: np.ndarray, into: float = 0.002, out: float = 0.02) -> np.ndarray:
    x = x.copy()
    a, b = min(secs(into), len(x) // 2), min(secs(out), len(x) // 2)
    if a > 0:
        x[:a] *= np.linspace(0, 1, a)[:, None] ** 2
    if b > 0:
        x[-b:] *= np.linspace(1, 0, b)[:, None] ** 2
    return x


def cut(x: np.ndarray, start: float, length: float, out: float = 0.05) -> np.ndarray:
    return fade(x[secs(start):secs(start + length)], 0.001, out)


def band(x: np.ndarray, lo: float | None = None, hi: float | None = None, order: int = 2) -> np.ndarray:
    if lo:
        x = sosfilt(butter(order, lo, "highpass", fs=SR, output="sos"), x, axis=0)
    if hi and hi < SR * 0.49:
        x = sosfilt(butter(order, hi, "lowpass", fs=SR, output="sos"), x, axis=0)
    return x


def shelf(x: np.ndarray, at: float, gain: float) -> np.ndarray:
    """Tilts everything above `at` by `gain` dB, without shifting phase."""
    low = sosfiltfilt(butter(1, at, "lowpass", fs=SR, output="sos"), x, axis=0)
    return low + (x - low) * db(gain)


def pan(x: np.ndarray, p: float) -> np.ndarray:
    a = (p + 1.0) * np.pi / 4.0
    g = np.array([np.cos(a), np.sin(a)]) * np.sqrt(2.0)
    return x * np.minimum(g, 1.25)


def width(x: np.ndarray, w: float) -> np.ndarray:
    m = x.mean(axis=1, keepdims=True)
    return m + (x - m) * w


def mix(*layers: tuple[float, float, np.ndarray]) -> np.ndarray:
    """(start seconds, gain dB, sound), laid over each other."""
    n = max(secs(t) + len(x) for t, _, x in layers)
    out = np.zeros((n, 2))
    for t, g, x in layers:
        i = secs(t)
        out[i:i + len(x)] += x * db(g)
    return out


def peak(x: np.ndarray, to: float = -1.0) -> np.ndarray:
    m = np.abs(x).max()
    return x * (db(to) / m) if m > 0 else x


def loud(x: np.ndarray, to: float) -> np.ndarray:
    """RMS of the loudest 200 ms, in dBFS."""
    w = secs(0.2)
    e = (x ** 2).mean(axis=1)
    if len(e) < w:
        e = np.pad(e, (0, w - len(e)))
    c = np.cumsum(np.insert(e, 0, 0.0))
    r = np.sqrt((c[w:] - c[:-w]).max() / w)
    return x * (db(to) / max(r, 1e-9))


def soft(x: np.ndarray, drive: float = 1.0) -> np.ndarray:
    """Tape-like: rounds the peaks and fills in the harmonics."""
    return np.tanh(x * drive) / np.tanh(drive)


def limit(x: np.ndarray, ceiling: float = -1.0, release: float = 0.12) -> np.ndarray:
    c = db(ceiling)
    e = np.abs(x).max(axis=1)
    look = secs(0.004)
    # Highest peak in the next few milliseconds, then an exponential release.
    pad = np.pad(e, (0, look))
    hold = np.maximum.reduce([pad[k:k + len(e)] for k in range(0, look, 8)])
    need = np.minimum(1.0, c / np.maximum(hold, 1e-9))
    step = 64
    k = np.exp(-step / (release * SR))
    coarse = np.minimum.reduceat(need, np.arange(0, len(need), step))
    g, cur = np.empty_like(coarse), 1.0
    for i, v in enumerate(coarse):
        cur = v if v < cur else 1.0 - (1.0 - cur) * k if v > 1.0 - (1.0 - cur) * k else v
        g[i] = cur
    t = np.arange(len(x)) / step
    gain = np.interp(t, np.arange(len(g)), g)
    return np.clip(x * np.minimum(gain, 1.0)[:, None], -c, c)


def room(seconds: float, size: float = 0.02, bright: float = 5000.0, seed: int = 1) -> np.ndarray:
    """A stereo impulse response: a few early walls, then a tail that darkens."""
    rng = np.random.default_rng(seed)
    n = secs(seconds * 1.3)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    edges = [90, 350, 1200, bright, 14000]
    for i in range(4):
        rt = seconds * [1.1, 1.0, 0.8, 0.45][i]
        noise = rng.normal(size=(n, 2)) * np.exp(-6.91 * t / rt)[:, None]
        out += band(noise, edges[i], edges[i + 1]) * [1.0, 1.0, 0.8, 0.5][i]
    grow = np.clip(t / (size * 2.5), 0, 1)[:, None]
    out *= grow
    for _ in range(9):
        d = secs(rng.uniform(size * 0.4, size * 4.0))
        if d < n:
            out[d, rng.integers(0, 2)] += rng.uniform(3.0, 8.0) * (1 if rng.random() < 0.5 else -1)
    out = np.vstack([np.zeros((secs(size * 0.3), 2)), out])
    return out / np.sqrt((out ** 2).sum(axis=0).mean())


def reverb(x: np.ndarray, ir: np.ndarray, wet: float) -> np.ndarray:
    tail = np.stack([fftconvolve(x[:, c], ir[:, c]) for c in range(2)], axis=1)
    out = tail * db(wet)
    out[:len(x)] += x
    return out


def sub(freq: float, to: float, seconds: float, curve: float = 5.0) -> np.ndarray:
    """A falling sine: the part of a hit you feel."""
    t = np.arange(secs(seconds)) / SR
    f = to + (freq - to) * np.exp(-t * curve / seconds * 2.0)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * curve / seconds)
    s *= np.clip(t / 0.004, 0, 1)
    return np.repeat(s[:, None], 2, axis=1)


def noise(seconds: float, seed: int = 0) -> np.ndarray:
    return np.random.default_rng(seed).normal(size=(secs(seconds), 2)) * 0.25


def loop(x: np.ndarray, length: float, cross: float) -> np.ndarray:
    """Cuts a seamless loop by crossfading the end into the start."""
    n, c = secs(length), secs(cross)
    x = x[:n + c]
    if len(x) < n + c:
        raise ValueError("too short to loop")
    k = np.linspace(0, 1, c)[:, None]
    out = x[:n].copy()
    out[:c] = out[:c] * np.sqrt(k) + x[n:n + c] * np.sqrt(1 - k)
    return out
