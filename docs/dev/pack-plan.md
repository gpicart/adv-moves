# Advance Moves as a pack of five mods: plan

Today adv_moves is one mod. This plan splits it into five that install,
switch on and off and work alone, and leaves **Advance Moves** as the pack
that brings the five at once. With the five installed, nothing the player
sees changes. It follows Advance Dex's plan (gpicart/adv-dex,
`docs/dev/split-plan.md`), so that both packs work the same way.

It is done before 1.0.0, while there are no saves of other people to look
after.

Status: done. What was left for PR 5 went with PR 4; the real download waits for
the first public Release.

## The mods

All in this repository, one version, one Release with a zip each.

| Mod (id) | What it has | Options |
| --- | --- | --- |
| Advance Split (`adv_split`) | Physical or special by move, and the mark in the battle's move box | SPLIT, CATEGORY MARK |
| Advance Fairy (`adv_fairy`) | The Fairy type, its chart, species and icon | FAIRY |
| Advance Movesets (`adv_movesets`) | Modern move numbers, the level-up, TM, tutor and egg lists, the 75 new moves, their TMs, marts and tutors | MOVE DATA, MOVESETS, NEW MOVES |
| Advance Items (`adv_items`) | The held items, the second clerk, the bag without a limit | ITEM DATA, ITEM SHOPS, BAG SPACE, HELD POCKET |
| Advance Learning (`adv_learn`) | TMs and tutors that teach again, RELEARN, the moves page in the Pokedex | REUSABLE TMS, REUSABLE TUTORS, RELEARN, DEX MOVES |
| **Advance Moves** (`adv_moves`) | The pack: no code, it asks for the five | none |

Why Advance Movesets is not cut further, though it is most of the code: 369
of the 386 level-up lists have a new move. Lists and new moves apart would
need two versions of each list.

## Each one alone

No member needs another. They find each other with `mod.find`, and list each
other as optional dependencies, which also sets the load order: Fairy,
Movesets, Items, Split, Learning.

| Mod | Without | What happens |
| --- | --- | --- |
| Movesets | Fairy | Moonblast, Play Rough and the other Fairy moves are Normal, as with FAIRY off today |
| Movesets | Split | A new move is physical or special by its type, as with SPLIT off today |
| Movesets | Learning | The new TMs are used up. Their tutors still teach as often as asked |
| Items | Fairy | The Fairy Feather is not on sale |
| Items | Movesets | Nothing changes |
| Items | Split | Muscle Band, Wise Glasses, Choice Specs and Assault Vest go by the move's type |
| Split | Movesets | Only the games' own moves have a category |
| Learning | Movesets | The Pokedex page and RELEARN show the game's own lists |
| Learning | Split | The page's mark goes by type |

Two things need care because of the order:

- The split's battle wrappers go on last, as now: they say which move the
  others are being asked about.
- A TM's description names the category, and Split loads after Movesets. The
  text has to be worked out when it is shown, not when the TM is registered.

## Options

Each mod has its own rows in MODS > MOD OPTIONS, where today's are. Since
2026-12-26 they are also in one ADVANCE MOVES page of the game's OPTIONS
(shared/OptionsPage.lua), which reads and writes the same values.

## What they share

The engine wrapper (`Patch.lua`), the pixel helper (`Pixels.lua`), the
category mark's drawing and a few helpers of `main.lua` (badges, current
map). Their source is `shared/`; `tools/sync_shared.sh` copies to each mod
the files it uses, the copies are committed, and a test fails when one
differs. A sixth mod with the common code would make every single install
take two.

What one mod knows and another asks goes through exports:

- `adv_split`: `category(move)`, `enabled()`, `register(number, category)`.
- `adv_fairy`: `fairy()`.
- `adv_movesets`: `NewMoves`, `newMoves()`, `movesets()`, `modernMoves()`,
  `machines`, `tutorMoves`.
- `adv_items`: `Items`, `Shops`.
- `adv_learn`: `movesPage()`.

