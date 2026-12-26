<!--
SPDX-FileCopyrightText: 2026 Siegefall contributors
SPDX-License-Identifier: CC-BY-SA-4.0
-->

# Siegefall 2.0: design document

This describes the game on `siegefall-2.0`, the default branch. The
finished 2D game it replaces is described in
[`classic/DESIGN.md`](classic/DESIGN.md) and preserved at commit `84a36bb`.

Every rule here is a decision, not a wish. Things that are planned but not
built yet are marked *(planned)*, and [`ROADMAP.md`](ROADMAP.md) tracks them.

## 1. What the game is

You are the engineer of **King Grumbold the Petty**. Somebody has slighted
him. You load the trebuchet, you tap to swing, you tap to let go, and a
castle comes down on the people responsible.

**Pillars**

1. **The release is the game.** Two taps. The second one is your aim, and it
   is a skill you can feel yourself getting better at.
2. **Castles are puzzles with royals inside.** Royals are fragile. Reaching
   them is the problem.
3. **Every action gets a full answer** from camera, animation, sound,
   particles and characters together.
4. **Dry, petty, kind.** It looks like a war and is about a goat. Slapstick
   without gore, played straight: the joke is always on somebody's dignity.
5. **Finished or absent.** When time is short we cut quantity, never quality.

## 2. Art direction: a grim war over nothing

**One sentence:** a real war, photographed in bad weather, fought by real
people for the most ridiculous reasons.

Nothing in the picture knows it is a comedy. The mud is mud, the stone is wet,
the king is a tired man with a saucepan on his head because his crown has been
stolen. The joke is the distance between how serious it looks and what it is
about.

| Question | Answer |
|---|---|
| Why is the front of the castle open? | It is a cutaway, like the drawings in a book on castles. Rooms are lit from inside, so your eye goes to the people. |
| How does it break? | Like masonry and old timber: it cracks, splits along the grain, sags, and then lets go with a great deal of dust. |
| Why no blood? | People are knocked flying, land in the front meadow, and sit there with a white flag feeling sorry for themselves. Nobody dies. Nobody even apologises. |
| How is it funny, then? | Played straight. A duck in the bath, a goose left in the oven, a crown that slips over one ear. No winks, no cartoon sounds, no faces pulled at the camera. |
| How dark is dark? | You must always be able to read the castle at a glance while aiming. Mood never hides a target. |

**Materials.** Photographed surfaces (Poly Haven, CC0) in real sizes, then made
to belong together: soot, rain streaks, damp at the foot, moss, and snow or wet
according to the weather. Nothing is one flat colour, nothing is new, and
nothing repeats: every stone, plank and merlon has its own offset, tilt and
tint.

**Colour.** Earth, stone and bad light. **The only red and gold in the frame
belong to royals and what they own**, and they are old red and dull gold.
Plum is Grumbold's alone. Fire is the only warm light, and people live next to
it.

**Weather.** Every castle names its weather (`game/data/looks`), which sets
light, sky, ground, wetness, snow, lamps, smoke and what falls out of the sky.
It changes the picture and never the simulation. Each realm has its own, and
the campaign gets darker as it goes:

| Realm | Weather | |
|---|---|---|
| Greenmantle | **Mud and Mist** | a cold, wet morning after three weeks of siege |
| Saffron Reach | **The Yellow Wind** | three days of sand in everything, the sun somewhere behind it |
| Frostfang | **Black Winter** | snow, crows and no food |
| Mirefen | **Fog After Dark** | a moon, standing water, and lanterns where nobody lives |
| Cinderreach | **The Last Light** | sunset, the fields already burning |
| Skyreach | **Storm Night** | moon, rain and lightning |

**Light.** One low sun or moon, thick air, a grey fill, and small fires that do
the real work indoors: hearths, torches and candles that flicker and throw
shadows. Depth comes from haze: the castle is always darker than the hills
behind it.

**Lens.** A long lens (24° field of view) from slightly above. The physics
plane is always in focus. While aiming, the camera does not roll, sway or move
by itself.

**People.** Real proportions, real faces, clothes that hang and hair that was
cut with a knife. They are about 65 pixels tall while you aim, so everyone has
a silhouette that reads at that size (a saucepan, a turban, a nightcap, a
helmet) and a face worth looking at when the camera comes in. Everybody has
idle, alert, panic, hit and defeat animations, expressions made of ten movable
shapes, and something to be doing when the siege interrupts them. They stay
decently dressed, whatever happens to them.

**Bernard** is a goat. He is drawn with exactly the same care as the king.

**Interface.** Things from a campaign desk: stained parchment, iron-gall ink,
wax seals, a rack of old oak. *Fraunces*, hard-edged, for anything the king
would say; *Nunito* for anything the player must read quickly. No gradients,
no glass, no floating rounded rectangles.

**Sound.** The king can afford one small village band and it is trying its
best: lute, recorder, bass viol, bassoon, frame drum, two brass players. All
recorded instruments. Destruction is heavier than it has any right to be:
every big impact has a crack, a body and a tail, with real low end, and a
beat of near silence just before it.

**What we refuse.** Recognisable asset packs. Untextured primitives. Text
where a picture would do. Effects that hide the target. Camera moves the
player did not cause while they are aiming. Gore. Cruelty. Jokes that explain
themselves.

## 3. The shot

1. **Load.** Choose what to throw from the rack, and how many stones go in
   the counterweight: one to five. More stones throw further and hit harder.
2. **Tap.** The arm swings. Wood creaks, the band drops out.
3. **The held breath.** As the sling whips over, time stretches. A short,
   fading arc shows where a release *now* would send the shot.
4. **Tap.** Crack. The camera goes with it.
5. **In the air**, some ammo has one more trick, on a third tap.

### 3.1 Why the window is as wide as it is

The classic game's launch angle swept so fast that landing within 1 m of a
point 30 m away meant a 6 to 10 ms window, under one frame. That is luck.

The arm's *path* is still the same pure function of the swing phase, so the
rig and the launch agree. What changed is how fast the phase advances
(`SwingCurve`). While the shot could reach something, the phase moves just
fast enough that the landing point sweeps along the ground at a fixed speed,
set per counterweight load, and never faster. One metre either side of any
point therefore always takes the same, human amount of time.

`make aim-table` prints the measured window for every load, and
`test_aim_window` fails if any of them drops under 50 ms.

### 3.2 Ammo is a supply

Boulders never run out, so nobody is ever stuck. Everything else is counted
per castle and shown on the rack.

