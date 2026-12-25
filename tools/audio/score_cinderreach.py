# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
"""The King's strut as a work song: every bar leaves a hole, and there is a
hammer in it. Then the shift ends and the works band plays the hymn it plays
every night, in four parts, and rather well; then somebody mentions the bill.
Original to Siegefall; played by `band.py --book cinderreach`.
"""
BPM = 108.0
BARS = 48
CHORDS = {
    "Am": ("A1", "E2", ["C4", "E4", "A4"]), "Dm": ("D2", "A1", ["D4", "F4", "A4"]), "E7": ("E2", "B1", ["D4", "G#4", "B4"]),
    "F": ("F1", "C2", ["C4", "F4", "A4"]), "C": ("C2", "G1", ["C4", "E4", "G4"]), "G": ("G1", "D2", ["D4", "G4", "B4"]),
}
# Two chords to the bar.
HARMONY = ("Am Am Am Am Dm Dm Am Am F F C C Dm E7 Am Am " "Am Am Am Am Dm Dm F F C C G G Dm E7 Am Am "
           "C C F C Am F G G C C F Dm C G C C " "G G C Am F Dm G E7 Am Am F C Dm G C E7 "
           "Am Am Am Am E7 E7 Am Am Dm Dm Am Am F F E7 E7 " "Am Am Am Am C C G G F F Dm E7 Am Am Am Am").split()
STRUT_1 = ("A2!:1 C3,:.5 E3,:.5 A3:1 .:1  G3,:.5 A3,:.5 G3,:.5 D3,:.5 E3:1 .:1  F3!:1 A3,:.5 F3,:.5 D3:1 .:1  "
           "E3,:.5 G3,:.5 E3,:.5 D3,:.5 C3:1 .:1  A3!:1 C4,:.5 A3,:.5 F3:1 .:1  G3,:.5 A3,:.5 G3,:.5 E3,:.5 C3:1 .:1  "
           "D3!:1 F3,:.5 A3,:.5 G#3:1 E3,:1  A3,:.5 G3,:.5 E3,:.5 C3,:.5 A2:1 .:1")
STRUT_2 = ("A2!:1 C3,:.5 E3,:.5 A3:1 .:1  B3,:.5 C4,:.5 B3,:.5 A3,:.5 E3:1 .:1  D4!:1 C4,:.5 A3,:.5 F3:1 .:1  "
           "A3,:.5 C4,:.5 F4,:.5 C4,:.5 A3:1 .:1  G4!:1 E4,:.5 C4,:.5 G3:1 .:1  B3,:.5 D4,:.5 G4,:.5 D4,:.5 B3:1 .:1  "
           "F4!:1 D4,:.5 A3,:.5 B3:1 G#3,:1  A3,:.5 B3,:.5 C4,:.5 E4,:.5 A3:1 .:1")
# Everybody knows this one. Nobody looks at anybody while it is on.
HYMN = ("E4:2 G4:2  A4:2 G4:2  E4:1 C4:1 F4:2  D4:3 .:1  E4:2 G4:2  C5:2 A4:2  G4:1 E4:1 D4:2  C4:3 .:1  "
        "D4:1 D4:1 G4:2  G4:1 E4:1 C5:2  A4:1 C5:1 F4:2  B4:2 G#4:2  A4:1 B4:1 C5:2  A4:2 G4:2  F4:1 E4:1 D4:2  C4:2 B3:2")
POMP = ("E4!:1 E4,:.5 E4,:.5 A4:1 E4,:1  C5!:1 B4,:.5 A4,:.5 E4:1 .:1  D4!:1 E4,:.5 G#4,:.5 B4:1 G#4,:1  "
        "C5,:.5 B4,:.5 A4,:.5 E4,:.5 C4:1 .:1  F4!:1 F4,:.5 A4,:.5 D5:1 A4,:1  C5!:1 B4,:.5 A4,:.5 E4:1 .:1  "
        "A4,:.5 C5,:.5 A4,:.5 F4,:.5 C4:1 F4,:1  E4!:1 G#4,:1 B4:1 .:1  "
        "E4!:1 E4,:.5 E4,:.5 A4:1 E4,:1  C5!:1 D5,:.5 C5,:.5 A4:1 .:1  G4!:1 C5,:.5 E5,:.5 G5:1 E5,:1  "
        "D5!:1 B4,:.5 D5,:.5 G4:1 .:1  A4,:.5 C5,:.5 F5,:.5 C5,:.5 A4:1 F4,:1  D5,:.5 A4,:.5 F4,:.5 A4,:.5 G#4:1 B4,:1  "
        "A4!:1 E4,:.5 E4,:.5 A4:1 C5,:1  A4!:1 E4,:1 A4:1 .:1")


