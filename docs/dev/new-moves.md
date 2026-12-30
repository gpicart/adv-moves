# adv_movesets: new moves (stage 3)

76 moves, nearly all of the later games, picked by gpicart (2026-12-24) in the spirit
of Gleaming Crystal's: the ones that fill what a type or a role lacks.

All 76 are in; [docs/new-moves.md](../new-moves.md) lists them, made by
`tools/new_moves_table.sh`: run it again after changing a record.

## Where things are

| File | What |
| --- | --- |
| `src/newmoves/Ids.lua` | every number, fixed; a later move goes at the end |
| `src/newmoves/<Type>.lua`, `tests/newmoves/<Type>.lua` | a type's records and their checks |
| `src/newmoves/Redrawn.lua` | the games' own moves with a new animation (Earthquake, in `Quake.lua`), by number; only with NEW MOVES on |
| `src/newmoves/<Move>.lua`, `<Type>Anims.lua` | a long rule, or a type's animations |
| `src/NewMoves.lua`, `src/newmoves/Rules.lua`, `Fx.lua`, `AnimKit.lua`, `StandIn.lua` | the base, shared by all |
| `src/MovesetData.lua`, `docs/dev/learnsets.md`, `tools/learnsets/newmoves.tsv` | who learns them |

## A move, step by step

1. **The record**, in `src/newmoves/<Type>.lua`, by its id in `Ids.lua`.
   Numbers of the latest games (PokeAPI `moves.csv`), or Gleaming
   Crystal's for its own moves (Pixie Slap). Soul Wisp is ours alone.

   | Field | What |
   | --- | --- |
   | `name` | capitals, 12 letters at most (`DAZZLINGLEAM`) |
   | `type`, `power`, `accuracy`, `pp` | accuracy 0 only with `effect = "ALWAYS_HIT"` |
   | `category` | `physical`, `special` or `status` |
   | `contact`, `sound` | true for a contact move; for one Soundproof stops |
   | `effect`, `chance` | a native effect by its name in the engine's `battle/effect_ids.lua` (`HIT` if absent) and its percent |
   | `priority` | -7 to 5, 0 if absent |
   | `target` | `selected` (if absent), `both` (both foes), `foesAndAlly`, `user`, `random`, `foesField` |
   | `flags` | only what differs from the usual: `{ protect = false }` |
   | `description` | one or two short sentences; it must fit 28 letters x 2 and 18 x 4 (the test checks) |
   | `standIn` | the Gen 3 move it turns into with NEW MOVES off, also its contest move |
   | `anim` | below |

