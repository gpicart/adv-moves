# The new moves

76 moves, nearly all of the later games, learned by level with MOVESETS on ADVANCE
(who and when: [dev/learnsets.md](dev/learnsets.md)). The NEW MOVES option
turns them off on the next start. Each has an animation of its own, made
from the game's pieces.

The effect is the text the game shows. "Without the mod" is the Gen 3 move
it turns into with NEW MOVES off, also the one contests treat it as.

## Where they are taught

49 TMs and 13 tutor moves; the rest are learned by level only. Every
species that learns the move by TM or tutor in a later game learns it here.

A town's mart sells its TMs, at the end of the clerk's list, once its
leader is beaten. The TMs of the fifth to seventh towns also need five
badges, and those of the last one eight, whichever they are. The department
stores of Lilycove and Celadon sell every TM up to the number of badges.
With A Tale Across the Sea, a town's leader is their own region's. For the
marts and stores, the number of badges is the most you have in one region:
eight in one and two in another are eight, four and four are four. The
tutors count the badges of every region together.

| Badge | Hoenn / Kanto | TMs |
| --- | --- | --- |
| 1 | Rustboro / Pewter | 51 Bulldoze, 52 Hone Claws, 53 Struggle Bug |
| 2 | Slateport / Cerulean | 54 Disarming Voice, 55 Draining Kiss, 56 Roost |
| 3 | Mauville / Vermilion | 57 Flame Charge, 58 Snarl |
| 4 | Lavaridge / Celadon | 59 Toxic Spikes, 60 Trick Room |
| 5 | Petalburg / Fuchsia | 61 Venoshock, 62 Poison Jab, 63 Hex, 64 Shadow Claw, 65 Fire Fang, 66 Ice Fang, 67 Thunder Fang, 68 U-turn |
| 6 | Fortree / Saffron | 69 Air Slash, 70 X-Scissor, 71 Zen Headbutt, 72 Drain Punch, 73 Night Slash, 74 Volt Switch, 75 Iron Head, 76 Gyro Ball |
| 7 | Mossdeep / Cinnabar | 77 Scald, 78 Discharge, 79 Power Gem, 80 Flash Cannon, 81 Dark Pulse, 82 Dazzling Gleam, 83 Nasty Plot |
| 8 | Sootopolis / Viridian | 84 Play Rough, 85 Close Combat, 86 Focus Blast, 87 Brave Bird, 88 Hurricane, 89 Bug Buzz, 90 Gunk Shot, 91 Earth Power, 92 Stone Edge, 93 Dragon Pulse, 94 Flare Blitz, 95 Liquidation, 96 Wild Charge, 97 Energy Ball, 98 Giga Impact, 99 Acrobatics |

Tutors wear purple, teach for free and as often as asked. The first one
you come across walks up to you and tells you where the others are. The
games' own tutors wear it too, and keep their place, words and move:

| Hoenn / Kanto | There from | Moves |
| --- | --- | --- |
| Verdanturf / Lavender | the start | Bug Bite, Vacuum Wave |
| Lilycove / Fuchsia | 5 badges | Sucker Punch, Psycho Cut, Dual Chop |
| Fortree / Saffron | 5 badges | Seed Bomb, Aura Sphere |
| Sootopolis / Viridian | 8 badges | Aqua Tail, Foul Play, Power Whip |
| Ever Grande's League / Indigo Plateau | 8 badges | Phantom Force, Triple Axel, Draco Meteor |

Made by `tools/new_moves_table.sh`.

## Normal

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Giga Impact | physical | 150 | 90 | 5 | A charge with full power. The user must rest next. | Hyper Beam |
| Shell Smash | status | - | - | 15 | Sharply ups ATTACK, SP. ATK, SPEED. Cuts both DEFs. | Swords Dance |

## Fire

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Flame Charge | physical | 50 | 100 | 20 | Charges in a cloak of fire. It raises SPEED. | Flame Wheel |
| Fire Fang | physical | 65 | 95 | 15 | Bites with fire. May burn or cause flinching. | Fire Punch |
| Flare Blitz | physical | 120 | 100 | 15 | A fiery charge that may burn. It hurts the user too. | Double Edge |
| Lava Plume | special | 80 | 100 | 15 | Burns all around with lava. It may leave burns. | Flamethrower |