| Ammo | It is the answer to |
|---|---|
| Boulder | anything, eventually |
| Scatter-stones | several soft things at once |
| Iron ball | timber, doors, and getting *through* |
| Powder keg | thick masonry |
| Firepot | rope, thatch, timber, powder |
| Chain shot | ropes, pillars, anything tall and thin |
| Frost flask | putting out fire, making stone brittle |
| Void flask | pulling people out of holes |

Every kind should be the best choice in at least three castles. `make choice`
measures it: each kind on the rack, with every counterweight, across the whole
swing, with and without the third tap, at the worth a human thumb gets out of
it, and then the best boulder after it. Best, or within two points in a hundred
of the best (2026-12-25, some 17 000 sieges):

| Ammo | Best at | On the rack of |
|---|---|---|
| Boulder | 21 | 48 |
| Iron ball | 16 | 38 |
| Powder keg | 10 | 26 |
| Chain shot | 10 | 19 |
| Firepot | 7 | 19 |
| Void flask | 4 | 7 |
| Scatter-stones | 3 | 15 |
| Frost flask | 3 | 12 |

The last two only just make it.

## 4. Castles

A castle is a cutaway building with rooms, a reason to exist and **one
sentence that no other castle could have**. No sentence, no castle.

* 60 to 150 pieces for a normal castle.
* At least one weak point that a careful look finds, and at least two
  different ways to win.
* Royals are doing something. Knights are obstacles, not targets.
* Everything that matters is in view while aiming; `test_castle_in_view`
  checks each one.

**Moving parts:** hinges, ropes and chains (cut, burnt or overloaded), turning
axles, balance beams, rolling casks, falling gates, bells, chandeliers,
hanging cages, water.

**Systems that combine:** fire climbs rope and thatch and leans with the wind.
Water puts it out. Frozen things slip and shatter. Powder chains.

### 4.1 Greenmantle

In playing order. The realm teaches one idea per castle, and the last two use
all of them.

| | Castle | Hook | What it teaches |
|---|---|---|---|
| 1 | **The Toll Bridge** | *The whole house stands on one arch over the river, and an arch stands on its keystone.* | Look for what everything else rests on. |
| 2 | **Tumbledown Tower** | *The tower has been falling over for thirty years: hit it low and it falls towards you, hit it high and it falls away.* | Where a thing falls matters as much as that it falls. |
| 3 | **Short Weight Mill** | *The sails sweep across the front of the house, so when you shoot matters as much as where, and the loft is full of flour that only fire can wake.* | Timing. Fire pots. |
| 4 | **Barnaby's Brewery** | *Every cask of the vintage waits at the top of the hill behind one small chock.* | Let the castle do the work. Iron. |
| 5 | **The Weigh House** | *Two brothers live on the two pans of one pair of scales: whatever you knock off one of them brings the other one down.* | Balance, chains. |
| 6 | **Castle Perpetual** | *It is still being built: after every shot the masons put stones back, and when nothing needs mending they build on, until you do something about the masons.* | Finish what you start. Kegs. |
| 7 | **The Wedding** (spectacle) | *Everybody you have beaten so far is in one tall church, to which you were not invited, and only the flying buttresses keep its roof from opening like a book.* | Everything at once. |
| 8 | **Greenmantle Keep** (boss) | *Cousin Wendel will not stay put: whenever a shot lands too close he bolts through a door and pops up in another room, so you have to run him out of rooms.* | The exam. |

### 4.2 Greenmantle Keep

> "Cousin Wendel is wearing my crown. He also has my goat."

* **Cousin Wendel** starts at his feast. When a shot lands within about three
  metres to the side of him, or six above or below, he shouts, runs for the
  next door that still stands and turns up in another room: the hall, the
  bell tower, the gatehouse, the cellar. A shot that misses by more than that
  leaves him where he is, so you can correct your aim. He never goes back to
  a room he fled.
* **Great-Aunt Hortensia** is in the bath on the roof of the keep and
  sees no reason to leave it.
* **Lord Pumble** is asleep in the keep, in a four-poster whose canopy catches
  the first load of rubble. He sleeps through nearly everything.
* **Bernard**, a goat, hangs in a cage from a crane. He is Grumbold's. If his
  cage falls it opens and he trots off, which earns a ribbon. If you hit him
  yourself, that costs one.
* **Weak points:** the great bell hangs over everything in its tower; the
  chandelier hangs on one rope over the feast; the powder cellar has a grate;
  one pillar in the hall is visibly cracked. The bell falls through the plank
  floors of its tower, and the tower is where Wendel runs to first.

### 4.3 Saffron Reach

The King's father's side. Whitewash, tiles and awnings in a dust storm, and a
realm in which the *surroundings* join in: wind, sand, sunlight, fireworks.

| | Castle | Hook | What it teaches |
|---|---|---|---|
| 1 | **The Windcatcher** | *The storm breathes in and out like a sleeper, and a stone let go in a gust comes down somewhere else entirely.* | Read the windsock, then the castle. |
| 2 | **The Hanging House** | *It was built from the top down: every floor hangs from the one above it, so whatever you cut takes everything below along.* | Work from the top. Chains. |
| 3 | **The Awning Market** | *Every stall has an awning stretched drum-tight, and an awning throws back whatever lands on it.* | Bank shots. Heavy things tear cloth. |
| 4 | **The Avenue of Ancestors** | *Stone ancestors stand in line, each bigger than the last, and every one of them can reach the next.* | One push, well placed. |
| 5 | **Built on Sand** | *The whole house stands on a heap of sand, and one old wall is all that holds the heap together.* | The ground is a part like any other. |
| 6 | **The Star Shaft** | *A solid pyramid with somebody already living in it, and one narrow shaft so that he can see the stars.* | A high lob, and what a void flask is for. |
| 7 | **The Night of Rockets** (spectacle) | *The whole place is full of festival rockets, and every one of them flies the way it happens to be pointing.* | Setting off other people's plans. |
| 8 | **The Burning Glass** (boss) | *Aunt Zenobia owns a mirror as big as a barn door: whatever it points at catches fire, and it points at you.* | Turning their weapon round. |

**Aunt Zenobia's mirror** throws the sun along its axle. Whatever the spot
rests on for a moment catches fire, whoever owns it. Pointed at the camp it
dazzles the crew, so winding takes longer: being hit costs time, never the
game. Every blow turns it a little.

### 4.4 Frostfang

The King's grandmother's side. They live as far from the rest of the family as
the map allows. Black Winter, and a realm in which the *cold* is the building
material: it holds things up, it lets go of them, and it listens.