2. **A rule of its own**, if no native effect does it (`Rules.lua`):
   `before(M, fx)`, `after(M, fx)`, `powerRule(attacker, defender, opts)`,
   `battlers(attacker, defender, fx)`. A status move without a native
   effect has `status(M, fx)`: it calls `M:attackAnimation()` once it is
   sure to work, then acts, or returns `"fail"` for "But it failed!".
   `accuracyChecked = true` rolls the accuracy first (`missText`:
   `didntAffect`, `evadedAttack` or `butItFailed`). `fx` is `Fx.lua`: `stage`, `chance`, `drain`,
   `fail`, `view`. A move that needs the engine elsewhere (Trick Room's
   order, U-turn's switch) has `install(env, load)` in its record, run
   once at the start: `env.Patch.wrap` on the engine's function, in a file
   of its own if it is long, `src/newmoves/<Move>.lua` (`load("newmoves.<Move>")`).

3. **The animation**, from the game's own (`AnimKit.lua`); no picture or
   sound of the game goes in the repository. `anim = "SLASH"` plays a
   native one whole. `anim = function(kit) ... end` builds one:

   - `kit.of("CROSS_CHOP")`: a native script to work on
   - `kit.join(a, b, ...)`: one after another
   - `kit.paint(script, { IMPACT = kit.rgb(31, 12, 22) })`: its sprites in
     another colour, by sheet
   - `kit.flash(color, { on = "target" })`: a flash on `target`, `user`,
     `background` or `all`
   - `kit.flurry({ { x = -16, y = -14, part = "fist" }, ... })`: the user
     steps in and lands blows, the last one big (Close Combat)
   - `kit.swap(script, "FROM_SHEET", "TO_SHEET")`: another sheet
   - `kit.part("FEATHERDANCE", "FallingFeather")`: one sprite of a native
     move, as a maker of steps: `feather({ 0, -16, ... }, { on = "user" })`
     (its own arguments if none; `tag` for another sheet, `sub` for its
     layer)
   - `kit.sound("SE_M_GUST", "user")` (by name, from the engine's
     `se_ids.lua`: the numbers differ between games), `kit.delay(4)`,
     `kit.wait()`, `kit.shake("target", 3, 6)`, `kit.lunge(4, 4)`,
     `kit.task("ScaleMonAndRestore", { -5, -5, 5, 0, 0 })`: the other
     single steps
   - `kit.background(9, { steps... }, { 256, 0 })`: those steps over one of
     the battle's own backgrounds, sliding if the third is given
   - `kit.script({ steps... }, { colors = {...}, behind = "target" })`: a
     script of those steps, and lists of them; it loads and paints the
     sheets they draw, and waits for them at the end
   - `kit.byTurn(first, second, third)`: a script of its own for each hit
     of a move that hits several times
   - `kit.bySide(player, foe)`: one for when the player's Pokemon uses the
     move and one for when the foe's does

   A new move must not look like an old one: native scripts are parts to
   recolour, cut and mix, not to play whole one after another. Compare it
   with the moves it takes them from.

   Sounds go by name (`se = "SE_M_COMET_PUNCH"`, from the engine's
   `se_ids.lua`): the numbers differ between Hoenn's games and FireRed and
   LeafGreen. A sound cuts the one before it on the same player, and nearly
   all are on the first; `SE_M_GUST`, `SE_M_GUST2`, `SE_M_TAKE_DOWN`,
   `SE_M_TWISTER` and `SE_M_SKY_UPPERCUT` are on the second, so they go over
   another. Of two that start in the same frame on one player only the
   last is heard: give the hit its 15 frames before the next. Ruby and
   Sapphire lack many of Emerald's sheets: use only sheets the five games
   have.

   A script is a list of steps, so a move can also write its own. The
   sheets' names are the `tag` of its `loadspritegfx` steps, in the
   imported game's `pokemon/battle_anims/pack.lua`.

4. **Its check**, in `tests/newmoves/<Type>.lua`: what is particular about
   it (its effect with `chance = 100`, a miss, a knock-out). The bench is
   described at the top of `tests/drivers/new_moves.lua`, which also checks
   each move's number, name, data, texts, contest row and one use.

5. **Run**:

       scripts/test.sh
       ADV_ONLY=Fairy VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/new_moves.lua
       ADV_ONLY=Fairy VERSION=emerald DRIVER_SPEED=1 tools/driver.sh adv_movesets/tests/drivers/new_moves_anim.lua
       python3 tools/anim_gif.py /tmp/adv-mods-shots /tmp/gifs

   The first driver on the five games. `anim_gif.py` writes a GIF per move
   and a sheet of its frames: look at both on Emerald and FireRed, and
   show the **GIF** of every move for review, never a still picture.

   Then in double battles, with every move at once:

       VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/new_moves_doubles.lua
       ADV_DOUBLE=1 ADV_ONLY=Fairy VERSION=emerald tools/driver.sh adv_movesets/tests/drivers/new_moves_anim.lua

## Who learns them

By level, with MOVESETS on ADVANCE (`tools/learnsets.py`): the newest
game's own list, now with the 76 moves; then `tools/learnsets/newmoves.tsv`
(Gleaming Crystal's lists for Kanto and Johto, and rows by hand where a
species had nothing, mostly in Hoenn). A strong new move is not learned
early: power 80 from level 28, 90 from 32, 100 from 38, 120 from 45.
1213 rows in all; 17 species learn none (Abra, Magikarp, Ditto...).

No TM, tutor or egg move teaches them yet.

## Numbers and saves

A save keeps a move by its number (355 to 430), with nothing else about
it. So the moves are registered with NEW MOVES off too, and with the
option off a loaded save's new moves turn into their stand-ins (party,
boxes, Day-Care). Taking the mod out without that step leaves moves the
game does not know: the save loads, but using one is an engine error.