## Water

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Aqua Jet | physical | 40 | 100 | 20 | Dashes in a jet of water. It always goes first. | Quick Attack |
| Liquidation | physical | 85 | 100 | 10 | A slam of heavy water. May lower DEFENSE. | Crabhammer |
| Aqua Tail | physical | 90 | 90 | 10 | Swings its tail like a wave in a storm. | Waterfall |
| Wave Crash | physical | 120 | 100 | 10 | Rams the foe inside a wave. It also hurts the user. | Double Edge |
| Scald | special | 80 | 100 | 15 | Shoots boiling water. It may leave a burn. | Surf |

## Electric

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Thunder Fang | physical | 65 | 95 | 15 | Shocking fangs. May cause PARALYSIS or flinching. | Thunderpunch |
| Wild Charge | physical | 90 | 100 | 15 | An electric tackle that also hurts the user. | Spark |
| Discharge | special | 80 | 100 | 15 | Strikes all around. May cause paralysis. | Thunderbolt |
| Volt Switch | special | 70 | 100 | 20 | Hits, then the user switches out. | Shock Wave |

## Grass

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Seed Bomb | physical | 80 | 100 | 15 | Drops hard seeds that burst on the foe. | Bullet Seed |
| Power Whip | physical | 120 | 85 | 10 | Lashes the foe hard with long vines. | Leaf Blade |
| Energy Ball | special | 90 | 100 | 10 | A ball of nature's power. May lower SP. DEF. | Giga Drain |

## Ice

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Ice Shard | physical | 40 | 100 | 30 | Throws chunks of ice. It always goes first. | Quick Attack |
| Ice Fang | physical | 65 | 95 | 15 | Bites with ice. May freeze or cause flinching. | Ice Punch |
| Icicle Crash | physical | 85 | 90 | 10 | Drops big icicles. It may cause flinching. | Ice Punch |
| Triple Axel | physical | 20 | 90 | 10 | Three spinning kicks, each stronger than the last. | Triple Kick |

## Fighting

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Drain Punch | physical | 75 | 100 | 10 | A punch that restores HP by half the damage done. | Brick Break |
| Close Combat | physical | 120 | 100 | 5 | An all-out attack. It cuts DEFENSE and SP. DEF. | Superpower |
| Vacuum Wave | special | 40 | 100 | 30 | A wave of vacuum that always strikes first. | Mach Punch |
| Aura Sphere | special | 80 | - | 20 | A blast of aura power that never misses. | Brick Break |
| Focus Blast | special | 120 | 70 | 5 | Hurls focused might. May lower SP. DEF. | Superpower |

## Poison

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Poison Jab | physical | 80 | 100 | 20 | A jab with a toxic fist. It may poison. | Poison Tail |
| Gunk Shot | physical | 120 | 80 | 5 | Hurls filthy garbage. It may poison. | Sludge Bomb |
| Venoshock | special | 65 | 100 | 10 | Doubles its power on a poisoned foe. | Sludge |
| Toxic Spikes | status | - | - | 20 | Spikes that poison foes coming in. | Spikes |

## Ground

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Bulldoze | physical | 60 | 100 | 20 | Stomps the ground. It lowers SPEED. | Mud Shot |
| Earth Power | special | 90 | 100 | 10 | The ground erupts. May lower SP. DEF. | Earthquake |

## Flying

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Brave Bird | physical | 120 | 100 | 15 | A reckless dive that also hurts the user. | Double Edge |
| Air Slash | special | 75 | 95 | 15 | A blade of air. The foe may flinch. | Air Cutter |
| Hurricane | special | 110 | 70 | 10 | A fierce wind that may confuse the foe. | Twister |
| Roost | status | - | - | 5 | Lands and rests to restore half its HP. | Recover |
| Acrobatics | physical | 55 | 100 | 15 | Twice as strong if the user holds no item. | Aerial Ace |

## Psychic

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Psycho Cut | physical | 70 | 100 | 20 | Blades of psychic power. High critical-hit ratio. | Psybeam |
| Zen Headbutt | physical | 80 | 90 | 15 | A headbutt of pure will. May cause flinching. | Extrasensory |
| Psystrike | special | 100 | 100 | 10 | An odd psychic wave that strikes DEFENSE. | Psychic |
| Trick Room | status | - | - | 5 | Slower POKéMON move first for five turns. | Agility |

