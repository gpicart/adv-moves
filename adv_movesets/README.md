# Advance Movesets

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Pokemon learn what they learn in the latest games: modern move numbers, level-up lists, and 76 new moves with their TMs and tutors. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Moves](https://github.com/gpicart/adv-moves). Its options are in the game's OPTION screen, under ADVANCE MOVES, and in MODS, Advance Movesets. Everything is on by default.

| Option | What it does | Takes effect |
| --- | --- | --- |
| MOVE DATA | MODERN or ORIGINAL power, accuracy, PP and type | Next start |
| MOVESETS | ADVANCE (latest games) or ORIGINAL learnsets | Next start |
| NEW MOVES | Moves of the later games, their TMs and tutors | Next start |

## What it changes

- Modern move numbers: 84 moves take the power, accuracy, PP and type the latest games give them (Thunderbolt 90, Tackle 40, Outrage 120, Recover 5 PP, Curse Ghost, ...; full list in [docs/dev/move-data.md](https://github.com/gpicart/adv-moves/blob/main/docs/dev/move-data.md)). Effects stay Gen 3's. The MOVE DATA option (MODERN / ORIGINAL) changes it on the next start; a Pokemon that already knew a move whose PP changed keeps its old PP count for that move until it learns it again.
- Movesets from the latest games: each Pokemon's level-up list is the newest one (Scarlet/Violet, else Sword/Shield, else Brilliant Diamond/Shining Pearl) among the 354 moves Gen 3 has and the new moves, at levels set to the species' Gen 3 pace, one move a level after level 1 and never after 65; an attack of its own type the newer list dropped (Plusle's Spark, Charizard's Wing Attack) stays. TM/HM, tutor and egg moves the newer games teach are added; none is taken away. Wild Pokemon, trainers without written moves, evolution, breeding and the move relearner all use the new lists. Full table in [docs/dev/learnsets.md](https://github.com/gpicart/adv-moves/blob/main/docs/dev/learnsets.md). The MOVESETS option (ADVANCE / ORIGINAL) changes it on the next start; moves already known stay.
- An evolved Pokemon can still learn the level-up moves of its pre-evolutions that its own list lacks, at the level the nearest one learns them (with ADVANCE, the next free one if it is taken): a Ninetales gets Vulpix's Will-O-Wisp, so evolving early with a stone costs no move. It counts for levels, Rare Candies, the Day Care and the move relearner, with MOVESETS on ADVANCE or ORIGINAL. When its own list has the move only at level 1 or below the level it evolves at, where no level teaches it, it still learns it when the pre-evolution does (Raichu's Thunderbolt). Wild Pokemon, trainers and breeding use each species' own list.
- With MOVESETS on ADVANCE, the move the later games teach on evolving is offered right after the evolution, at any level, by a level, a stone or a trade: Kadabra's Confusion, Arcanine's Extremespeed. And a move an evolved species has below its evolution's level and no pre-evolution learns comes later: Kadabra's Psybeam at 21, as in Gen 3. Both are in the last columns of the [full table](https://github.com/gpicart/adv-moves/blob/main/docs/dev/learnsets.md).
- With MOVESETS on ADVANCE, the move relearners keep the strong moves a Pokemon that evolves with a stone has at the start of its list: 80 of power or more waits for level 35, 90 or more for level 40, or for the level its pre-evolution learns it, if sooner. Arcanine remembers Crunch from 35 and Flamethrower from 40; Ninetales remembers Flamethrower from 29, as Vulpix learns it.
- With MOVESETS on ADVANCE, a Pokemon can forget the move of an HM like any other, without the Move Deleter: some learn one by level, as Mudkip does Rock Smash.
- New moves from the later games, learned by level with MOVESETS on ADVANCE. 76 of them, from Moonblast and Play Rough to Scald, U-turn, Toxic Spikes and Trick Room; numbers and effects in [docs/new-moves.md](https://github.com/gpicart/adv-moves/blob/main/docs/new-moves.md). They have their own effect, description and animation, made from the game's own pieces; contests treat each as a similar Gen 3 move. **Before removing the mod**, turn NEW MOVES off, start the game, load the save and save: every new move your Pokemon know turns into a similar Gen 3 one. Without that step a Pokemon that knows a new move stops the battle when it uses it.
- Earthquake has a new animation: a stamp, a crack in the ground that runs to the target, rocks and dust. It does the same as ever. NEW MOVES off brings back the game's own.
- 62 of the new moves can be taught too, to every species that learns them by TM or tutor in a later game. 49 are TMs, TM51 to TM99: a gym town's mart sells its own once the leader is beaten, and the department stores of Lilycove and Celadon sell every one your badges allow (with [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea), a town asks for its own region's badge and the rest goes by the region where you have the most badges). The other 13 are taught for free by five tutors in purple, in Pokemon Centers and at the League. The strong ones come late: up to 60 power with fewer than five badges, up to 80 with fewer than eight. Where each one is: [docs/new-moves.md](https://github.com/gpicart/adv-moves/blob/main/docs/new-moves.md#where-they-are-taught). NEW MOVES off takes them out of the marts and the centers, and the TMs in the bag then teach nothing. **Before removing the mod**, sell the new TMs too: without it they move to the ITEMS pocket as numbers, and the ones that do not fit there are lost.

## With the other parts

- **Advance Fairy**: without it, Moonblast, Play Rough and the other Fairy moves are Normal.
- **Advance Split**: without it, a new move is physical or special by its type, as in the games.
- **Advance Learning**: without it, the new TMs are used up when they teach. The tutors in purple still teach as often as asked.

## For other mods

With MOVESETS on ADVANCE the new lists are the engine's own, so a mod asks the engine as usual (`Pokemon.learnset`, `movesAtLevel`, `canLearnTmIndex`, `eggMoves`, `MoveLearn.canLearnTutorMove`); `exports.movesets()` says whether they are on. The new TMs and tutor moves answer the same way (`Pokemon.canLearnTmItem`, `MoveLearn.canLearnTutorMove`); `exports.machines` and `exports.tutorMoves` list them.

`exports.lineMoves(species)` gives what the player's Pokemon can learn by level, its pre-evolutions' moves included, as `{ level, move number }` rows by level; `Pokemon.learnset` stays the species' own list, the one wild Pokemon are built from. `exports.evolutionMoves(species)` gives the move numbers offered on evolving into it.

`exports.NewMoves` has the new moves: `records` by name and `byNumber`; `exports.newMoves()` says whether Pokemon learn them.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author. The later games' movesets and numbers come from [PokeAPI](https://github.com/PokeAPI/pokeapi).

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
