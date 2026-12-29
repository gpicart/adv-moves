# adv_moves: plan, stage 2 (Fairy, move data, movesets, TMs, tutors)

Stage 1 (docs/dev/split-plan.md, PRs 1-4) gave adv_moves the
physical/special split and its mark. gpicart chose (2026-12-24) to hold the
first release until this stage is in, so they ship together as 1.0.0.

Status: approved (gpicart, 2026-12-24); PRs 5 (Fairy), 7 (move data) and 8 (learnsets) coded.

## What gpicart asked for (2026-12-24)

1. New learnsets: each Pokemon learns what later games give it, among the
   354 moves Gen 3 has, at levels that fit the game's progression.
2. Reusable TMs.
3. A move relearner from the party menu, and tutors that teach more than once.
4. Move numbers (power, accuracy, PP, type) as in the later games.
5. Trainers that use the ROM's default moves learn from the new lists;
   written sets stay with adv_challenge's difficulty, which checks them
   against the team and the scaling.
6. The Fairy type, first, since it changes move and species types that
   points 1, 4 and 5 build on.

New moves from Gen 4 on (Flash Cannon, Moonblast, ...) are stage 3, also
before 1.0.0: docs/dev/new-moves.md.

## What the engine gives (gen1recomp v0.4.20)

- Types: the `type_chart` registry is the public path. A record with a new
  id gets a custom index (18..255) and a name; `"A>B"` records with a
  `multiplier` make the chart (`src/core/game3/progression.lua`
  prepareTypes -> `Types.useOverlay`). So Fairy is index 18, not the
  "???" slot 9, and needs no engine patch. The chart is replaced whole: the
  mod writes every native matchup plus Fairy's.
- Species and moves: the `pokemon` and `moves` registries take the
  canonical record shape on api 3 (docs/mod-api-gen3-compat.md); a record
  keyed by a native name changes that species or move (types, power,
  accuracy, PP).
- Learnsets, TM/HM lists, egg moves: `src/core/game3/pokemon.lua`
  (`learnset`, `movesAtLevel`, the TM/HM check, `eggMoves`) read tables
  loaded from the ROM; the relearner (`move_learn.lua`), level-up
  (`battle/learn_move.lua`), breeding and the trainers' default moves all
  ask these functions. The mod wraps them (engine_internals).
- TMs: `src/core/game3/item_use.lua` `ItemUse.useTm` consumes a TM after
  teaching it; one wrap keeps it.
- Relearner: both menus have a move relearner screen
  (`src/ui/game3/move_relearner.lua`, `src/ui/game3/rse/move_relearner.lua`)
  run by the cart's script NPC; the party menu gets a RELEARN row through
  `ui.party.submenu`.
- Tutors are cart scripts with one-time flags (Emerald's move tutors, FR/LG's
  Two Island / Cape Brink tutors): to be read per game in that PR.
- Type icons: the summary screens draw types from an icon sheet
  (`src/ui/game3/rse/summary_menu.lua` drawTypeIcon; FR/LG summary_chrome,
  pokedex_chrome, tm_case). In the Emerald summary, sheet slots 18+ are
  the contest categories (COOL...), so Fairy's icon must be the mod's own
  drawing at the icon's place, never sheet slot 18.
- Another mod, klx1204's types_mod_gen1recomp (not in the index), also adds
  Fairy and reusable TMs to Gen 3. adv_moves lists it in `conflicts`.
  Nothing of it is read or copied.

## Options (MODS > Advance Moves)

| Row | Values | Default |
| --- | --- | --- |
| SPLIT | on / off | on (stage 1) |
| CATEGORY MARK | on / off | on |
| FAIRY | on / off | on |
| MOVE DATA | MODERN / ORIGINAL | MODERN |
| MOVESETS | ADVANCE / ORIGINAL | ADVANCE |
| NEW MOVES | on / off | on (stage 3) |
| REUSABLE TMS | on / off | on |
| RELEARN | on / off | on |
| DEX MOVES | on / off | on |

Registry content (types, species, moves) is read when the game starts, so
FAIRY and MOVE DATA take effect on the next start; the others at once.

## PRs

