# adv_items: plan, Ability Capsule, Ability Patch and hidden abilities

Two items that change a Pokemon's ability, and the 62 later abilities the
second one needs, for the five games.

Status: done, in six pull requests. No Release has it yet.

## What gpicart picked (2026-12-30)

- Both items, and every official hidden ability from the start: the Patch
  does not go on sale until the 62 abilities Gen 3 lacks work.
- The Capsule also gives the second ability the later games added, to the 75
  species that have it among those 62 or in Gen 3.

## What was checked

Emerald's own table against the later games', 386 species:

| | Species |
| --- | --- |
| Two different abilities in Gen 3: the Capsule works | 125 |
| A hidden ability that Gen 3 already has | 123 |
| A hidden ability that Gen 3 lacks (62 abilities) | 232 |
| No hidden ability (Gengar, Slaking, Latios...) | 31 |

## The items

| Item | Number | What it does | Price | On sale |
| --- | --- | --- | --- | --- |
| Ability Capsule | 745 | swaps the two ordinary abilities | 6,000 | 6 badges |
| Ability Patch | 746 | gives the hidden ability; used again, takes it back to the ordinary one | 14,000 | after the first League |

- On screen they are ABILITY CAP and ABILITYPATCH: FireRed's marts cut a
  name at 12 letters. The prices are those of the Crystal mods.
- The second clerk sells them, in BATTLE ITEMS. They are used from the bag
  on a Pokemon of the party, which asks first: "Change its ability to X?".
- Refused, and not spent: an Egg, a Pokemon with one ability (Capsule), one
  with its hidden ability out (Capsule), a species with none (Patch).
- The Patch waits for a League because some hidden abilities are far above
  the rest: Speed Boost on Blaziken, and Drought and Drizzle, whose weather
  never ends in Gen 3.
- Wild Pokemon and trainers do not come with hidden abilities. The bosses of
  Advance Difficulty could use them later: another plan.

### The Capsule and the later second abilities

75 more species have a second ability in the later games that is either in
Gen 3 or among the 62. The Capsule gives it too: 200 species in place of 125
(src/abilities/Second.lua). 23 more would need abilities that are in neither
and stay out, and so does Gengar, whose Cursed Body took Levitate's place.

As with a hidden one, the game's own field keeps the Gen 3 ability and a mark
(`mon.advSecond`) says the later one is out.

### What the trainer AI knows

Nothing until the ability shows itself. Once it has stopped a move, or turned
it to its holder's good, a trainer whose AI throws out useless moves does not
choose that kind again on that Pokemon (src/abilities/AiEyes.lua): Sap Sipper,
Storm Drain, Dry Skin, Overcoat, Leaf Guard, Magic Bounce, Contrary, Defiant
and Big Pecks. An AI that counts damage sees 0 in what the first three drink.

## Rules for the 62

