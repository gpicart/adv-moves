# EV TRAINER, IV TRAINER and NATURE TEA: plan

Three key items that do what MR. EV, MR. IV and MRS. NATURE do, from the
bag, without going to them ([training-plan.md](training-plan.md)). A part of Advance
Learning (`adv_learn`), for the five games and for every region of A Tale
Across the Sea.

Status: done (2026-12-27), in one pull request; only the row in the debug
menu (gpicart/adv-dex) is left.

## What gpicart chose (2026-12-27)

- Three key items: one for EVs, one for IVs and one for the nature.
- They are given together, after winning the first League.
- Using one costs the same as the person: 500 a Pokemon for EVs, 1,000 for
  each stat for IVs, 500 a Pokemon for the nature, and 100 a visit with
  TRAINERS on CHEAP.

gpicart also approved the names and the three drawings.

## Who gives them, and where

In the first Pokemon Center the player walks into after winning a League,
whichever it is, the family waits by the door, as in its first scene. They
congratulate the player, each gives their item and says how it works;
the screen goes black for a moment and they are gone, or by the wall where
that is their center. It plays once.

- A save that has won already gets them the next time it goes into a
  center. Nothing has to be won again.
- With A Tale Across the Sea any region's League counts, Johto's too:
  `league()` of `exports.regions()` and `exports.drawnRegions()`. In a game
  of one region it is FLAG_SYS_GAME_CLEAR.
- Whoever never met the family is told who they are first.
- With no room in the KEY ITEMS pocket for the three, nobody comes: they wait
  in the first center the player walks into with room.
- The centers of the Leagues have another shape: the scene waits for one
  whose door is at 7,8.

## Using one

USE in the bag, or SELECT with the item registered. It opens the party, then
the same screen that the person has. The price is on it, and it is paid on
confirming; going back is free. Eggs are refused, and so is a player without
enough money, both before the screen.

- HALF PRICES of A Tale Across the Sea applies, as with the people.
- With TRAINERS on OFF nobody gives them, and one that the player already
  has says that it is switched off.
- Not in battle, nor inside a challenge of the Battle Frontier or of Trainer
  Tower, nor in a link room.

| Item | Number | Text |
| --- | --- | --- |
| EV TRAINER | 800 | Moves a POKéMON's effort from one stat to another. |
| IV TRAINER | 801 | Brings out the talent a POKéMON was born with. |
| NATURE TEA | 802 | A cup of this tea changes the nature of a POKéMON. |

700 to 799 are Advance Moves' items and TMs, 900 on Advance Dex's, 951 on
A Tale Across the Sea's. A number never changes: the save holds it.

The tea is a key item: it never runs out. Spinda's spots change with it, and
its screen says so, as MRS. NATURE's does.

Each has a picture of its own in the bag, 24x24, in the colours of its
person: a red dumbbell, a blue glass ball with a star inside, a green cup of
tea.

## Where it is

- `src/training/Items.lua`: the rows, the words and when one is refused.
  `Carrying.lua` puts them in the engine, `ItemArt.lua` has the drawings and
  `shared/Icons.lua` shows them.
- `src/training/Gift.lua`: the scene. `Places.isChampion` tells the Leagues.
- The engine refuses `registrability` from a mod, so `Carrying.lua` adds it
  to `ItemsData.info`: without it the bag has no REGISTER.
- `tests/trainer_items_test.lua` and the driver
  `tests/drivers/trainer_items.lua`: the five games, and Hoenn, Kanto and
  Johto with A Tale Across the Sea's folder as an extra mod.

Without the mod the save loads and the three items do nothing.