5. **Fairy type.** `type_chart`: FAIRY (index 18, special) and the Gen 6
   chart (Fairy's matchups, and Steel no longer resisting Ghost and Dark).
   Species that became Fairy (Clefairy and Jigglypuff lines, Togepi line,
   Snubbull line, Mr. Mime, Marill line, Azurill, Ralts line, Mawile) and
   moves (Charm, Sweet Kiss, Moonlight) through the registries. The
   battle's move box shows FAIRY (text). Unit tests on the chart; driver:
   a Fairy move vs a Dragon, Clefairy's types, the option off.
6. **Fairy icons.** Mock first (gpicart's rule): the FAIRY type icon in
   the Emerald and FR/LG summaries, the Pokedex and the TM case, the
   mod's own pixels at the native icons' size.
7. **Move data.** Power, accuracy, PP and type of the 354 moves as in the
   latest games where they differ, only types Gen 3 has (Fairy from PR 5).
   Effects stay the cart's. A table in the repo (number, field, old, new)
   for review, checked by a test against the ROM's values.
8. **Learnsets.** The latest games' level-up lists filtered to Gen 3
   moves, levels fitted to each region's badge curve (Hoenn for R/S/E,
   Kanto for FR/LG), highest learn level 65, then a hand pass by role (as
   Gleaming's Crystal lists). Also TM/HM compatibility, tutor lists and egg
   moves from the same source. Wraps of the engine functions above, and
   exports `learnset`, `machineMoves`, `tutorMoves`, `eggMoves`,
   `trainerMoves(foe)` for adv_challenge (order agreed with its threads:
   adv_moves -> scaling -> written sets). Review table per species for
   gpicart.

   Changed while coding (PR 8):
   - No wraps: `learnset`, `level1Moves`, `tmhm` and `eggMoves` are fields
     of the `pokemon` registry, and the engine reads them everywhere
     (level-up, evolution, relearner, breeding, wild Pokemon, trainers
     without written moves). Only the tutor check is wrapped. So
     MOVESETS takes effect on the next start, like FAIRY.
   - No `trainerMoves(foe)` or list exports: adv_challenge and any other
     mod ask the engine, which already answers with the new lists;
     `exports.movesets()` says whether they are on.
   - One list per species for all five games: the Gen 3 ROMs share their
     level-up levels, so the fit is to the species' own Gen 3 pace (median
     of ROM level / new level over the moves both lists teach), not a
     region's curve.
     Since 2026-12-29 (gpicart's pick) the pace is lowered when it would
     put a list's last move after 65, and no two moves share a level.
   - The role pass is a rule plus the review table: an attack of the
     species' own type that the newer list dropped stays, at its ROM
     level (`--keep stab`, gpicart's choice over `none` and `all`). TM/HM, tutor and egg moves are
     only added, never removed. Generator: `tools/learnsets.sh` ->
     `src/MovesetData.lua` and `docs/dev/learnsets.md`.
9. **TMs, relearner, tutors.** Reusable TMs (the TM case shows no count),
   RELEARN in the party menu (mock first), tutors without the one-time flag.

   Changed while coding: the TM count stays on screen (it tells how many
   can be sold); a tutor's flag is still saved and only reads as unset, so
   the option can be turned off; tutors get their own option, REUSABLE
   TUTORS.
10. **Moves page in the Pokedex** (gpicart, 2026-12-24). A page with what
    the species learns and at what level, from the engine's lists, so it
    is right with MOVESETS on or off. Emerald, Ruby/Sapphire and FR/LG
    draw their Pokedex apart: mock first.

    Decided with the mock: caught species only. FR/LG: a third data page,
    and page 2's "CANCEL" reads "MOVES". Emerald: a fifth tab, MOVES,
    before CANCEL. Ruby/Sapphire: the same tab, after SIZE, with the four
    tabs moved closer together. START opens the page in all three.
11. **Release 1.0.0.** README, CHANGELOG, `tools/release.sh`, index
    listing, drafts on gpicart's PC; drivers on the five ROMs.

Code rule (gpicart, 2026-12-24): one job per function, 40 lines at most;
`shared/tests/function_length_test.lua` checks the mods' files.

PRs 5 and 7 can run in parallel; 8 needs 5 and 7; 6 and 9 need only 5.

## Open points for gpicart

- The Gen 6 Steel change (Ghost and Dark hit Steel neutrally) comes with
  "the Gen 6 chart"; recommended yes.
- Emerald's tutors in FR/LG (and the other way round): recommended no
  (places and scripts are per game); every tutor reusable instead.
