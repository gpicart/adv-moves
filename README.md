# Advance Moves

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Brings moves, types and items from the later games to Ruby, Sapphire, Emerald, FireRed and LeafGreen.

[Pictures](https://github.com/gpicart/adv-moves/releases/latest/download/advance-moves-pictures.png)

## Features

- Physical/special split. Each move is physical or special on its own, and an icon in battle shows which.
- Fairy type, with its matchups, its Pokemon and its icon.
- 75 new moves, such as Moonblast, Play Rough, Scald, U-turn and Trick Room, with their effects and animations. Pokemon learn them by level, from 49 new TMs and from five tutors.
- Movesets, power, accuracy and PP from the latest games.
- Eleven held items, such as Life Orb and Focus Sash. A second clerk sells them. The bag no longer fills up.
- TMs and tutors can be used as many times as you want. RELEARN in the party menu teaches forgotten moves for free. The Pokedex shows what each Pokemon learns.
- Mr. EV, Mr. IV and Mrs. Nature change your Pokemon's EVs, IVs and nature for money. They are in Mauville or Celadon City.

Everything is on by default. You can turn each part off in the game's OPTION screen, under ADVANCE MOVES. Some changes count from the next start of the game: the row says NEXT START.

## New

These are finished, but the latest Release may not have them yet. The [CHANGELOG](CHANGELOG.md) says which version brings each one.

- Evolving early costs no moves. An evolved Pokemon still learns the level-up moves of its pre-evolutions: Ninetales gets Vulpix's Will-O-Wisp, and Raichu learns Thunderbolt when Pikachu does.
- 86 Pokemon are offered a move when they evolve, at any level, as in the later games: Confusion for Kadabra, Bullet Punch for Scizor.
- New animations for fourteen moves, such as Aqua Jet, Brave Bird, Ice Shard and Stone Edge.

## The mods

Advance Moves is a pack of five mods. You can also install them one by one. Each page has the details:

| Mod | What it does |
| --- | --- |
| [Advance Split](https://github.com/gpicart/adv-moves/blob/main/adv_split/README.md) | The physical/special split and its icon |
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

## Works with

These are optional:

- [Advance Challenge](https://github.com/gpicart/adv-challenge): difficulty options. The bosses use the new moves and items.
- [Advance Dex](https://github.com/gpicart/adv-dex): a new Pokedex that shows the new moves.
- [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea): Kanto and Hoenn in the same save. The shops, tutors and Mr. EV's family are in both.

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