- Each works as in the latest games, on Gen 3's own mechanics: burn and
  poison at 1/8 HP a turn, critical hits x2, physical and special by type (Advance
  Split's categories with that mod).
- Gen 3's own abilities do not change. Sturdy only stops one-hit KO moves,
  and Lightning Rod only draws moves in double battles: a hidden Lightning
  Rod, Plus or Minus (11 species) does nothing in a single battle.
- An ability that acts says so in one line, in the words of the games'
  own. One that only changes a number says nothing.
- Moves of Advance Movesets count: which are punches, powders, or have an
  added effect is one table by move number, for the games' 354 and ours.

### Damage and critical hits (17)

| Ability | Effect |
| --- | --- |
| Sheer Force | moves with an added effect: power x1.3 and no added effect |
| Technician | moves of 60 power or less x1.5 |
| Adaptability | same-type bonus x2, not x1.5 |
| Multiscale | half damage at full HP |
| Tinted Lens | not very effective hits x2 |
| Sniper | critical hits x1.5 more |
| Reckless | recoil and crash moves x1.2, not Struggle |
| Iron Fist | punches x1.2 |
| Sand Force | Rock, Ground and Steel x1.3 in a sandstorm, which does not hurt it |
| Rivalry | x1.25 on its own gender, x0.75 on the other |
| Analytic | x1.3 when it moves last |
| Toxic Boost | physical moves x1.5 while poisoned |
| Super Luck | one step more on critical hits |
| Skill Link | moves of two to five hits always hit five times |
| Scrappy | Normal and Fighting hit Ghost; Intimidate does nothing to it |
| Light Metal, Heavy Metal | half and double weight, for Low Kick |

### Speed, accuracy, weather and end of turn (16)

| Ability | Effect |
| --- | --- |
| Quick Feet | Speed x1.5 with a status; paralysis does not slow it |
| Sand Rush | Speed x2 in a sandstorm, which does not hurt it |
| Unburden | Speed x2 once its item is gone |
| Prankster | status moves go one priority up; foes of the Dark type ignore them |
| Tangled Feet | half as easy to hit while confused |
| Wonder Skin | status moves hit it 50% at most |
| Snow Cloak | harder to hit in hail, which does not hurt it |
| Solar Power | Sp. Atk x1.5 in sun, and loses 1/8 HP a turn |
| Ice Body | heals 1/16 a turn in hail, which does not hurt it |
| Dry Skin | Water heals 1/4, rain 1/8 a turn; sun takes 1/8, Fire x1.25 |
| Hydration | in rain, no status left at the end of the turn |
| Leaf Guard | in sun, no status can be given to it |
| Moody | each turn, one stat +2 and another -1, not accuracy or evasion |
| Harvest | a used Berry comes back, half the time; always in sun |
| Healer | 30% a turn to heal its partner's status |
| Overcoat | weather, powder moves and Effect Spore do nothing to it |

### Hits, contact and stat stages (15)

| Ability | Effect |
| --- | --- |
| Rattled | hit by Bug, Dark or Ghost, or by Intimidate: Speed +1 |
| Weak Armor | hit by a physical move: Defense -1, Speed +2 |
| Justified | hit by Dark: Attack +1 |
| Moxie | it makes a foe faint: Attack +1 |
| Poison Touch | its contact moves poison 30% of the time |
| Aftermath | it faints by contact: the attacker loses 1/4 HP; Damp stops it |
| Cursed Body | 30% to disable the move that hit it |
| Pickpocket | hit by contact with no item: takes the attacker's |
| Anger Point | hit by a critical: Attack to the maximum |
| Steadfast | flinches: Speed +1 |
| Sap Sipper | Grass does nothing to it: Attack +1 |
| Storm Drain | draws Water, which does nothing to it: Sp. Atk +1 |
| Defiant | a foe lowers a stat of it: Attack +2 |
| Contrary | its stat changes go the other way |
| Big Pecks | foes cannot lower its Defense |

Left as the games have them: Belly Drum and a stat Berry still raise a stat
of a Pokemon with Contrary, and a stat already at the top does not come down
with a move that raises it. Storm Drain does not draw a move that another
one calls (Metronome). A foe's Pickpocket takes the player's item only where
its Thief may.

### Coming in, leaving, and the ones that bend the rules (14)

| Ability | Effect |
| --- | --- |
| Regenerator | leaving heals 1/3 HP |
| Frisk | coming in, says what the foes hold |
| Anticipation | coming in, shudders at a super effective or one-hit KO move |
| Unnerve | foes do not eat Berries |
| Imposter | coming in, turns into the foe |
| Protean | becomes the type of its move, once each time it comes in; for Metronome and the like, the move they use |
| Unaware | ignores the foe's stat stages |
| Infiltrator | goes through Reflect, Light Screen, Safeguard, Mist and Substitute |
| Magic Guard | only attacks hurt it |
| Magic Bounce | sends status moves back |
| Telepathy | its partner's moves do not hurt it |
| Friend Guard | its partner takes 3/4 of the damage |
| Gluttony | eats at 1/2 HP the Berries of 1/4 |
| Honey Gather | nothing in battle: only Teddiursa has it, on its way to Ursaring's Unnerve |

## How it is kept

- The Pokemon keeps a mark of its own (`mon.advHidden = true`), and its
  Gen 3 ability stays where the game has it. Without the mod the save loads
  and the Pokemon has its ordinary ability; the mod back brings the hidden
  one back. A new number in the game's own field would stop the summary with
  an error: it has no name for it.
- The mark goes with the Pokemon when it evolves: it takes its new species'
  hidden ability. The Capsule's choice is kept too (`mon.abilityNum`, the
  game's own field).
- Trades by link and real save files know two abilities only: the hidden one
  is lost there.

## The code (gen1recomp v0.4.20)

In adv_items/src/abilities/, a file for each family, nothing over 40 lines a
function.

- `Hidden.lua`: the hidden ability of each species, a fact of the games.
  `Names.lua`: the 62 names and a line for the summary, about 28 letters.
- `Slot.lua`: the mark, and what a Pokemon's ability is. `Showing.lua`: the
  engine reads `mon.ability`, so the three summaries and what an ability does
  on the map (Magma Armor's eggs, Illuminate's wild Pokemon) run with the
  hidden one in that field, which is put back at once. In battle only the
  battler has it (`State.makeBattler`).
- `Items.lua` and `Picker.lua`: the two items and the party menu they open.
- `Adapter.ABILITY_BY_ID` gets the 62, from number 1001 on: the engine's own
  messages look a name up there.
- `Battle.lua` installs what they do in battle, a file for each family.
  `MoveTraits.lua` says which moves are punches, add an effect or recoil.
- Damage: `PowerRules.lua`, a wrap of `Damage.base`, which knows the power
  worked out, the critical hit and the weather; the trainer AI's estimates
  see it. Speed: `Engine.speedOf`. Hits: `Abilities.onDamage`, `absorb`.
  Entering and leaving: `Abilities.switchIn`, `switchOut`. End of turn:
  `Abilities.endTurn`. Stages: `effects/secondary.lua`, `effects/stats.lua`.
- To watch: after a battle `battle_bridge.lua` copies the ability back to
  the party. The hidden one must never land in the game's own field.
- Checked in the five games: the mark survives the battle's copy of the
  party, the boxes, the Day Care, saving and loading, and a save with it
  opens without the mod.
- Hyper Cutter's wider cut of the grass goes by the Pokemon's personality in
  the engine, not by its ability: the Capsule does not change it.
- Transform, Skill Swap, Role Play and Trace work with names: each is tested
  with a new ability on both sides.
- A Tale Across the Sea draws its own summary: it has to ask
  `exports.abilities.of(mon)` for the number.
- A mod that writes trainers' teams gives them one with
  `exports.abilities.give(row, species, name)`; `later(species)` says which
  ones a species can have (`src/abilities/TrainerRows.lua`).

## Pull requests

1. The base: the mark, names, summaries, evolution, and both items with
   their icons. The Capsule goes on sale; the Patch exists and is not sold.
2. Damage and critical hits (17).
3. Speed, accuracy, weather and end of turn (16).
4. Hits, contact and stat stages (15).
5. Coming in, leaving, and the ones that bend the rules (14).
6. The Patch goes on sale, and the Capsule works on the 75 species more. The
   trainer AI does not choose moves the ability stops, once it has seen it.
   README, changelog, the whole table tested.

2 to 5 need only 1 and can be coded at the same time. No Release goes out
between 2 and 6 with the Patch on sale.

## Tests

- Unit: each ability at its edges, on a fake battle.
- A driver for each of 2 to 5, in Emerald and FireRed, that fights with each
  ability and reads the HP, stages and text; 1 and 6 in the five games.
- With and without Advance Split, Fairy and Movesets, and in A Tale Across
  the Sea.
- `ability_mix.lua`: the abilities with each other and with Skill Swap,
  Trace and Transform.  `ability_fuzz.lua`: whole battles at random, single
  and double, for errors and hangs; run it with other seeds after a change.
- The difficulty mod's battle simulator before and after: with nobody using
  a hidden ability, the results must be the same.
