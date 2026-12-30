# adv_items: plan, four balls of the later games

Quick Ball, Dusk Ball, Heal Ball and Dream Ball, sold by the second clerk
([items-2-plan.md](items-2-plan.md)), in the five games.

Status: gpicart picked the four from a picture (2026-12-30). Coded.

## The four

| Ball | Number | What it does | Price | Badges |
| --- | --- | --- | --- | --- |
| Quick Ball | 741 | x5 on the first turn of the battle, x1 after it | 1,000 | 5 |
| Dusk Ball | 742 | x3 outdoors at night or in a cave, x1 elsewhere | 1,000 | 3 |
| Heal Ball | 743 | x1; the Pokemon caught has its HP, PP and status restored | 300 | 3 |
| Dream Ball | 744 | x4 on a sleeping Pokemon, x1 on the rest | 1,000 | 6 |

- The effects are those of the latest games, and so are the prices. A Dream
  Ball was never sold: its price is ours.
- An Ultra Ball is x2. Quick and Dream wait for later badges because they
  beat it by far, and Gen 3 already doubles the odds of a sleeping Pokemon.
- Left out: the Cherish Ball, which does nothing of its own, and the Beast
  Ball, for Pokemon this generation does not have.
- No option of their own, as the rest of the items: with ITEM SHOPS off
  nobody sells them. The games' own balls stay as they are.

## Rules

- **First turn.** Until the player has used a turn. Running and failing, a
  move, an item or a switch uses it.
- **Night.** Advance Day's own, with that mod. Without it, 20:00 to 4:00 (the
  same hours) by the clock of Ruby, Sapphire and Emerald. FireRed and
  LeafGreen have no clock: there the Dusk Ball works in caves only.
- **Cave.** The game's own mark for a map under the ground, Kanto's and
  Johto's in A Tale Across the Sea too. A lit building at night does not
  count, as in the later games: neither under the ground nor outdoors.
- **Heal Ball.** It heals wherever the Pokemon goes, party or box.
- CATCH CHANCE and critical captures of Advance Battle count them by
  themselves: they ask the engine for the odds.
- A Pokemon remembers its ball by number. Without the mod it shows a Poke
  Ball, and the mod back brings its own back.

## How they look

- In the bag, the later games' own icons, pixel by pixel, as the held items.
- Thrown, and in the summary, a 16x16 picture of three frames (shut, half
  open, open) drawn in the style of the game's twelve. Each opens with the
  light of one of the game's balls.
- The list SELECT opens in Advance Battle shows them with no change: since
  its PR 95 it asks the engine for each picture.

## The code (gen1recomp v0.4.20)

- `Balls.lua`: the four rows, in the registries `items` (pocket `POKE_BALLS`)
  and `balls`, whose multiplier is in tenths.
- `BallRules.lua`: the multipliers, a wrap of `Catching.ballMultiplier`, and
  the healing, a wrap of `Catching.storeCaught`. Pure rules, with the turn,
  the hour and the map handed in.
- `BallPictures.lua` and `BallArt.lua`: the frames, wraps of
  `BattleUi.ballQuad` and `BallOpen.ballIdForItem`. A Tale Across the Sea
  wraps both for Kurt's balls, with picture numbers from 12 on: ours start
  at 100.
- `ShopStock.lua`: the four in the POKé BALLS list and in the badges' table.
- To watch: `state.turn` is 0 on the first menu and goes up before the ball
  is thrown, so the menu's CATCH CHANCE and the throw read it differently.
  Both have to say the same.
- Numbers 741 to 744 are free: the items end at 740 and Advance Movesets' TMs
  start at 751.

## Pull requests

1. The four with their rules, the shop, the bag's icons and the thrown
   pictures. README and changelog.

One is enough: they share all the code, and a ball without its picture would
look like a Poke Ball.

## Tests

- Unit: each multiplier at its edges (turns 1 and 2, 19:59 and 20:00, 3:59
  and 4:00, a cave by day, no clock), the healing, the shop's lists by badge.
- A driver in the five games: buys, throws and catches with each, checks
  that the menu's chance is the throw's, saves and continues, and leaves a
  picture of every frame, the bag, the summary and the SELECT list.
- With A Tale Across the Sea: a cave of each region, and Kurt's seven beside
  these four, each with its own picture.
