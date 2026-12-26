# Advance Fairy

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

The Fairy type, as in the sixth generation and later. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Moves](https://github.com/gpicart/adv-moves). Its options are in the game's OPTION screen, under ADVANCE MOVES, and in MODS, Advance Fairy.

| Option | What it does | Takes effect |
| --- | --- | --- |
| FAIRY | The Fairy type | Next start |

It is on by default.

## What it changes

- Its matchups: super effective on Fighting, Dragon and Dark; weak against Fire, Poison and Steel. Dragon does nothing to a Fairy Pokemon, Poison and Steel hit it hard, and Fighting, Bug and Dark do little. Steel no longer resists Ghost and Dark.
- Clefairy, Jigglypuff, Togepi, Snubbull, Marill and Ralts with their families, Mr. Mime and Mawile become part Fairy, as do the moves Charm, Sweet Kiss and Moonlight.
- The summary, the Pokedex, the TM case and the move relearner show a FAIRY icon of the mod's own.

It cannot run beside another mod that adds Fairy (types_mod_gen1recomp). It adds no attacks: those are in Advance Movesets.

## For other mods

The type is in the engine's own chart, as `FAIRY` with the number 18. `mod.find("adv_fairy").exports.fairy()` says whether the option is on.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