| | Castle | Hook | What it teaches |
|---|---|---|---|
| 1 | **The Icehouse** | *It is built of ice from the floor to the flagpole: a stone hardly scratches it, and anything warm goes straight through.* | Heat. Firepots. |
| 2 | **The Icicle Gallery** | *Icicles as long as lances hang over every room, and every knock shakes a few of them loose.* | You need not hit a thing to bring it down. |
| 3 | **Thin Ice** | *The whole house stands on a frozen lake, and the ice is a hand thick.* | Aim at what they are standing on. |
| 4 | **The House on Runners** | *The house is a sledge at the top of a hill, and one rope is all that keeps it there.* | One cut, and patience. |
| 5 | **The Quiet House** | *Everybody whispers, because the snow on the slope above is waiting for one loud noise.* | Loudness is a weapon. Powder. |
| 6 | **The Lodger** | *A bear is asleep in the cellar, and the third knock will wake it.* | Counting. Letting somebody else do it. |
| 7 | **The Likeness** (spectacle) | *A forty-foot snowman of the King stands on top of a hill, and whatever rolls down that hill grows.* | A small push, a long way up. |
| 8 | **Grandmother's Keep** (boss) | *Grandmother has a trebuchet too, and after every shot of yours she takes hers.* | Silence her first, or be quicker than she is. |

**Grandmother ranges in** like anybody else: long, short, a little long, then
on the engine. A hit buries the crew in snow and digging them out takes time,
never a turn or a medal. Break her engine, its counterweight's one chain, or
Grandmother herself, and it stops.

**Noise is counted, not guessed.** In the Quiet House every shot adds to what
the slope will put up with, and a shelf of snow on the HUD cracks and thins as
it runs out. The lodger has a row of Zs that goes out one by one. A rule the
player cannot see is a rule that cheats.

**Her picture hangs in every house**, looking at whoever is sitting under it.
In her own keep there is one of the King, small, by the bed. Nobody mentions
it.

### 4.5 Mirefen

The King's wife's side of the family. He has never married. They are quite
sure he did, they are quite sure he is dead, and they are wearing black. Fog
After Dark, and a realm in which *the ground* cannot be trusted: it floats,
sinks, fills up, boils over, sails past and, in the end, walks away.

| | Castle | Hook | What it teaches |
|---|---|---|---|
| 1 | **The Houseboat** | *The house is a raft, and it is only level as long as everything on it stays where it is.* | Balance. What you take away counts. |
| 2 | **The Painted House** | *Half the family at the windows are painted boards, and only the real ones flinch.* | Make a noise, then look. |
| 3 | **The Low House** | *The house lies lower than the lake beside it, and one wooden gate is all that keeps the two apart.* | The surroundings are ammunition. |
| 4 | **Bad Air** | *The bog breathes into the cellars, a little more after every shot, and is waiting for somebody to bring a light.* | Patience, then a firepot. |
| 5 | **Going Down** | *The house goes down a step after every shot, and the family moves up a floor.* | Aim where they will be. |
| 6 | **The Baths** | *Hot springs go off under the house like a clock, and one iron weight on a chain keeps the lid on each of them.* | Timing. Chains. |
| 7 | **The Funeral** (spectacle) | *They are burying the King, in a procession of boats that goes up and down the lake and does not stop for him.* | Leading a target. |
| 8 | **The Island** (boss) | *The island is a very old turtle, and after every shot it takes a few steps towards the cook's cabbages.* | Aiming afresh every time. |

**Whatever moves, moves by plan.** Rafts, boats, the sinking house and the
turtle are carried along a path worked out from the shots so far and the
weight on board. Nobody is ever thrown off by an accident of the solver.

**The rules are on show.** The gas can be seen thickening, each spring has a
dial, the turtle looks round before it sets off, and a painted aunt is a flat
one. Moonlight does not give the boards away, but a near miss does: wood never
ducks.

**The widow, Wilhelmina,** has the title, the portrait and the grief, and no
answer to the question of when the wedding was. She has never seen him before
either. The King takes the wreath from his own funeral home with him.

### 4.6 Cinderreach

The side of the family that works for a living. They made his crown, which is
why it is too large, and he has never paid. The Last Light, slag heaps that are
still warm, and a realm in which *the building is busy*: it casts, bakes,
hammers, burns and breathes, and none of it stops for a siege.

| | Castle | Hook | What it teaches |
|---|---|---|---|
| 1 | **The Glass House** | *They live in a glass house, and they throw stones.* | Uncle Emlyn's aim gets better. Hurry, or hit him. |
| 2 | **The Bakehouse** | *There is dough in the cellar, it has been rising since Monday, and nobody has told the people upstairs.* | The house takes itself apart. Fire bakes dough as hard as stone, frost puts it to sleep. |
| 3 | **The Lodestone** | *The smith keeps a lodestone as big as a cart, and anything made of iron goes to it, whatever it was doing before.* | The best ammunition bends. Aim for the bend, or heat the stone. |
| 4 | **The Hammer Mill** | *A hammer the size of a cow comes down every five seconds, and one anvil is all that stops it.* | Let the house do it. |
| 5 | **The House on Fire** | *The house has been on fire since the spring, and one pump is all that keeps it to a single room.* | The target is not in the house. |
| 6 | **The Bell Foundry** | *A cauldron of molten bronze hangs under the roof, and a wooden floor is no more to it than a suggestion.* | Chains, and what is underneath. |
| 7 | **The Powder Works** (spectacle) | *Every shed has thick walls and a thin roof, so that it blows up politely, and one of them was built the wrong way round.* | Which end is the thin one. |
| 8 | **The Dragon** (boss) | *There is a dragon, made of tin, six relatives and a pair of bellows, and whatever flies at its face comes out of the other side on fire.* | Shoot when it is out of breath. |

**One block, eight trades.** What a castle does for a living is the `cinder`
block in its file and one script beside the simulation (`game/sim/cinder.gd`).
Iron answers to the magnet, wood to the fire and stone to the hammer, so the
trades also work on whatever ends up in them by accident.

**People get their own light here.** The sun stands behind the castles, which
is what the look is for, and it turned the relatives into holes in the picture.
A soft front light falls on people and nothing else (`limelight` in a look).

**Great-Aunt Bronwen** rides in the dragon's head with the bill: eleven pounds,
four shillings and sixpence, and the tin.

### 4.7 Skyreach

The King's own side. They live at the top, on crags with cloud underneath, and
look down on everybody because there is nowhere else to look. Storm Night: a
moon, rain that comes sideways, and lightning. A realm about *height*: what is
highest, what floats, what sits on top of what, and how far down it is.

