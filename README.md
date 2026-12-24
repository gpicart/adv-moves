# Advance Moves

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Changes to moves for the Gen 3 games (Emerald, Ruby, Sapphire, FireRed, LeafGreen). The first one is the physical/special split: every move is physical or special by itself, as in the fourth generation and later, instead of by its type. Changes to movesets and other move rules come later, each behind its own option.

Work in progress: the battle follows the split and shows each move's category; the first release is still to come.

## What it changes

- The damage formula (which Attack and Defense, their stages, burn), Reflect and Light Screen, and the type-boosting items (Charcoal, Black Belt, ...) follow the move's own category. So do the items that raise one stat (Choice Band, Thick Club, Light Ball, Deep Sea Tooth and Scale, Soul Dew): they help the moves that use that stat.
- Counter answers physical moves and Mirror Coat special ones, by category (Counter returns a Crunch, Mirror Coat a Shadow Ball). Hustle's accuracy drop follows the category too.
- The trainer AI's damage estimates use the same formula, so they follow the split. Its own tactics are the game's.
- 54 of the 354 moves change. Special now: Razor Wind, Gust, Sonic Boom, Acid, Hyper Beam, Night Shade, Smog, Sludge, Swift, Tri Attack, Snore, Aeroblast, Sludge Bomb, Mud-Slap, Hidden Power, Ancient Power, Shadow Ball, Uproar, Spit Up, Hyper Voice, Weather Ball, Air Cutter, Silver Wind, Signal Beam, Mud Shot, Doom Desire. Physical now: Fire Punch, Ice Punch, Thunder Punch, Vine Whip, Bite, Razor Leaf, Waterfall, Clamp, Crabhammer, Thief, Flame Wheel, Feint Attack, Outrage, Spark, Sacred Fire, Pursuit, Crunch, Beat Up, Knock Off, Dive, Blaze Kick, Ice Ball, Needle Arm, Bullet Seed, Icicle Spear, Dragon Claw, Volt Tackle, Leaf Blade.
- The battle's move box shows the category of the move under the cursor: a small mark in place of "TYPE/", beside the type's name (orange with a burst for physical, blue with a ring for special, grey with two dots for status). In Ruby and Sapphire, which print no "TYPE/", the mark goes before the type's name.
- The Fairy type, as in the sixth generation: its matchups (super effective on Fighting, Dragon and Dark; Dragon does nothing to it; Poison and Steel hit it hard), and Ghost and Dark no longer resisted by Steel. Clefairy, Jigglypuff, Togepi, Snubbull, Marill and Ralts with their families, Mr. Mime and Mawile become part Fairy, as do Charm, Sweet Kiss and Moonlight. The FAIRY option turns it off on the next start. It cannot run beside another mod that adds Fairy (types_mod_gen1recomp).
- Modern move numbers: 84 moves take the power, accuracy, PP and type the latest games give them (Thunderbolt 90, Tackle 40, Outrage 120, Recover 5 PP, Curse Ghost, ...; full list in [docs/dev/move-data.md](docs/dev/move-data.md)). Effects stay Gen 3's. The MOVE DATA option (MODERN / ORIGINAL) changes it on the next start; a Pokemon that already knew a move whose PP changed keeps its old PP count for that move until it learns it again.
- On by default; the SPLIT option turns it off, effective on the next hit (the mark then shows the type rule).

## For other mods

    local split = mod.find("adv_moves")
    if split then
      local category = split.exports.category(moveId)  -- "physical", "special" or "status"
    end
    split.exports.register(moveNumber, "special")     -- a move your mod adds

`category` follows the SPLIT option: off, it answers the type rule. The plan is [docs/dev/split-plan.md](docs/dev/split-plan.md); how to work on it, [CONTRIBUTING.md](CONTRIBUTING.md).

## What the license does not cover

The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod. This repository holds no ROM and nothing extracted from one; the player supplies their own.

## License

GPLv3 with gen1recomp's Additional Terms; see [LICENSE.md](LICENSE.md).