def plain(text: str) -> str:
    return text.replace(",", "").replace("!", "")


def parts(midi) -> list[tuple[float, float, list[int]]]:
    """The hymn in four voices: the tune, two more under it, and the feet."""
    out, at = [], 0.0
    for w in HYMN.split():
        what, _, beats = w.partition(":")
        if what != ".":
            top = midi(what)
            low, _, chord = CHORDS[HARMONY[32 + int(at // 2)]]
            tones = {midi(n) % 12 for n in chord}
            under = [n for n in range(top - 1, top - 20, -1) if n % 12 in tones and top - n > 2]
            out.append((64.0 + at, float(beats), [top, under[0], under[1], midi(low) + (12 if midi(low) < 36 else 0)]))
        at += float(beats)
    return out


def stems(B):
    """`B` is the running `band` module, with its samples and its tempo."""
    I, K, T, midi = B.Instrument, B.Kit, B.Track, B.midi
    pipes = "Aerophones/Edge-blown Aerophones/"
    iron = "Idiophones/Struck Idiophones/"

    def trombone(**k): return I("vsco", "Brass/Tenor Trombone/sus", **{"gain": -9, "pan": -0.3, "release": 0.22, "wet": -10, "late": 0.03, **k})
    def trombone_short(**k): return I("vsco", "Brass/Tenor Trombone/stac", **{"gain": -7, "pan": -0.3, "release": 0.2, "wet": -11, **k})
    def tuba_long(**k): return I("vsco", "Brass/Tuba/sus", gain=-8, pan=-0.08, release=0.3, wet=-11, late=0.05, **k)
    def chapel(**k): return I("vcsl", pipes + "Pipe Organ/Quiet", gain=-13, pan=0.1, release=0.45, wet=-9, late=0.05, **k)
    def tower(**k): return I("vcsl", iron + "Tubular Bells 2", match="C4", middle=4, tune=False, gain=-17, pan=0.4, release=2.0, wet=-3, hi=3000, **k)

    def anvil(**k):
        s = iron + "Anvil/Anvil_Hit"
        return K("vcsl", [[s + "1_v1_rr1_Mid.wav", s + "2_v1_rr1_Mid.wav"], [s + "1_v2_rr1_Mid.wav", s + "2_v2_rr1_Mid.wav"], [s + "1_v3_rr1_Mid.wav", s + "3_v3_rr1_Mid.wav"]],
                 **{"gain": -18, "pan": 0.42, "wet": -9, "release": 0.8, **k})

    def drum_brake(**k):
        s = iron + "Brake Drum/BrakeDrum"
        return K("vcsl", [[s + "2_Hammer3_v1_rr1_Mid.wav"], [s + "1_Hammer_v1_rr1_Mid.wav", s + "2_Hammer3_v2_rr1_Mid.wav"], [s + "1_Hammer_v3_rr1_Mid.wav", s + "2_Hammer3_v3_rr1_Mid.wav"]],
                 **{"gain": -19, "pan": -0.45, "wet": -12, "release": 0.4, **k})

    def halves():
        for i, name in enumerate(HARMONY):
            yield i * 2.0, *CHORDS[name], i // 16, i

    def hammer(t, at: float, vel: float) -> None:
        """One swing: the blow, and the two little ones while he looks at it."""
        t.note(at, 0, vel, 1.0)
        t.note(at + 0.5, 5, vel * 0.42, 0.4)
        t.note(at + 0.75, 5, vel * 0.3, 0.3)

    def stroll():
        b, l, a, br, d, h, sh = (T(B.bass(), 1), T(B.lute(), 2, 0.012), T(anvil(gain=-24), 3), T(drum_brake(gain=-27), 4), T(B.big_drum(), 5),
                                 T(trombone(gain=-19, hi=1400), 6), T(B.shaker(), 7))
        for at, root, low, chord, part, _i in halves():
            first = at % 4 == 0
            b.note(at, midi(root if first else low), 0.72 if first else 0.55, 0.9)
            if part not in (2, 3):
                for k, n in enumerate(chord):
                    l.note(at + 1.0 + k * 0.016, midi(n) - 12, 0.42, 0.6)
                    if first:
                        l.note(at + 1.5 + k * 0.012, midi(n) - 12, 0.28, 0.3)
                if not first:
                    hammer(a, at + 1.0, 0.5)
                br.note(at + 0.5, 2, 0.24, 0.2)
                br.note(at + 1.5, -1, 0.3, 0.2)
            else:
                for k, n in enumerate(chord):
                    l.note(at + k * 0.5, midi(n) - 12, 0.4 if k == 0 else 0.3, 1.4)
                if first and at % 8 == 4:
                    a.note(at + 3.0, 0, 0.24, 1.0)
            if first:
                d.note(at, 0, 0.4, 0.9)
            h.note(at, midi(chord[0]) - 12, 0.3, 1.9)
            h.note(at, midi(chord[1]) - 12, 0.26, 1.9)
            for k in range(4):
                sh.note(at + k * 0.5, 0, 0.3 if k % 2 else 0.18, 0.2)
        return [b, l, a, br, d, h, sh]

    def tune():
        bs, bl, tr, ts, ho, tb, tl, c, ob = (T(B.bassoon_short(), 11), T(B.bassoon(), 12), T(trombone(), 13), T(trombone_short(), 14), T(B.horn(), 15),
                                             T(tuba_long(), 16), T(B.trumpet_long(), 17), T(B.clarinet(), 18), T(B.oboe(), 19))
        B.long_short(bl, bs, 0, STRUT_1, 0.66)
        B.long_short(bl, bs, 32, STRUT_2, 0.62)
        B.long_short(tr, ts, 32, STRUT_2, 0.46)
        # One of the apprentices, two bars late, and corrected.
        c.line(48, plain(STRUT_2).split("  ")[4] + " " + plain(STRUT_2).split("  ")[5], 0.4, 12, 0.6)
        for at, long, (top, alto, tenor, foot) in parts(midi):
            arc = 0.08 * (1.0 - abs((at - 64.0) % 32.0 - 16.0) / 16.0)
            tl.note(at, top, 0.34 + arc, long * 0.98)
            ho.note(at, alto, 0.44 + arc, long * 0.98)
            tr.note(at, tenor, 0.40 + arc, long * 0.98)
            tb.note(at, foot, 0.42 + arc, long * 0.96)
        ob.line(96, "D5:1 D5:1 G5:2  G5:1 E5:1 C6:2  A5:1 C6:1 F5:2  B5:2 G#5:2  A5:1 B5:1 C6:2  A5:2 G5:2  F5:1 E5:1 D5:2  C5:2 B4:2", 0.34, 0, 0.97)
        B.long_short(bl, bs, 128, POMP, 0.66, -12)
        B.long_short(tr, ts, 128, POMP, 0.5, -12)
        c.line(128, plain(POMP), 0.36, 0, 0.6)
        return [bs, bl, tr, ts, ho, tb, tl, c, ob]

    def drive():
        c, d, br, a, t, tr = T(B.celli(), 21), T(B.drum(), 22), T(drum_brake(gain=-15), 23), T(anvil(gain=-19), 24), T(B.timpani(), 25), T(trombone_short(gain=-11), 26)
        for at, root, _low, chord, _part, _i in halves():
            r = midi(root) + (12 if midi(root) < 36 else 0)
            for k in range(8):
                c.note(at + k * 0.25, r + (0, 0, 12, 0, 0, 0, 12, 7)[k], 0.74 if k in (0, 3, 6) else 0.42, 0.2)
            d.note(at, -2, 0.78, 0.6)
            d.note(at + 0.75, 2, 0.42, 0.3)
            d.note(at + 1.5, 0, 0.55, 0.4)
            for k in (2, 3, 6, 7):
                br.note(at + k * 0.25, (0, 3)[k % 2], 0.5 if k in (2, 6) else 0.28, 0.2)
            if at % 4 == 2:
                hammer(a, at + 1.0, 0.8)
                tr.note(at + 1.0, r, 0.66, 0.3)
            else:
                t.note(at, 0, 0.46, 0.9)
        return [c, d, br, a, t, tr]

    def pomp():
        tb, tr, h, tp, tl, v, bd, cy, sn, a, ho, trl = (T(B.tuba(), 31), T(trombone_short(), 32), T(B.horn_short(), 33), T(B.trumpet(), 34), T(B.trumpet_long(), 35),
                                                        T(B.violins(), 36), T(B.big_drum(), 37), T(B.cymbal(), 38), T(B.snare(), 39), T(anvil(gain=-15), 40), T(B.horn(), 41), T(trombone(), 42))
        for at, root, low, chord, part, _i in halves():
            hymn = part in (2, 3)
            tb.note(at, midi(root), 0.84, 0.75)
            tb.note(at + 1.0, midi(low), 0.6, 0.5)
            for n in chord:
                h.note(at + 0.5, midi(n) - 12, 0.56, 0.35)
                h.note(at + 1.5, midi(n) - 12, 0.62, 0.35)
            if not hymn:
                for k in (0.0, 0.75, 1.5):
                    tr.note(at + k, midi(chord[0]) - 12, 0.6 if k == 0 else 0.44, 0.3)
            for k in range(8):
                v.note(at + k * 0.25, midi(chord[(0, 1, 2, 1, 2, 1, 0, 1)[k]]) + 12, 0.7 if k % 4 == 0 else 0.44, 0.2)
            bd.note(at, 0, 0.82 if at % 4 == 0 else 0.62, 1.0)
            for k in (1.0, 1.5, 1.75):
                sn.note(at + k, 0, 0.66 if k == 1.0 else 0.36, 0.3)
            if at % 4 == 2:
                hammer(a, at + 1.0, 0.9)
            if at % 16 == 0:
                cy.note(at, 0, 0.95, 3.5)
            elif at % 8 == 6:
                cy.note(at + 1, 0, 0.3, 1.2)
        B.long_short(trl, tp, 0, STRUT_1, 0.76, 0)
        ho.line(0, plain(STRUT_1), 0.6, 12, 0.7)
        B.long_short(trl, tp, 32, STRUT_2, 0.76, 0)
        ho.line(32, plain(STRUT_2), 0.6, 0, 0.7)
        # Shoulders back for this one.
        for at, long, (top, alto, tenor, foot) in parts(midi):
            tl.note(at, top, 0.74, long * 0.96)
            ho.note(at, alto, 0.72, long * 0.96)
            trl.note(at, tenor, 0.74, long * 0.96)
            trl.note(at, foot, 0.62, long * 0.96)
        B.long_short(tl, tp, 128, POMP, 0.8, 0)
        ho.line(128, plain(POMP), 0.66, -12, 0.75)
        return [tb, tr, h, tp, tl, v, bd, cy, sn, a, ho, trl]

    def hush():
        """The chapel up the hill, with the door open, and one man still at it."""
        o, c, v, be, a = T(chapel(), 51), T(B.celli_trem(), 52), T(B.violins_trem(), 53), T(tower(), 54), T(anvil(gain=-31, wet=-3), 55)
        for at, root, _low, chord, _part, i in halves():
            r = midi(root)
            c.note(at, r + 12 if r < 38 else r, 0.26, 1.6)
            if i % 2 == 0:
                o.note(at, midi(chord[0]), 0.3, 3.7 if HARMONY[i + 1] == HARMONY[i] else 1.7)
                o.note(at, midi(chord[2]), 0.26, 3.7 if HARMONY[i + 1] == HARMONY[i] else 1.7)
                v.note(at, midi(chord[1]) + 12, 0.16, 2.1)
            elif HARMONY[i - 1] != HARMONY[i]:
                o.note(at, midi(chord[0]), 0.3, 1.7)
                o.note(at, midi(chord[2]), 0.26, 1.7)
            if i % 32 == 0:
                be.note(at, midi("A3"), 0.3, 8.0)
            if i % 4 == 3:
                a.note(at + 1.0, 0, 0.4, 2.0)
        return [o, c, v, be, a]

    return {"stroll": (stroll, -20.0), "tune": (tune, -18.0), "drive": (drive, -18.0), "pomp": (pomp, -15.0), "hush": (hush, -27.0)}
