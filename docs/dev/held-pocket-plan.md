# adv_items: plan, a HELD ITEMS pocket in the bag

A pocket of its own for the items a Pokemon holds, second in the bag, as
Gleaming Crystal has it.

Status: approved (2026-12-27). Pull requests 1 and 2 coded:
`src/HeldPocket.lua`, `src/HeldPocketRuby.lua`, driver
`tests/drivers/held_pocket.lua`.

## What gpicart asked for (2026-12-27)

- The held items apart from the rest, now that they grow: with the second
  batch ([items-2-plan.md](items-2-plan.md)) ITEMS would hold 86 of them
  among the Potions and Repels.
- The eighteen new Berries go there too, as they only work held. The games'
  own Berries stay in BERRIES.

## What goes in it

- Every item of the ITEMS pocket whose use is to be held: 45 of the games'
  own, from BrightPowder to the Stick.
- Every row of `Items.ROWS`, so a new one needs nothing else.
- Not Berry Juice, which is used from the bag, nor Dragon Scale and Up-Grade,
  which only serve to evolve: they stay with the stones.
- King's Rock, Metal Coat, DeepSeaTooth and DeepSeaScale do work held, so
  they are in it. With Advance Evos they also evolve a Pokemon from the bag:
  USE stays in the pocket's menu.

## How it behaves

- It is the second pocket, after ITEMS, named HELD ITEMS.
- GIVE from the party opens the bag on it. The other pockets are still one
  press away.
- Tossing, selling and moving with SELECT work as in ITEMS. An item is moved
  among those of its own pocket.
- Storing in the PC opens ITEMS and the games do not let the player leave it,
  so there it shows both kinds together. Ruby and Sapphire's PC can go to the
  other pockets, and there they stay apart.
- An empty pocket is shown, as the games do with theirs.
- The catching lessons and the Teachy TV press the buttons by themselves:
  they run with the games' own pockets.
- The Battle Pyramid's bag does not change.
- An option, HELD POCKET (ON / OFF), ON by default, from the next start.

## The save

Only what the bag shows is split. The items stay in ITEMS in the data, so
the save has the same shape with the pocket, without it and without the mod.
A real pocket would not do: the engine reads a fixed list of pockets
(`POCKET_KEYS`, `core/game3/bag.lua`) and would leave that one out.

## What the code says (gen1recomp v0.4.20)

Seen with the prototype:

- `ItemsData.applyProfile` refills the pockets' order; adding one to
  `BAG_POCKET_ORDER` after it is enough for Emerald's bag, FireRed's and the
  POKéPAD's to show it, name and arrows included.
- Every bag asks `BagMenu.list(pocket)` for its rows.
- GIVE from the party is `BagMenu.show` with `location = "party"`.

Read, to be proved in the pull requests:

- Some actions go by the row's position in the stored pocket, not by the
  item: moving with SELECT in all the bags, and tossing and storing in Ruby
  and Sapphire's. The position shown has to become the stored one.
- Ruby and Sapphire's bag has five pockets written in: left and right count
  to five, there are five dots, and the pocket's sign is a picture chosen by
  number. With the prototype the new pocket wore the POKé BALLS sign.
- The Teachy TV keeps the cursor of each pocket by number.

## Pull requests

1. **The pocket**, here: Emerald, FireRed and LeafGreen; the option; GIVE;
   moving, tossing, selling, storing; the lessons.
2. **Ruby and Sapphire**, here: six pockets, and a sign in the style of the
   other five. A picture goes to gpicart before it is coded.
3. **Advance Across the Sea**, in its repository: the pocket's own colour on
   the title bar (teal), and its bag's drivers with six pockets.

2 and 3 need 1 and do not touch each other. 1 does not wait for the second
batch of items. Each runs its drivers on its games and writes its lines in
the README and the CHANGELOG. The first also saves with the pocket, loads
without the mod and loads with it again, counting the items each time.

Code rule: one job per function, 40 lines at most.

## Left for later

Showing in the pocket what the party already holds, to take it or swap it
from there.