## Bug

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Bug Bite | physical | 60 | 100 | 20 | Bites, and eats the BERRY the foe holds. | Leech Life |
| X-Scissor | physical | 80 | 100 | 15 | Slashes the foe with crossed claws. | Fury Cutter |
| Bug Buzz | special | 90 | 100 | 10 | A damaging buzz that may lower SP. DEF. | Signal Beam |
| U-turn | physical | 70 | 100 | 20 | Hits, then the user switches out. | Fury Cutter |
| Struggle Bug | special | 50 | 100 | 20 | Resists the foes. Lowers their SP. ATK. | Silver Wind |

## Rock

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Stone Edge | physical | 100 | 80 | 5 | Stabs with sharp stones. High critical-hit ratio. | Rock Slide |
| Power Gem | special | 80 | 100 | 20 | Attacks with rays of light from shining gems. | Ancientpower |

## Ghost

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Shadow Sneak | physical | 40 | 100 | 30 | Strikes from the foe's shadow. Always goes first. | Shadow Punch |
| Shadow Claw | physical | 70 | 100 | 15 | Claws made of shadow. High critical-hit ratio. | Shadow Punch |
| Phantom Force | physical | 90 | 100 | 10 | Vanishes, then strikes next turn, even through PROTECT. | Shadow Ball |
| Hex | special | 65 | 100 | 10 | Twice as strong on a foe with a status problem. | Shadow Ball |
| Soul Wisp | special | 40 | 100 | 30 | Sends a small, wandering soul flying at the foe. | Shadow Ball |

## Dragon

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Dual Chop | physical | 40 | 90 | 15 | Brutal strikes that hit twice in a row. | Dragon Claw |
| Dragon Pulse | special | 85 | 100 | 10 | A shock wave from the user's gaping mouth. | Dragonbreath |
| Draco Meteor | special | 130 | 90 | 5 | Calls down comets. Harshly cuts the user's SP. ATK. | Dragon Claw |

## Dark

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Night Slash | physical | 70 | 100 | 15 | Slashes from the dark. Often a critical. | Slash |
| Sucker Punch | physical | 70 | 100 | 5 | Strikes first. Fails if the foe isn't attacking. | Pursuit |
| Snarl | special | 55 | 95 | 15 | Yells at the foes. It lowers SP. ATK. | Bite |
| Dark Pulse | special | 80 | 100 | 15 | A wave of dark thoughts. The foe may flinch. | Crunch |
| Nasty Plot | status | - | - | 20 | Evil thoughts sharply raise SP. ATK. | Tail Glow |
| Foul Play | physical | 95 | 100 | 15 | Turns the foe's own ATTACK against it. | Faint Attack |
| Hone Claws | status | - | - | 15 | Sharpens its claws. Ups ATTACK and accuracy. | Sharpen |

## Steel

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Bullet Punch | physical | 40 | 100 | 30 | Punches as fast as bullets. Strikes first. | Mach Punch |
| Iron Head | physical | 80 | 100 | 15 | A ram with an iron-hard head. May cause flinching. | Iron Tail |
| Mirror Shot | special | 65 | 85 | 10 | A flash from a polished body. May cut accuracy. | Swift |
| Flash Cannon | special | 80 | 100 | 10 | Fires gathered light. May lower SP. DEF. | Signal Beam |
| Gyro Ball | physical | varies | 100 | 5 | A high-speed spin. Stronger the slower the user. | Metal Claw |

## Fairy

| Move | Category | Power | Accuracy | PP | Effect | Without the mod |
| --- | --- | --- | --- | --- | --- | --- |
| Pixie Slap | physical | 40 | 100 | 30 | A sparkling slap full of fairy power. | Pound |
| Spirit Break | physical | 75 | 100 | 15 | Breaks the foe's spirit. Lowers SP. ATK. | Mega Punch |
| Play Rough | physical | 90 | 90 | 10 | Plays rough with the foe. May lower ATTACK. | Take Down |
| Disarming Voice | special | 40 | - | 15 | A charming cry that never misses. | Swift |
| Draining Kiss | special | 50 | 100 | 10 | A kiss that steals most of the damage as HP. | Mega Drain |
| Dazzling Gleam | special | 80 | 100 | 10 | Damages foes with a powerful flash of light. | Hyper Voice |
| Moonblast | special | 95 | 100 | 15 | Hurls the moon's power. May lower SP. ATK. | Tri Attack |
