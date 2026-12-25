# Advance Moves

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Modern moves for the Gen 3 games (Emerald, Ruby, Sapphire, FireRed, LeafGreen): the physical/special split, the Fairy type, current move numbers and movesets, new moves, held items, reusable TMs and tutors, RELEARN in the party menu and a moves page in the Pokedex.

Work in progress: no release yet.

## Its parts

This repository is becoming a pack of mods that also work alone ([the plan](docs/dev/pack-plan.md)). For now there are five:

| Mod | What it does | Options |
| --- | --- | --- |
| [Advance Split](https://github.com/gpicart/adv-moves/blob/main/adv_split/README.md) (`adv_split`) | Each move is physical or special by itself, with a mark in the battle's move box | SPLIT, CATEGORY MARK |
| [Advance Fairy](https://github.com/gpicart/adv-moves/blob/main/adv_fairy/README.md) (`adv_fairy`) | The Fairy type, its matchups, species, moves and icon | FAIRY |
| [Advance Items](https://github.com/gpicart/adv-moves/blob/main/adv_items/README.md) (`adv_items`) | Eleven held items of the later games, a second clerk who sells them, and a bag without a limit | ITEM DATA, ITEM SHOPS, BAG SPACE |
| [Advance Learning](https://github.com/gpicart/adv-moves/blob/main/adv_learn/README.md) (`adv_learn`) | TMs and tutors that teach again, RELEARN in the party menu, a moves page in the Pokedex | REUSABLE TMS, REUSABLE TUTORS, RELEARN, DEX MOVES |
| Advance Moves (`adv_moves`) | Modern move numbers and movesets, 75 new moves with their TMs and tutors | MOVE DATA, MOVESETS, NEW MOVES |

None of them needs another. Without Advance Fairy, the new Fairy moves are Normal and the Fairy Feather is not on sale. Without Advance Split, a move is physical or special by its type, as in the games. Without Advance Learning, the new TMs are used up; their tutors still teach as often as asked.

## Install

It needs gen1recomp 0.4.20 or newer. Download the zip of each mod you want from the [Releases](https://github.com/gpicart/adv-moves/releases) and drop them on the launcher.

## Options of Advance Moves

In MODS, Advance Moves. Everything is on by default.

| Option | What it does | Takes effect |
| --- | --- | --- |
| MOVE DATA | MODERN or ORIGINAL power, accuracy, PP and type | Next start |
| MOVESETS | ADVANCE (latest games) or ORIGINAL learnsets | Next start |
| NEW MOVES | Moves of the later games, their TMs and tutors | Next start |

## What Advance Moves changes

- Modern move numbers: 84 moves take the power, accuracy, PP and type the latest games give them (Thunderbolt 90, Tackle 40, Outrage 120, Recover 5 PP, Curse Ghost, ...; full list in [docs/dev/move-data.md](docs/dev/move-data.md)). Effects stay Gen 3's. The MOVE DATA option (MODERN / ORIGINAL) changes it on the next start; a Pokemon that already knew a move whose PP changed keeps its old PP count for that move until it learns it again.
- Movesets from the latest games: each Pokemon's level-up list is the newest one (Scarlet/Violet, else Sword/Shield, else Brilliant Diamond/Shining Pearl) among the 354 moves Gen 3 has and the new moves, at levels set to the species' Gen 3 pace and never after 65; an attack of its own type the newer list dropped (Plusle's Spark, Charizard's Wing Attack) stays. TM/HM, tutor and egg moves the newer games teach are added; none is taken away. Wild Pokemon, trainers without written moves, evolution, breeding and the move relearner all use the new lists. Full table in [docs/dev/learnsets.md](docs/dev/learnsets.md). The MOVESETS option (ADVANCE / ORIGINAL) changes it on the next start; moves already known stay.
- New moves from the later games, learned by level with MOVESETS on ADVANCE. 75 of them, from Moonblast and Play Rough to Scald, U-turn, Toxic Spikes and Trick Room; numbers and effects in [docs/new-moves.md](docs/new-moves.md). They have their own effect, description and animation, made from the game's own pieces; contests treat each as a similar Gen 3 move. **Before removing the mod**, turn NEW MOVES off, start the game, load the save and save: every new move your Pokemon know turns into a similar Gen 3 one. Without that step a Pokemon that knows a new move stops the battle when it uses it.
- 62 of the new moves can be taught too, to every species that learns them by TM or tutor in a later game. 49 are TMs, TM51 to TM99: a gym town's mart sells its own once the leader is beaten, and the department stores of Lilycove and Celadon sell every one your badges allow. The other 13 are taught for free by five tutors in purple, in Pokemon Centers and at the League. The strong ones come late: up to 60 power with fewer than five badges, up to 80 with fewer than eight. Where each one is: [docs/new-moves.md](docs/new-moves.md#where-they-are-taught). NEW MOVES off takes them out of the marts and the centers, and the TMs in the bag then teach nothing. **Before removing the mod**, sell the new TMs too: without it they move to the ITEMS pocket as numbers, and the ones that do not fit there are lost.

## For other mods

A move's category is Advance Split's to answer, whether the Fairy type is on, Advance Fairy's, and the held items, Advance Items': see their pages.

With MOVESETS on ADVANCE the new lists are the engine's own, so a mod asks the engine as usual (`Pokemon.learnset`, `movesAtLevel`, `canLearnTmIndex`, `eggMoves`, `MoveLearn.canLearnTutorMove`); `exports.movesets()` says whether they are on. The new TMs and tutor moves answer the same way (`Pokemon.canLearnTmItem`, `MoveLearn.canLearnTutorMove`); `exports.machines` and `exports.tutorMoves` list them.

How to work on it: [CONTRIBUTING.md](CONTRIBUTING.md).

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
