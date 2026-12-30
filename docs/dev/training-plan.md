# Mr. EV, Mr. IV and Mrs. Nature: plan

Three people who change what a Pokemon was born or trained with: MR. EV,
his grandson MR. IV and his wife MRS. NATURE. A part of Advance Learning
(`adv_learn`). The Crystal mods have the same three services; this
is their Gen 3 version, for the five games and for both regions of A Tale
Across the Sea.

Status: approved (2026-12-25). All coded: the three people,
the scene, the three screens and both regions. Pull request 1 had them in a mod of
their own, `adv_training`; gpicart preferred one mod less (2026-12-25).

## What gpicart asked for (2026-12-25)

- The EV and IV people of the Crystal mods, in Gen 3, and the one who
  changes the nature.
- A scene the first time the player walks into that Pokemon Center: the old
  man says hello, says that he and his grandson are Mr. EV and Mr. IV, and
  how it works. Then they go to their places.
- Bright clothes, so that they stand out.
- They charge money, no Bottle Caps. An option with OFF and also CHEAP,
  where each costs 100.

The rest below is a proposal: Mrs. Nature as his wife, the places, the three
badges, the normal prices.

## The option

In Advance Learning, `adv_learn/src/training/`. It needs no other mod: in
Crystal these people only came with an option of another pack, and whoever
lacked it never saw them.

| Row | Values | Default |
| --- | --- | --- |
| TRAINERS | NORMAL / CHEAP / OFF | NORMAL |

| Who | NORMAL | CHEAP |
| --- | --- | --- |
| Mr. EV | 500 a visit | 100 a visit |
| Mr. IV | 1,000 for each stat changed | 100 a visit, any number of stats |
| Mrs. Nature | 500 a visit | 100 a visit |

A visit is one Pokemon. The money is taken when the change is confirmed;
going back, or changing nothing, is free. With OFF nobody is there.

## Where and when

The Pokemon Center of Mauville City (Hoenn) and of Celadon City (Kanto), by
the right wall, one below the other and facing left: x 13 in Mauville and 14
in Celadon, y 3 to 5. From three badges of the region.

They are the engine's runtime objects, as the tutors are
(`adv_movesets/src/Tutors.lua`): a save does not hold them, and they are put
there on entering the map.

Clothes: the Gentleman in red, a blond young man in blue, the Old Woman in
green, each with a picture number of our own, so that nobody else in the
game changes colour.

## The scene

It plays once, on the first time in with three badges. The family waits by
the door. The old man is surprised, comes up to the player and says who they
are and what each one does, in four or five boxes. Then the three walk to
the wall, and from then on they are there.

With A Tale Across the Sea the family is met in the first region the player
reaches with three badges of it. In the second one they are already at the
wall, and say once that they took the boat too.

In Johto (2026-12-27) their place is the Pokemon Center of Goldenrod City, x
14 as in Celadon, from three badges of Johto. The rules are the same: met
there, or found there after the boat. The README names it when Johto is
open. `adv_learn/tests/drivers/training_johto.lua` goes there.

What was seen is kept in the mod's own part of the save. The scene must
leave the player free whatever happens on the way: a wandering person on the
path, a warp in from the second floor, a save made in the center.

## The screens

Pictures were made in the game before this plan. All three name the
Pokemon and show its stats as they would be, green when they rise and orange
when they fall; A asks to confirm, B goes back.

- **EV**: six bars, steps of 1 (of 4 after holding for a while), at most 252 a stat and 510 in all, SELECT
  for 0, or for all there is room for. A stat the game took over 252 (its
  own limit is 255) keeps it until it is changed.
- **IV**: six bars, any value from 0 to 31, SELECT for 31. It shows Hidden
  Power's type and power, which in Gen 3 come from the IVs: with 31 in all
  it is always Dark 70. SELECT on a 31 is 0.
- **Nature**: the 25 in a table, the stat that rises by the row and the one
  that falls by the column.

Eggs are refused. Ruby and Sapphire's small font sits elsewhere and has no
pictures of the buttons: `Paint.lua` in gpicart/adv-dex already deals with
both, and is the brush to copy.

## What changes in the Pokemon

`mon.evs` and `mon.ivs` are written and `Pokemon.applyStats` works the stats
out; the HP lost before stays lost, as with a vitamin, and a fainted Pokemon
stays fainted.

In Gen 3 the nature is the personality number modulo 25, and that number
also decides gender, ability, shininess, Unown's letter, Wurmple's evolution
and Spinda's spots. So a new number has to be looked for:

- turning the same bits in the second and the fourth byte, and any of three
  low bits of the third, keeps the first byte (gender and ability) and
  whether it is shiny. In a trial on 150 random numbers this gave at least
  51 numbers for every nature;
- for Unown and Wurmple that was sometimes none. They need a wider search,
  which may also change the first byte as long as gender and ability stay;
- each number is checked with the engine's own functions before it is used,
  and with none that fits, she says so and takes no money;
- Spinda's spots do change. She says it before the player confirms.

Everything is in the game's own fields: the save works without the mod, and
the changes stay.

## Pull requests

1. **The mod, the people and Mr. EV**: option, places, clothes, the scene,
   the EV screen. Until the others open, the scene presents only who is
   there.
2. **Mr. IV and Mrs. Nature**: their screens, the search for the
   personality number, the whole scene.
3. **Both regions**: A Tale Across the Sea, and a row in the debug menu
   (gpicart/adv-dex).

Functions stay under 40 lines, as `function_length_test.lua` asks.

Drivers, on the five games: nobody with two badges; the scene once, from the
door and not again after saving; the three at their places and reachable;
each service with the buttons, with too little money and going back; NORMAL,
CHEAP and OFF; a save continued without the mod. A test over many numbers:
nature changed, and gender, ability, shininess, letter and evolution as they
were.
