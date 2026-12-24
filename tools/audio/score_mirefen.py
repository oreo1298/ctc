# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's strut at his own funeral. It means to be a march, but the bearers
live on boats and can only do three to the bar. Halfway along comes the wedding
that nobody remembers, and then the man with the street organ, who has been told
that he is paid by the tune. Original to Siegefall; played by
`band.py --book mirefen`.
"""
BPM = 126.0
BARS = 48  # of four, as `band.py` counts: sixty-four of three.
CHORDS = {
    "Cm": ("C2", "G1", ["Eb4", "G4", "C5"]), "Fm": ("F1", "C2", ["F4", "Ab4", "C5"]),
    "Eb": ("Eb2", "Bb1", ["Eb4", "G4", "Bb4"]), "Bb": ("Bb1", "F2", ["D4", "F4", "Bb4"]),
    "Ab": ("Ab1", "Eb2", ["Eb4", "Ab4", "C5"]), "G": ("G1", "D2", ["D4", "F4", "B4"]),
    "C": ("C2", "G1", ["E4", "G4", "Bb4"]),
}
HARMONY = ("Cm Cm Cm Cm Fm Fm Cm Cm Eb Eb Bb Bb Ab G Cm Cm " "Cm Cm Cm Cm Fm Fm Eb Eb Ab Ab Cm Cm Fm G Cm Cm "
           "Eb Eb Ab Ab Eb Eb Bb Bb Cm Cm Ab Ab Fm Bb Eb G " "Cm Cm G G G G Cm Cm C C Fm Fm Cm G Cm Cm").split()
STRUT_1 = ("C3!:1 Eb3:1 G3,:1  C4:2 Bb3:1  Ab3:1 G3,:1 Ab3:1  Bb3,:1 G3:2  "
           "F3!:1 Ab3:1 C4,:1  Eb4:2 C4:1  G3:1 Ab3,:1 G3:1  Eb3:2 .:1  "
           "Eb3!:1 G3:1 Bb3,:1  Eb4:2 D4:1  D4:1 C4,:1 Bb3:1  D4:2 Bb3:1  "
           "C4:1 Bb3,:1 Ab3:1  B3:1 A3,:1 G3:1  C4!:2 G3,:1  C3:2 .:1")
STRUT_2 = ("C3!:1 Eb3:1 G3,:1  C4:2 Bb3:1  Ab3:1 G3,:1 Ab3:1  Bb3,:1 G3:2  "
           "F3!:1 Ab3:1 C4,:1  F4:2 Eb4:1  Eb4:1 D4,:1 Eb4:1  G4:2 .:1  "
           "Ab4:1 G4:1 Eb4,:1  C4:2 Eb4:1  G4:1 F4,:1 Eb4:1  C4:2 .:1  "
           "F4:1 Eb4,:1 C4:1  B3:1 D4:1 F4,:1  Eb4!:1 D4,:1 C4:1  C4:2 .:1")
# What the band would have played, had there been a wedding.
VOWS = ("Bb3:2 G3:1  Eb4:2 D4:1  C4:3  Eb4:2 C4:1  Bb3:2 G3:1  Bb3:2 Eb4:1  F4:5 .:1  "
        "G4:2 F4:1  Eb4:2 G4:1  F4:2 Eb4:1  C4:3  C4:1 F4:1 Eb4:1  D4:1 C4:1 D4:1  Eb4:3  D4:2 B3:1")
POMP = ("C4!:1 C4,:.5 D4,:.5 Eb4:1  G4:2 Eb4:1  D4!:1 D4,:.5 Eb4,:.5 F4:1  Ab4:2 F4:1  "
        "B3!:1 D4:1 F4,:1  Eb4:1 D4,:1 B3:1  C4!:1 Eb4:1 G4,:1  C5:2 .:1  "
        "Bb4!:1 C5,:.5 Bb4,:.5 G4:1  E4:2 G4:1  Ab4!:1 C5,:.5 Ab4,:.5 F4:1  C4:2 F4:1  "
        "Eb4,:.5 D4,:.5 Eb4,:.5 F4,:.5 G4:1  F4,:.5 Eb4,:.5 D4:1 B3:1  C4!:1 G3,:.5 G3,:.5 C4:1  C4:2 .:1")


def plain(text: str) -> str:
    return text.replace(",", "").replace("!", "")


def stems(B):
    """`B` is the running `band` module, with its samples and its tempo."""
    I, K, T, midi = B.Instrument, B.Kit, B.Track, B.midi
    pipes = "Aerophones/Edge-blown Aerophones/"

    def village(**k): return I("vcsl", pipes + "Renaissance Organ/8'", gain=-15, pan=-0.2, release=0.16, wet=-12, **{"hi": 4200, **k})
    def flutes(**k): return I("vcsl", pipes + "Renaissance Organ/4'", pan=0.22, release=0.1, wet=-13, **{"gain": -15, **k})
    def street(**k): return I("vcsl", pipes + "Renaissance Organ/Full", gain=-11, pan=0.05, release=0.07, wet=-14, **k)
    def chapel(**k): return I("vcsl", pipes + "Pipe Organ/Quiet", gain=-13, pan=0.0, release=0.8, wet=-7, late=0.05, **k)
    def pedal(**k): return I("vcsl", pipes + "Pipe Organ/Quiet Pedal", gain=-9, pan=0.0, release=0.7, wet=-9, late=0.05, **k)
    def reeds(**k): return I("vcsl", "Aerophones/Free Aerophones/Harmonica-Hohner-Super64/Sustains/Vib", gain=-14, pan=0.2, release=0.12, wet=-11, late=0.03, hi=6000, **k)
    def bass_recorder(**k): return I("vcsl", pipes + "Baroque Bass Recorder/SusVib", gain=-9, pan=-0.12, release=0.12, wet=-10, late=0.03, **k)
    def chimes(**k): return I("vcsl", "Idiophones/Struck Idiophones/Hand Chimes", gain=-14, pan=0.35, release=1.3, wet=-8, **k)
    def tower(**k): return I("vcsl", "Idiophones/Struck Idiophones/Tubular Bells 2", match="C4", middle=4, tune=False, gain=-17, pan=-0.45, release=2.0, wet=-3, hi=3000, **k)

    def frame(**k):
        s = "Membranophones/Struck Membranophones/Frame Drum/HDrumL_"
        return K("vcsl", [[s + "Hand_rr1_Sum.wav"], [s + "Hit_v2_rr1_Sum.wav", s + "Hit_v2_rr2_Sum.wav"], [s + "Hit_v3_rr1_Sum.wav", s + "Hit_v3_rr2_Sum.wav"]],
                 **{"gain": -7, "pan": -0.12, "wet": -12, "release": 0.6, **k})

    def tap(**k):
        s = "Membranophones/Struck Membranophones/Frame Drum/HDrumS_"
        return K("vcsl", [[s + "HitMuted_v2_rr1_Sum.wav", s + "HitMuted_v2_rr2_Sum.wav"], [s + "HitMuted_v3_rr1_Sum.wav", s + "HitMuted_v3_rr2_Sum.wav"]],
                 gain=-13, pan=0.2, wet=-14, release=0.2, **k)

    def drips(**k):
        s = "Idiophones/Struck Idiophones/Woodblock/wood_click"
        return K("vcsl", [[s + f"_pp_rr{i}.wav" for i in (1, 2, 3)], [s + "_mp.wav"]], gain=-26, pan=0.6, wet=-7, release=0.1, pitch=1.9, **k)

    def bars():
        for i, name in enumerate(HARMONY):
            yield i * 3.0, *CHORDS[name], i // 16, i

    def held(i: int) -> float:
        """Bars until the chord changes, two at most, or 0 in the middle of one."""
        if i % 2 and HARMONY[i - 1] == HARMONY[i]:
            return 0.0
        return 6.0 if i % 2 == 0 and HARMONY[i + 1] == HARMONY[i] else 3.0

    def stroll():
        b, l, d, t, o, h, be, dr = (T(B.bass(), 1), T(B.lute(), 2, 0.012), T(frame(pitch=0.8), 3), T(tap(), 4), T(village(hi=1900), 5),
                                    T(B.harp(), 6, 0.012), T(tower(), 7), T(drips(), 8, 0.02))
        for at, root, low, chord, part, i in bars():
            b.note(at, midi(root if i % 2 == 0 or HARMONY[i - 1] != HARMONY[i] else low), 0.68, 1.5)
            for k in (1.0, 2.0):
                for j, n in enumerate(chord):
                    l.note(at + k + j * 0.02, midi(n) - 12, 0.4 if k == 1.0 else 0.3, 0.7)
            # The muffled drum: two slow, and one that comes in late.
            if i % 2 == 0:
                d.note(at, 0, 0.6, 1.4)
            else:
                d.note(at, 0, 0.4, 1.0)
                t.note(at + 2.0, 2, 0.36, 0.2)
                t.note(at + 2.5, 0, 0.26, 0.2)
            if (long := held(i)):
                for n in chord[:2]:
                    o.note(at, midi(n) - 12, 0.34, long - 0.15)
            if part in (1, 2):
                for k, n in enumerate([chord[0], chord[1], chord[2], chord[1]]):
                    h.note(at + 0.5 * k + 1.0, midi(n), 0.38 if k == 0 else 0.27, 1.4)
            if i % 8 == 0:
                be.note(at, midi("C4"), 0.34, 7.0)
            for k in range(3):
                if (i * 5 + k * 3) % 7 < 2:
                    dr.note(at + k + 0.37 * ((i + k) % 3), (i * 3 + k) % 5 - 2, 0.26, 0.1)
        return [b, l, d, t, o, h, be, dr]

    def tune():
        bs, bl, br, o, r, f, c, og = (T(B.bassoon_short(), 11), T(B.bassoon(), 12), T(bass_recorder(), 13), T(B.oboe(), 14),
                                      T(reeds(), 15), T(flutes(), 16), T(chimes(), 17), T(village(), 18))
        B.long_short(bl, bs, 0, STRUT_1, 0.62)
        br.line(0.01, plain(STRUT_1), 0.42, 12)
        o.line(48, plain(STRUT_2), 0.52, 12, 0.96)
        r.line(48.02, plain(STRUT_2), 0.36, 0, 0.94)
        B.long_short(bl, bs, 48, STRUT_2, 0.42)
        r.line(96, VOWS, 0.6, 12, 0.98, 0.1)
        br.line(96.02, VOWS, 0.4, 0, 0.98)
        for i in range(32, 48):
            chord = CHORDS[HARMONY[i]][2]
            if (long := held(i)):
                og.note(i * 3, midi(chord[0]) - 12, 0.36, long - 0.1)
                og.note(i * 3, midi(chord[2]) - 12, 0.32, long - 0.1)
            c.note(i * 3, midi(chord[1]) + 12, 0.32, 2.6)
            if i % 4 == 3:
                c.note(i * 3 + 1.5, midi(chord[2]) + 12, 0.24, 1.6)
        # The organ man, from the far side of the lake.
        f.line(144, POMP, 0.5, 0)
        B.long_short(bl, bs, 144, POMP, 0.52, -12)
        r.line(144.01, plain(POMP), 0.36, 0, 0.9)
        return [bs, bl, br, o, r, f, c, og]

    def drive():
        c, d, t, ti, l = T(B.celli(), 21), T(frame(pitch=0.88), 22), T(tap(), 23), T(B.timpani(), 24), T(B.celli_long(lo=55, hi=1500), 25)
        for at, root, low, _chord, _part, i in bars():
            r = midi(root) + (12 if midi(root) < 36 else 0)
            for k in range(6):
                hit = k in (0, 3)
                c.note(at + k / 2, r + (0, 0, 7, 12, 7, 0)[k], 0.76 if hit else 0.44, 0.34)
            d.note(at, 0, 0.88, 0.9)
            d.note(at + 1.5, 3, 0.5, 0.4)
            for k in (2, 4, 5):
                t.note(at + k / 2, 0, 0.55 if k == 4 else 0.32, 0.2)
            if i % 2 == 0:
                ti.note(at, 0, 0.44, 1.2)
            if (long := held(i)):
                l.note(at, r, 0.4, long)
        return [c, d, t, ti, l]

    def pomp():
        s, f, tb, h, gl, bd, sn, cy, v, tp = (T(street(), 31), T(flutes(gain=-14), 32), T(B.tuba(), 33), T(B.horn_short(), 34), T(B.glock(), 35),
                                              T(B.big_drum(), 36), T(B.snare(), 37), T(B.cymbal(), 38), T(B.violins(), 39), T(B.trumpet(), 40))
        s.human = f.human = 0.003  # It is a machine, and proud of it.
        for at, root, low, chord, part, i in bars():
            tb.note(at, midi(root if i % 2 == 0 else low), 0.82, 0.8)
            for k in (1.0, 2.0):
                for n in chord:
                    s.note(at + k, midi(n) - 12, 0.44, 0.4)
                    h.note(at + k, midi(n) - 12, 0.5 if k == 1.0 else 0.4, 0.35)
                sn.note(at + k, 0, 0.5 if k == 1.0 else 0.38, 0.25)
            if i % 4 == 3:
                for k in (0.5, 1.5, 2.5):
                    sn.note(at + k, 0, 0.3, 0.2)
            bd.note(at, 0, 0.82 if i % 2 == 0 else 0.62, 1.0)
            for k in range(6):
                v.note(at + k / 2, midi(chord[(0, 1, 2, 1, 2, 1)[k]]) + 12, 0.7 if k in (0, 3) else 0.42, 0.3)
            if i % 8 == 0:
                cy.note(at, 0, 0.9, 3.5)
            elif i % 4 == 3:
                cy.note(at + 2, 0, 0.26, 0.9)
        s.line(0, STRUT_1, 0.72, 12, 0.88)
        s.line(48, STRUT_2, 0.72, 0, 0.88)
        s.line(96, VOWS, 0.72, 12, 0.94)
        s.line(144, POMP, 0.78, 0, 0.88)
        for at, text, up in ((0, STRUT_1, 12), (48, STRUT_2, 12), (96, VOWS, 12), (144, POMP, 0)):
            f.line(at, plain(text), 0.55, up, 0.85)
            gl.line(at, plain(text), 0.5, up + 12, 0.8)
        tp.line(0.01, STRUT_1, 0.6, 12)
        tp.line(144.01, POMP, 0.66, 0)
        return [s, f, tb, h, gl, bd, sn, cy, v, tp]

    def hush():
        """Evensong, a long way off, and the tide coming up the nave."""
        o, p, v, be, dr = T(chapel(), 41), T(pedal(), 42), T(B.violins_trem(), 43), T(tower(), 44), T(drips(), 45, 0.02)
        for at, _root, _low, chord, _part, i in bars():
            if (long := held(i)):
                o.note(at, midi(chord[0]), 0.34, long + 0.2)
                o.note(at + 0.6, midi(chord[2]), 0.26, long - 0.6)
                # The foot stays where it was put unless it would be rude.
                p.note(at, midi("B1") if HARMONY[i] in ("G", "Bb") and HARMONY[i] == "G" else midi("Bb1") if HARMONY[i] == "Bb" else midi("C2"), 0.3, long + 0.1)
            if i % 4 == 2:
                v.note(at, midi(chord[1]) + 12, 0.18, 4.5)
            if i % 16 == 0:
                be.note(at, midi("C4") - 12, 0.3, 8.0)
            if (i * 5) % 7 < 3:
                dr.note(at + (i % 3) * 0.9, (i * 3) % 7 - 3, 0.22, 0.1)
        return [o, p, v, be, dr]

    return {"stroll": (stroll, -20.0), "tune": (tune, -18.0), "drive": (drive, -18.0), "pomp": (pomp, -15.0), "hush": (hush, -27.0)}