Four people can work in another mod's place, such as the player's house in A
Tale Across the Sea: `adv_items`' `clerk`, `adv_movesets`' `tmClerk` and
`tutor`, and `adv_learn`'s `coach`, who does what MR. EV's family does. Each
one is a table:

- `isOn()`: whether there is one with today's options. The other two are only
  there when it says yes.
- `missing(mapId)`: how many badges the player lacks before they have
  something to offer; 0 when they do. The rules are those of the marts, the
  tutors and the family.
- `script()`: writes their script in the game's data and answers with its key,
  for the other mod to give to its own person. To be called on entering the
  map, as a game's data can be read again.

## The pack

`adv_moves/` keeps a manifest, a README and a `main.lua` that does nothing.
Its five hard dependencies name this repository
(`adv_split@>=<version>#gpicart/adv-moves`).

How the launcher treats it was checked for Advance Dex on gen1recomp
v0.4.20: importing the pack's zip by hand opens the resolver, which pulls the
five in one click; after an install from the mod index the player opens it
with "Check dependencies". Switching one member off makes the loader report
the pack as blocked, and the others still load. Before the first public
Release there is nothing to pull from: test builds are the six zips.

## From today's adv_moves

- The five declare a conflict with `adv_moves@<0.2.0`, so that today's
  single mod and the new ones never run together. The version goes to 0.2.0.
- A save should keep its moves, items and TMs: they are kept by number (355
  to 429 and 700 to 799), and no number changes. PR 5 checks it with a save
  made by today's mod.
- **Not carried over:** the options go back to their defaults once, as they
  are kept under each mod's id.
- The conflict with `types_mod_gen1recomp` goes to Advance Fairy alone.
- The step before removing (NEW MOVES off, sell the new TMs) goes to Advance
  Movesets' README.

## Other mods

- **adv_challenge** asks adv_moves for a move's category, in two places
  (`src/Categories.lua`, `src/GameData.lua`), and its boss report for the new
  moves. It has to ask `adv_split` and `adv_movesets`, with adv_moves as the
  second choice. That goes in before PR 4 here, so it works with both.
- **adv_debug** (in gpicart/adv-dex) has an Advance Moves page that switches
  the mod's options by id. It has to look in the five.
- **adv_dex** only lists adv_moves so as to load after it. Its members need
  the five new ids in that list.

## Pull requests

adv_moves keeps working after each one: a part leaves it, and it finds that
part when it is installed. It asks for all of them only in PR 4, as the pack:
Advance Split loads after the new moves, so adv_moves cannot depend on it
while it still holds them. In order, one at a
time, as each takes its part out of the same `main.lua`.

| # | What |
| --- | --- |
| 1 | `shared/` with its tool and test; `adv_split` and `adv_fairy` |
| 2 | `adv_items` and `adv_learn` |
| 3 | In gpicart/adv-challenge and gpicart/adv-dex: the changes of "Other mods" |
| 4 | `adv_movesets`, with its tools (`tools/learnsets.sh`, `tools/teachlists.py`, `tools/new_moves_table.sh`); adv_moves is now the pack |
| 5 | Closing: every combination below, a README for each, the index entries, the release tooling, CHANGELOG, test zips |

Before PR 1 the five new ids are looked up in the mod index; a taken one
changes here first.

## Tests

- The unit suites and drivers move with their mod and keep passing.
- A new driver, on the five games, with 11 sets of mods: the five together,
  each one alone, and the five minus one. It checks the table of "Each one
  alone" in a battle, the bag, a mart, the party menu and the Pokedex.
- A save made with today's adv_moves, continued with the five.
- The five beside adv_challenge and Advance Dex.
- The pack through the launcher's own code, as gleaming-crystal-mods does
  (`tests/packs_launcher_test.lua` there).
- After the first public Release, the owner installs the pack once from the
  launcher: the real download cannot be tested before.

## Out of this plan

New features, and splitting adv_challenge.
