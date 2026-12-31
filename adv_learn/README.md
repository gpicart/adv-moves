# Advance Learning

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Moves are easier to teach and to look up, and EVs, IVs and natures can be changed. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Moves](https://github.com/gpicart/adv-moves). Its options are in the game's OPTION screen, under ADVANCE MOVES, and in MODS, Advance Learning. Everything is on by default.

| Option | What it does | Takes effect |
| --- | --- | --- |
| REUSABLE TMS | TMs are not used up, and the shops sell one of each | At once |
| REUSABLE TUTORS | Tutors that teach once teach again | At once |
| RELEARN | A free move relearner in the party menu | At once |
| DEX MOVES | The moves page in the Pokedex | At once |
| TRAINERS | The people who change EVs, IVs and natures: NORMAL prices, CHEAP (100 a visit) or OFF | Prices at once; OFF on entering the Pokemon Center |

## What it changes

- TMs are not used up (REUSABLE TMS), and tutors that teach once, Emerald's and FireRed/LeafGreen's (all of them with [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea)), teach again (REUSABLE TUTORS), also in a save where they already did. Both work at once and can be turned off. B among the moves to forget goes back to choosing a Pokemon.
- While TMs are reusable, one of each is all that can be bought: a shop sells it without asking how many, and with one in the bag or in the PC the clerk says you already have it. The same with the TMs the Game Corners give for coins.
- RELEARN in the party menu: opens the game's own move relearner on that Pokemon, free, outside battle. B goes straight back to the party. The RELEARN option hides it.
- A moves page in the Pokedex, for caught species: every move it learns by level, with category, type, power and accuracy. In FireRed and LeafGreen it is a third page (A on page 2, whose bottom line says MOVES); in Emerald, Ruby and Sapphire, a MOVES tab after SIZE (START opens it too). The DEX MOVES option hides it.
- With three badges, a family waits in the Pokemon Center of Mauville City (Ruby, Sapphire, Emerald) or Celadon City (FireRed, LeafGreen). The first time you come in the old man says who they are; from then on they stand by the right wall. Each has a screen that shows the stats as they will be, and you pay only when you confirm a change; B goes back to choosing a Pokemon (TRAINERS).
  - **Mr. EV** (red) moves effort values, 500 a visit: one by one, or faster while the button is held, up to 252 a stat and 510 in all. SELECT empties a stat, or fills it with what is left.
  - **Mr. IV** (blue) sets individual values from 0 to 31, 1,000 for each stat changed, and shows the Hidden Power they give. SELECT is 31.
  - **Mrs. Nature** (green) gives another nature, 500 a visit. Gender, ability, shininess, Unown's letter and what Wurmple becomes stay as they were; Spinda's spots change, and she says so first.
  - With [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea) they are in its three regions, each from three badges of its own; you meet them in the first one.
  - After you win a League, in the first Pokemon Center you walk into, they give you three key items that do the same anywhere: **EV TRAINER**, **IV TRAINER** and **NATURE TEA**. USE in the bag, or SELECT with the item registered; the prices are theirs and nothing is used up. They do not work inside a challenge of the Battle Frontier or Trainer Tower.
  - Eggs are refused. The changes are in the game's own values: they stay without the mod.

## With the other parts

The Pokedex page and RELEARN show the lists the game has: its own, or Advance Movesets' when they are on. The page's mark follows Advance Split when it is there, and the move's type when it is not.

## For other mods

`mod.find("adv_learn").exports.movesPage()` is the Pokedex's moves page while it is open, else nil. `exports.ownsTm(item)` says whether an item is a TM the player already has, while TMs are reusable. `exports.training` has the family's tables (`Family`: places, prices, words) and `forget()`, to meet them again.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
