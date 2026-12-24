# adv_moves: plan, held items

The held items the later games added and Gen 3 lacks, for the player and for
adv_challenge's bosses, and the marts that sell them.

Status: agreed (2026-12-24); PR 1 below is the first one coded.

## What gpicart asked for (2026-12-24)

- The modern held items Gleaming Crystal's mods have (`gleaming_items`),
  on the Gen 3 games.
- Inside adv_moves, not a mod or a repository of their own.
- Strong items from the third badge on, for the bosses; how the player
  gets them is ours to propose.
- Bags without a limit of places, and a second clerk to sell these.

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
| BAG SPACE | UNLIMITED / ORIGINAL | UNLIMITED |

The new items have no switch: with ITEM SHOPS off and no adv_challenge,
nothing in the game hands them out, and a save that holds one keeps it.

## Where the player gets them

With ITEM SHOPS on, from three badges, on any difficulty, every town mart
has a second clerk, who sells things to hold and the rarer Poke Balls:

1. the ten items;
2. Leftovers, Choice Band and Shell Bell, at 4,000;
3. the type items and the Fairy Feather, at 1,000;
4. Net, Dive, Nest, Repeat, Timer, Luxury and Premier Balls, at the game's
   own prices (gpicart, 2026-12-24).

The clerk who was there keeps their own list. In the five games a town mart
has one clerk (11 marts in Hoenn, 12 in Kanto and the islands); only the
department stores, Fortree's decoration shop and Slateport's market have
more. Those, the League and Two Island's stall stay as they are.

The new clerk stands behind the counter, one tile above the other, and is
spoken to across the register. The tile in front of the lower counter was
tried first: in Emerald and FR/LG it reads the Mystery Gift questionnaire.

A customer stands still where the player would in two marts (Verdanturf, and
Vermilion in FR/LG): there, that customer moves one tile to the right.

A shop's price is the item's own, and selling pays half of it. Choice Band
is 100 in the ROM, so the old items on the list get the prices above while
ITEM SHOPS is on; a Leftovers found in the world then sells for 2,000.

## The bag

With BAG SPACE on UNLIMITED every pocket holds any number of different
items. How many of one item a place holds stays as in each game. With
ORIGINAL, or without the mod, a pocket over its size keeps what it has and
takes no new item until there is room. The PC's item storage and the
Battle Pyramid's own bag do not change.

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

Run with a throwaway driver on the five games:

- A second clerk added with the engine's runtime objects, in every town
  mart: speaking to them across the register opens a shop. Viridian's
  answered with Oak's parcel instead, as that clerk's own script does at
  the start of the game; the new clerk has a script of their own.
- With `ItemsData.CAPACITY` raised, 139 different items fit in the ITEMS
  pocket, the bag scrolls to the last, and they are all there after saving
  and continuing without the change.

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
- Marts: `ShopMenu.show({items, session, onClose})` opens a shop with any
  list. The clerk needs a script of their own, and is not saved: they are
  added again when a game loads and when the third badge is won.
- `ItemsData.applyProfile` fills the pockets' sizes again when the game
  changes, so BAG SPACE is set after it.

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
3. **Marts and bag.** ITEM SHOPS with the second clerk and the prices;
   BAG SPACE.
4. **Icons.** A mock first, then the mod's own 24x24 drawings, in the bag,
   the marts and the PC. Until then the item shows no icon in FR/LG and
   the arrow in Emerald.

PR 2 needs 1; 3 and 4 need only 1. Each runs its drivers on the five ROMs
and writes its lines in the README and the CHANGELOG. They ship in 1.0.0.

Code rule: one job per function, 40 lines at most.
