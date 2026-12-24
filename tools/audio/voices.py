#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""Gives every line of dialogue a voice, in a language nobody speaks.

    python3 tools/audio/voices.py MODEL_DIR FOLEY_DIR OUT [--only WHO]

Each line is turned into nonsense with the same number of syllables, the same
stresses and the same punctuation, spoken by an openly licensed Piper voice
(see CREDITS.md) and then rebuilt to fit the character. The file name is the
speaker plus the MD5 of the English line, so the game finds it from the text.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path

import numpy as np
import soxr
from scipy.signal import iirpeak, lfilter

import dsp
from dsp import SR, band, secs

GAME = Path(__file__).resolve().parents[2] / "game"
# Sounds each of them likes to make.
ONSETS = {
    "king": "b gr br d g v bl dr m gl st h r w gr b".split(),
    "squire": "p t f sp w tr l n k tw y s".split(),
    "wendel": "l v f s z pl fl sh w n t".split(),
    "hortensia": "h pr m r t kw f sh d l".split(),
    "pumble": "m b w l h m bl f n".split(),
    "knight": "k t b d kl st sk r g tr".split(),
}
VOWELS = {
    "king": "o u a oo or um ar".split(),
    "squire": "i e ee ay o u".split(),
    "wendel": "oo ee ay i a ew".split(),
    "hortensia": "or ee ah ay oo er".split(),
    "pumble": "o u um oo er oh".split(),
    "knight": "a i o ar u e".split(),
}
# Nonsense must stay nonsense.
RUDE = re.compile(r"f[uo]+c?k|sh[iey]+t|[ck]u+n+t|d[iy]+c?k|c[oa]+c?k|k[oa]+c?k|t[iy]+tt?s?$|n[iey]+g|f[ae]+g|p[uo]+ss|b[iey]+t?ch|[ck]u+m|w[ae]n?k|"
                  r"tw[ao]t|sl[uo]t|ar+s|as+$|h[oe]+r+$|p[iey]+s|p[oe]+n[iu]s|tur+d|sperm|rap|nazi|hitl|kik|spi[ck]|fart|bum|b[ou]+b", re.I)
CODAS = ["", "", "", "", "n", "l", "m", "sh", "k", "b", "nk", "rt", "ff", "g"]
# voice model, speaker number, size (tape speed), pace, liveliness
CAST = {
    "king": ("en_US-john-medium", None, 0.86, 0.96, 0.9),
    "squire": ("en_GB-cori-medium", None, 1.36, 1.0, 0.95),
    "wendel": ("en_US-bryce-medium", None, 1.17, 0.94, 1.0),
    "hortensia": ("en_GB-cori-medium", None, 0.93, 1.12, 0.95),
    "pumble": ("en_US-norman-medium", None, 0.82, 1.22, 0.7),
    "knight": ("en_US-norman-medium", None, 1.02, 0.94, 0.9),
}


def syllables(word: str) -> int:
    n = len(re.findall(r"[aeiouy]+", re.sub(r"e$", "", word.lower())))
    return max(1, n)


def babble(who: str, line: str) -> str:
    """The same line, in Low Grumboldian."""
    rng = np.random.default_rng(int(hashlib.md5((who + line).encode()).hexdigest()[:8], 16))
    pick = lambda xs: xs[int(rng.integers(len(xs)))]
    out = []
    for token in re.findall(r"[A-Za-z']+|[^A-Za-z']+", line):
        if not re.match(r"[A-Za-z']", token):
            out.append(token.replace("…", "... ").replace("(", ", ").replace(")", ""))
            continue
        n = syllables(token)
        while True:
            w = "".join(pick(ONSETS[who]) + pick(VOWELS[who]) + (pick(CODAS) if k == n - 1 else "") for k in range(n))
            if not RUDE.search((out[-2] if len(out) > 1 else "") + w) and not RUDE.search(w):
                break
        out.append(w.capitalize() if token[0].isupper() else w)
    return "".join(out)


def ring(x: np.ndarray, peaks: list[tuple[float, float, float]]) -> np.ndarray:
    out = x.copy()
    for f, q, g in peaks:
        b, a = iirpeak(f, q, fs=SR)
        out += lfilter(b, a, x, axis=0) * g
    return out