| | Castle | Hook | What it teaches |
|---|---|---|---|
| 1 | **The Highest House** | *After every shot the lightning strikes the highest thing standing, and so far that is an iron rod.* | You get a second shot for nothing, if you choose where it goes. Lose the rod, or cut the chain that earths it. |
| 2 | **The House of Cards** | *Aunt Walburga built it out of cards, in a gale, on a bet, and nobody has breathed out since.* | Which card. A void-stone has never had so much to pull on. |
| 3 | **Castle in the Air** | *It hangs from five balloons, and the ropes are there to hold it down.* | Prick one and it leans, prick three and it lands, cut the ropes and it leaves. |
| 4 | **The Post House** | *Everything goes by pipe: what you get in at a funnel comes out on somebody's desk.* | A powder keg, first class. The sorting drum turns after every delivery, and one address is yours. |
| 5 | **The Nest** | *Something very large is sitting on the roof, catches whatever flies too high, and adds it to the nest.* | Go under her, or feed her until the roof gives. |
| 6 | **The Cuckoo Clock** | *When the clock strikes, everybody comes out, and then they all go in again and shut the doors.* | Wait for it. Or stop the clock while they are out: it freezes well. |
| 7 | **The Family Tree** (spectacle) | *Everybody sits on their own branch of the family tree, the oldest nearest the trunk, and a branch takes its descendants with it.* | Prune the grandfather. |
| 8 | **Home** (boss) | *Everybody whose castle you knocked down has moved into yours, and Mother will not have anybody lying about.* | Whoever you knock down gets up again, for as long as there is a floor to stand on. So: the floors. |

**The cloud is the ground.** What falls between the crags goes into the cloud
and is not seen again. It is drawn as weather and counted as water.

**Nobody puts Mother out.** She is not a target and nothing you own will make
her one. If her own floor goes she comes down under her umbrella and carries on
from there. That is the whole of the last boss: she cannot be beaten, only run
out of floors.

**How it ends.** The King started a war over nothing with everyone he is
related to. Everyone he is related to then had nowhere to live, and Home is the
one castle that was left standing. He knocks that down as well. So the last
picture of the campaign is the King, his squire, the goat, Mother and the
entire family round one table in the ruin, in the rain, which is what she had
been asking for since the invitation in the first castle (§5.3).

## 5. After the shot

* The camera always comes home, and a tap brings it home at once.
* The last blow gets a replay from a better angle, in slow motion where it
  matters. Any tap skips it.
* **Nobody is besieged for ever.** After ten shots, a royal who is rattled by a
  near miss gives up and walks out.
* Style is called out as it happens: chain reactions, several royals with one
  shot, things dropped on people, a goat unharmed.
* Every win unlocks the next castle. Medals and style are for pride and for
  dressing up the trebuchet (§5.2), never a gate.
* A **replay code** (`SR1…`) holds the castle and your shots in a line of
  text. Anyone can watch it.

### 5.1 The war table

Between sieges the King sits in his tent with a map of the campaign, and Pip
holds the lantern. Every castle is a carved model on a board.

- **A beaten castle lies there exactly as it was left.** When a siege is won,
  the outline and resting place of every piece go into
  `user://ruins/<castle>.json`, and the model is carved from that. A save
  without the file gets a plausible heap instead.
- Bare wood is a castle still to come, paint is one that can be besieged. A
  beaten one also has the King's flag and its medal in wax.
- A first win is worked off on the table: the model drops, the seal is stamped,
  the red thread runs on and the trebuchet hops to the next castle. Any tap
  skips it.
- **Every realm is a map of its own.** When the last castle of a realm falls,
  the models are swept into the box, the map rolls up and the next one unrolls
  across the table. Labels on the table's edge lead back to any map already
  reached, and so does stepping off either end of the list.
- Every castle on a map can be looked at from the start, locked or not. Winning opens
  the next one, whatever the medal.
- `game/data/campaign.json` holds the order, the places and the drawing
  instructions; `tools/ui/map.py` inks the map from it, so the road on the
  vellum always passes the castles.

### 5.2 The yard

The trebuchet is the player's character, so it is what changes over the
campaign. Between sieges it stands in the yard, reached from the war table.
Everything it can wear is listed in `game/data/workshop.json`.

- **Trophies.** Every castle gives up one thing, the first time it falls: a
  toll board, a weathercock that still leans, half a beer cask for a
  counterweight. It goes straight onto the engine if that place is free. By the
  end of the war the engine is a rolling collection of other people's property.
- **Groats** pay for paint, a portrait of the King, a parasol and two
  improvements for the crew. They are counted from the best result in each castle and never added
  up: a better medal pays the difference, the same result again pays nothing.
  There is nothing to grind, and nothing costs real money.
- **Nothing changes the throw.** The crew's improvements make the windlass
  faster and the chalk arc a little longer. The simulation does not know the
  yard exists, so replay codes work whatever the engine is wearing.
- Anything can be tried on before it is paid for.

### 5.3 Supper

What comes after the forty-eighth castle, once, instead of the war table; after
that it has a label of its own beside the maps. `game/siege/supper.gd`.

Everybody sits along the far side of one long table, facing the audience, in
the hall that used to be his. There is no roof, so the rain is in the soup.
Mother has the middle, and his throne. In front of the family stand nine bowls;
at the end of the table is a bench with nine places for crowns, and they are the
crowns the relatives were wearing when he knocked their houses down.

- **It takes a minute and a half, and nobody learns anything.** He says that he
  has won. Mother says elbows. She does not allow crowns at the table. He points
  out how many castles he knocked down for this one, and she corrects the number.
- **The joke is on the player too.** The crown is what the whole campaign was
  about. It goes on the bench with the others, and then the goat has it. It fits
  him.
- A tap finishes a sentence, another goes on to the next, and pause goes to
  the end. The last picture stays up as long as anybody likes.
- Nothing in it is simulated. It is the stage of the last castle with a hall and
  a table set up on it (`game/stage/supper_hall.gd`).

### 5.4 The drawing office

Where players draw castles of their own, reached from the title screen.
`game/drawing/`.

- **What you draw is what gets hit.** There is no grid and no blueprint view.
  The board is the stage of a siege, with the same light, weather, stones and
  people, and one looks at it from where the trebuchet stands.
- **Rooms, not blocks.** In the classic editor a house was put together beam by
  beam. Here a room is one piece: put it down and it has walls,
  a door, a window, lamps, a floor and something on the walls. Next to another it
  shares the wall, on top of another it takes over the roof. Everything standing
  in it comes along when it moves. Loose stones and beams are there for whoever
  wants to build a tower out of doors.
- **Anything can be anything.** 33 rooms, 5 kinds of wall, 5 kinds of roof, 57
  pieces, 5 sites, 6 skies and every relative of the campaign, in any
  combination. Somebody will put Grandmother in the powder room.
