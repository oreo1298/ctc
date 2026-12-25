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
from scipy.signal import iirpeak, istft, lfilter, stft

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
    "odo": "t tw p k n s kw t".split(),
    "sybil": "s t l p sk n t z".split(),
    "edwin": "w m v s h th l n".split(),
    "agnes": "d b m n w dr l".split(),
    "tobias": "b d w h m gr j".split(),
    "griselda": "gr g sk w t br h".split(),
    "hob": "m h n w m b".split(),
    "wilf": "w y l m f n z".split(),
    "barnaby": "b br bl h r w g d".split(),
    "prudence": "t pr s st k v".split(),
    "osbert": "y n t p l kw w".split(),
    "osgar": "y n t p l kw w".split(),
    "constance": "h v s d t w r".split(),
    "humphrey": "h m w f l v".split(),
    "matilda": "t d m k v l tr".split(),
    "mason_a": "g d b w l n".split(),
    "mason_b": "j w y d l r".split(),
    "ermintrude": "v l n p f w tr".split(),
    "theobald": "v m l d gl s th".split(),
    "dinah": "d m l b t w n".split(),
    "priscilla": "p pr kr m r t f".split(),
    "leopold": "l p k r t sh n".split(),
    "cosmo": "m k h w gl b z".split(),
    "philippa": "f l b k t dr g".split(),
    "aurelio": "l r v sh n f y".split(),
    "balthazar": "b z th d g m bl".split(),
    "valentine": "v l t n f kw".split(),
    "ottilie": "t l w m n h".split(),
    "thaddeus": "th d s t r l n".split(),
    "rufus": "r f b h w y gr".split(),
    "rosalind": "r z l n t s w".split(),
    "cordelia": "d l h w v f sh".split(),
    "isidore": "z d s l n p m".split(),
    "hieronymus": "h r n m w str l".split(),
    "ignatius": "g n sh m h w th".split(),
    "delphine": "d f l p s y n".split(),
    "florian": "f fl r z w b p".split(),
    "beatrix": "b t r kr p tw s".split(),
    "crispin": "kr sp p t s n v".split(),
    "linus": "l b dr v gr tr m".split(),
    "basil": "b z l w m".split(),
    "zenobia": "z n v s bl d str".split(),
    "casimir": "k z m s r b t".split(),
    "frode": "fr d g r v b h".split(),
    "sigrun": "s g r n st v k".split(),
    "arvid": "v d fl r y b w".split(),
    "linnea": "l n f s m t y".split(),
    "ragnar": "r g gr h br v".split(),
    "hedvig": "h d v g p m".split(),
    "torsten": "t st r d b n h".split(),
    "solveig": "s l v f h w".split(),
    "bjarne": "by b n r d m p".split(),
    "thyra": "th r y h m d l".split(),
    "joost": "y st b f r dr h".split(),
    "griet": "gr h t kl s v".split(),
    "maarten": "m r t v sk l d".split(),
    "fenna": "f n l v w s pl".split(),
    "pieter": "p m d r b w gr".split(),
    "cornelis": "k n l r s d m".split(),
    "lotte": "l t w h n s v".split(),
    "saskia": "s sk z w b dr".split(),
    "huib": "h b w y sn t p".split(),
    "wilhelmina": "v l m n h s w".split(),
    "dilys": "d l gl s n p w".split(),
    "emlyn": "l m n gr t d y".split(),
    "blodwen": "bl d w m p l b".split(),
    "idris": "d dr g r h b th".split(),
    "gethin": "g th n m w l h".split(),
    "angharad": "h g r d w y k".split(),
    "emrys": "m r l v s f d".split(),
    "myfanwy": "m f n w v sh l".split(),
    "ifor": "f v y r sp t w".split(),
    "bronwen": "br n w r gr d l".split(),
    "mother": "m n r d st w b".split(),
    "ruprecht": "r pr h l v g".split(),
    "walburga": "w l b r g sh k".split(),
    "balduin": "b l d v w pl fl".split(),
    "kunigunde": "k n g d st p r".split(),
    "eberhard": "t k b d h t k".split(),
    "roswitha": "r z w p h f l".split(),
    "leberecht": "l b r m n h v".split(),
    "adelbert": "d l b m n s w".split(),
    "irmgard": "m g r n w t h".split(),
}
VOWELS = {
    "king": "o u a oo or um ar".split(),
    "squire": "i e ee ay o u".split(),
    "wendel": "oo ee ay i a ew".split(),
    "hortensia": "or ee ah ay oo er".split(),
    "pumble": "o u um oo er oh".split(),
    "knight": "a i o ar u e".split(),
    "odo": "i e ee a ay".split(),
    "sybil": "i ee e ay i".split(),
    "edwin": "oo or ah oh ee".split(),
    "agnes": "a o u ee ay".split(),
    "tobias": "o u oy er a".split(),
    "griselda": "o a u or ar".split(),
    "hob": "o u er um".split(),
    "wilf": "i u ay oo e".split(),
    "barnaby": "ar oh or um a".split(),
    "prudence": "i ee e ay oo".split(),
    "osbert": "ee i oo a e".split(),
    "osgar": "ee i oo a e".split(),
    "constance": "or ah ay oo ee".split(),
    "humphrey": "oh er oo um or".split(),
    "matilda": "a ee i oh ay".split(),
    "mason_a": "u o ar er ow".split(),
    "mason_b": "oy u er i ow".split(),
    "ermintrude": "ee oo i ay ah".split(),
    "theobald": "oh or ah er oo".split(),
    "dinah": "a i oo ay u".split(),
    "priscilla": "i ee ar or ay".split(),
    "leopold": "oh ee ay a i".split(),
    "cosmo": "oh o er or ah".split(),
    "philippa": "i u a oh ar".split(),
    "aurelio": "oh ay ee ah oo".split(),
    "balthazar": "ar u oh or a".split(),
    "valentine": "a ay i ew e".split(),
    "ottilie": "o i er ay oh".split(),
    "thaddeus": "a ee u i ay".split(),
    "rufus": "oo u ow er a".split(),
    "rosalind": "o ay i ee a".split(),
    "cordelia": "or ee ah oo ay".split(),
    "isidore": "i oh e ay oo".split(),
    "hieronymus": "ay oh er i u".split(),
    "ignatius": "ay u oh er or".split(),
    "delphine": "ee e oo ay i".split(),
    "florian": "o i a ow ee".split(),
    "beatrix": "ee i a ay e".split(),
    "crispin": "i e ee a oy".split(),
    "linus": "ah oh ee ar oo".split(),
    "basil": "a oo u ah er".split(),
    "zenobia": "oh ee ah ay or".split(),
    "casimir": "a i ee ow u".split(),
    "frode": "oh u er oo a".split(),
    "sigrun": "i oo e ay u".split(),
    "arvid": "ar i ee ow ay".split(),
    "linnea": "i ay ee e a".split(),
    "ragnar": "a ar o ow u".split(),
    "hedvig": "e i oo o er".split(),
    "torsten": "or o e u oy".split(),
    "solveig": "oh ay oo ee i".split(),
    "bjarne": "ar u e ow oh".split(),
    "thyra": "ee ah i ay er".split(),
    "joost": "oh oo or a er".split(),
    "griet": "ee i ay e u".split(),
    "maarten": "ar a ay oh e".split(),
    "fenna": "e a ee ow i".split(),
    "pieter": "ee er u ow o".split(),
    "cornelis": "or er oh ee ay".split(),
    "lotte": "oh oo ah ay ee".split(),
    "saskia": "a ah ee oo er".split(),
    "huib": "ow i u ee ay".split(),
    "wilhelmina": "i ay ee ah oo".split(),
    "dilys": "i ee a er ay".split(),
    "emlyn": "e i u ow oy".split(),
    "blodwen": "o e oh ow er".split(),
    "idris": "i o ow ar u".split(),
    "gethin": "e er i or oh".split(),
    "angharad": "a ar ah oy ow".split(),
    "emrys": "ah oh ee e oo".split(),
    "myfanwy": "u a oo i ew".split(),
    "ifor": "ee or i u ay".split(),
    "bronwen": "o e ow or ee".split(),
    "mother": "u or ar o ee".split(),
    "ruprecht": "oo e ay or ee".split(),
    "walburga": "a er ah oo i".split(),
    "balduin": "a oo ow i oh".split(),
    "kunigunde": "oo i u ee o".split(),
    "eberhard": "i o e i ar".split(),
    "roswitha": "o i ee ay oo".split(),
    "leberecht": "ay e er oh u".split(),
    "adelbert": "a e er i u".split(),
    "irmgard": "er ar i ow or".split(),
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
    "odo": ("en_US-bryce-medium", None, 1.28, 0.86, 0.8),
    "sybil": ("en_GB-cori-medium", None, 1.10, 0.90, 0.6),
    "edwin": ("en_US-john-medium", None, 1.10, 1.14, 1.0),
    "agnes": ("en_GB-cori-medium", None, 1.02, 0.94, 1.0),
    "tobias": ("en_US-bryce-medium", None, 0.96, 0.96, 1.0),
    "griselda": ("en_GB-cori-medium", None, 0.84, 0.94, 0.9),
    "hob": ("en_US-norman-medium", None, 0.90, 1.18, 0.5),
    "wilf": ("en_GB-cori-medium", None, 1.24, 1.16, 0.7),
    "barnaby": ("en_US-john-medium", None, 0.78, 0.98, 1.0),
    "prudence": ("en_GB-cori-medium", None, 1.18, 0.98, 0.7),
    "osbert": ("en_US-bryce-medium", None, 1.22, 0.88, 1.0),
    "osgar": ("en_US-bryce-medium", None, 1.18, 0.88, 1.0),
    "constance": ("en_GB-cori-medium", None, 0.90, 1.24, 0.8),
    "humphrey": ("en_US-norman-medium", None, 0.94, 1.30, 0.8),
    "matilda": ("en_GB-cori-medium", None, 0.98, 0.86, 0.9),
    "mason_a": ("en_US-john-medium", None, 0.92, 0.94, 0.8),
    "mason_b": ("en_US-norman-medium", None, 1.12, 0.90, 0.9),
    "ermintrude": ("en_GB-cori-medium", None, 1.16, 0.88, 1.0),
    "theobald": ("en_US-norman-medium", None, 0.86, 1.10, 0.8),
    "dinah": ("en_GB-alba-medium", None, 1.04, 0.9, 0.9),
    "priscilla": ("en_GB-alba-medium", None, 0.88, 1.04, 0.9),
    "leopold": ("en_GB-northern_english_male-medium", None, 1.16, 0.9, 0.8),
    "cosmo": ("en_US-norman-medium", None, 0.9, 1.06, 0.9),
    "philippa": ("en_GB-alba-medium", None, 0.92, 0.9, 0.8),
    "aurelio": ("en_US-bryce-medium", None, 1.12, 0.98, 1.0),
    "balthazar": ("en_US-john-medium", None, 0.76, 1.16, 1.0),
    "valentine": ("en_GB-northern_english_male-medium", None, 1.24, 0.92, 1.0),
    "ottilie": ("en_GB-cori-medium", None, 1.0, 1.2, 0.5),
    "thaddeus": ("en_GB-northern_english_male-medium", None, 0.98, 1.0, 0.7),
    "rufus": ("en_GB-northern_english_male-medium", None, 0.84, 0.98, 1.0),
    "rosalind": ("en_GB-alba-medium", None, 1.14, 0.86, 0.9),
    "cordelia": ("en_GB-cori-medium", None, 0.96, 1.12, 1.0),
    "isidore": ("en_US-bryce-medium", None, 1.32, 1.0, 0.8),
    "hieronymus": ("en_GB-northern_english_male-medium", None, 1.06, 1.18, 1.0),
    "ignatius": ("en_US-norman-medium", None, 1.04, 1.44, 0.8),
    "delphine": ("en_GB-alba-medium", None, 1.2, 1.06, 0.8),
    "florian": ("en_US-bryce-medium", None, 1.24, 0.8, 1.0),
    "beatrix": ("en_GB-cori-medium", None, 1.06, 1.02, 0.9),
    "crispin": ("en_GB-northern_english_male-medium", None, 1.32, 0.96, 0.9),
    "linus": ("en_US-john-medium", None, 0.86, 0.98, 1.0),
    "basil": ("en_US-norman-medium", None, 0.84, 1.16, 0.8),
    "zenobia": ("en_GB-alba-medium", None, 0.82, 1.1, 1.0),
    "casimir": ("en_GB-northern_english_male-medium", None, 1.4, 0.88, 0.9),
    "frode": ("en_US-john-medium", None, 0.84, 1.04, 1.0),
    "sigrun": ("en_GB-cori-medium", None, 0.94, 0.98, 0.8),
    "arvid": ("en_US-bryce-medium", None, 1.26, 0.86, 1.0),
    "linnea": ("en_GB-alba-medium", None, 1.18, 0.98, 0.8),
    "ragnar": ("en_GB-northern_english_male-medium", None, 0.8, 1.08, 1.0),
    "hedvig": ("en_GB-alba-medium", None, 0.84, 1.18, 0.7),
    "torsten": ("en_GB-northern_english_male-medium", None, 0.88, 0.94, 1.0),
    "solveig": ("en_GB-cori-medium", None, 1.04, 1.1, 0.8),
    "bjarne": ("en_US-norman-medium", None, 1.08, 0.98, 1.0),
    "thyra": ("en_GB-cori-medium", None, 1.12, 1.16, 1.0),
    "joost": ("en_US-john-medium", None, 0.80, 1.08, 0.9),
    "griet": ("en_GB-cori-medium", None, 1.08, 0.92, 0.9),
    "maarten": ("en_GB-northern_english_male-medium", None, 1.12, 1.02, 0.9),
    "fenna": ("en_GB-alba-medium", None, 1.24, 0.86, 1.0),
    "pieter": ("en_GB-northern_english_male-medium", None, 0.90, 1.02, 0.9),
    "cornelis": ("en_US-norman-medium", None, 0.80, 1.34, 0.5),
    "lotte": ("en_GB-alba-medium", None, 1.22, 1.08, 1.0),
    "saskia": ("en_GB-alba-medium", None, 0.94, 0.96, 0.9),
    "huib": ("en_US-bryce-medium", None, 1.30, 0.84, 1.0),
    "wilhelmina": ("en_GB-cori-medium", None, 0.98, 1.20, 0.7),
    "dilys": ("en_GB-alba-medium", None, 1.02, 0.96, 0.9),
    "emlyn": ("en_GB-northern_english_male-medium", None, 1.00, 0.92, 1.0),
    "blodwen": ("en_GB-cori-medium", None, 0.92, 1.06, 0.9),
    "idris": ("en_US-john-medium", None, 0.74, 1.06, 0.9),
    "gethin": ("en_US-norman-medium", None, 0.92, 1.36, 0.3),
    "angharad": ("en_GB-alba-medium", None, 0.90, 1.02, 1.0),
    "emrys": ("en_GB-northern_english_male-medium", None, 1.08, 1.24, 1.0),
    "myfanwy": ("en_GB-cori-medium", None, 1.14, 1.12, 0.6),
    "ifor": ("en_US-bryce-medium", None, 1.36, 0.82, 1.0),
    "bronwen": ("en_GB-cori-medium", None, 0.86, 1.10, 1.0),
    "mother": ("en_GB-alba-medium", None, 0.86, 0.96, 0.7),
    "ruprecht": ("en_GB-northern_english_male-medium", None, 0.94, 1.16, 0.6),
    "walburga": ("en_GB-alba-medium", None, 0.98, 1.04, 0.9),
    "balduin": ("en_US-bryce-medium", None, 0.90, 0.92, 1.0),
    "kunigunde": ("en_GB-cori-medium", None, 1.06, 0.90, 0.6),
    "eberhard": ("en_US-norman-medium", None, 1.20, 0.80, 0.5),
    "roswitha": ("en_GB-alba-medium", None, 1.20, 1.10, 0.8),
    "leberecht": ("en_US-norman-medium", None, 1.00, 1.50, 1.0),
    "adelbert": ("en_US-bryce-medium", None, 1.20, 1.06, 0.8),
    "irmgard": ("en_GB-cori-medium", None, 1.12, 0.88, 1.0),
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


# Whose voice is built the same way, near enough.
KIN = {"barnaby": "king", "mason_a": "king", "osbert": "wendel", "osgar": "wendel", "odo": "wendel",
       "constance": "hortensia", "edwin": "hortensia", "hob": "pumble", "balthazar": "king", "linus": "king",
       "rufus": "tobias", "basil": "pumble", "cosmo": "theobald", "ignatius": "tomb", "cordelia": "hortensia",
       "zenobia": "zenobia", "crispin": "sybil", "leopold": "sybil", "aurelio": "wendel", "priscilla": "tobias",
       "frode": "king", "sigrun": "prudence", "arvid": "wendel", "ragnar": "tobias", "hedvig": "griselda",
       "torsten": "king", "joost": "king", "griet": "prudence", "pieter": "tobias", "cornelis": "theobald",
       "saskia": "griselda", "wilhelmina": "hortensia",
       "emlyn": "tobias", "idris": "king", "gethin": "theobald",
       "ruprecht": "sybil", "balduin": "king", "kunigunde": "prudence", "adelbert": "wendel", "walburga": "griselda"}


def whisper(x: np.ndarray) -> np.ndarray:
    """The breath and the shape of the mouth, and none of the voice."""
    f, _, z = stft(x[:, 0], SR, nperseg=1024, noverlap=768)
    loud = np.abs(z)
    # Smear the harmonics together, keep the vowels.
    k = np.hanning(15)
    loud = np.apply_along_axis(lambda c: np.convolve(c, k / k.sum(), "same"), 0, loud)
    turn = np.exp(2j * np.pi * np.random.random(z.shape))
    _, y = istft(loud * np.clip(f / 900.0, 0.06, 3.2)[:, None] * turn, SR, nperseg=1024, noverlap=768)
    y = np.resize(y, len(x))
    return band(np.repeat(y[:, None], 2, axis=1), 300, 9500)


def dress(who: str, x: np.ndarray, aloud: bool = True) -> np.ndarray:
    t = np.arange(len(x)) / SR
    if who == "solveig" and not aloud:
        return whisper(x)
    if who == "thyra":
        # Ninety-one, and a slight shake in it. Not in the arm.
        d = (0.0016 * np.sin(2 * np.pi * 6.4 * t) + 0.0017) * SR
        i = np.clip(np.arange(len(x)) - d, 0, len(x) - 1)
        k = i.astype(int)
        f = (i - k)[:, None]
        x = x[k] * (1 - f) + x[np.minimum(k + 1, len(x) - 1)] * f
        return ring(band(x, 200), [(1700, 3.0, 0.5)])
    if who == "lotte" and aloud:
        # The catch in it is professional.
        t0 = np.exp(-(((t * 1.7) % 1.0 - 0.5) / 0.06) ** 2)
        return ring(band(x, 220), [(1100, 2.5, 0.5)]) * (1.0 - 0.55 * t0[:, None])
    if who == "huib":
        # There is a clothes peg on it.
        return ring(band(x, 300, 3400), [(980, 5.0, 1.1), (2300, 6.0, 0.4)])
    if who == "angharad":
        # Over four tons of hammer, whether or not it is running.
        y = band(dsp.soft(x * 5.0, 1.6), 260, 4600)
        return ring(0.5 * x + 0.5 * y, [(1400, 2.0, 0.7), (2600, 3.0, 0.5)])
    if who == "emrys":
        # He does not so much speak as ring, in A.
        return ring(band(x, 130), [(220 * r, 40.0, g) for r, g in ((1, 1.6), (2, 1.3), (2.5, 0.9), (3, 0.9), (4, 0.6))])
    if who == "mother":
        # She does not raise it. The room lowers itself.
        return ring(band(x, 110) + 0.45 * band(x, None, 380), [(640, 2.5, 0.4), (2400, 3.0, 0.4)])
    if who == "eberhard":
        # On the beat: eleven to the second, and a tick on every one.
        beat = np.clip(np.cos(2 * np.pi * 5.5 * t), -0.25, 1.0)[:, None]
        return ring(band(x, 260), [(1750, 6.0, 0.9), (3500, 8.0, 0.5)]) * (0.72 + 0.28 * beat)
    if who == "leberecht":
        # A slower shake than Thyra's, and a whistle where there was a tooth.
        d = (0.0021 * np.sin(2 * np.pi * 4.3 * t) + 0.0022) * SR
        i = np.clip(np.arange(len(x)) - d, 0, len(x) - 1)
        k = i.astype(int)
        f = (i - k)[:, None]
        x = x[k] * (1 - f) + x[np.minimum(k + 1, len(x) - 1)] * f
        return ring(band(x, 190, 6000), [(1300, 3.0, 0.5), (3900, 9.0, 0.7)])
    if who == "bronwen":
        # From the inside of a dragon, through its nose.
        y = ring(band(dsp.soft(x * 3.0, 1.4), 180, 3400), [(310, 6.0, 0.9), (740, 7.0, 0.8), (1480, 6.0, 0.6)])
        for ms, g in ((7.3, 0.5), (11.9, 0.42), (17.1, 0.3), (29.0, 0.2)):
            n = int(ms * SR / 1000)
            y[n:] += y[:-n] * g
        return 0.35 * x + 0.65 * y
    who = KIN.get(who, who)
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
    elif who in ("sybil", "prudence"):
        # Through a very straight nose.
        x = ring(band(x, 240), [(1500, 3.0, 0.8), (3100, 5.0, 0.5)])
    elif who == "theobald":
        # There is a church in it wherever he goes.
        x = dsp.reverb(x + 0.4 * band(x, None, 300), dsp.room(1.8, 0.03, 3000.0, 4), -11)
    elif who == "tomb":
        # From quite a long way in.
        x = dsp.reverb(band(x, 90, 3400), dsp.room(1.1, 0.018, 2200.0, 6), -9)
    elif who == "zenobia":
        # Every word lands like a gong in the next room.
        x = x + 0.4 * band(x, None, 300)
        x = dsp.reverb(x, dsp.room(0.9, 0.02, 5200.0, 12), -15)
    elif who in ("tobias", "griselda"):
        x = x + 0.35 * band(x, None, 320)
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
                x = dress(who, np.repeat(y[:, None], 2, axis=1), shout)
                x = dsp.trim(x, -42.0, 0.01)
            x = dsp.reverb(x, booth, -24)
            x = dsp.limit(dsp.fade(dsp.loud(band(x, 70), -17.0), 0.004, 0.12), -2.0)
            dsp.save(Path(a.out) / name, x, 0.3, mono=True)
            total += len(x) / SR
    print(f"{total:.0f} s of speech")


if __name__ == "__main__":
    main()