def dress(who: str, x: np.ndarray) -> np.ndarray:
    t = np.arange(len(x)) / SR
    if who == "king":
        # A big chest, and gravel when he gets going.
        x = x + 0.5 * band(x, None, 260) + 0.22 * band(dsp.soft(x * 6.0, 1.5), 300, 2600)
        x = dsp.soft(x * 1.6, 1.2)
    elif who == "wendel":
        x = ring(band(x, 170), [(1250, 3.0, 0.9), (2700, 4.0, 0.5)])
    elif who == "hortensia":
        # Vibrato, for the back row.
        d = (0.0011 * np.sin(2 * np.pi * 5.6 * t) + 0.0012) * SR
        i = np.clip(np.arange(len(x)) - d, 0, len(x) - 1)
        k = i.astype(int)
        f = (i - k)[:, None]
        x = x[k] * (1 - f) + x[np.minimum(k + 1, len(x) - 1)] * f
        x = ring(x, [(900, 2.5, 0.35)])
    elif who == "pumble":
        # Through the eiderdown.
        x = ring(band(x, 80, 2600), [(320, 2.0, 0.6)])
    elif who == "knight":
        # Inside a helmet.
        y = band(x, 260, 4200)
        for ms, g in ((1.9, 0.62), (3.1, 0.5), (4.7, 0.38)):
            n = int(ms * SR / 1000)
            a = np.zeros(n + 1)
            a[0], a[n] = 1.0, -g
            y = y + 0.4 * lfilter([1.0], a, band(x, 260, 4200), axis=0)
        x = ring(y, [(780, 9.0, 0.8), (1910, 12.0, 0.5)])
    return x


def bleat(foley: Path, line: str) -> np.ndarray:
    k = 4 if len(line) > 12 else 2 if len(line) > 5 else 1
    x = dsp.load(foley / f"goat_{k}.ogg")
    if "glub" in line:
        x = dsp.mix((0, 0, band(x, None, 700)), (0.2, -4, dsp.load(foley / "splash_small_3.ogg")))
    return x


def lines_of() -> dict[str, list[str]]:
    d = json.loads((GAME / "data/lines.json").read_text())
    out = {who: [t for group in kinds.values() for t in group] for who, kinds in d["lines"].items()}
    for f in sorted((GAME / "data/castles").glob("*.json")):
        out.setdefault("king", []).extend(json.loads(f.read_text()).get("grievance", []))
    return {k: list(dict.fromkeys(v)) for k, v in out.items()}


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("models")
    p.add_argument("foley")
    p.add_argument("out")
    p.add_argument("--only", default="")
    p.add_argument("--new", action="store_true", help="only lines that have no recording yet")
    p.add_argument("--print", action="store_true")
    a = p.parse_args()
    from piper import PiperVoice, SynthesisConfig

    loaded: dict[str, object] = {}
    booth = dsp.room(0.35, 0.012, 4200.0, 9)
    total = 0
    for who, lines in lines_of().items():
        if a.only and who not in a.only.split(","):
            continue
        for line in lines:
            name = f"{who}_{hashlib.md5(line.encode()).hexdigest()[:10]}.ogg"
            if a.new and (Path(a.out) / name).exists():
                continue
            if who == "goat":
                x = bleat(Path(a.foley), line)
            else:
                model, speaker, size, pace, life = CAST[who]
                if model not in loaded:
                    loaded[model] = PiperVoice.load(str(Path(a.models) / (model + ".onnx")))
                v = loaded[model]
                said = babble(who, line)
                if a.print:
                    print(f"{who}: {line}  ->  {said}")
                shout = line.isupper() or any(w.isupper() and len(w) > 2 for w in line.split()) or "!" in line
                cfg = SynthesisConfig(speaker_id=speaker, length_scale=pace * size * (0.92 if shout else 1.0),
                                      noise_scale=life, noise_w_scale=life, normalize_audio=True)
                np.random.seed(int(name.split("_")[1][:8], 16))
                y = np.concatenate([c.audio_float_array for c in v.synthesize(said, cfg)])
                y = soxr.resample(y.astype(np.float64), v.config.sample_rate * size * (1.05 if shout else 1.0), SR)
                x = dress(who, np.repeat(y[:, None], 2, axis=1))
                x = dsp.trim(x, -42.0, 0.01)
            x = dsp.reverb(x, booth, -24)
            x = dsp.limit(dsp.fade(dsp.loud(band(x, 70), -17.0), 0.004, 0.12), -2.0)
            dsp.save(Path(a.out) / name, x, 0.3, mono=True)
            total += len(x) / SR
    print(f"{total:.0f} s of speech")


if __name__ == "__main__":
    main()