- **"Will it stand?"** takes the scaffolding away and lets the real physics have
  it for a few seconds. What moved is outlined in red, and nothing in the
  drawing changes. What overlaps or hangs in the air is outlined before that.
- **Orders for the siege** are the castle's name, what the King has against it,
  what he says afterwards, and what he may throw. If nobody writes a reason he
  makes one up.
- **It comes with medals once you have earned one.** Winning against your own
  castle sets its gold; others get a little longer for silver and bronze.
- **Sending one** is a code that starts with `SF2.` or a file. There is no
  server. Old `SF1` codes and the castles of the classic editor open here as well.
- A mouse or fingers can do all of it, and there are keys for most. Every change
  can be undone, and everything is saved as it is drawn.

## 6. How it is built

### 6.1 Two halves that do not mix

```
          input ──► siege/ ──► sim/ ──► Timeline (frames + events)
                      │                    │
                      └──► ui/      stage/ ◄┘  camera, meshes, effects, sound
```

* **`game/sim/`** is the simulation: 2D rigid bodies (Rapier), joints, damage,
  fracture, fire, water, ammo, actors, scoring. It draws nothing, plays
  nothing and never asks what time it is. It runs headless for tests and the
  bot. Every tick it writes what moved and what happened to a `Timeline`.
* **`game/stage/`** is the presentation: 3D nodes, camera, effects, audio. It
  reads a `Timeline` and cannot reach the simulation. It does not know whether
  that timeline is being written right now or was recorded a minute ago, which
  is why the replay costs nothing extra and always matches.
* **`game/siege/`** turns input into shots and decides what happens next.
* **`game/ui/`** is paper and ink.

`test_architecture` fails if `sim/` mentions anything from the other three, or
if `stage/` mentions a simulation class.

### 6.2 Determinism

Fixed 60 Hz step. Slow motion changes how fast ticks are played, never their
size. All randomness that touches a body comes from generators seeded by the
castle. Shots are stored as ammo, load, release phase, tick and tap tick.

### 6.3 Geometry

Collision shapes are flat polygons. The stage extrudes them into things worth
looking at: masonry is built stone by stone, timber plank by plank, and roofs
become real cones. When a block fractures, its pieces are cut from the same
pattern, so a broken wall is made of the stones it was built from.

Furniture, the trebuchet and vegetation are built by code when a siege loads
(`props.gd`, `engine_view.gd`, `greenery.gd`). People and the goat are files in
`game/art/people`, made by the scripts in `tools/people` from Blender Studio's
CC0 bodies: shaped, dressed with a cloth simulation, combed, and given one
shared skeleton with movements from Mesh2Motion (`moves.glb`). Surfaces and
skies are CC0 scans packed by `tools/textures/scan.py`.

### 6.4 Quality tiers

| Tier | For | What it has |
|---|---|---|
| High | a graphics card | everything: volumetric light, indirect light, soft shadows, depth of field, 4× MSAA |
| Medium | laptops, small cards | cheaper light and shadows, 2× MSAA, 70 % of the grass |
| Low | integrated graphics, iOS | one shadow map, six lamps a building, FXAA (2× MSAA on phones), a third of the grass |

The game picks one from the kind of graphics chip, and Settings overrides it.
**The picture gives way before the frame rate does.** On top of the tier, the 3D
picture is drawn at 100 to 50 % of the screen's resolution, whichever keeps up
with the screen (up to 120 fps on High, 60 on the others), and the interface
always at full size. `core/governor.gd` decides that from what the graphics
card reports, and only when the graphics card is what is late: a slow processor
gains nothing from a coarser picture. If half the resolution is still too much, the
next siege starts one tier lower, and the game remembers that for this graphics
card. Settings has a fixed sharpness for whoever wants one. The benchmark
always draws everything.

Forward+ is for desktops, Mobile for iOS, and OpenGL is the way out for
machines without Vulkan. All three were looked at in all six realms on
software drivers. That shows whether a picture is right and says nothing about speed.

One picture could not be drawn at all: the war table in Frostfang at High
crashes Mesa's software Vulkan driver (LLVM 20.1.2), every time. It is a null
read inside the driver's own shader code, it goes away with 2× smoothing
instead of 4×, and Vulkan's validation layers find nothing wrong with what the
game asks for. On a real card, an RTX 4090 with NVIDIA's driver, it draws as it
should (2026-12-26), so it is put down to the software driver.

**The goals are 4K at 120 fps on an RTX 4090 for High and 1080p at 60 fps on
integrated graphics or an M1 for Low.** Measured on an RTX 4090 with a Ryzen 9
9950X3D (2026-12-26, NVIDIA 620.85, Greenmantle Keep under fire):

| Tier | 3D at | fps | typical frame | slowest 1 % |
|---|---|---|---|---|
| High | 4K | 149 | 6.6 ms | 11.0 ms |
| Medium | 1440p | 479 | 2.0 ms | 4.3 ms |
| Low | 1080p | 744 | 1.3 ms | 3.3 ms |

So **High is not there yet**: 120 fps is 8.3 ms, and the slowest hundredth of
the frames takes longer. The graphics card is what they wait for. In play the
picture gets a little coarser for that moment instead. **Low is still open**,
because a 4090 proves nothing about integrated graphics.

`make benchmark` measures all this on the machine it runs on and writes
`build/benchmark.md`. It draws High at 4K and Low at 1080p on any screen, says
in which part of the siege the slow frames are, and only says "met" about a
siege it has watched to the end, at that size. `make benchmark ARGS=--deep`
stops the picture at a quiet moment and at the heaviest one, and measures what
each ingredient of it costs.

The simulation costs the same on every tier. Greenmantle Keep under fire:
median 1.5 ms per tick, 99 % under 4.3 ms, worst 9.1 ms, on one 2.3 GHz server
core, out of the 16.7 ms a tick may take
(`game/tools/bot/sweep.tscn -- --perf`).

### 6.5 Looking at our own work

`make strip CODE=SR1…` plays a siege in Forward+ (on a software Vulkan driver
where there is no graphics card) and puts its key moments side by side: swing,
flight, impact, collapse, win, replay and dispatch. No visual change is
finished until someone has looked at that strip. What they said is in
[ART_REVIEW.md](ART_REVIEW.md). `scripts/record.sh` records a clip with sound.

### 6.6 The classic game

The 72 levels of 1.0 live in `game/classic/` and are in the menu under "The
classic campaign", with their medals. Nothing new depends on them. They share the
trebuchet's model, the fracture, the settings and the save file, and their bot
proves that all 72 can still be won. Its castle editor is gone. What it made
still opens (§5.4).

### 6.7 Sound

