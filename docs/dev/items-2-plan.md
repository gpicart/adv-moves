# adv_items: plan, the second batch of held items

Twelve more held items of the later games, the eighteen Berries that weaken
a super effective hit, and a clerk who also sells what the bosses hold. The
first batch is [items-plan.md](items-plan.md).

Status: agreed (2026-12-27); PRs 1 to 5 below are coded, 6 is next.

## What gpicart asked for (2026-12-27)

- An analysis of the battle items still missing. From it: the twelve that
  change battles most, and the eighteen Berries.
- Proposed with it: the Gen 3 items the bosses hold and the second clerk
  does not sell.
- The clerk's list grows with the badges, so that 74 things do not come at
  once. The bosses do not follow that scale.

## The twelve

| Item | In battle | Used up |
| --- | --- | --- |
| Air Balloon | the holder floats: Ground moves, Spikes, Toxic Spikes and Arena Trap do not reach it; said as it comes in; the first attack that damages it pops it | yes |
| Weakness Policy | a super effective hit it survives gives +2 Attack and +2 Sp. Atk | yes |
| Flame Orb | burns the holder at the end of the turn | no |
| Toxic Orb | badly poisons the holder at the end of the turn | no |
| Heat Rock | the holder's Sunny Day lasts 8 turns, not 5 | no |
| Damp Rock | the same, Rain Dance | no |
| Smooth Rock | the same, Sandstorm | no |
| Icy Rock | the same, Hail | no |
| Light Clay | the holder's Reflect and Light Screen last 8 turns, not 5 | no |
| Power Herb | a move that charges for a turn strikes at once | yes |
| Big Root | draining moves, Leech Seed and Ingrain heal the holder 30% more | no |
| Wide Lens | accuracy x1.1 | no |

- The orbs respect what stops a burn or a poison: the holder's type, its
  ability, a status it already has.
- A burn costs 1/8 of max HP a turn in Gen 3, twice today's. It stays, so
  Flame Orb is dearer to hold than in the later games.
- FireRed's marts cut a name at 12 letters: Weakness Policy is WEAK POLICY
  on screen. The rest fit.

## The eighteen Berries

Each halves one super effective hit of its type, then is used up. Chilan
halves any Normal hit.

| Type | Berry | Type | Berry | Type | Berry |
| --- | --- | --- | --- | --- | --- |
| Fire | Occa | Poison | Kebia | Rock | Charti |
| Water | Passho | Ground | Shuca | Ghost | Kasib |
| Electric | Wacan | Flying | Coba | Dragon | Haban |
| Grass | Rindo | Psychic | Payapa | Dark | Colbur |
| Ice | Yache | Bug | Tanga | Steel | Babiri |
| Fighting | Chople | Normal | Chilan | Fairy | Roseli |

- One hit only: a move of several hits meets the Berry on its first.
- Fixed damage and a hit on a Substitute do not use it.
- Roseli is sold only with FAIRY on, as the Fairy Feather.
- They are things to hold, not to plant or to use from the bag.

## Rules for all thirty

- What is used up is back on the holder after the battle, as Focus Sash.
- The trainer AI knows an Air Balloon, which is announced. It does not
  count the player's Berry or Weakness Policy before they act.
- Fixed numbers, 711 to 740, in the order of the two tables (the Berries by
  column: Fire to Fighting, Poison to Normal, Rock to Fairy). 751 to 799 are
  Advance Movesets' TMs.
- No option of their own, as the first batch: with ITEM SHOPS off and no
  Advance Challenge nothing hands them out.

## The shop

The second clerk already sells 38 things. With these and the row below it is
74, too many for one list. The clerk asks first what the player wants:
BATTLE ITEMS, TYPE ITEMS, BERRIES or POKé BALLS, and opens that list.

| What | Price |
| --- | --- |
| The twelve | 4,000 |
| The eighteen Berries | 1,000 |
| Scope Lens | 4,000 |
| White Herb | 1,000 |
| Lum, Salac, Liechi and Petaya Berry | 200 |

The last two rows are the Gen 3 items Advance Challenge gives the bosses. The
game does not give these back after a battle, and a grown Berry sells for
half its price, so the four stay cheap.

The clerk still comes with three badges, and has more to sell with each one
up to the seventh. As on Crystal, the strongest wait for the sixth:

| Badges | New on the lists | In all |
| --- | --- | --- |
| 3 | Muscle Band, Wise Glasses, Leftovers, Shell Bell, Eviolite, Big Root, Wide Lens, White Herb, Lum Berry; the type items; the balls | 34 |
| 4 | Scope Lens, the four rocks, Light Clay, Power Herb | 41 |
| 5 | the eighteen Berries | 59 |
| 6 | Choice Band, Specs and Scarf, Life Orb, Focus Sash, Expert Belt, Assault Vest, Rocky Helmet | 67 |
| 7 | Air Balloon, Weakness Policy, Flame Orb, Toxic Orb, Salac, Liechi and Petaya Berry | 74 |

Those of the sixth badge are sold from the third today. Who has one keeps it.

gpicart agreed to the question from a picture, and asked for the new clerk in
another colour: dark hair and a purple apron, in every region
(`ClerkLook.lua`).

## The bosses

Advance Challenge gives items by a rule (`BossItems.lua`), from the third
badge on, only those the game has. The shop's badges are not the bosses': one
may hold what the clerk does not sell yet. Added to it, after the items exist:

- Air Balloon: a Pokemon that takes x4 from Ground, as Magnemite, without
  Levitate.
- Weakness Policy: bulky, with two attacks or more, hit by a common type.
- Flame Orb: Guts and physical attacks. Toxic Orb: Marvel Scale.
- The rocks and Light Clay: who has the move. Power Herb: Solar Beam without
  Sunny Day in its team, Sky Attack. Big Root: two draining moves, or Leech
  Seed and one.
- Wide Lens: two attacks or more under 90 accuracy.
- A Berry: the type that hits it x4. One of each a team.

## What the code says (gen1recomp v0.4.20)

Read, to be proved in each pull request:

- `battle.charge_required` is a hook: answering false makes a charging move
  strike at once. `battle.accuracy` is one too, with the final accuracy. Both
  are given copies of the battlers, without what they hold now: who is acting
  is taken from `Engine.resolveMove` (seen in PR 1).
- Weather and screens take their length from `Capabilities`
  (`weatherDefaultTurns`, `screenDefaultTurns`); Rain Dance and the others
  call `adapter:setWeather(kind, turns)`.
- Ground's miss is asked as the LEVITATE ability in `effects/hit.lua`,
  `engine.lua` (one-hit knock-outs and Spikes), `switch_seq.lua`,
  `abilities.lua` (Arena Trap) and the AI's files. A hit also misses when
  `Damage.calc` answers effectiveness 0, which the AI's estimates read too.
  Its type checks (`Types.aiTypeCalcUnits`) take types, not the holder.
- `Damage.calc` serves both the hit and the AI. The Berries halve only while
  `Hit.run` is running, which keeps them from the AI.
- `HeldItems.consume` also takes the item from the party. Focus Sash's way
  (`HeldReactions.lua`, `spent`) keeps it there: it becomes a module of its
  own that the new ones share.
- Draining heals half of the damage inside `effects/hit.lua`; Leech Seed is a
  handler of `residual_handlers.lua`.
- The official icons of the thirty are there to trace, as the first ones.

## Pull requests

1. **Quiet items.** The rocks, Light Clay, Big Root, Wide Lens, Power Herb;
   the shared "used up, back after the battle".
2. **Items that answer.** Air Balloon, Weakness Policy, the orbs; doubles,
   Substitute, moves of several hits, Trick, Knock Off, Baton Pass.
3. **The Berries.**
4. **Icons.** The thirty, 24x24, traced from the official ones.
5. **The shop.** The clerk's question, the lists, the badges, the prices.
6. **The bosses**, in Advance Challenge, with the AI simulator before and
   after.

2 and 3 need 1. 4 needs only the thirty numbers, which 1 registers. 5 needs
1 to 3, so nothing on sale does nothing; 6 needs 5, so no boss holds what
is never sold. Each runs its drivers on the five games and writes its
lines in the README and the CHANGELOG.

Code rule: one job per function, 40 lines at most.

## Left for later

Heavy-Duty Boots, Throat Spray, Covert Cloak, Clear Amulet, Loaded Dice, Red
Card and Eject Button. Not planned: Plates and Gems, too close to the type
items, and the items of terrains or of Pokemon that are not in Gen 3.
