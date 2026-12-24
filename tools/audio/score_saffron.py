# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's strut in the desert: the same tune in the minor, with the band's
collars undone. Three and three and two, over a drone nobody has the energy to
change. Original to Siegefall; played by `band.py --book saffron`.
"""
BPM = 100.0
CHORDS = {
    "Dm": ("D2", "A1", ["D4", "F4", "A4"]), "Gm": ("G1", "D2", ["D4", "G4", "Bb4"]),
    "A": ("A1", "E2", ["C#4", "E4", "A4"]), "A7": ("A1", "E2", ["C#4", "G4", "Bb4"]),
    "Bb": ("Bb1", "F2", ["D4", "F4", "Bb4"]), "C": ("C2", "G1", ["C4", "E4", "G4"]),
    "F": ("F2", "C2", ["C4", "F4", "A4"]), "Eb": ("Eb2", "Bb1", ["Eb4", "G4", "Bb4"]),
}
HARMONY = ("Dm Dm Dm Dm Gm Gm Dm Dm Bb Bb C C A A Dm Dm " "Dm Dm Dm Dm Gm Gm Bb Bb Eb Eb Dm Dm A7 A7 Dm Dm "
           "F F C C Gm Gm Dm Dm Bb Bb F F Eb Eb A A7 " "Dm Dm Eb Eb Dm Dm C C Dm Dm Gm Gm A A7 Dm Dm").split()
STRUT_1 = ("D3!:1 F3,:.5 A3,:.5 D4:1.5 C#4:.5  Bb3,:.5 A3,:.5 Bb3,:.5 C#4,:.5 A3:1.5 .:.5 "
           "G3!:1 Bb3,:.5 D4,:.5 F4:1 D4,:.5 Bb3,:.5  A3,:.5 Bb3,:.5 A3,:.5 G3,:.5 F3:1 D3,:1 "
           "Bb3!:1 D4,:.5 F4,:.5 G4:1.5 F4:.5  C4,:.5 E4,:.5 G4,:.5 E4,:.5 C4:1 G3,:1 "
           "C#4,:.5 D4,:.5 E4,:.5 C#4,:.5 A3,:.5 Bb3,:.5 C#4,:.5 A3,:.5  D4!:1 A3,:.5 F3,:.5 D3:1 .:1")
STRUT_2 = ("D3!:1 F3,:.5 A3,:.5 D4:1.5 C#4:.5  Bb3,:.5 A3,:.5 Bb3,:.5 C#4,:.5 A3:1.5 .:.5 "
           "G3!:1 Bb3,:.5 D4,:.5 G4:1 F4,:.5 D4,:.5  F4,:.5 D4,:.5 Bb3,:.5 D4,:.5 F4:1 D4,:1 "
           "Eb4!:1 G4,:.5 Bb4,:.5 G4:1.5 Eb4:.5  D4,:.5 F4,:.5 A4,:.5 F4,:.5 D4:1 A3,:1 "
           "C#4,:.5 E4,:.5 G4,:.5 E4,:.5 C#4,:.5 Bb3,:.5 A3,:1  D4!:1 A3,:.5 F3,:.5 D3:1 .:1")
# Somebody remembers what a river looked like.
MIRAGE = ("A4:3 G4:.5 F4:.5  G4:2 E4:2  D4:1 F4:.5 G4:.5 Bb4:2  A4:3 F4:1 "
          "D4:1 F4:1 Bb4:1.5 A4:.5  C5:2 A4:1 F4:1  G4:1.5 F4:.5 Eb4:1 G4:1  E4:1 G4:.5 F4:.5 E4:1 C#4:1")
POMP = ("D4!:1 D4,:.5 E4,:.5 F4:1 D4,:1  Eb4!:1 G4,:.5 Eb4,:.5 Bb4:1.5 .:.5 "
        "A4!:1 F4,:.5 A4,:.5 D4:1 F4,:1  E4,:.5 G4,:.5 C4,:.5 E4,:.5 G4:1.5 .:.5 "
        "D4!:1 F4,:.5 A4,:.5 D5:1 A4,:1  Bb4!:1 G4,:.5 D4,:.5 G4:1.5 .:.5 "
        "A4,:.5 G4,:.5 F4,:.5 E4,:.5 C#4,:.5 Bb3,:.5 C#4,:.5 E4,:.5  D4!:1 A3,:.5 A3,:.5 D4:1 .:1")
# Eight to the bar, and where the hand comes down: low, edge, or neither.
HAND = "D . . t . . D t  D . t t . . D .".split()


def stems(B):
    """`B` is the running `band` module, with its samples and its tempo."""
    I, K, T, midi = B.Instrument, B.Kit, B.Track, B.midi

    def psaltery(**k): return I("vcsl", "Chordophones/Zithers/Psaltery, Bowed and Plucked/Pluck", gain=-10, pan=-0.35, release=0.9, wet=-13, **k)
    def psaltery_bow(**k): return I("vcsl", "Chordophones/Zithers/Psaltery, Bowed and Plucked/LongBow", gain=-15, pan=0.3, release=0.35, wet=-9, late=0.05, hi=7500, **k)
    def tenor(**k): return I("vcsl", "Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/SusVib", gain=-9, pan=0.2, release=0.12, late=0.03, wet=-10, **k)
    def tenor_short(**k): return I("vcsl", "Aerophones/Edge-blown Aerophones/Baroque Tenor Recorder/Staccato", gain=-9, pan=0.2, release=0.1, wet=-11, **k)
    def hand_drum(**k):
        s = B.P + "drums/tenor/tenor_lower/tenor_"
        return K("vsco", [[s + "pp_1.wav", s + "pp_2.wav", s + "pp_3.wav"], [s + "mp_1.wav"], [s + f"mf_{i}.wav" for i in (1, 2, 3, 4)]],
                 gain=-9, pan=0.12, wet=-15, pitch=0.62, hi=3800, release=0.4, **k)

    def halves():
        for i, name in enumerate(HARMONY):
            yield i * 2.0, *CHORDS[name], i // 16

    def beat(low, edge, soft=1.0):
        for bar in range(B.BARS):
            for k, w in enumerate(HAND[(bar % 2) * 8:(bar % 2) * 8 + 8]):
                at = bar * 4 + k * 0.5
                if w == "D":
                    low.note(at, 0, 0.66 * soft, 0.7)
                elif w == "t":
                    edge.note(at, 14, 0.42 * soft, 0.2)
                elif bar % 4 == 3:
                    edge.note(at + 0.25, 17, 0.2 * soft, 0.12)

    def stroll():
        b, l, d, e, s, h, dr = (T(B.bass(), 1), T(B.lute(), 2, 0.013), T(hand_drum(), 3), T(hand_drum(), 4), T(B.shaker(), 5),
                                T(B.harp(), 6, 0.013), T(B.celli_long(lo=60, hi=1800), 7))
        dr.inst.gain -= 7
        for at, root, low, chord, part in halves():
            first = at % 4 == 0
            if first:
                b.note(at, midi(root), 0.72, 1.3)
                b.note(at + 1.5, midi(low), 0.5, 1.0)
                b.note(at + 3.0, midi(root), 0.56, 0.8)
                for k, t in enumerate((0.0, 1.5, 3.0) if part != 2 else (0.0, 3.0)):
                    for j, n in enumerate(chord):
                        l.note(at + t + 0.5 + j * 0.02, midi(n) - 12, 0.46 - 0.05 * k, 0.6)
                    l.note(at + t + 1.0, midi(chord[1]) - 12, 0.28, 0.35)
                # The drone: open fifths, whatever anybody else is doing.
                dr.note(at, midi("D2"), 0.32, 4.15)
                dr.note(at, midi("A2"), 0.26, 4.15)
            if part in (2, 3):
                for k, n in enumerate([chord[0], chord[1], chord[2], chord[1]] if first else [chord[2], chord[1], chord[0], chord[1]]):
                    h.note(at + k * 0.5, midi(n), 0.36 + 0.1 * (k == 0), 1.5)
            for k in range(4):
                s.note(at + k * 0.5, 0, 0.3 + 0.3 * ((int(at * 2) + k) % 3 == 0), 0.2)
        beat(d, e)
        return [b, l, d, e, s, h, dr]

    def tune():
        bs, bl, p, r, rs, bow, ob = (T(B.bassoon_short(), 11), T(B.bassoon(), 12), T(psaltery(), 13, 0.012), T(tenor(), 14),
                                     T(tenor_short(), 15), T(psaltery_bow(), 16), T(B.oboe(), 17))
        B.long_short(bl, bs, 0, STRUT_1, 0.62)
        B.long_short(r, rs, 32, STRUT_2, 0.62, 12)
        # The psaltery runs alongside, a little behind and rather pleased.
        p.line(32.02, STRUT_2.replace(",", "").replace("!", ""), 0.42, 12)
        for bar, run in ((1, "A4:.25 Bb4:.25 C#5:.25 D5:.25"), (3, "A4:.25 G4:.25 F4:.25 D4:.25"), (5, "G4:.25 E4:.25 C5:.25 G4:.25"), (7, "D5:.25 A4:.25 F4:.25 D4:.25")):
            p.line(bar * 4 + 3.0, run, 0.44)
        ob.line(64, MIRAGE, 0.5, 12, 0.98, 0.12)
        bow.line(64, "F4:4 E4:4 G4:4 F4:4 D4:4 F4:4 Eb4:4 E4:4", 0.32, 12, 1.0)
        bl.line(64, "F2:4 C3:4 G2:4 D3:4 Bb2:4 F2:4 Eb3:4 A2:4", 0.36, 0, 0.96)
        B.long_short(bl, bs, 96, POMP, 0.66, -12)
        B.long_short(r, rs, 96, POMP, 0.52, 12)
        p.line(96.02, POMP.replace(",", "").replace("!", ""), 0.42, 12)
        return [bs, bl, p, r, rs, bow, ob]

    def drive():
        c, d, e, s, t = T(B.celli(), 21), T(B.drum(), 22), T(hand_drum(), 23), T(B.snare(), 24), T(B.timpani(), 25)
        for at, root, _low, chord, _part in halves():
            r = midi(root) + (12 if midi(root) < 36 else 0)
            for k in range(8):
                j = (int(at * 4) + k) % 16
                hit = j in (0, 6, 12)
                c.note(at + k * 0.25, r + (12 if j in (3, 9, 14) else 7 if j in (4, 10) else 0), 0.74 if hit else 0.42, 0.2)
                s.note(at + k * 0.25, 0, 0.56 if hit else 0.14 + 0.08 * (k % 2), 0.2)
            if at % 4 == 0:
                for x, v in ((0.0, 0.75), (1.5, 0.6), (3.0, 0.7)):
                    d.note(at + x, -3, v, 0.6)
                    e.note(at + x + 0.5, 12, 0.5, 0.2)
                    e.note(at + x + 0.75, 14, 0.36, 0.15)
                t.note(at, 0, 0.45, 0.8)
        return [c, d, e, s, t]

    def pomp():
        tb, h, tp, v, bd, cy, sn, p, hl = (T(B.tuba(), 31), T(B.horn_short(), 32), T(B.trumpet(), 33), T(B.violins(), 34), T(B.big_drum(), 35),
                                           T(B.cymbal(), 36), T(B.snare(), 37), T(psaltery(), 38), T(B.horn(), 39))
        for at, root, low, chord, _part in halves():
            if at % 4 == 0:
                tb.note(at, midi(root), 0.82, 1.0)
                tb.note(at + 1.5, midi(low), 0.6, 0.8)
                tb.note(at + 3.0, midi(root), 0.7, 0.6)
                for x in (0.5, 2.0, 3.5):
                    for n in chord:
                        h.note(at + x, midi(n) - 12, 0.64, 0.35)
                for x, w in ((0.0, 0.8), (1.5, 0.55), (3.0, 0.7)):
                    bd.note(at + x, 0, w, 1.0)
                for x in (1.0, 2.0, 2.5, 3.5, 3.75):
                    sn.note(at + x, 0, 0.7 if x in (1.0, 2.5) else 0.4, 0.3)
            for k in range(8):
                n = midi(chord[[0, 1, 2, 1, 2, 1, 0, 1][k]]) + 12
                v.note(at + k * 0.25, n, 0.74 if (int(at * 4) + k) % 16 in (0, 6, 12) else 0.46, 0.2)
            if at % 16 == 0:
                cy.note(at, 0, 0.95, 3.5)
            elif at % 8 == 6:
                cy.note(at + 1, 0, 0.3, 1.2)
        B.long_short(hl, tp, 0, STRUT_1, 0.72, 12)
        B.long_short(hl, tp, 32, STRUT_2, 0.72, 0)
        hl.line(64, MIRAGE, 0.7, 0, 0.98)
        B.long_short(hl, tp, 96, POMP, 0.78, 0)
        p.line(0.02, STRUT_1.replace(",", "").replace("!", ""), 0.6, 24)
        p.line(96.02, POMP.replace(",", "").replace("!", ""), 0.6, 12)
        return [tb, h, tp, v, bd, cy, sn, p, hl]

    def hush():
        """The heat haze, and one note that will not lie down."""
        v, c, bow = T(B.violins_trem(), 41), T(B.celli_trem(), 42), T(psaltery_bow(), 43)
        for at, root, _low, chord, _part in halves():
            c.note(at, midi("D2") + (12 if at % 4 else 0), 0.26, 2.1)
            c.note(at, midi("A2"), 0.24, 2.1)
            v.note(at, midi(chord[2]) + 12, 0.24, 2.1)
            if at % 8 == 0:
                bow.note(at, midi("A5"), 0.24, 7.0)
                bow.note(at + 4, midi("Bb5"), 0.2, 3.4)
        return [v, c, bow]

    return {"stroll": (stroll, -20.0), "tune": (tune, -18.0), "drive": (drive, -18.0), "pomp": (pomp, -15.0), "hush": (hush, -27.0)}