Everything is sampled or recorded, rendered to files by Python scripts in
`tools/audio/`, and mixed live.

* **The band** (`band.py`, `game/sound/band.gd`): a village band of strings,
  recorder, bassoon, harp, hammered bells and hand drums at 112 bpm in D. One
  piece per realm, in five layers that always run in step, and a mood picks which are
  heard: *stroll* while looking, *swing* while the arm turns, *hush* in the
  held breath, *mayhem* while things fall, *parade* after a win. Six short
  stings answer a trick, a miss, a royal going out and so on. Saffron Reach
  (`score_saffron.py`) plays the same strut in D minor at 100 bpm, three and
  three and two, with a psaltery, a tenor recorder and a drone. Frostfang
  (`score_frostfang.py`) walks it: E dorian, 84 bpm, three to the beat, with
  bowed psaltery, frame drum, sleigh bells and wine glasses, and in the middle
  it turns out to have been Grandmother's lullaby. Mirefen
  (`score_mirefen.py`) buries it: a slow funeral waltz for a small organ,
  mouth organ and low bells, and the only people dancing are the ones who
  think he is dead. Cinderreach (`score_cinderreach.py`) puts it to work: a
  work song at 108 bpm in which the anvil has the off-beats, and a hymn in four
  parts, because everybody there can sing and none of them will be asked twice.
  Skyreach (`score_skyreach.py`) is the King's strut for the last time, in D
  minor with a storm in it, until the held breath, where it is a music box
  playing the lullaby it was made from, in the major. Supper is played to that.
* **Foley** (`foley.py`, `game/sound/foley.gd`): about 320 effects, each
  layered from real recordings: a crack, a body, a low thump and a tail of
  debris. They are panned and dulled by distance, and share an outdoor reverb.
* **Voices** (`voices.py`): gibberish spoken by open speech models, one voice
  per character, with the real words in a speech bubble.

## 7. Fairness, measured

The validator's **human mode** plays each castle many times with a 20 ms
standard deviation of timing error and without knowing the solution: it looks
at the castle, picks a target, aims as a person would and corrects from what
it saw (`make human CASTLE=greenmantle-keep`). It reports the median number of shots to win and how often gold is
reached. Par comes from that. A castle that falls to a lucky first shot, or
drags on, goes back to the drawing board. `game/tools/bot/sweep.tscn` fires
every sensible first shot instead, to see that the designed routes exist and
that no single one wins too easily.

| Castle | Games | Won | Median shots | Best / worst | Won with the first shot | Gold / silver / bronze at par |
|---|---|---|---|---|---|---|
| Greenmantle Keep (par 3 / 5 / 8) | 48 | 48 | 4 | 2 / 10 | 0 | 33 % / 73 % / 92 % |

## 8. Promises that outrank everything above

* Finishing a castle always unlocks the next.
* Free and open source, fully offline, no ads, tracking or purchases.
* `SF1` share codes and old saves keep loading.
* Linux first, then Windows and iOS.
* Nothing copied from *Crush the Castle* or *Castle Clout*.

## 9. Assumptions

1. **Units:** the simulation uses 1 m = 100 px, y down, gravity 9.8 m/s². The
   stage uses metres, y up, and the physics plane is z = 0.
2. **Knights are not targets in 2.0.** Royals are what the crowns on the HUD
   count. Knights are worth points and get in the way.
3. **Cross-platform replay codes** are expected to match because the physics
   library is built for it, but that is unverified until they have been
   compared on two kinds of machine.

## 10. Decision log

