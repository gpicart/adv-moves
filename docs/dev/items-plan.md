# adv_moves: plan, held items

The held items the later games added and Gen 3 lacks, for the player and for
adv_challenge's bosses, and the marts that sell them.

Status: proposed (2026-12-24); nothing coded.

## What gpicart asked for (2026-12-24)

- The modern held items Gleaming Crystal's mods have (`gleaming_items`),
  on the Gen 3 games.
- Inside adv_moves, not a mod or a repository of their own.
- Strong items from the third badge on, for the bosses; how the player
  gets them is ours to propose.

## The items

`gleaming_items` has twelve; Gen 3 already has Choice Band and Shell Bell.
The other ten, with the same numbers, and one for the Fairy type:

| Item | In battle | Price |
| --- | --- | --- |
| Muscle Band | physical moves x1.1 | 4,000 |
| Wise Glasses | special moves x1.1 | 4,000 |
| Expert Belt | super effective moves x1.2 | 4,000 |
| Life Orb | damaging moves x1.3; the holder loses 1/10 of its max HP after a move that dealt damage | 4,000 |
| Choice Specs | special moves x1.5; locked into the first move it uses until it leaves the field | 4,000 |
| Choice Scarf | Speed x1.5; the same lock | 4,000 |
| Eviolite | Defense and Sp. Def x1.5 while the holder can still evolve | 2,000 |
| Assault Vest | Sp. Def x1.5; status moves can't be chosen | 4,000 |
| Focus Sash | at full HP, a hit that would knock it out leaves 1 HP; used up, back on the holder after the battle | 4,000 |
| Rocky Helmet | a contact move that hits the holder costs the attacker 1/6 of its max HP | 4,000 |
| Fairy Feather | Fairy moves, as the other type items; only with FAIRY on | 1,000 |

Physical or special is the move's category: `category(moveId)` with SPLIT
on, its type's with SPLIT off.

ITEM DATA also brings two kinds of old items to their modern numbers:

- a held Sitrus Berry heals 1/4 of max HP (Gen 3: 30 HP); used from the
  bag it still heals 30;
- the type items (Charcoal, Mystic Water, ...) give 20% (Gen 3: 10%, Sea
  Incense 5%).

## Options (MODS > Advance Moves)

| Row | Values | Default |
| --- | --- | --- |
| ITEM DATA | MODERN / ORIGINAL | MODERN |
| ITEM SHOPS | on / off | on |

The new items have no switch: with ITEM SHOPS off and no adv_challenge,
nothing in the game hands them out, and a save that holds one keeps it.

## Where the player gets them

With ITEM SHOPS on, from three badges, on any difficulty. Every general
mart (one that sells healing items or Poke Balls; not the TM, vitamin, stone
or decoration counters, nor the vending machines) adds, after its own rows:

1. the ten items;
2. Leftovers, Choice Band and Shell Bell, at 4,000;
3. the type items and the Fairy Feather, at 1,000.

A row the mart already sells is not repeated. In the Emerald and FireRed
lists read so far no mart sells Leftovers, Choice Band or a type item.

A shop's price is the item's own, and selling pays half of it. Choice Band
is 100 in the ROM, so the old items on the list get the prices above while
ITEM SHOPS is on; a Leftovers found in the world then sells for 2,000.

## What was checked (gen1recomp v0.4.20)

Run with a throwaway mod on Emerald, FireRed and Ruby:

- `mod.content.items:register(id, {name, index, price, pocket, description})`
  adds an item to the bag, the marts and what a Pokemon holds. The number
  must be fixed (`index`): left out, it is the first free one, which differs
  per game (377, 375, 349). `holdEffect` is refused on api 3.
- Saving and continuing keeps the items. Without the mod the save still
  loads: the item shows as its number and does nothing.
- The hook `held_item.trigger` (it gets the item's id) can answer
  "HELD_CHOICE_BAND" outside the "damage" trigger: the engine then locks the
  holder and its move limits, without Choice Band's Attack.
- Wrapping `HeldItems.rollFocusBand` leaves a full-HP target at 1 HP.
- An icon can be drawn by wrapping `iconImage` (`src/ui/game3/bag_chrome.lua`,
  FR/LG) and `drawItemIcon` (`src/ui/game3/rse/bag_chrome.lua`, Emerald).
  Ruby and Sapphire's bag draws no item icons.

Read in the code, to be proved in its pull request:

- The player's move menu knows only Choice Band's number
  (`battle/commands.lua` choiced): `Commands.selectionError` needs a wrap
  for the new locks and the Assault Vest; the AI's list is
  `Engine.moveLimitations`.
- Damage: a wrap of `Damage.calc`, which the AI's estimates call as well.
- Speed: turn order reads a local function, so the Scarf raises the holder's
  Speed only while `Engine.planTurnActions`, `Engine.planTurnFromActions`
  or `Engine.speedOf` runs, once when they nest.
- After a move: a wrap of `Engine.moveEndEffects` for Life Orb and Rocky
  Helmet (contact is bit 0 of the move's `flags`).
- Marts: `Marts.itemsFor(key)` answers the list, and only `openShop`
  (`scripting/adapters.lua`) asks it.
- Ruby and Sapphire's ITEMS pocket has 20 slots, Emerald's 30, FR/LG's 42.
  Thirty more items can be bought here, so the pocket grows to 60 in R/S/E
  and FR/LG, if drawing and saving a longer pocket hold up in the driver.

## The other mods and threads

- New moves (another plan of adv_moves): the items use their own files and
  touch only `main.lua`'s options and install list. A new move needs its
  contact flag for Rocky Helmet; its row says so.
- adv_challenge gives the bosses their items by a rule, and adds these only
  when the game has them (`itemExists(name)`), so it does not depend on
  adv_moves. Choice items and the Vest go only to a Pokemon with four
  attacks, Eviolite only to one that still evolves. It gets the final names
  when PR 2 is merged.

## PRs

1. **The items and their numbers.** The eleven records with fixed numbers,
   names and descriptions; Muscle Band, Wise Glasses, Expert Belt, Life
   Orb with its recoil, Specs' boost, Scarf's Speed, Eviolite, the Vest's
   Sp. Def, Fairy Feather; ITEM DATA. Driver: each number in a real battle.
2. **Locks and reactions.** The Choice lock and the Vest in the menu and in
   the AI, Struggle when nothing is left; Focus Sash and its return after the
   battle; Rocky Helmet. Doubles, Substitute, multi-hit moves, Trick and
   Knock Off. The names go to adv_challenge's thread.
3. **Marts.** ITEM SHOPS, the prices and the pocket's size.
4. **Icons.** A mock first, then the mod's own 24x24 drawings, in the bag,
   the marts and the PC. Until then the item shows no icon in FR/LG and
   the arrow in Emerald.

PR 2 needs 1; 3 and 4 need only 1. Each runs its drivers on the five ROMs
and writes its lines in the README and the CHANGELOG. They ship in 1.0.0.

Code rule: one job per function, 40 lines at most.
