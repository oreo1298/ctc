# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's strut as they walk it in the north: a gangar, three to every
beat, in boots, through snow. Halfway along it turns out to have been a lullaby
all the time, and Grandmother remembers the words. Original to Siegefall;
played by `band.py --book frostfang`.
"""
BPM = 84.0
CHORDS = {
    "Em": ("E2", "B1", ["E4", "G4", "B4"]), "A": ("A1", "E2", ["C#4", "E4", "A4"]),
    "G": ("G1", "D2", ["D4", "G4", "B4"]), "D": ("D2", "A1", ["D4", "F#4", "A4"]),
    "C": ("C2", "G1", ["C4", "E4", "G4"]), "Am": ("A1", "E2", ["C4", "E4", "A4"]),
    "Bm": ("B1", "F#1", ["D4", "F#4", "B4"]), "B": ("B1", "F#1", ["D#4", "F#4", "B4"]),
}
HARMONY = ("Em Em Em Em A A Em Em G G D D C B Em Em " "Em Em Em Em A A G G C C Em Em Am B Em Em "
           "G G C C G G D D Em Em C C Am D G B " "Em Em D D C C Bm Bm Em Em D D C B Em Em").split()


def three(text: str) -> str:
    """Lengths written in thirds of a beat, which is how they count up there."""
    return " ".join(f"{w.partition(':')[0]}:{float(w.partition(':')[2]) / 3:.6f}" for w in text.split())


STRUT_1 = three("E3!:3 G3:2 B3,:1 E4:4 D4:2  C#4:2 B3,:1 C#4:2 D4,:1 B3:5 .:1  "
                "A3!:3 C#4:2 E4,:1 G4:3 E4:2 C#4,:1  B3:2 C#4,:1 B3:2 A3,:1 G3:3 E3:3  "
                "G3!:3 B3:2 D4,:1 G4:4 F#4:2  F#4:2 E4,:1 D4:2 E4,:1 F#4:3 D4:2 A3,:1  "
                "E4:2 D4,:1 C4:2 E4,:1 D#4:2 C#4,:1 B3:3  E4!:3 B3:2 G3,:1 E3:4 .:2")
STRUT_2 = three("E3!:3 G3:2 B3,:1 E4:4 D4:2  C#4:2 B3,:1 C#4:2 D4,:1 B3:5 .:1  "
                "A3!:3 C#4:2 E4,:1 A4:3 G4:2 E4,:1  D4:2 E4,:1 G4:2 A4,:1 B4:4 .:2  "
                "C5:3 B4:2 G4,:1 E4:3 G4:2 E4,:1  B4:4 A4:2 G4:3 E4:3  "
                "A4:2 G4,:1 E4:2 C4,:1 B3:2 C#4,:1 D#4:2 F#4,:1  E4!:3 B3:2 G3,:1 E3:4 .:2")
# The words are about a wolf. It ends well for the wolf.
LULLABY = three("D4:4 B3:2 G4:4 F#4:2  E4:6 G4:4 E4:2  D4:4 B3:2 D4:4 G4:2  A4:9 .:3  "
                "B4:4 A4:2 G4:4 B4:2  A4:4 G4:2 E4:6  E4:2 F#4:1 G4:2 E4:1 F#4:2 E4:1 D4:3  G4:6 F#4:3 D#4:3")
POMP = three("E4!:3 E4:2 F#4,:1 G4:3 E4:3  F#4!:3 D4:2 F#4,:1 A4:5 .:1  "
             "G4!:3 E4:2 G4,:1 C5:3 B4:2 G4,:1  F#4:2 E4,:1 D4:2 E4,:1 B3:5 .:1  "
             "E4!:3 G4:2 B4,:1 E5:3 B4:3  D5!:3 A4:2 F#4,:1 A4:5 .:1  "
             "G4,:1 F#4,:1 E4,:1 D4,:1 C4,:1 E4,:1 D#4:2 F#4,:1 B4:3  E4!:3 B3:2 B3,:1 E4:4 .:2")


def plain(text: str) -> str:
    return text.replace(",", "").replace("!", "")


def stems(B):
    """`B` is the running `band` module, with its samples and its tempo."""
    I, K, T, midi = B.Instrument, B.Kit, B.Track, B.midi

    def fiddle(**k): return I("vcsl", "Chordophones/Zithers/Psaltery, Bowed and Plucked/LongBow", gain=-11, pan=0.22, release=0.22, wet=-11, late=0.04, hi=6500, **k)
    def glasses(**k): return I("vcsl", "Idiophones/Friction Idiophones/Wine Glasses/Sustains/Slow", gain=-9, pan=-0.3, release=0.7, wet=-7, late=0.12, **k)
    def chimes(**k): return I("vcsl", "Idiophones/Struck Idiophones/Hand Chimes", gain=-13, pan=0.35, release=1.1, wet=-9, **k)
    def bass_recorder(**k): return I("vcsl", "Aerophones/Edge-blown Aerophones/Baroque Bass Recorder/SusVib", gain=-9, pan=-0.12, release=0.12, wet=-10, late=0.03, **k)
    def violas(**k): return I("vsco", "Strings/Viola Section/susvib", gain=-10, pan=-0.1, release=0.4, wet=-10, late=0.06, **k)

    def frame(**k):
        s = "Membranophones/Struck Membranophones/Frame Drum/HDrumL_"
        return K("vcsl", [[s + "Hand_rr1_Sum.wav"], [s + "Hit_v2_rr1_Sum.wav", s + "Hit_v2_rr2_Sum.wav"], [s + "Hit_v3_rr1_Sum.wav", s + "Hit_v3_rr2_Sum.wav"]],
                 gain=-7, pan=-0.12, wet=-12, release=0.6, **k)

    def tap(**k):
        s = "Membranophones/Struck Membranophones/Frame Drum/HDrumS_"
        return K("vcsl", [[s + "HitMuted_v2_rr1_Sum.wav", s + "HitMuted_v2_rr2_Sum.wav"], [s + "HitMuted_v3_rr1_Sum.wav", s + "HitMuted_v3_rr2_Sum.wav"]],
                 gain=-13, pan=0.2, wet=-14, release=0.2, **k)

    def sleigh(**k):
        s = "Idiophones/Struck Idiophones/Sleigh Bells/"
        return K("vcsl", [[s + "Sleighbells_Hit_rr1_Mid.wav", s + "Sleighbells_Hit_rr2_Mid.wav"], [s + "sleighbell2_hit_2.wav"]],
                 gain=-20, pan=0.4, wet=-13, release=0.35, **k)

    def needles(**k):
        s = "Idiophones/Struck Idiophones/Woodblock/wood_click"
        return K("vcsl", [[s + f"_pp_rr{i}.wav" for i in (1, 2, 3)], [s + "_mp.wav"]], gain=-25, pan=-0.5, wet=-18, release=0.1, pitch=1.5, **k)

    def halves():
        for i, name in enumerate(HARMONY):
            yield i * 2.0, *CHORDS[name], i // 16

    def stroll():
        b, l, d, t, s, h, dr, ne = (T(B.bass(), 1), T(B.lute(), 2, 0.012), T(frame(), 3), T(tap(), 4), T(sleigh(), 5),
                                    T(B.harp(), 6, 0.012), T(B.celli_long(lo=55, hi=1600), 7), T(needles(), 8, 0.006))
        dr.inst.gain -= 6
        for at, root, low, chord, part in halves():
            first = at % 4 == 0
            b.note(at, midi(root), 0.72 if first else 0.58, 1.2)
            if part != 2:
                b.note(at + 5 / 3, midi(low), 0.42, 0.3)
            d.note(at, 0, 0.62 if first else 0.42, 0.8)
            t.note(at + 5 / 3, 0, 0.42, 0.2)
            if not first:
                t.note(at + 1.0, 2, 0.3, 0.2)
            # One foot, then the other.
            for j, n in enumerate(chord):
                l.note(at + 1.0 + j * 0.018, midi(n) - 12, 0.42, 0.55)
            l.note(at + 5 / 3, midi(chord[1]) - 12, 0.26, 0.3)
            if first:
                dr.note(at, midi("E2"), 0.3, 4.1)
                dr.note(at, midi("B2"), 0.26, 4.1)
            if part in (1, 2):
                for k, n in enumerate([chord[0], chord[1], chord[2], chord[1] + "", chord[2], chord[1]]):
                    h.note(at + k / 3, midi(n), 0.40 if k == 0 else 0.28, 1.3)
            for k in range(6):
                s.note(at + k / 3, 0, (0.46, 0.1, 0.22, 0.34, 0.1, 0.2)[k], 0.25)
            # Knit one, purl one, and a pause to look at you.
            if part == 2 or int(at / 2) % 4 != 3:
                for k in (2, 3, 5):
                    ne.note(at + k / 3, 0 if k != 3 else -3, 0.3 if k == 3 else 0.2, 0.1)
        return [b, l, d, t, s, h, dr, ne]

    def tune():
        bs, bl, br, f, o, g, c, va = (T(B.bassoon_short(), 11), T(B.bassoon(), 12), T(bass_recorder(), 13), T(fiddle(), 14),
                                      T(B.oboe(), 15), T(glasses(), 16), T(chimes(), 17), T(violas(), 18))
        B.long_short(bl, bs, 0, STRUT_1, 0.62)
        br.line(0.01, plain(STRUT_1), 0.44, 12)
        f.line(32, plain(STRUT_2), 0.56, 12, 0.96)
        o.line(32, plain(STRUT_2), 0.36, 12, 0.94)
        B.long_short(bl, bs, 32, STRUT_2, 0.42)
        # A string that is never stopped, under the one that is.
        for bar in range(8, 16):
            f.note(bar * 4, midi("E4") if bar != 14 else midi("B3"), 0.26, 3.9)
        c.line(64, LULLABY, 0.5, 12, 1.0)
        br.line(64, LULLABY, 0.5, 0, 0.98)
        for i, name in enumerate(HARMONY[32:48]):
            chord = CHORDS[name][2]
            if i % 2 == 0 or HARMONY[32 + i - 1] != name:
                g.note(64 + i * 2, midi(chord[2]), 0.34, 4.0 if i % 2 == 0 and HARMONY[33 + i] == name else 2.0)
                va.note(64 + i * 2, midi(chord[0]), 0.32, 4.0 if i % 2 == 0 and HARMONY[33 + i] == name else 2.0)
        B.long_short(bl, bs, 96, POMP, 0.66, -12)
        f.line(96, plain(POMP), 0.6, 12, 0.94)
        br.line(96.01, plain(POMP), 0.5, 0)
        return [bs, bl, br, f, o, g, c, va]

    def drive():
        c, d, t, s, ti = T(B.celli(), 21), T(frame(pitch=0.88), 22), T(tap(), 23), T(sleigh(), 24), T(B.timpani(), 25)
        s.inst.gain += 3
        for at, root, low, chord, _part in halves():
            r = midi(root) + (12 if midi(root) < 36 else 0)
            for k in range(6):
                hit = k in (0, 5) or (k == 3 and at % 4)
                c.note(at + k / 3, r + (0, 0, 7, 0, 0, 7)[k] + (12 if k == 5 else 0), 0.76 if hit else 0.44, 0.24)
                s.note(at + k / 3, 0, 0.6 if k in (0, 3) else 0.24, 0.25)
            d.note(at, 0, 0.9, 0.8)
            d.note(at + 5 / 3, 3, 0.55, 0.3)
            for k in (2, 3, 4):
                t.note(at + k / 3, 0, 0.62 if k == 3 else 0.3, 0.2)
            if at % 4 == 0:
                ti.note(at, 2, 0.45, 0.9)
        return [c, d, t, s, ti]

    def pomp():
        tb, h, tp, v, bd, cy, sn, f, hl = (T(B.tuba(), 31), T(B.horn_short(), 32), T(B.trumpet(), 33), T(B.violins(), 34), T(B.big_drum(), 35),
                                           T(B.cymbal(), 36), T(B.snare(), 37), T(fiddle(), 38), T(B.horn(), 39))
        for at, root, low, chord, _part in halves():
            tb.note(at, midi(root), 0.84, 0.9)
            tb.note(at + 5 / 3, midi(low), 0.5, 0.3)
            for n in chord:
                h.note(at + 1.0, midi(n) - 12, 0.68, 0.4)
                h.note(at + 5 / 3, midi(n) - 12, 0.46, 0.25)
            bd.note(at, 0, 0.84 if at % 4 == 0 else 0.6, 1.0)
            for k, w in ((2, 0.35), (3, 0.72), (4, 0.25), (5, 0.5)):
                sn.note(at + k / 3, 0, w, 0.3)
            for k in range(6):
                v.note(at + k / 3, midi(chord[(0, 1, 2, 1, 2, 1)[k]]) + 12, 0.74 if k in (0, 3) else 0.46, 0.24)
            if at % 16 == 0:
                cy.note(at, 0, 0.95, 3.5)
            elif at % 8 == 6:
                cy.note(at + 1, 0, 0.3, 1.2)
        B.long_short(hl, tp, 0, STRUT_1, 0.74, 12)
        B.long_short(hl, tp, 32, STRUT_2, 0.74, 0)
        # Everybody sings the lullaby. Nobody is asleep.
        hl.line(64, LULLABY, 0.76, 0, 0.98)
        f.line(64.01, LULLABY, 0.6, 12, 0.98)
        B.long_short(hl, tp, 96, POMP, 0.8, 0)
        f.line(0.01, plain(STRUT_1), 0.6, 24, 0.94)
        f.line(96.01, plain(POMP), 0.62, 12, 0.94)
        return [tb, h, tp, v, bd, cy, sn, f, hl]

    def hush():
        """Somebody running a wet finger round the lake."""
        g, v, c = T(glasses(), 41), T(B.violins_trem(), 42), T(B.celli_trem(), 43)
        last = ""
        for i, name in enumerate(HARMONY):
            at, chord = i * 2.0, CHORDS[name][2]
            if name != last or at % 8 == 0:
                long = 4.6 if HARMONY[(i + 1) % 64] == name else 2.4
                g.note(at, midi(chord[2]), 0.42, long)
                g.note(at + 1.0, midi(chord[0]) + 12, 0.24, long - 1.2)
                # The low string stays put unless it would be rude.
                c.note(at, midi("B2") if name == "B" else midi("E2"), 0.26, long)
                c.note(at, midi("B2") if name in ("Em", "B", "Bm", "G") else midi(chord[0]) - 12, 0.22, long)
            if at % 8 == 4:
                v.note(at, midi(chord[1]) + 12, 0.2, 2.2)
            last = name
        return [g, v, c]

    return {"stroll": (stroll, -20.0), "tune": (tune, -18.0), "drive": (drive, -18.0), "pomp": (pomp, -15.0), "hush": (hush, -27.0)}
