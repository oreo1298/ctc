#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's band: plays the score on sampled instruments, stem by stem.

    python3 tools/audio/band.py --vsco DIR --vcsl DIR [--only STEM] [--book REALM] OUT

The samples are the CC0 libraries VSCO 2 Community Edition and VCSL by Versilian
Studios. The score below is original to Siegefall. All stems share one tempo and
one length, so the game can fade between them at any moment.
"""
from __future__ import annotations

import argparse
import importlib
import re
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np

import dsp
from dsp import SR, db, secs

BPM = 112.0
BEAT = 60.0 / BPM
BARS = 32
LENGTH = BARS * 4 * BEAT
NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
ROOTS = {"vsco": Path(), "vcsl": Path()}
HALL = None


def set_tempo(bpm: float, bars: int = BARS) -> None:
    global BPM, BEAT, BARS, LENGTH
    BPM, BEAT, BARS = bpm, 60.0 / bpm, bars
    LENGTH = BARS * 4 * BEAT


def midi(name: str, middle: int = 4) -> int:
    m = re.fullmatch(r"([A-G])([#b]?)(-?\d)", name)
    return NAMES[m[1]] + {"#": 1, "b": -1, "": 0}[m[2]] + (int(m[3]) + 1 + 4 - middle) * 12


def pitch_of(x: np.ndarray, near: float) -> float:
    """Measured pitch in MIDI, searched within a tone and a half of `near`."""
    y = x.mean(axis=1)
    a = min(secs(0.12), len(y) // 4)
    y = y[a:a + 16384]
    if len(y) < 4096:
        return near
    y = y * np.hanning(len(y))
    n = 1 << 17
    spec = np.abs(np.fft.rfft(y, n))
    cents = np.arange(-150, 151, 2) / 100.0
    f0 = 440.0 * 2 ** ((near + cents - 69) / 12.0)
    score = np.zeros(len(f0))
    for h in range(1, 7):
        k = f0 * h * n / SR
        k = np.clip(k, 0, len(spec) - 2)
        i = k.astype(int)
        score += (spec[i] * (1 - (k - i)) + spec[i + 1] * (k - i)) / h ** 0.5
    return near + cents[int(score.argmax())]


class Instrument:
    """One folder of samples, played at any pitch, softness and length."""

    def __init__(self, lib: str, folder: str, *, middle: int = 3, gain: float = 0.0, pan: float = 0.0,
                 wet: float = -14.0, release: float = 0.12, match: str = "", tune: bool = True,
                 lo: float | None = None, hi: float | None = None, spread: float = 0.6, late: float = 0.0) -> None:
        self.gain, self.pan, self.wet, self.release = gain, pan, wet, release
        self.lo, self.hi, self.spread, self.late, self.tune = lo, hi, spread, late, tune
        self.zones: dict[int, dict[int, list[Path]]] = {}
        for f in sorted((ROOTS[lib] / folder).glob("*.wav")):
            if match and not re.search(match, f.name):
                continue
            m = re.search(r"_([A-G]#?-?\d)(?=[_.])", f.name)
            if not m:
                continue
            v = re.search(r"_vl?(\d)", f.name)
            self.zones.setdefault(midi(m[1], middle), {}).setdefault(int(v[1]) if v else 1, []).append(f)
        if not self.zones:
            raise SystemExit(f"no samples in {folder}")
        self._ready: dict[Path, tuple[np.ndarray, float, float]] = {}

    def sample(self, f: Path, near: int) -> tuple[np.ndarray, float, float]:
        if f not in self._ready:
            x = dsp.trim(dsp.load(f)[:secs(7.0)], -40.0)
            m = np.abs(x[:secs(1.0)]).max()
            self._ready[f] = (x / max(m, 1e-6), pitch_of(x, near) if self.tune else near, m)
        return self._ready[f]

    def play(self, note: int, vel: float, length: float, rng: np.random.Generator) -> np.ndarray:
        zone = min(self.zones, key=lambda z: (abs(z - note), z))
        layers = sorted(self.zones[zone])
        layer = layers[min(int(vel * len(layers)), len(layers) - 1)]
        f = self.zones[zone][layer][int(rng.integers(len(self.zones[zone][layer])))]
        x, real, _ = self.sample(f, zone)
        x = dsp.speed(x, 2 ** ((note - real) / 12.0))
        n = secs(length + self.release)
        if len(x) < n:
            x = np.pad(x, ((0, n - len(x)), (0, 0)))
        x = x[:n].copy()
        r = secs(self.release)
        x[-r:] *= np.cos(np.linspace(0, np.pi / 2, r))[:, None] ** 2
        # Softer notes are darker as well as quieter.
        if vel < 0.55:
            x = dsp.shelf(x, 1800.0, (vel - 0.55) * 14.0)
        return x * (0.25 + 0.75 * vel ** 1.4)


class Kit(Instrument):
    """Unpitched: every file by name, picked by how hard it is struck."""

    def __init__(self, lib: str, files: list[list[str]], **kw) -> None:
        self.gain, self.pan, self.wet = kw.get("gain", 0.0), kw.get("pan", 0.0), kw.get("wet", -14.0)
        self.lo, self.hi, self.spread, self.late = kw.get("lo"), kw.get("hi"), kw.get("spread", 0.6), 0.0
        self.files = [[ROOTS[lib] / f for f in layer] for layer in files]
        self.pitch, self.release = kw.get("pitch", 1.0), kw.get("release", 0.3)
        self.even = kw.get("even", False)

    def play(self, note: int, vel: float, length: float, rng: np.random.Generator) -> np.ndarray:
        layer = self.files[min(int(vel * len(self.files)), len(self.files) - 1)]
        f = layer[int(rng.integers(len(layer)))]
        x = dsp.trim(dsp.load(f)[:secs(6.0)], -38.0)
        x = x / max(np.abs(x).max(), 1e-6)
        x = dsp.speed(x, self.pitch * 2 ** (note / 12.0))
        return dsp.fade(x[:secs(length + self.release)], 0.0005, self.release) * (0.12 + 0.88 * vel ** 1.6)


class Track:
    """Notes for one instrument, drawn onto a loop that wraps round."""

    def __init__(self, inst: Instrument, seed: int, human: float = 0.009, length: float | None = None) -> None:
        self.inst, self.rng, self.human = inst, np.random.default_rng(seed), human
        self.length = length or LENGTH
        self.dry = np.zeros((secs(self.length), 2))

    def note(self, beat: float, pitch: int, vel: float, beats: float) -> None:
        t = beat * BEAT + self.rng.normal(0, self.human) - self.inst.late
        v = float(np.clip(vel + self.rng.normal(0, 0.035), 0.02, 1.0))
        x = self.inst.play(pitch, v, beats * BEAT, self.rng)
        i = secs(t) % len(self.dry)
        while len(x):
            k = min(len(x), len(self.dry) - i)
            self.dry[i:i + k] += x[:k]
            x, i = x[k:], 0

    def line(self, start: float, text: str, vel: float = 0.6, shift: int = 0, tight: float = 0.92,
             swell: float = 0.0) -> None:
        """`D4:1 .:.5 F#4+A4:.5` — pitches and lengths in beats, `.` rests, `!` accents, `,` clips short."""
        at = start
        words = text.split()
        for i, w in enumerate(words):
            what, _, beats = w.partition(":")
            b = float(beats or 1)
            if what != ".":
                hard = 0.16 if "!" in what else 0.0
                short = 0.45 if "," in what else tight
                arc = np.sin(np.pi * i / max(len(words) - 1, 1)) * swell
                on_beat = 0.05 if abs(at % 2.0) < 1e-6 else 0.0
                for p in what.replace("!", "").replace(",", "").split("+"):
                    self.note(at, midi(p) + shift, vel + hard + arc + on_beat, b * short)
            at += b

    def render(self) -> np.ndarray:
        x = self.dry
        n = len(x)
        # Filters and the hall run over three laps, and the middle one is kept.
        y = np.tile(x, (2, 1))
        if self.inst.lo or self.inst.hi:
            y = dsp.band(y, self.inst.lo, self.inst.hi)
        y = dsp.pan(dsp.width(y, self.inst.spread), self.inst.pan)
        y = dsp.reverb(y, HALL, self.inst.wet)[n:n * 2]
        return y * db(self.inst.gain)


# ------------------------------------------------------------------ the band
def bassoon(**k): return Instrument("vsco", "Woodwinds/Bassoon/vib", gain=-5, pan=-0.18, release=0.1, late=0.035, **k)
def bassoon_short(**k): return Instrument("vsco", "Woodwinds/Bassoon/stac", gain=-4, pan=-0.18, release=0.12, **k)
def recorder(**k): return Instrument("vcsl", "Aerophones/Edge-blown Aerophones/Baroque Soprano Recorder/Sustain", gain=-14, pan=0.25, release=0.07, late=0.02, hi=9000, **k)
def recorder_short(**k): return Instrument("vcsl", "Aerophones/Edge-blown Aerophones/Baroque Soprano Recorder/Staccato", gain=-14, pan=0.25, release=0.1, hi=9000, **k)
def oboe(**k): return Instrument("vsco", "Woodwinds/Oboe/Vib", gain=-9, pan=0.12, release=0.1, late=0.03, **k)
def clarinet(**k): return Instrument("vsco", "Woodwinds/Clarinet/stac", gain=-8, pan=0.32, release=0.12, **k)
def lute(**k): return Instrument("vcsl", "Chordophones/Composite Chordophones/Strumstick/Finger", gain=-12, pan=-0.42, release=0.5, match="Main", wet=-17, **k)
def harp(**k): return Instrument("vcsl", "Chordophones/Composite Chordophones/Folk Harp", gain=-9, pan=0.45, release=0.9, wet=-13, **k)
def harpsichord(**k): return Instrument("vcsl", "Chordophones/Zithers/Harpsichord, English/Sustains/Lute", gain=-14, pan=0.05, release=0.3, wet=-16, **k)
def bass(**k): return Instrument("vsco", "Strings/Solo Contrabass/Pizz", gain=-4, pan=-0.05, release=0.35, wet=-18, spread=0.3, **k)
def celli(**k): return Instrument("vsco", "Strings/Cello Section/spic", gain=-6, pan=0.2, release=0.18, **k)
def celli_long(**k): return Instrument("vsco", "Strings/Cello Section/susvib", gain=-9, pan=0.2, release=0.5, wet=-11, late=0.06, **k)
def celli_trem(**k): return Instrument("vsco", "Strings/Cello Section/trem", gain=-12, pan=0.25, release=0.6, wet=-9, late=0.05, **k)
def violins(**k): return Instrument("vsco", "Strings/Violin Section/Spic", gain=-10, pan=-0.35, release=0.18, wet=-12, **k)
def violins_long(**k): return Instrument("vsco", "Strings/Violin Section/susVib", gain=-13, pan=-0.35, release=0.45, wet=-11, late=0.07, **k)
def violins_trem(**k): return Instrument("vsco", "Strings/Violin Section/Trem", gain=-15, pan=-0.35, release=0.7, wet=-8, late=0.05, **k)
def violins_pizz(**k): return Instrument("vsco", "Strings/Violin Section/Pizz", gain=-10, pan=-0.4, release=0.3, **k)
def horn(**k): return Instrument("vsco", "Brass/F Horn/sus", gain=-8, pan=0.4, release=0.25, wet=-9, late=0.04, **k)
def horn_short(**k): return Instrument("vsco", "Brass/F Horn/stac", gain=-7, pan=0.4, release=0.25, wet=-9, **k)
def trumpet(**k): return Instrument("vsco", "Brass/Trumpet/stac", gain=-10, pan=0.15, release=0.22, wet=-10, **k)
def trumpet_long(**k): return Instrument("vsco", "Brass/Trumpet/sus", gain=-11, pan=0.15, release=0.25, wet=-10, late=0.03, **k)
def tuba(**k): return Instrument("vsco", "Brass/Tuba/stac", gain=-5, pan=-0.1, release=0.25, wet=-13, **k)
def glock(**k): return Instrument("vsco", "Percussion/Glock", middle=3, gain=-19, pan=0.5, release=1.2, wet=-9, **k)


P = "VSCO 1 Percussion/"


def snare(**k):
    s = P + "drums/snare/drum3_marching/snare3_"
    return Kit("vsco", [[s + "ppp_1.wav", s + "ppp_2.wav", s + "ppp_3.wav"], [s + "pp_1.wav", s + "pp_2.wav"],
                        [s + f"p_{i}.wav" for i in (1, 2, 3, 4)], [s + "mp_1.wav"], [s + "f_1.wav", s + "f_2.wav"],
                        [s + "fff_1.wav"]], gain=-13, pan=-0.12, wet=-12, **k)


def drum(**k):
    s = P + "drums/tenor/tenor_lower/tenor_"
    return Kit("vsco", [[s + "pp_1.wav", s + "pp_2.wav", s + "pp_3.wav"], [s + "mp_1.wav"],
                        [s + f"mf_{i}.wav" for i in (1, 2, 3, 4)], [s + "f_1.wav", s + "f_2.wav"],
                        [s + f"ff_{i}.wav" for i in (1, 2, 3)]], gain=-8, pan=0.1, wet=-13, pitch=0.8, **k)


def big_drum(**k):
    s = P + "drums/bass/bdrum_"
    return Kit("vsco", [[s + "p_1.wav"], [s + "mp_1.wav", s + "mp_2.wav"], [s + "f_1.wav", s + "f_2.wav"],
                        [s + "fff_1.wav", s + "fff_2.wav"]], gain=-6, wet=-14, release=0.8, **k)


def cymbal(**k):
    s = P + "varMetal/Cymbals/"
    return Kit("vsco", [[s + "susp/susp_hit_softmall_p.wav"], [s + "susp/susp_hit_softmall_mp.wav"],
                        [s + "clash/crash_hit_mp_loose.wav"], [s + "clash/crash_hit_ff_loose.wav"]],
               gain=-14, pan=0.3, wet=-12, release=1.5, **k)


def shaker(**k):
    return Kit("vsco", [[P + f"varWood/Camo's Shaker/shake{i}.wav" for i in range(1, 9)]], gain=-24, pan=0.35, wet=-22, lo=900, **k)


def triangle(**k):
    s = P + "varMetal/triangle/1/triangle1_hit_"
    return Kit("vsco", [[s + "mp_muted1.wav", s + "mp_muted2.wav", s + "mp_muted3.wav"], [s + "mp.wav"], [s + "mf_pt2.wav"]],
               gain=-24, pan=0.55, wet=-12, release=0.8, **k)


def timpani(**k):
    return Kit("vsco", [["Percussion/Timpani/Timpani3_Hit_v1_rr1_Sum.wav", "Percussion/Timpani/Timpani3_Hit_v1_rr2_Sum.wav"],
                        ["Percussion/Timpani/Timpani3_Hit_v3_rr1_Sum.wav", "Percussion/Timpani/Timpani3_Hit_v3_rr2_Sum.wav"],
                        ["Percussion/Timpani/Timpani3_Hit_v4_rr1_Sum.wav", "Percussion/Timpani/Timpani3_Hit_v4_rr2_Sum.wav"]],
               gain=-7, pan=-0.3, wet=-10, release=0.6, **k)


# ----------------------------------------------------------------- the score
# One entry per half bar. (root for the bass, fifth or third below, chord)
CHORDS = {
    "D": ("D2", "A1", ["D4", "F#4", "A4"]), "G": ("G1", "D2", ["D4", "G4", "B4"]),
    "A": ("A1", "E2", ["C#4", "E4", "A4"]), "A7": ("A1", "E2", ["C#4", "G4", "A4"]),
    "Bm": ("B1", "F#1", ["D4", "F#4", "B4"]), "Em": ("E2", "B1", ["E4", "G4", "B4"]),
    "F#m": ("F#1", "C#2", ["C#4", "F#4", "A4"]), "F#": ("F#1", "C#2", ["C#4", "F#4", "A#4"]),
    "E7": ("E2", "B1", ["D4", "G#4", "B4"]), "C": ("C2", "G1", ["C4", "E4", "G4"]),
    "Gm": ("G1", "D2", ["D4", "G4", "A#4"]),
}
A1 = "D D D D G G A A D D Bm Bm Em A7 D D"
A2 = "D D D D G G A A D D F# F# Bm Gm D A"
B = "Bm Bm F#m F#m G G D D Em Em Bm Bm E7 E7 A A7"
C = "D D C C G G D D D D C C G A7 D D"
HARMONY = (A1 + " " + A2 + " " + B + " " + C).split()

# The King's strut. He is never quite on the beat he thinks he is.
STRUT_1 = ("D3!:1 F#3,:.5 A3,:.5 D4:1.5 C#4:.5  B3,:.5 A3,:.5 B3,:.5 C#4,:.5 A3:1.5 .:.5 "
           "G3!:1 B3,:.5 D4,:.5 E4:1 D4,:.5 B3,:.5  C#4,:.5 B3,:.5 A3,:.5 G3,:.5 E3:1 A3,:1 "
           "D3!:1 F#3,:.5 A3,:.5 D4:1.5 E4:.5  F#4,:.5 E4,:.5 D4,:.5 C#4,:.5 B3:1 F#3,:1 "
           "G3,:.5 A3,:.5 B3,:.5 G3,:.5 A3,:.5 B3,:.5 C#4,:.5 A3,:.5  D4!:1 A3,:.5 F#3,:.5 D3:1 .:1")
STRUT_2 = ("D3!:1 F#3,:.5 A3,:.5 D4:1.5 C#4:.5  B3,:.5 A3,:.5 B3,:.5 C#4,:.5 A3:1.5 .:.5 "
           "G3!:1 B3,:.5 D4,:.5 E4:1 G4,:.5 E4,:.5  C#4,:.5 E4,:.5 A4,:.5 G4,:.5 E4:1 C#4,:1 "
           "D4!:1 F#4,:.5 E4,:.5 D4:1 A3,:1  A#3!:1 C#4,:.5 E4,:.5 F#4:1.5 E4:.5 "
           "D4,:.5 C#4,:.5 B3,:1 A#3,:.5 G3,:.5 D4,:1  F#4!:1 E4,:.5 D4,:.5 C#4:1 .:1")
# A grievance, remembered fondly.
SIGH = ("F#4:2 E4:.5 D4:.5 C#4:1  C#4:3 A3:1  B3:.5 C#4:.5 D4:1 G4:1 F#4:1  F#4:2.5 .:.5 D4:1 "
        "E4:1.5 F#4:.5 G4:1 B4:1  A4:.5 G4:.5 F#4:1 D4:2  E4:.5 F#4:.5 G#4:1 B4:1 G#4:1  A4:3 .:1")
POMP = ("D4!:1 D4,:.5 E4,:.5 F#4:1 D4,:1  E4!:1 C4,:.5 E4,:.5 G4:1.5 .:.5 "
        "D4!:1 B3,:.5 D4,:.5 G4:1 F#4,:1  F#4,:.5 E4,:.5 D4,:.5 E4,:.5 A3:1.5 .:.5 "
        "D4!:1 D4,:.5 E4,:.5 F#4:1 A4,:1  G4!:1 E4,:.5 G4,:.5 C5:1.5 .:.5 "
        "B4,:.5 A4,:.5 G4,:.5 F#4,:.5 E4,:.5 D4,:.5 C#4,:.5 E4,:.5  D4!:1 A3,:.5 A3,:.5 D4:1 .:1")


def halves():
    for i, name in enumerate(HARMONY):
        yield i * 2.0, *CHORDS[name], i // 16


def stem_stroll() -> list[Track]:
    b, l, h, s, tr = Track(bass(), 1), Track(lute(), 2, 0.012), Track(harp(), 3, 0.012), Track(shaker(), 4), Track(triangle(), 5)
    for at, root, low, chord, part in halves():
        first = at % 4 == 0
        b.note(at, midi(root if first else low), 0.72 if first else 0.55, 0.9)
        if part != 2:
            for k, n in enumerate(chord):
                l.note(at + 1.0 + k * 0.014, midi(n) - 12, 0.5 + 0.08 * (not first), 0.55)
                l.note(at + 1.5 + k * 0.010, midi(n) - 12, 0.3, 0.3)
        if part in (2, 3):
            up = [chord[0], chord[1], chord[2], chord[1]] if first else [chord[2], chord[1], chord[0], chord[1]]
            for k, n in enumerate(up):
                h.note(at + k * 0.5, midi(n), 0.42 + 0.1 * (k == 0), 1.4)
        elif first:
            h.note(at, midi(chord[0]), 0.34, 2.0)
        for k in range(4):
            s.note(at + k * 0.5, 0, 0.28 + 0.34 * (k % 2), 0.2)
        if at % 8 == 6:
            tr.note(at + 1.0, 0, 0.3, 0.6)
    return [b, l, h, s, tr]


def stem_tune() -> list[Track]:
    bs, r, rs, ob, hc = Track(bassoon_short(), 11), Track(recorder(), 12), Track(recorder_short(), 13), Track(oboe(), 14), Track(harpsichord(), 15)
    bl, cl = Track(bassoon(), 16), Track(clarinet(), 17)
    long_short(bl, bs, 0, STRUT_1, 0.66)
    long_short(r, rs, 32, STRUT_2, 0.6, 24)
    # He interrupts her.
    for bar in (9, 11, 13):
        bs.line(bar * 4 + 3.0, "A2,:.5 D3,:.5", 0.62)
    cl.line(32, ("F#3:1 A3,:1 F#3,:1 A3,:1 " * 2 + "G3,:1 B3,:1 G3,:1 B3,:1 E3,:1 A3,:1 C#4,:1 A3,:1 "
                 "F#3,:1 A3,:1 F#3,:1 A3,:1 F#3,:1 A#3,:1 C#4,:1 A#3,:1 B3,:1 F#3,:1 G3,:1 A#3,:1 A3,:1 F#3,:1 E3,:1 A3,:1"), 0.34)
    ob.line(64, SIGH, 0.52, 12, 0.98, 0.12)
    bl.line(64, "B2:4 F#2:4 G2:4 D3:2 F#3:2 E3:4 B2:4 E3:2 G#3:2 A3:2 A2:2", 0.4, 0, 0.96)
    long_short(bl, bs, 96, POMP, 0.68, -12)
    long_short(r, rs, 96, POMP, 0.5, 12)
    hc.line(96, "F#4,+A4,:1 .:1 F#4,+A4,:1 .:1 E4,+G4,:1 .:1 E4,+G4,:1 .:1 " * 2, 0.4)
    return [bs, bl, r, rs, ob, hc, cl]


def long_short(slow: Track, short: Track, at: float, text: str, vel: float, shift: int = 0) -> None:
    """Splits a line between held and clipped playing, as a player would."""
    a, b = [], []
    for w in text.split():
        beats = w.partition(":")[2]
        if w[0] != "." and "," in w.partition(":")[0]:
            a.append(".:" + beats)
            b.append(w)
        elif w[0] != "." and float(beats or 1) <= 0.5:
            a.append(".:" + beats)
            b.append(w)
        else:
            a.append(w)
            b.append(".:" + beats)
    slow.line(at, " ".join(a), vel, shift)
    short.line(at, " ".join(b).replace(",", ""), vel, shift, 0.6)


def stem_drive() -> list[Track]:
    """Under the swing: the cart starts to roll."""
    c, d, s, t = Track(celli(), 21), Track(drum(), 22), Track(snare(), 23), Track(timpani(), 24)
    for at, root, _low, chord, _part in halves():
        r = midi(root) + (12 if midi(root) < 36 else 0)
        for k in range(8):
            up = [0, 12, 7, 12][k // 2 % 4] if k % 2 == 0 else 0
            fifth = midi(chord[1]) - 12 if up == 7 else r + up
            c.note(at + k * 0.25, fifth, 0.62 - 0.2 * (k % 2) + 0.12 * (k == 0), 0.2)
        d.note(at, -2, 0.7, 0.6)
        d.note(at + 0.75, 3, 0.4, 0.3)
        d.note(at + 1.0, 0, 0.55, 0.4)
        d.note(at + 1.5, 3, 0.45, 0.3)
        for k in range(8):
            s.note(at + k * 0.25, 0, [0.5, 0.12, 0.2, 0.14, 0.62, 0.12, 0.24, 0.3][k], 0.2)
        t.note(at, 5 if at % 4 == 0 else 0, 0.42, 0.8)
    return [c, d, s, t]


def stem_pomp() -> list[Track]:
    """While things fall down: everybody plays."""
    tb, h, tp, v, bd, cy, sn, gl = (Track(tuba(), 31), Track(horn_short(), 32), Track(trumpet(), 33), Track(violins(), 34),
                                    Track(big_drum(), 35), Track(cymbal(), 36), Track(snare(), 37), Track(glock(), 38))
    hl = Track(horn(), 39)
    for at, root, low, chord, _part in halves():
        tb.note(at, midi(root), 0.8, 0.7)
        tb.note(at + 1.0, midi(low), 0.55, 0.5)
        for n in chord:
            h.note(at + 0.5, midi(n) - 12, 0.6, 0.35)
            h.note(at + 1.5, midi(n) - 12, 0.66, 0.35)
        for k in range(8):
            n = midi(chord[[0, 1, 2, 1, 2, 1, 0, 1][k]]) + 12
            v.note(at + k * 0.25, n, 0.72 if k % 4 == 0 else 0.48, 0.2)
        bd.note(at, 0, 0.75, 1.0)
        for k in (1.0, 1.5, 1.75):
            sn.note(at + k, 0, 0.72 if k == 1.0 else 0.4, 0.3)
        if at % 16 == 0:
            cy.note(at, 0, 0.95, 3.5)
        elif at % 4 == 2:
            cy.note(at + 1, 0, 0.3, 1.2)
    long_short(hl, tp, 0, STRUT_1, 0.72, 12)
    long_short(hl, tp, 32, STRUT_2, 0.72, 0)
    hl.line(64, SIGH, 0.7, 0, 0.98)
    long_short(hl, tp, 96, POMP, 0.78, 0)
    gl.line(96, POMP.replace(",", ""), 0.5, 24)
    return [tb, h, tp, v, bd, cy, sn, gl, hl]


def stem_hush() -> list[Track]:
    """While the shot is in the air: nobody breathes."""
    v, c = Track(violins_trem(), 41), Track(celli_trem(), 42)
    for at, root, _low, chord, _part in halves():
        r = midi(root)
        c.note(at, r + 12 if r < 38 else r, 0.3, 2.1)
        v.note(at, midi(chord[2]) + 12, 0.26, 2.1)
        v.note(at, midi(chord[0]) + 12, 0.2, 2.1)
    return [v, c]


# ------------------------------------------------------------------ stingers
def short(tracks: list[Track]) -> np.ndarray:
    out = sum(t.render() for t in tracks)
    return dsp.fade(dsp.trim(out, -58.0), 0.001, 0.5)


def T(inst: Instrument, seed: int, beats: float) -> Track:
    return Track(inst, seed, 0.007, beats * BEAT + 3.5)


def stinger_win() -> np.ndarray:
    n = 15.0
    tp, tl, h, tb, tm, cy, sn, r, v, gl = (T(trumpet(), 51, n), T(trumpet_long(), 52, n), T(horn(), 53, n), T(tuba(), 54, n),
                                           T(timpani(), 55, n), T(cymbal(), 56, n), T(snare(), 57, n), T(recorder_short(), 58, n),
                                           T(violins(), 59, n), T(glock(), 60, n))
    for k in range(12):
        sn.note(k * 0.125, 0, 0.15 + k * 0.05, 0.12)
    long_short(tl, tp, 1.5, "D4,:.5 D4,:.25 D4,:.25 F#4!:1 A4!:1 G4,:.5 F#4,:.5 G4,:.5 A4,:.5 F#4:1 D4,:.5 A4,:.5 D5!:3", 0.85)
    h.line(2.5, "A3+D4:1 D4+F#4:1 B3+D4:2 A3+D4:1 A3+C#4:1 A3+D4+F#4!:3.5", 0.8)
    tb.line(2.5, "D2!:1 D2:1 G1!:1 A1:1 D2!:1 A1:1 D2!:3", 0.85)
    tm.line(2.5, "D4!:1 .:3 A3:1 A3:.5 A3:.5 D4!:3", 0.85, -62)
    cy.note(2.5, 0, 0.8, 3.0)
    cy.note(8.5, 0, 1.0, 5.0)
    v.line(2.5, "D5:.25 A4:.25 F#4:.25 A4:.25 " * 6 + "D5+F#5+A5!:1.5", 0.7)
    r.line(8.5, "A5:.25 B5:.25 C#6:.25 D6:.25 E6:.25 F#6:.25 G6:.25 A6!:.5", 0.65)
    gl.line(8.5, "D6:.5 F#6:.5 A6:.5 D7:2", 0.5)
    # And the bassoon has the last word.
    bs = T(bassoon_short(), 61, n)
    bs.line(12.5, "A3:.5 F#3:.5 D3!:1", 0.75)
    return short([tp, tl, h, tb, tm, cy, sn, r, v, gl, bs])


def stinger_got() -> np.ndarray:
    """One relative down."""
    tp, h, tb, cy, gl = T(trumpet(), 71, 4), T(horn_short(), 72, 4), T(tuba(), 73, 4), T(cymbal(), 74, 4), T(glock(), 75, 4)
    tp.line(0.1, "A4:.25 A4:.25 D5!:1", 0.85)
    h.line(0.1, "F#4+A3:.5 A3+D4+F#4!:1", 0.75)
    tb.line(0.1, "A1:.5 D2!:1", 0.85)
    cy.note(0.6, 0, 0.72, 1.5)
    gl.line(0.6, "D6+A6:1.5", 0.55)
    return short([tp, h, tb, cy, gl])


def stinger_trick() -> np.ndarray:
    r, p, g = T(recorder_short(), 81, 3), T(violins_pizz(), 82, 3), T(glock(), 83, 3)
    r.line(0, "D6:.2 E6:.2 F#6:.2 A6!:.6", 0.6)
    p.line(0, "D4+A4:.4 F#4+D5!:.6", 0.7)
    g.line(0.6, "A6:1", 0.6)
    return short([r, p, g])


def stinger_miss() -> np.ndarray:
    """The bassoon saw that."""
    bs, b = T(bassoon(), 91, 5), T(bass(), 92, 5)
    bs.line(0, "F3:.8 E3:.6 D#3:.6 D3:1.8", 0.55)
    b.line(3.0, "D2:1", 0.6)
    return short([bs, b])


def stinger_whiff() -> np.ndarray:
    bs = T(bassoon_short(), 95, 3)
    bs.line(0, "D3:.5 C#3:.5 G2!:.5", 0.6)
    return short([bs])


def stinger_open() -> np.ndarray:
    """Curtain up."""
    s, c, v, h = T(snare(), 101, 5), T(cymbal(), 102, 5), T(violins(), 103, 5), T(horn(), 104, 5)
    for k in range(16):
        s.note(k * 0.125, 0, 0.1 + k * 0.035, 0.12)
    v.line(0, "A3:.25 B3:.25 C#4:.25 D4:.25 E4:.25 F#4:.25 G4:.25 A4:.25 D5+F#4!:1", 0.6, 0)
    h.line(2.0, "D3+A3+D4:2.2", 0.7)
    c.note(2.0, 0, 0.6, 2.5)
    return short([s, c, v, h])


STEMS = {"stroll": (stem_stroll, -20.0), "tune": (stem_tune, -18.0), "drive": (stem_drive, -18.0),
         "pomp": (stem_pomp, -15.0), "hush": (stem_hush, -27.0)}
STINGERS = {"win": (stinger_win, -13.0), "got": (stinger_got, -15.0), "trick": (stinger_trick, -19.0),
            "miss": (stinger_miss, -19.0), "whiff": (stinger_whiff, -18.0), "open": (stinger_open, -16.0)}


def work(job: tuple[str, str, str, str, str]) -> str:
    global HALL
    name, vsco, vcsl, out, book = job
    stems = STEMS
    if book:
        score = importlib.import_module(f"score_{book}")
        set_tempo(score.BPM, getattr(score, "BARS", BARS))
        stems = score.stems(sys.modules[__name__])
    ROOTS["vsco"], ROOTS["vcsl"] = Path(vsco), Path(vcsl)
    HALL = dsp.room(1.7, 0.022, 5200.0, 7) * db(-2.0)
    if name in stems:
        make, level = stems[name]
        x = sum(t.render() for t in make())
    else:
        make, level = STINGERS[name]
        x = make()
    x = dsp.band(x, 32.0)
    x = dsp.limit(dsp.loud(x, level), -1.5)
    dsp.save(Path(out) / f"{name}.ogg", x, 0.5)
    return f"{name}: {len(x) / SR:.2f} s, peak {20 * np.log10(np.abs(x).max()):.1f} dB"


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("out")
    p.add_argument("--vsco", required=True)
    p.add_argument("--vcsl", required=True)
    p.add_argument("--only", default="")
    p.add_argument("--book", default="", help="another realm's score: saffron, frostfang, mirefen, cinderreach, skyreach")
    a = p.parse_args()
    names = [n for n in ([*STEMS] if a.book else [*STEMS, *STINGERS]) if not a.only or n in a.only.split(",")]
    with ProcessPoolExecutor(4) as pool:
        for line in pool.map(work, [(n, a.vsco, a.vcsl, a.out, a.book) for n in names]):
            print(line)


if __name__ == "__main__":
    main()
