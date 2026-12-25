# Advance Moves

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

**Gen 3 with the battles of today.** For Ruby, Sapphire, Emerald, FireRed and LeafGreen.

[See it in pictures](https://github.com/gpicart/adv-moves/releases/latest/download/advance-moves-pictures.png)

## What you get

- **The physical/special split.** Each move is physical or special by itself, and a mark in the move box tells you which.
- **The Fairy type**, with its matchups, its Pokemon and its own icon.
- **75 new moves**, from Moonblast and Play Rough to Scald, U-turn and Trick Room, each with its own effect and animation. Pokemon learn them by level, from 49 new TMs and from five tutors.
- **Movesets from the latest games**, with today's power, accuracy and PP.
- **Eleven held items** of the later games, from Life Orb to Focus Sash, a second clerk who sells them, and a bag that never fills up.
- **No more wasted TMs.** They can be used again and again, and so can the tutors. RELEARN in the party menu brings back a forgotten move for free, and the Pokedex shows what each Pokemon learns.
- **Mr. EV, Mr. IV and Mrs. Nature**, a family in Mauville or Celadon City who train your Pokemon's EVs, IVs and nature, for a price.

Everything is on from the start, and every part has its own option in MODS.

## The mods

Advance Moves is a pack of five mods, and each one also works alone. Their pages have all the details:

| Mod | What it does |
| --- | --- |
| [Advance Split](https://github.com/gpicart/adv-moves/blob/main/adv_split/README.md) | The physical/special split and its mark |
| [Advance Fairy](https://github.com/gpicart/adv-moves/blob/main/adv_fairy/README.md) | The Fairy type |
| [Advance Movesets](https://github.com/gpicart/adv-moves/blob/main/adv_movesets/README.md) | Movesets, move numbers, and the new moves with their TMs and tutors ([the whole list](https://github.com/gpicart/adv-moves/blob/main/docs/new-moves.md)) |
| [Advance Items](https://github.com/gpicart/adv-moves/blob/main/adv_items/README.md) | The held items, the second clerk and the bag |
| [Advance Learning](https://github.com/gpicart/adv-moves/blob/main/adv_learn/README.md) | Reusable TMs and tutors, RELEARN, the Pokedex's moves page and Mr. EV's family |

## Installing

You need gen1recomp 0.4.20 or later and your own ROM of the game.

- **By hand**: download `adv_moves-<version>.zip` from the [latest Release](https://github.com/gpicart/adv-moves/releases/latest) and drop it on gen1recomp's launcher. It opens a window with the five mods missing: press **Pull All Available** and leave it open until the downloads finish.
- **From the mod index**: install the pack, press **Check dependencies** on it in the mod manager, then **Pull All Available**.

Want only one part? Download that mod's zip and leave the pack out. Switching one of the five off is fine too: the others go on.

**Before you remove Advance Movesets** from a save, follow the two steps on [its page](https://github.com/gpicart/adv-moves/blob/main/adv_movesets/README.md#what-it-changes): a Pokemon that still knows a new move stops the battle without it.

It does not run beside `types_mod_gen1recomp`, which also adds the Fairy type.

## Plays well with

None of these is needed, and all of them work together:

- [Advance Challenge](https://github.com/gpicart/adv-challenge): bosses who use the new moves and items against you.
- [Advance Dex](https://github.com/gpicart/adv-dex): a new Pokedex that shows them too.
- [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea): Kanto and Hoenn in one game, with the shops, the tutors and the family in both.

What changed: [CHANGELOG.md](CHANGELOG.md). How to work on it: [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

- Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.
- [gen1recomp](https://github.com/bryanthaboi/gen1recomp), by BOIS CLUB GAMES, LLC and its contributors: the engine all of this runs on.
- [PokeAPI](https://github.com/PokeAPI/pokeapi): the later games' movesets and move numbers.
- [pret](https://github.com/pret)'s disassemblies and decompilations, the reference for how the original games work.
- Pokemon belongs to Nintendo, Creatures Inc. and GAME FREAK inc. This is an unofficial fan project, not affiliated with them or with BOIS CLUB GAMES.

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
