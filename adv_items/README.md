# Advance Items

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Held items and four balls of the later games, a clerk who sells them, a bag without a limit and a pocket in it for what Pokemon hold. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Moves](https://github.com/gpicart/adv-moves). Its options are in the game's OPTION screen, under ADVANCE MOVES, and in MODS, Advance Items. Everything is on by default.

| Option | What it does | Takes effect |
| --- | --- | --- |
| ITEM DATA | MODERN or ORIGINAL numbers for Sitrus Berry and the type items | At once |
| ITEM SHOPS | A second clerk in every town mart | Next start |
| BAG SPACE | UNLIMITED or ORIGINAL number of places in the bag's pockets | Next start |
| HELD POCKET | A HELD ITEMS pocket in the bag | Next start |

## What it changes

- Eleven held items the later games added: Muscle Band and Wise Glasses (physical or special moves x1.1), Expert Belt (super effective moves x1.2), Life Orb (moves x1.3 for a tenth of the holder's HP each), Choice Specs (special moves x1.5), Choice Scarf (Speed x1.5), Eviolite (Defense and Sp. Def x1.5 while the holder can evolve), Assault Vest (Sp. Def x1.5), Focus Sash (at full HP it survives one hit; it is back after the battle), Rocky Helmet (a contact move costs the attacker 1/6 of its HP) and Fairy Feather (Fairy moves x1.2). Choice Specs and Choice Scarf lock their holder into its first move, and Assault Vest forbids status moves, in the player's menu and for the trainer AI. Each has its own picture in the bag, the marts and the PC (Ruby and Sapphire's bag shows none). The second clerk sells them. Without the mod a save that holds one still loads; the item shows as a number and does nothing.
- Twelve more: Heat Rock, Damp Rock, Smooth Rock and Icy Rock (the holder's Sunny Day, Rain Dance, Sandstorm or Hail lasts 8 turns), Light Clay (its Reflect and Light Screen last 8 turns), Big Root (30% more HP from draining moves, Leech Seed and Ingrain), Wide Lens (accuracy x1.1) and Power Herb (a move that charges strikes at once, once a battle; it is back after it). Air Balloon: Ground moves, Spikes, Toxic Spikes and Arena Trap do not reach the holder until an attack pops it. Weakness Policy (WEAK POLICY in the games): +2 Attack and Sp. Atk on the first super effective hit the holder survives. Both are back after the battle. Flame Orb and Toxic Orb burn and badly poison the holder at the end of its first turn.
- The eighteen Berries that weaken a type, from Occa (Fire) to Roseli (Fairy): each halves one super effective hit of its type, Chilan any Normal one, once a battle; the trainer AI does not see the player's coming. They are things to hold, so they go with the items and not in the Berry pocket.
- A held Sitrus Berry heals a quarter of the holder's HP instead of 30, and the items that raise one type's moves (Charcoal, Mystic Water, Sea Incense, ...) give 20% instead of 10% or 5%. The ITEM DATA option (MODERN / ORIGINAL) turns it off.
- Four balls of the later games, with their pictures in the bag, thrown and in the summary. The second clerk sells them.

  | Ball | What it does | Price |
  | --- | --- | --- |
  | Quick Ball | x5 on the first turn of the battle, x1 after it | 1,000 |
  | Dusk Ball | x3 outdoors at night and in caves, x1 elsewhere | 1,000 |
  | Heal Ball | x1; the Pokemon caught gets its HP, PP and status back, in the party or in the box | 300 |
  | Dream Ball | x4 on a sleeping Pokemon, x1 on the rest | 1,000 |

  A Poke Ball is x1 and an Ultra Ball x2. The night is Advance Day's with that mod; without it, from 20:00 to 4:00 by the clock of Ruby, Sapphire and Emerald, and FireRed and LeafGreen, which have no clock, only count caves. Without this mod a save that holds one still loads, and what was caught in one shows a Poke Ball.
- Ability Capsule (ABILITY CAP in the games): used from the bag on a Pokemon of the party that can have two abilities, it changes it to the other one. It says which one and asks first, the party menu marks who it does nothing to, and it is spent only if the ability changes. Besides the 125 species with two abilities in Gen 3, it works on the 75 whose second one is of the later games, such as Technician for Meowth.
- Ability Patch (ABILITYPATCH): the same way, it gives a Pokemon its hidden ability of the later games, 355 species in all, and used again takes it back to the one it had. The second clerk sells it once you have won a League.
- The 62 abilities of the later games those two need, in battle as there but with Gen 3's own rules (each one in [the plan](../docs/dev/abilities-plan.md)). Gen 3's own abilities do not change: Sturdy only stops one-hit KO moves. Wild Pokemon and trainers do not come with them. Once a trainer has seen one stop a move, as Sap Sipper a Grass one, it does not try it again on that Pokemon. The save keeps the Gen 3 ability beside the mark of the new one, so without the mod the Pokemon has that one. In a link battle or a trade the later ability does not go with it.
- With three badges, a second clerk stands above the first one in every town mart, with dark hair and a purple apron. They ask what you want and open that list: BATTLE ITEMS, TYPE ITEMS, BERRIES or POKé BALLS. The lists grow with the badges (with [A Tale Across the Sea](https://github.com/gpicart/adv-across-the-sea), those of the region where you have the most):

  | Badges | New on the lists |
  | --- | --- |
  | 3 | Muscle Band, Wise Glasses, Leftovers, Shell Bell, Eviolite, Big Root, Wide Lens, White Herb, Lum Berry; the items that raise one type's moves; Net, Dive, Nest, Repeat, Timer, Luxury, Premier, Dusk and Heal Ball |
  | 4 | Scope Lens, the four rocks, Light Clay, Power Herb |
  | 5 | The eighteen Berries that weaken a type, Quick Ball |
  | 6 | Choice Band, Choice Specs, Choice Scarf, Life Orb, Focus Sash, Expert Belt, Assault Vest, Rocky Helmet, Ability Capsule, Dream Ball |
  | 7 | Air Balloon, Weakness Policy, Flame Orb, Toxic Orb, Salac, Liechi and Petaya Berry |
  | First League | Ability Patch |

  Battle items cost 4,000 (Eviolite 2,000, White Herb 1,000, Ability Capsule 6,000, Ability Patch 14,000), type items and the eighteen Berries 1,000, the other four Berries 200, the games' own balls the game's price, and the new ones what their table says. The clerk who was there sells what they always did. The ITEM SHOPS option turns it off, prices included.
- The bag's pockets hold any number of different items. How many of one item fit in a place, the PC's storage and the Battle Pyramid's bag stay as in the game. The BAG SPACE option (UNLIMITED / ORIGINAL) turns it off; a bag that is already over the limit keeps what it holds.
- The bag has a HELD ITEMS pocket, after ITEMS, with every item that only works while a Pokemon holds it, the games' own and the new ones. GIVE from the party opens the bag on it. Berry Juice, Dragon Scale and Up-Grade stay in ITEMS, and the Berries in theirs. In the PC, DEPOSIT ITEM still shows both kinds together, except in Ruby and Sapphire, whose PC goes from one pocket to another. The save does not change: with the HELD POCKET option off, or without the mod, the items are back in ITEMS.

## With the other parts

- **Advance Fairy**: without it nobody sells the Fairy Feather nor the Roseli Berry, as no move is Fairy.
- **[Advance Day](https://github.com/gpicart/adv-day)**: with it, the Dusk Ball goes by its hours, in the five games.
- **Advance Split**: with it, Muscle Band, Wise Glasses, Choice Specs and Assault Vest go by each move's own category; without it, by the move's type.

## For other mods

`mod.find("adv_items").exports.Items` lists the items: `ROWS` in order, `BY_NUMBER` from an item's number to its id. `exports.Balls` does the same for the balls. `exports.Shops` is the second clerk, and `exports.ShopStock` what they sell: `items(list, badges, fairy, champion)`. `exports.abilities.of(mon)` is the number of the ability a Pokemon has out, for a mod that shows it in a screen of its own.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
