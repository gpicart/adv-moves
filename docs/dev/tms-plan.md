# adv_moves: plan, TMs and tutors for the new moves

62 of the 75 new moves can be taught: 49 new TMs and 13 tutor moves. The
other 13 were never a TM or tutor move in any game and stay level-up only.

Status: done (2026-12-24). The list was agreed with gpicart; parts 2 to 4 went
in one PR.

## Rules

- **Who learns a move:** every species that learns it by TM or tutor in any
  later game (PokeAPI, methods machine and tutor).
- **Power by badges**, as in Gleaming Crystal's mods: up to 60 with fewer
  than five badges, up to 80 with five to seven, any with eight. It counts
  the badges the player has, because Kanto's gyms can be done in another
  order. A move whose usual power is higher than its number counts by that
  power (Acrobatics: 110 with no item held).
- **No going back:** a town's mart sells its TMs once its leader is beaten
  and the badge count allows them. The department stores of Lilycove and
  Celadon sell every TM whose row and power the count allows.
- **With A Tale Across the Sea** the count, for what the shops sell, is the
  most badges the player has in one region (`World.bestRegionCounter`): 8 and
  2 are 8, 4 and 4 are 4. Advance Items' second clerk goes by the same; the
  tutors add up every region's (`World.badgeCounter`).
- No leader's gift TM changes.

## TMs

| Badge | Hoenn | Kanto | TMs |
| --- | --- | --- | --- |
| 1 | Rustboro | Pewter | 51 Bulldoze, 52 Hone Claws, 53 Struggle Bug |
| 2 | Slateport (Dewford has no mart) | Cerulean | 54 Disarming Voice, 55 Draining Kiss, 56 Roost |
| 3 | Mauville | Vermilion | 57 Flame Charge, 58 Snarl |
| 4 | Lavaridge | Celadon (department store) | 59 Toxic Spikes, 60 Trick Room |
| 5 | Petalburg | Fuchsia | 61 Venoshock, 62 Poison Jab, 63 Hex, 64 Shadow Claw, 65 Fire Fang, 66 Ice Fang, 67 Thunder Fang, 68 U-turn |
| 6 | Fortree | Saffron | 69 Air Slash, 70 X-Scissor, 71 Zen Headbutt, 72 Drain Punch, 73 Night Slash, 74 Volt Switch, 75 Iron Head, 76 Gyro Ball |
| 7 | Mossdeep | Cinnabar | 77 Scald, 78 Discharge, 79 Power Gem, 80 Flash Cannon, 81 Dark Pulse, 82 Dazzling Gleam, 83 Nasty Plot |
| 8 | Sootopolis | Viridian | 84 Play Rough, 85 Close Combat, 86 Focus Blast, 87 Brave Bird, 88 Hurricane, 89 Bug Buzz, 90 Gunk Shot, 91 Earth Power, 92 Stone Edge, 93 Dragon Pulse, 94 Flare Blitz, 95 Liquidation, 96 Wild Charge, 97 Energy Ball, 98 Giga Impact, 99 Acrobatics |

Prices go from 2,000 to 5,500 by power. The town's own clerk sells them, at
the end of the list. A mart's list shows only "TM66", so the box below
gives the move, its type and power, and its category.

## Tutors

One Black Belt in each of these Pokemon Centers (the League's building in
Ever Grande), who teaches as often as asked, for free.

| Tutor | Hoenn | Kanto | There from | Moves |
| --- | --- | --- | --- | --- |
| 1 | Verdanturf | Lavender | the start | Bug Bite, Vacuum Wave |
| 2 | Lilycove | Fuchsia | 5 badges | Sucker Punch, Psycho Cut, Dual Chop |
| 3 | Fortree | Saffron | 5 badges | Seed Bomb, Aura Sphere |
| 4 | Sootopolis | Viridian | 8 badges | Aqua Tail, Foul Play, Power Whip |
| 5 | Ever Grande | Indigo Plateau | 8 badges | Phantom Force, Triple Axel, Draco Meteor |

## Johto

Johto, the third region of A Tale Across the Sea, is not open yet: the
README and [the list](../new-moves.md) name it when it is. Same rules, with
the badges of its own leaders (`exports.badges` of that mod counts them, and
its row of `exports.drawnRegions()` has how many).

| Badge | Sold at | Tutor | At the Pokemon Center of |
| --- | --- | --- | --- |
| 1 | Violet's mart | 1 | Azalea |
| 2 | Azalea's mart | 2 | Goldenrod |
| 3 | Goldenrod's department store, 5F | 3 | Cianwood |
| 4 | Ecruteak's mart | 4 | Blackthorn |
| 5 | Cianwood's pharmacy | 5 | the League |
| 6 | Olivine's mart | | |
| 7 | Mahogany's shop | | |
| 8 | Blackthorn's mart | | |

The store in Goldenrod sells every TM the count allows, as Celadon's does.
`adv_movesets/tests/drivers/johto.lua` goes to all of them.

## Engine facts (gen1recomp v0.4.20, tried on Emerald, FireRed and Ruby)

- An item registered in the TM pocket ("TM_HM" on Emerald, Ruby and
  Sapphire, "TM_CASE" on FireRed and LeafGreen) shows in the bag, reads
  ABLE on the party menu and teaches, once these answer for it:
  `ItemsData.isTm`, `ItemsData.tmNumber`, `Pokemon.moveFromTmItem` and
  `Pokemon.canLearnTmItem`. `canLearnTmIndex` holds 58 bits and stays as is.
- Bags print two digits, so TM99 is the last one.
- Item numbers are fixed, 700 + the TM's number (751 to 799): a save keeps
  an item by its number. 700 to 710 are the held items.
- Tutor moves answer through `MoveLearn.tutorMove` and
  `canLearnTutorMove`, with numbers from 101 on (the games use 0 to 29).
- Mart lists belong to one mart each; `Marts.itemsFor(key)` is wrapped, as
  the item shops do.
- `Space.resolveObjectGraphicsId` turns a picture number past the game's own
  into a stock one: the tutors' (9044) needs a wrap there.
- Without the mod the engine moves the TMs to the ITEMS pocket as numbers;
  those past its size (30 on Emerald, 42 on FireRed) are lost. The game's
  own items keep their places. The README says to sell them first.
- Emerald's bag and mart draw an item's picture: a disc is needed.

## Options

NEW MOVES rules them: off, the marts and tutors do not offer them, and a TM
already in the bag stays there and teaches nothing.

## PRs

1. **TMs:** the items, who learns them (`tools/learnsets.py` writes the
   list), the disc, REUSABLE TMS for them too, saves, breeding and link
   checks. Exports the TM list for adv_challenge.
2. **Marts:** the town marts and the two department stores.
3. **Tutors:** the five people, their menu, who learns. Exports the list.
4. **Closing:** all of it on the five games, README, CHANGELOG, the table of
   new moves with where each is taught.

2 and 3 can go in parallel after 1. Each one runs its driver on the five
games and has functions of at most 40 lines.
