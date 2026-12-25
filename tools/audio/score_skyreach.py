# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's strut, for the last time, and where he got it.

It comes up out of the storm in the minor, with the wind in the cellos and the
whole sky on its side. Then the weather holds its breath, and somebody winds up
a musical box: the same notes, at half the pace, in his own key. It was never a
march. It is what his mother sang to him. After that everybody who is staying
in the house joins in, a bar late and all at once, and the storm comes back.
Original to Siegefall; played by `band.py --book skyreach`.
"""
import numpy as np

BPM = 104.0
BARS = 48
CHORDS = {
    "Dm": ("D2", "A1", ["D4", "F4", "A4"]), "Gm": ("G1", "D2", ["D4", "G4", "Bb4"]), "A7": ("A1", "E2", ["C#4", "E4", "G4"]),
    "Bb": ("Bb1", "F2", ["D4", "F4", "Bb4"]), "F": ("F1", "C2", ["C4", "F4", "A4"]), "C": ("C2", "G1", ["C4", "E4", "G4"]),
    "D": ("D2", "A1", ["D4", "F#4", "A4"]), "G": ("G1", "D2", ["D4", "G4", "B4"]), "A": ("A1", "E2", ["C#4", "E4", "A4"]),
    "Em": ("E2", "B1", ["E4", "G4", "B4"]), "Bm": ("B1", "F#2", ["D4", "F#4", "B4"]), "F#m": ("F#1", "C#2", ["C#4", "F#4", "A4"]),
}
STORM = "Dm Dm Bb Dm Gm Gm A7 A7 Dm Dm F Bb Gm A7 Dm Dm "
HARMONY = (STORM + "Dm Dm Bb Dm Gm Gm A7 A7 Dm Dm Bb Bb Gm Gm A7 A7 "
           "D D D D G A D D G G Em Em A7 A7 A A " "D D D D D F#m Bm Bm G Em A7 A7 D D D D "
           "Dm Dm C C Gm Gm Dm A7 Dm Dm C C Gm A7 Dm Dm " + STORM).split()
STRUT_1 = ("D3!:1 F3,:.5 A3,:.5 D4:1.5 C4:.5  Bb3,:.5 A3,:.5 Bb3,:.5 C4,:.5 A3:1.5 .:.5 "
           "G3!:1 Bb3,:.5 D4,:.5 E4:1 D4,:.5 Bb3,:.5  C#4,:.5 Bb3,:.5 A3,:.5 G3,:.5 E3:1 A3,:1 "
           "D3!:1 F3,:.5 A3,:.5 D4:1.5 E4:.5  F4,:.5 E4,:.5 D4,:.5 C4,:.5 Bb3:1 F3,:1 "
           "G3,:.5 A3,:.5 Bb3,:.5 G3,:.5 A3,:.5 Bb3,:.5 C#4,:.5 A3,:.5  D4!:1 A3,:.5 F3,:.5 D3:1 .:1")
STRUT_2 = ("D3!:1 F3,:.5 A3,:.5 D4:1.5 C4:.5  Bb3,:.5 A3,:.5 Bb3,:.5 C4,:.5 A3:1.5 .:.5 "
           "G3!:1 Bb3,:.5 D4,:.5 E4:1 G4,:.5 E4,:.5  C#4,:.5 E4,:.5 A4,:.5 G4,:.5 E4:1 C#4,:1 "
           "D4!:1 F4,:.5 E4,:.5 D4:1 A3,:1  Bb3!:1 D4,:.5 F4,:.5 Bb4:1.5 A4:.5 "
           "G4,:.5 F4,:.5 D4,:1 Bb3,:.5 G3,:.5 D4,:1  E4!:1 D4,:.5 C#4,:.5 A3:1 .:1")
# Every note of the first strut, as it was before he put boots on it.
SLEEP_1 = ("D4:2 F#4:1 A4:1  D5:3 C#5:1  B4:1 A4:1 B4:1 C#5:1  A4:3 .:1  "
           "G4:2 B4:1 D5:1  E5:2 D5:1 B4:1  C#5:1 B4:1 A4:1 G4:1  E4:2 A4:2")
SLEEP_2 = ("D4:2 F#4:1 A4:1  D5:3 E5:1  F#5:1 E5:1 D5:1 C#5:1  B4:2 F#4:2  "
           "G4:1 A4:1 B4:1 G4:1  A4:1 B4:1 C#5:1 A4:1  D5:2 A4:1 F#4:1  D4:3 .:1")
POMP = ("D4!:1 D4,:.5 E4,:.5 F4:1 D4,:1 E4!:1 C4,:.5 E4,:.5 G4:1.5 .:.5 "
        "D4!:1 Bb3,:.5 D4,:.5 G4:1 F4,:1 F4,:.5 E4,:.5 D4,:.5 E4,:.5 A3:1.5 .:.5 "
        "D4!:1 D4,:.5 E4,:.5 F4:1 A4,:1 G4!:1 E4,:.5 G4,:.5 C5:1.5 .:.5 "
        "Bb4,:.5 A4,:.5 G4,:.5 F4,:.5 E4,:.5 D4,:.5 C#4,:.5 E4,:.5 D4!:1 A3,:.5 A3,:.5 D4:1 .:1")
# What each of them has to add, whenever anybody stops for breath.
ASIDES = (("oboe", 6.0, "C5,:.5 E5,:.5 G5,:.5 E5,:.5"), ("clarinet", 10.0, "D4,:.5 G4,:.5 Bb4,:.5 D5,:.5"), ("bassoon", 14.0, "C#3,:.5 E3,:.5 G3,:.5 A3,:.5"),
          ("flute", 20.0, "E5,:.5 G5,:.5 C6,:.5 G5,:.5"), ("oboe", 22.0, "C5,:.5 G4,:.5 E5,:.5 C5,:.5"), ("clarinet", 24.0, "D5,:.5 Bb4,:.5 G4,:.5 D4,:.5"), ("flute", 30.0, "D6,:.5 A5,:.5 F5,:.5 D5,:.5"))


def plain(text: str) -> str:
    return text.replace(",", "").replace("!", "")


def stems(B):
    """`B` is the running `band` module, with its samples and its tempo."""
    I, K, T, midi = B.Instrument, B.Kit, B.Track, B.midi
    struck = "Idiophones/Struck Idiophones/"

    def at_gain(inst, gain: float):
        inst.gain = gain
        return inst

    def concert(**k): return I("vcsl", "Chordophones/Composite Chordophones/Concert Harp", **{"match": "mf", "gain": -12, "pan": 0.42, "release": 1.4, "wet": -10, "middle": 4, **k})
    def music_box(**k): return I("vcsl", "Idiophones/Plucked Idiophones/Kalimba, Kenya", **{"gain": 2, "pan": 0.0, "release": 1.1, "wet": -9, "lo": 380, "middle": 3, **k})
    def comb(gain: float = -25): return at_gain(B.glock(), gain)
    def flute(**k): return I("vsco", "Woodwinds/Flute/susvib", gain=-11, pan=0.28, release=0.16, wet=-9, late=0.04, **k)
    def flute_short(**k): return I("vsco", "Woodwinds/Flute/stac", gain=-11, pan=0.28, release=0.14, wet=-10, **k)
    def violas(**k): return I("vsco", "Strings/Viola Section/susvib", **{"gain": -9, "pan": 0.12, "release": 0.5, "wet": -9, "late": 0.06, **k})
    def glasses(**k): return I("vcsl", "Idiophones/Friction Idiophones/Wine Glasses/Sustains/Slow", **{"gain": -14, "pan": -0.15, "release": 1.2, "wet": -4, "late": 0.12, **k})
    def trombone(**k): return I("vsco", "Brass/Tenor Trombone/sus", **{"gain": -9, "pan": -0.3, "release": 0.22, "wet": -9, "late": 0.03, **k})
    def tuba_long(**k): return I("vsco", "Brass/Tuba/sus", gain=-8, pan=-0.08, release=0.3, wet=-11, late=0.05, **k)
    def tower(**k): return I("vcsl", struck + "Tubular Bells 2", match="C4", middle=4, tune=False, gain=-17, pan=-0.4, release=2.0, wet=-3, hi=3000, **k)

    def tick(**k):
        s = struck + "Woodblock/"
        f = sorted(p.name for p in (B.ROOTS["vcsl"] / s).glob("*.wav"))
        return K("vcsl", [[s + f[0]], [s + f[min(1, len(f) - 1)]]], **{"gain": -27, "pan": -0.3, "wet": -13, "release": 0.12, "hi": 5200, **k})

    def halves():
        for i, name in enumerate(HARMONY):
            yield i * 2.0, *CHORDS[name], i // 16, i

    def gust(t, at: float, low: int, chord: list[str], vel: float, beats: float = 2.0) -> None:
        """Up through the chord and down again, sixteen to the bar: the wind has found the stairs."""
        tones = sorted({low + 12 * o + (midi(n) - low) % 12 for n in chord for o in (0, 1)})
        n = int(beats * 4)
        for k in range(n):
            j = round((len(tones) - 1) * (0.5 - 0.5 * np.cos(2 * np.pi * k / n)))
            t.note(at + k * 0.25, tones[j], vel * (0.62 + 0.38 * np.sin(np.pi * k / n)), 0.22)

    def stroll():
        b, h, c, k_, g, v, d = (T(B.bass(), 1), T(concert(), 2, 0.012), T(at_gain(B.celli_trem(), -20), 3), T(tick(), 4), T(comb(gain=-31), 5), T(violas(gain=-19), 6), T(at_gain(B.big_drum(), -14), 7))
        for at, root, low, chord, part, i in halves():
            first = at % 4 == 0
            asleep = part in (2, 3)
            if asleep:
                # The box goes round. One can hear it going round.
                b.note(at, midi(root if first else low), 0.4, 1.7)
                for q in range(4):
                    h.note(at + q * 0.5, midi(chord[(0, 1, 2, 1)[q]]) - (12 if q == 0 else 0), 0.42 if q == 0 else 0.28, 1.6)
                for q in range(2):
                    k_.note(at + q, 0, 0.3 if q else 0.45, 0.1)
                continue
            b.note(at, midi(root if first else low), 0.74 if first else 0.56, 0.9)
            up = [midi(chord[0]) - 12, midi(chord[1]) - 12, midi(chord[2]) - 12, midi(chord[0]), midi(chord[1]), midi(chord[2]), midi(chord[1]), midi(chord[0])]
            for q in range(8):
                h.note(at + q * 0.25, up[q if first else 7 - q], 0.46 if q == 0 else 0.26, 0.8)
            c.note(at, midi(root) + 12, 0.34, 1.9)
            v.note(at, midi(chord[1]) - 12, 0.3, 1.9)
            if i % 8 == 0:
                d.note(at, -4, 0.34, 2.4)
            if i % 4 == 3:
                g.note(at + 1.0, midi(chord[2]) + 24, 0.4, 1.0)
        return [b, h, c, k_, g, v, d]

    def tune():
        bs, bl, ob, cl, fl, fs, mb, gl, va, vi, ho = (T(B.bassoon_short(), 11), T(B.bassoon(), 12), T(B.oboe(), 13), T(B.clarinet(), 14), T(flute(), 15), T(flute_short(), 16),
                                                      T(music_box(), 17, 0.004), T(comb(), 18, 0.004), T(violas(), 19), T(at_gain(B.violins_long(), -15), 20), T(at_gain(B.horn(), -12), 21))
        for at in (0, 160):
            B.long_short(bl, bs, at, STRUT_1, 0.66)
            cl.line(at, plain(STRUT_1), 0.34, 12, 0.6)
        B.long_short(bl, bs, 32, STRUT_2, 0.62)
        B.long_short(fl, fs, 32, STRUT_2, 0.5, 24)
        # Wound up once. It gets a little slower towards the end of the spring, but only a little.
        mb.line(64, SLEEP_1, 0.6, 0, 1.0)
        gl.line(64, SLEEP_1, 0.42, 12, 1.0)
        for q, n in enumerate("D3 A3 F#3 A3".split() * 8):
            mb.note(64 + q, midi(n) if HARMONY[32 + q // 2] in ("D", "A", "A7") else midi(n) + (-2 if n == "A3" else 1 if n == "F#3" else 0), 0.24, 1.0)
        # And then somebody hums it, who has not had to think of the words for forty years.
        va.line(96, SLEEP_2, 0.52, 0, 1.0, 0.1)
        ob.line(96, SLEEP_2, 0.3, 12, 1.0, 0.08)
        vi.line(96, "F#5:4 F#5:4 F#5:2 A5:2 F#5:4 D5:2 E5:2 E5:4 F#5:4 F#5:3 .:1", 0.24, 0, 1.0)
        ho.line(96, "A3:4 A3:4 A3:4 B3:2 F#3:2 G3:4 C#4:4 A3:4 F#3:3 .:1", 0.32, 0, 1.0)
        gl.line(112, plain(" ".join(SLEEP_2.split()[13:])), 0.24, 24, 1.0)
        B.long_short(bl, bs, 128, POMP, 0.68, -12)
        who = {"oboe": ob, "clarinet": cl, "bassoon": bs, "flute": fs}
        for name, at, text in ASIDES:
            who[name].line(128 + at, text, 0.52, 0, 0.6)
        cl.line(132, " ".join(POMP.split()[:22]), 0.26, 0, 0.6)
        return [bs, bl, ob, cl, fl, fs, mb, gl, va, vi, ho]

    def drive():
        c, v, d, sn, t, bt = T(B.celli(), 22), T(at_gain(B.violins(), -14), 23), T(B.drum(), 24), T(at_gain(B.snare(), -17), 25), T(B.timpani(), 26), T(trombone(gain=-13), 27)
        for at, root, _low, chord, part, _i in halves():
            r = midi(root) + (12 if midi(root) < 36 else 0)
            gust(c, at, r, chord, 0.72)
            if part in (1, 4, 5):
                gust(v, at, midi(chord[0]) + 12, chord, 0.5)
            d.note(at, -2, 0.8, 0.6)
            for k, x in ((0.5, 0.3), (0.75, 0.42), (1.5, 0.5), (1.75, 0.34)):
                d.note(at + k, 2, x, 0.3)
            for k in range(8):
                sn.note(at + k * 0.25, 0, (0.18, 0.1, 0.14, 0.2, 0.5, 0.12, 0.2, 0.26)[k], 0.2)
            if at % 4 == 0:
                t.note(at, 0, 0.6, 1.0)
                bt.note(at, r, 0.5, 1.8)
            if at % 32 == 30:
                for k in range(8):
                    t.note(at + k * 0.25, 0, 0.3 + 0.07 * k, 0.4)
        return [c, v, d, sn, t, bt]

    def pomp():
        tb, tl, tr, h, ho, tp, tpl, v, vl, fl, bd, cy, sn, gl, be = (
            T(B.tuba(), 31), T(tuba_long(), 32), T(trombone(), 33), T(B.horn_short(), 34), T(B.horn(), 35), T(B.trumpet(), 36), T(B.trumpet_long(), 37), T(B.violins(), 38),
            T(at_gain(B.violins_long(), -10), 39), T(flute(), 40), T(B.big_drum(), 41), T(B.cymbal(), 42), T(B.snare(), 43), T(B.glock(), 44), T(tower(), 45))
        for at, root, low, chord, part, i in halves():
            calm = part in (2, 3)
            tb.note(at, midi(root), 0.84, 0.75)
            tb.note(at + 1.0, midi(low), 0.6, 0.5)
            if calm:
                tl.note(at, midi(root) + (12 if midi(root) < 34 else 0), 0.5, 1.9)
            for n in chord:
                h.note(at + 0.5, midi(n) - 12, 0.56, 0.35)
                h.note(at + 1.5, midi(n) - 12, 0.62, 0.35)
            gust(v, at, midi(chord[0]) + 12, chord, 0.74)
            bd.note(at, 0, 0.86 if at % 4 == 0 else 0.62, 1.0)
            for k in (1.0, 1.5, 1.75):
                sn.note(at + k, 0, 0.66 if k == 1.0 else 0.36, 0.3)
            if at % 16 == 0:
                cy.note(at, 0, 0.95, 3.5)
                be.note(at, midi(root) + 24, 0.5, 4.0)
            elif at % 8 == 6:
                cy.note(at + 1, 0, 0.3, 1.2)
        for at in (0, 160):
            B.long_short(tpl, tp, at, STRUT_1, 0.76, 0)
            ho.line(at, plain(STRUT_1), 0.62, 12, 0.7)
            tr.line(at, plain(STRUT_1), 0.6, 0, 0.7)
        B.long_short(tpl, tp, 32, STRUT_2, 0.78, 0)
        ho.line(32, plain(STRUT_2), 0.62, 0, 0.7)
        # He knows it is a lullaby. He would like it at full strength all the same.
        for at, text in ((64, SLEEP_1), (96, SLEEP_2)):
            tpl.line(at, text, 0.78, 0, 0.98)
            ho.line(at, text, 0.74, -12, 0.98)
            tr.line(at, text, 0.66, -12, 0.98)
            vl.line(at, text, 0.8, 12, 1.0)
            fl.line(at, text, 0.6, 12, 1.0)
            gl.line(at, text, 0.5, 24, 1.0)
        B.long_short(tpl, tp, 128, POMP, 0.8, 0)
        ho.line(128, plain(POMP), 0.66, -12, 0.75)
        gl.line(128, plain(POMP), 0.42, 24)
        return [tb, tl, tr, h, ho, tp, tpl, v, vl, fl, bd, cy, sn, gl, be]

    def hush():
        """Above the weather. It is very quiet up there, and there is a great deal of it."""
        w, w2, c, k_, m = T(glasses(), 51), T(glasses(gain=-18, pan=0.35), 52), T(B.celli_trem(), 53), T(tick(gain=-33), 54), T(music_box(gain=-12), 55)
        for at, root, _low, chord, _part, i in halves():
            r = midi(root)
            c.note(at, r + 12 if r < 38 else r, 0.24, 2.0)
            same = i % 2 == 0 and HARMONY[i + 1] == HARMONY[i]
            if i % 2 == 0 or HARMONY[i - 1] != HARMONY[i]:
                w.note(at, midi(chord[1]) + 12, 0.34, 3.8 if same else 1.9)
                w2.note(at, midi(chord[2]) + 12, 0.28, 3.8 if same else 1.9)
            for q in range(2):
                k_.note(at + q, 0, 0.5 if q == 0 else 0.3, 0.1)
            if i % 8 == 0:
                for q, n in enumerate((chord[0], chord[1], chord[2])):
                    m.note(at + q * 0.5, midi(n) + (12 if midi(n) < 71 else 0), 0.3, 1.5)
        return [w, w2, c, k_, m]

    return {"stroll": (stroll, -20.0), "tune": (tune, -18.0), "drive": (drive, -18.0), "pomp": (pomp, -15.0), "hush": (hush, -27.0)}