| Date | Decision |
|---|---|
| 2026-11-09 | Godot 4.7.2-stable pinned; project in `game/`; animated trebuchet rig (§8.3); GUT for tests; English-msgid gettext. |
| 2026-11-09 | Physics engine: **godot-rapier 2D v0.36.1** (benchmark: stable tall stacks, sleeps, ~8× faster at 300 bodies). |
| 2026-11-09 | Trebuchet tuned: 2.1 s swing, 22 m/s peak launch. The useful release window spans about 0.3 s, from high lobs to flat shots. Launch speed is decoupled from the animation length. |
| 2026-11-09 | Fracture: **runtime Voronoi** with impact-biased, spaced seeds; 3 fractures per tick, 320-body budget, settled debris retired. |
| 2026-11-09 | Slow motion: `time_scale` and `physics_ticks_per_second` scale together, so the physics step stays 1/60 s. |
| 2026-11-09 | Versioning: SemVer in `app.env` (`1.0.0-rc.1`); each format gets its own spelling so pre-releases sort before the release (deb/rpm `~`, pacman `rc1`), and numeric versions where required (Windows, iOS). |
| 2026-11-09 | Packaging: one staged layout for every format, rendered from `app.env`; executables are never stripped (the pck is appended); AppImage from the pinned type2 runtime + mksquashfs; Nix and the AUR source package build with the same pinned Godot; nothing is published automatically. |
| 2026-11-09 | Castle editor: settle-on-drop placement instead of a free grid (castles start at rest); par for custom castles comes from the author's own test-play win and travels in the share code. |
| 2026-11-15 | Expansion: three more realms (Mirefen, Cinderreach, Skyreach), powder stores as a castle material (lit, not broken; fuse counted in physics ticks so proofs replay exactly), and wind as a constant force on a shot until its first impact (scaled per ammo; the validator's arc filter includes it). |
| 2026-12-24 | **2.0 begins.** The classic game is preserved at commit `84a36bb` (`classic-1.0-rc1`). Work moves to the branch `siegefall-2.0`. |
| 2026-12-24 | **Why the Rapier pin broke:** upstream released v0.36.1 on 2026-11-08 (commit `c824e6c`), we pinned it on 11-09, and on 11-20 they moved the tag to `7bd25b6` and replaced the zip. Comparing the sources at the two commits shows a macOS signing fix in one CI workflow plus lint clean-ups in three Rust files, and no change in behaviour. So it was a re-release, not tampering. We did not re-pin it; see the next line. |
| 2026-12-24 | **Godot 4.8-stable and godot-rapier v0.36.2.** v0.36.2 is v0.36.1 rebuilt with the Godot 4.8 bindings, plus 3D-only changes. All 72 classic proofs replay unchanged on the new pair, slow motion stays bit-identical, and 94/94 unit tests pass. 4.8 also brings contact shadows and multi-bounce AO, which the 3D look uses. macOS editor archives are now split by CPU; bootstrap picks the right one. |
| 2026-12-24 | **Art direction:** a hand-made model theatre (§2). It explains the cutaway, the fracture and the slapstick, and it is nobody else's look. |
| 2026-12-24 | **Rebuild beside, not on top.** Old scenes move to `game/classic/` and keep working until replaced, so every commit is playable. |
| 2026-12-24 | **The stage reads a timeline**, not live bodies. Live play, the final-blow replay and replay codes are then the same code path. |
| 2026-12-24 | **Models are scripts.** Blender 4.5 LTS builds every mesh from Python, so assets are original, reviewable and rebuildable. Character *motion* comes from KayKit's CC0 animation set, played by our own puppets. |
| 2026-12-24 | The tag `classic-1.0-rc1` exists only in the working clone: the build environment may push branches but not tags. Pushing it is a one-line job for a maintainer. |
| 2026-12-24 | **Damage was tuned for masonry.** When a piece breaks, its neighbours lose part of their strength a tick later (stone 38 %, thatch 20 %, wood 18 %), so walls come down in cascades instead of leaving single stones hanging. |
| 2026-12-24 | **One physics world per siege.** A Rapier world that has been used hands out its internal slots in another order, and the same orders then ended differently in the second siege of a session. Each `Simulation` now owns a `World2D`. Found by the replay test. |
| 2026-12-24 | **Wendel runs from near misses only.** Running after every shot made aiming at him pointless: you were always correcting for a room he had left. |
| 2026-12-24 | **Par comes from the human bot.** An earlier batch of its games turned out to be the same eight games played four times, because a seed option reached every worker. The seeds no longer overlap, the report refuses duplicates, and the numbers in §7 are from 48 different games. |
| 2026-12-24 | **A shot is over when *its own* stones are.** A boulder still rolling from the shot before counted as a hit, so the next shot was declared over 1.3 seconds after release: the camera went home too early and Wendel reacted a shot late. Found on a film strip; each stone now knows its shot. |
| 2026-12-24 | **The first castle, rebalanced after sweeping 168 first shots:** six of them won outright, all with iron or powder. Lord Pumble got a canopy, the goat is freed by a fall rather than hurt by it, Wendel's second refuge became the bell tower, and a rattled royal surrenders after ten shots. Four of the 168 still win outright, all iron or powder, each a narrow window; the default boulder never does. |
| 2026-12-24 | **Puppets and furniture are built in code**, not in Blender as first planned: the same kit that builds the masonry builds them, they load as fast, and there is nothing to export. |
| 2026-12-24 | **Licences:** adapted CC0 photographs stay CC0. Hortensia's voice comes from a model trained on CC BY recordings, so her lines are CC BY 4.0. Everything is in `CREDITS.md` and `REUSE.toml`. |
| 2026-12-24 | **A darker, more realistic direction (§2).** Four drafts were shown (Mud and Mist, The Last Light, Storm Night, Black Winter) with three kinds of people; the answer was all four and the realistic people. The four became the weather of the realms, so the campaign darkens as it goes. The model theatre, its painted textures and its puppets are gone. |
| 2026-12-24 | **People are made, not downloaded.** Finished CC0 characters all look like the pack they come from. Ours start as plain anatomical bodies and get their shape, faces, clothes and hair from scripts in `tools/people`, so a new relative costs 40 seconds and nobody else has them. |
| 2026-12-24 | **Realm weather is data, not code.** A castle names a look and the stage lays it over the shared materials. `--look=` still forces one for trying things out; the F6 preview is gone. |
| 2026-12-24 | **Fire is a card that turns to the camera**, not a solid shape. It costs two triangles, and it is the first thing anyone looks at in a dark room. |
| 2026-12-24 | **The relatives are made, not bought.** Twenty more people come from the same scripts as the first six, each with their own shape, clothes, voice, portrait and lines. Torsos and sleeves are shaped by rule, because simulated cloth tore at the elbow and rucked at the chest; only skirts and cloaks are simulated. |
| 2026-12-24 | People files store 16-bit indices and normals and only the parts of a face that move: 122 MB became 76 MB, with no difference in the pictures. |
| 2026-12-24 | Unit tests run at a fixed 60 steps a second, so a busy machine cannot change what a test sees. |
| 2026-12-24 | **The war table shows the player's own wreckage** (§5.1), not a stock ruin per castle. The simulation already knows where every stone came to rest; keeping that costs about 12 kB a castle. |
| 2026-12-24 | "Onwards" and "Back to the map" lead to the war table, and the title's red button does too. The main menu stays one tap away in the pause menu. |
| 2026-12-24 | **Money is worked out from the save, not stored** (§5.2). The purse is what the best results are worth minus what was bought. A stored balance invites replaying an easy castle for cash; a derived one cannot be farmed, and a damaged save cannot lose it. |
| 2026-12-24 | **Improvements never touch the throw** (§5.2). A stronger engine would make the medals of the first castles meaningless and break shared replays. |
| 2026-12-24 | **Rooms ride on their floors.** Back walls, lamps and carpets belong to the floor they stand on, and go with it when the house slides or hangs askew. They let go when that floor tilts, strays or breaks. |
| 2026-12-24 | **Sand is grains in the physics and one heap in the picture.** Two hundred separate lumps looked like potatoes. The skin is drawn over every grain that touches the ground through others; a grain in the air is a clod. |
| 2026-12-24 | **Maps are changed at the table**, not in a menu (§5.1). It is the only place in the campaign where time passes, and it takes under two seconds or one tap. |
| 2026-12-24 | **A budget for people.** Saffron Reach has twenty-four new relatives, 2.5 MB each, and brought the art to about 190 MB. The last four realms get fewer new faces and shorter hair, and relatives who have already lost come back for a second helping. |
| 2026-12-24 | **Two more voices, chosen by licence.** Alba (CC BY 4.0) and a northern English voice (CC BY-SA 4.0) can be shipped freely and credited. Two others sounded as good and were turned down, because the recordings behind them do not allow it. |
| 2026-12-24 | **Dominoes need room.** The Avenue of Ancestors was built with its statues shoulder to shoulder, and a hit left three of them leaning on the fourth. Slimmer, lighter and half their height apart, one shot takes the row down. Found because nobody ever earned the ribbon for it. |
| 2026-12-24 | **A hook must be seen to work.** Each Saffron castle has a ribbon for its own idea, and the bot counts how often they come up. A ribbon that never appears means the idea does not work, however good the sentence is. |
| 2026-12-24 | **Cold is data too.** Ice that melts, icicles, a lake that breaks, growing snowballs, an avalanche, a bear and an engine that answers are one block (`winter`) in a castle's file and one script beside the simulation, so castles without the block never touch it. The bot played the first sixteen castles again afterwards, 24 games each, and won them all. |
| 2026-12-24 | **Ten relatives, not twenty-four.** Frostfang keeps to the budget: ten new faces, and two who have already lost elsewhere and came north to be left alone. The money went into fur, knitting and braids, which is what the cold is about. |
| 2026-12-24 | **The realm whispers.** Aunt Solveig's lines are recorded in a whisper until she has a reason to shout. The Quiet House's rule is then heard before it is read. |
| 2026-12-24 | **The tune was hers all along.** Frostfang's music walks the King's strut in three, and in the held breath it turns out to be the lullaby Grandmother sang him. No line says so. |
| 2026-12-24 | **Nobody should be five shots away.** In the first version of Grandmother's Keep the last aunt sat behind everything on the first floor, and a quarter of the games ended with five misses in a row at her. She moved upstairs and two walls got thinner: the median fell from 6.5 shots to 5.5 and the worst from 11 to 9. |
| 2026-12-24 | **The ground moves by plan, not by physics** (§4.5). A raft simulated as a raft drifts, wobbles and ends up somewhere else on every machine. Rafts, boats, the sinking house and the turtle follow a path computed from the shots and the load, and the solver only sees a floor that moves. The fen's rules are one block (`marsh`) in a castle's file, like the cold. |
| 2026-12-24 | **Water rises, it does not flow.** When the gate of the Low House goes, the pool fills to a level over eleven seconds. Simulated water would cost more than the rest of the castle together and could not be aimed at any better. |
| 2026-12-24 | **Painted relatives are honest.** The first boards could be told apart by how the moon shone on them, which made the hook a matter of screen brightness. Now they are lit like people, and the one sure way to tell is the one in the hook: a near miss makes the real ones duck. |
| 2026-12-24 | **The King has a widow he never met.** The realm needed a reason to be petty about, and a funeral with the deceased in attendance was the best on offer. It stays dry: nobody is really dead, least of all him. |
| 2026-12-25 | **The building is busy** (§4.6). Fen castles move; works castles *do* things, on their own clock, whether anybody shoots or not. Each trade is a small rule on top of the solver, not a simulation of a trade: the lodestone is a pull on iron, the dough a floor that rises a step a shot, the bronze thirty-four heavy drops that burn wood. |
| 2026-12-25 | **The Bell Foundry lost its powder keg.** With one in the rack half the bot's games were over in two shots, and nobody ever saw the cauldron pour. Taking an easy answer away did more for the hook than anything done to the cauldron. |
| 2026-12-25 | **A light for people only** (§4.6). Brighter rooms would have cost the sunset; brighter clothes would have looked painted. |
| 2026-12-25 | **Fire has creases.** The old fireball was forty soft blobs on top of each other, and forty soft blobs are one flat one. Each is now a solid lump, white inside and black in the folds, and the smoke goes up behind the castle, where it hides nothing. Fire also has particles of its own, because a falling castle used to use them all up on dust. |
| 2026-12-25 | **The last castle is his own.** Every ending with a bigger villain in it made the King right. In this one everybody he has made homeless is living in his house, and the only way to win it back is to knock it down. No line explains it. |
| 2026-12-25 | **The storm shoots after you do, not on a clock** (§4.7). Lightning every ten seconds would have made waiting the best move in the first castle of the realm. Struck once after each shot, it is a second shot you have to earn. |
| 2026-12-25 | **Mother is not a boss with a health bar.** Grandmother was silenced and the dragon ran out of breath. A third boss to be hit would have been the same castle again, so this one cannot be: she stands people back up, and the answer is the house. |
| 2026-12-25 | **The realm of heights is one block again** (`heights`, §4.7), and the post, the lightning and the stork are rules on top of the solver, like the trades in Cinderreach. A stone in a pipe is not in the physics at all: it is taken out at the funnel and put back at the desk. |
| 2026-12-25 | **Ten relatives with one nose.** They are his own side, so they all have his. It is the only thing the ten models share, and it does more for the realm than a banner would. |
| 2026-12-25 | **No crowns at the table** (§5.3). The first version of the supper said "no hats", and then half the family turned out to be wearing one. The King noticing that is better than what was there before. |
| 2026-12-25 | **The last scene is not a cut-scene engine.** It is one list of lines, looks and camera positions in one file. There is one ending, and it did not need a tool. |
| 2026-12-25 | **The editor draws rooms** (§5.4), in the real stage. Everything the campaign's castles are made of was already there to be used, and a builder that works out stones from rooms is a page of rules; an editor of single stones would have needed snapping, groups and patience. |
| 2026-12-25 | **A plan is its own small format**, and is turned into a castle when it is needed. Castles have links, trades and lightning in them, which no stranger's file should be able to ask for, and a plan can be built better later without breaking a single code. |
| 2026-12-25 | **The classic game stays, its editor goes.** Two editors would be one too many. The 72 levels are finished, cost little space and keep the shared code honest. This changes what §6.6 used to say. |
| 2026-12-25 | **The picture gives way before the frame rate** (§6.4). Nobody here can measure a laptop, so the game measures it where it runs. A coarser picture for a moment is hard to see; a stutter at the moment of release costs a shot. |
| 2026-12-25 | **Six lamps on Low instead of two.** Two left half of the rooms dark, and the promise that every target can be seen holds on every tier. |
| 2026-12-25 | **The download is most of a gigabyte, and stays that way.** Half of it is people: 97 of them, each with a face that moves. Rounding their numbers would save a tenth and rewrite every file in the repository's history. Fewer or coarser people would be a worse game. |
| 2026-12-25 | **Credits are in the game** (Settings, Thanks), with every licence in full. Some of the voices ask to be named where people can see it, and a phone has no folder to look in. |
| 2026-12-25 | **A phone gets larger print, not a different interface.** One unit is never less than 0.65 points (up to 1.3 times the desktop's size), which puts the smallest text at 10 to 11 points. Cards have to fit an iPhone SE from 2016, and a test holds them to it. `--phone=844x390` shows any screen that way on a desk, notch and keyboard included. |
| 2026-12-25 | **Slow machines keep their camera.** The recoil of a hit was a stiff spring worked out once per picture, and under 18 pictures a second it threw the camera out of the world for good. Every film we had looked at ran at 60. |
| 2026-12-25 | **Ammunition is judged by two shots, not one** (§3.2). Measured by a single shot without the third tap, the frost and void flasks were best at only two castles each. But frost breaks nothing by itself, and opening the void in the air is the whole trick. Judged by what stands after one of them and a boulder, every kind is best at three castles or more, and no castle had to change. |
| 2026-12-26 | **The first benchmark from a real card measured nothing.** It said 0 fps and "met". From the second run on, it was watching the siege before, already over and still on the screen. Now it waits for the new one, counts its frames in the report, and a test plays it twice. |
