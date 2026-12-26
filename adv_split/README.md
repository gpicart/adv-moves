# Advance Split

A mod for gen1recomp. Based on the Pokemon Gen 1 Recompilation Project by BOIS CLUB GAMES, LLC (https://github.com/bryanthaboi/gen1recomp).

Each move is physical or special by itself, as in the fourth generation and later, not by its type. For Ruby, Sapphire, Emerald, FireRed and LeafGreen, with gen1recomp 0.4.20 or later.

It works alone, and it is one of the parts of [Advance Moves](https://github.com/gpicart/adv-moves). Its options are in the game's OPTION screen, under ADVANCE MOVES, and in MODS, Advance Split.

| Option | What it does | Takes effect |
| --- | --- | --- |
| SPLIT | Each move is physical or special by itself, not by its type | At once |
| CATEGORY MARK | The physical/special/status mark in the battle's move box | At once |

Both are on by default.

## What it changes

- The damage formula (which Attack and Defense, their stages, burn), Reflect and Light Screen, and the type-boosting items (Charcoal, Black Belt, ...) follow the move's own category. So do the items that raise one stat (Choice Band, Thick Club, Light Ball, Deep Sea Tooth and Scale, Soul Dew): they help the moves that use that stat.
- Counter answers physical moves and Mirror Coat special ones, by category (Counter returns a Crunch, Mirror Coat a Shadow Ball). Hustle's accuracy drop follows the category too.
- The trainer AI's damage estimates use the same formula, so they follow the split. Its own tactics are the game's.
- 54 of the 354 moves change. Special now: Razor Wind, Gust, Sonic Boom, Acid, Hyper Beam, Night Shade, Smog, Sludge, Swift, Tri Attack, Snore, Aeroblast, Sludge Bomb, Mud-Slap, Hidden Power, Ancient Power, Shadow Ball, Uproar, Spit Up, Hyper Voice, Weather Ball, Air Cutter, Silver Wind, Signal Beam, Mud Shot, Doom Desire. Physical now: Fire Punch, Ice Punch, Thunder Punch, Vine Whip, Bite, Razor Leaf, Waterfall, Clamp, Crabhammer, Thief, Flame Wheel, Feint Attack, Outrage, Spark, Sacred Fire, Pursuit, Crunch, Beat Up, Knock Off, Dive, Blaze Kick, Ice Ball, Needle Arm, Bullet Seed, Icicle Spear, Dragon Claw, Volt Tackle, Leaf Blade.
- The battle's move box shows the category of the move under the cursor: a small mark in place of "TYPE/", beside the type's name (orange with a burst for physical, blue with a ring for special, grey with two dots for status). In Ruby and Sapphire, which print no "TYPE/", the mark goes before the type's name. With SPLIT off the mark shows the type rule.
- A physical Fire move thaws a frozen target too; the game only looked at its special type.

## For other mods

    local split = mod.find("adv_split")
    if split then
      local category = split.exports.category(moveId)  -- "physical", "special" or "status"
      split.exports.register(moveNumber, "special")    -- a move your mod adds
    end

`category` follows the SPLIT option: off, it answers the type rule. `enabled()` says whether it is on.

## Credits

Made by [gpicart](https://github.com/gpicart), with Claude (Anthropic) as co-author.

## License

GPLv3 with gen1recomp's Additional Terms; see LICENSE.md. The Pokemon games, and the names, text, graphics and music read from them at runtime, belong to their owners and are not part of this mod.
