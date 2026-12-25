<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Art review

Film strips of the real game, looked at with an unkind eye. Every castle gets
one before it counts as finished. Make your own with `make strip CODE=SR1…`;
the code of any siege is on its victory screen.

![Greenmantle Keep](screenshots/2.0/strip-keep.webp)

*Greenmantle Keep, third shot. Aim, flight, impact, collapse, win, replay,
final blow, dispatch. The chandelier had dinner plans.*

![The Avenue of Ancestors](screenshots/2.0/strip-ancestors.webp)

*The Avenue of Ancestors. One iron ball, three ancestors, half a gallery.*

![The Burning Glass](screenshots/2.0/strip-mirror.webp)

*The Burning Glass, and what became of it.*

![The Lodger](screenshots/2.0/strip-lodger.webp)

*The Lodger. The third knock was one too many.*

![The Likeness](screenshots/2.0/strip-likeness.webp)

*The Likeness. The King calls it his best side.*

![The eight castles of Skyreach](screenshots/2.0/realm-skyreach.webp)

*Skyreach, one after the other. The balloons are up for sale.*

<details>
<summary>How it ends (spoilers)</summary>

![Supper](screenshots/2.0/supper.webp)

*Supper is at six.*

</details>

These were drawn in Forward+ at the High tier by a software renderer. A real
graphics card draws the same picture; how *fast* is not known yet.

## What was wrong, and what was done

| Seen in a strip | Done |
|---|---|
| The land stopped at a straight edge behind the castle, like the end of a board | It runs on for another two hundred metres at both ends, rises, and comes round until it closes the view |
| Beaten castles in the snow stood on green cloth at the war table | Every realm's models have their own ground: turf, sand or a bedsheet |
| Black squares in the sky near a sunbeam | The power of a negative number is undefined, and one such pixel is smeared into a square by the lens blur. Three shaders had it |
| Statues that leaned on each other instead of falling | Slimmer, lighter and further apart (DESIGN.md §10) |
| Sand looked like potatoes | One skin over the whole heap; only grains in the air are clods |
| Lamps and wall hangings stayed in the air when a house slid away | They belong to a floor and go with it |
| An explosion burned under the ground | Fire near the floor only goes up |
| The wind gauge stuck out of the top of the replay | It leaves with the rest |
| An unfinished statue had an information sign on it | It was the sculptor's drawing. It is a better drawing now |
| Broken thatch looked like golden cobblestones | Straw and timber part along the grain; torn-off lumps bristle |
| Rubble was blue-white plastic | The chips were lit from random directions and their colours were read as light instead of paint |

## What still falls short

Things a paying player could fairly complain about, worst first.

1. **Nobody has heard it.** The sound was made and mixed by measurement
   (pitch, loudness, timing, clipping) on a machine without speakers. The
   balance between band, effects and voices needs ears.
2. **Nobody has played it at full speed.** Timing, camera speed and slow
   motion were set from numbers and still frames. The feel of the release,
   which the whole game rests on, is unproven until a hand is on it.
3. **Speed on real graphics cards is unknown** for every tier.
4. **Mouths are not lip-synced.** People have moods, blinks and a gaze, and
   their jaws move while they speak, but not in time with the syllables.
5. **The far landscape is plainer than the castle.** It has weather, dead
   trees, ruins and the marks of a siege, and little else to discover.
6. **Water is the weakest surface.** It has ripples and splashes, no real
   reflections.
7. **Clothes do not move by themselves.** They were draped with a cloth
   simulation once and then follow the body, so a cloak does not swing.
8. **Trees do not react** to blasts or to shots that hit them.
9. **The Low tier has only been looked at briefly**, and never on the Mobile
   renderer of a phone.
