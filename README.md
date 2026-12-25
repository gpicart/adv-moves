# Advance Moves

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Modern moves for the Gen 3 games (Emerald, Ruby, Sapphire, FireRed, LeafGreen): the physical/special split, the Fairy type, current move numbers and movesets, new moves, held items, reusable TMs and tutors, RELEARN in the party menu, a moves page in the Pokedex, and people who change EVs, IVs and natures.

Work in progress: no release yet.

## Its parts

Advance Moves is a pack: it has no code of its own and asks for five mods of this repository. Each of them also works alone, and its page has all the details:

| Mod | What it does | Options |
| --- | --- | --- |
| [Advance Split](https://github.com/gpicart/adv-moves/blob/main/adv_split/README.md) (`adv_split`) | Each move is physical or special by itself, with a mark in the battle's move box | SPLIT, CATEGORY MARK |
| [Advance Fairy](https://github.com/gpicart/adv-moves/blob/main/adv_fairy/README.md) (`adv_fairy`) | The Fairy type, its matchups, species, moves and icon | FAIRY |
| [Advance Movesets](https://github.com/gpicart/adv-moves/blob/main/adv_movesets/README.md) (`adv_movesets`) | Modern move numbers and movesets, 75 new moves with their TMs and tutors | MOVE DATA, MOVESETS, NEW MOVES |
| [Advance Items](https://github.com/gpicart/adv-moves/blob/main/adv_items/README.md) (`adv_items`) | Eleven held items of the later games, a second clerk who sells them, and a bag without a limit | ITEM DATA, ITEM SHOPS, BAG SPACE |
| [Advance Learning](https://github.com/gpicart/adv-moves/blob/main/adv_learn/README.md) (`adv_learn`) | TMs and tutors that teach again, RELEARN in the party menu, a moves page in the Pokedex, and Mr. EV, Mr. IV and Mrs. Nature | REUSABLE TMS, REUSABLE TUTORS, RELEARN, DEX MOVES, TRAINERS |

None of them needs another. Without Advance Fairy, the new Fairy moves are Normal and the Fairy Feather is not on sale. Without Advance Split, a move is physical or special by its type, as in the games. Without Advance Learning, the new TMs are used up; their tutors still teach as often as asked.

To install one of them alone, take its zip and leave the pack out.

## Installing

It needs gen1recomp 0.4.20 or later.

- **By hand**: download `adv_moves-<version>.zip` from the [latest Release](https://github.com/gpicart/adv-moves/releases/latest) and drop it on gen1recomp's launcher. The launcher opens a window with the five mods missing; press **Pull All Available** and leave it open until the downloads finish.
- **From the mod index**: install the pack, then press **Check dependencies** on it in the mod manager, and **Pull All Available**. After an install from the index that window does not open by itself.

Switching one of the five off is fine: the others go on, and the launcher marks the pack as missing it. Removing the pack leaves the five installed. **Before removing Advance Movesets** from a save, follow the two steps on [its page](https://github.com/gpicart/adv-moves/blob/main/adv_movesets/README.md#what-it-changes).

Each mod has its options in MODS, under its own name. Everything is on by default.

## For other mods

Each mod answers for its own part, on its page: a move's category, Advance Split; the Fairy type, Advance Fairy; the lists, the new moves and their TMs, Advance Movesets; the held items, Advance Items.

How to work on it: [CONTRIBUTING.md](CONTRIBUTING.md).

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of these mods. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
