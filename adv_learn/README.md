# Advance Learning

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Moves are easier to teach and to look up. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Moves](https://github.com/gpicart/adv-moves). Its options are in MODS, Advance Learning. Everything is on by default.

| Option | What it does | Takes effect |
| --- | --- | --- |
| REUSABLE TMS | TMs are not used up | At once |
| REUSABLE TUTORS | Tutors that teach once teach again | At once |
| RELEARN | A free move relearner in the party menu | At once |
| DEX MOVES | The moves page in the Pokedex | At once |

## What it changes

- TMs are not used up (REUSABLE TMS), and tutors that teach once, Emerald's and FireRed/LeafGreen's (both regions' with [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea)), teach again (REUSABLE TUTORS), also in a save where they already did. Both work at once and can be turned off.
- RELEARN in the party menu: opens the game's own move relearner on that Pokemon, free, outside battle. The RELEARN option hides it.
- A moves page in the Pokedex, for caught species: every move it learns by level, with category, type, power and accuracy. In FireRed and LeafGreen it is a third page (A on page 2, whose bottom line says MOVES); in Emerald, Ruby and Sapphire, a MOVES tab after SIZE (START opens it too). The DEX MOVES option hides it.

## With the other parts

The Pokedex page and RELEARN show the lists the game has: its own, or Advance Movesets' when they are on. The page's mark follows Advance Split when it is there, and the move's type when it is not.

## For other mods

`mod.find("adv_learn").exports.movesPage()` is the Pokedex's moves page while it is open, else nil.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
