-- The new moves (post Gen 3) and their numbers, 355 to 430, fixed once and
-- for all: a save keeps a move by its number, so this order never changes
-- and a later move goes at the END.  A move here is in the game only when
-- its type's file (src/newmoves/<Type>.lua) has its record.
local Ids = {}

Ids.FIRST = 355  -- the ROMs' moves end at 354

Ids.LIST = {
  -- Fairy
  "PIXIE_SLAP", "SPIRIT_BREAK", "PLAY_ROUGH", "DISARMING_VOICE",
  "DRAINING_KISS", "DAZZLING_GLEAM", "MOONBLAST",
  -- Dark
  "NIGHT_SLASH", "SUCKER_PUNCH", "SNARL", "DARK_PULSE", "NASTY_PLOT",
  -- Fighting
  "DRAIN_PUNCH", "CLOSE_COMBAT", "VACUUM_WAVE", "AURA_SPHERE", "FOCUS_BLAST",
  -- Psychic
  "PSYCHO_CUT", "ZEN_HEADBUTT",
  -- Steel
  "BULLET_PUNCH", "IRON_HEAD", "MIRROR_SHOT", "FLASH_CANNON",
  -- Ghost
  "SHADOW_SNEAK", "SHADOW_CLAW", "PHANTOM_FORCE", "HEX",
  -- Flying
  "BRAVE_BIRD", "AIR_SLASH", "HURRICANE", "ROOST",
  -- Bug
  "BUG_BITE", "X_SCISSOR", "BUG_BUZZ",
  -- Poison
  "POISON_JAB", "GUNK_SHOT",
  -- Ground
  "BULLDOZE", "EARTH_POWER",
  -- Rock
  "STONE_EDGE", "POWER_GEM",
  -- Dragon
  "DUAL_CHOP", "DRAGON_PULSE", "DRACO_METEOR",
  -- Ice
  "ICE_SHARD", "ICE_FANG", "ICICLE_CRASH",
  -- Fire
  "FLAME_CHARGE", "FIRE_FANG", "FLARE_BLITZ", "LAVA_PLUME",
  -- Water
  "AQUA_JET", "LIQUIDATION", "AQUA_TAIL", "WAVE_CRASH", "SCALD",
  -- Electric
  "THUNDER_FANG", "WILD_CHARGE", "DISCHARGE",
  -- Grass
  "SEED_BOMB", "POWER_WHIP", "ENERGY_BALL",
  -- The ones with a rule of their own, of several types
  "U_TURN", "VOLT_SWITCH", "ACROBATICS", "VENOSHOCK", "FOUL_PLAY",
  "GYRO_BALL", "TRIPLE_AXEL", "STRUGGLE_BUG", "GIGA_IMPACT", "SHELL_SMASH",
  "HONE_CLAWS", "PSYSTRIKE", "TOXIC_SPIKES", "TRICK_ROOM",
  -- Added after 1.1.0
  "SOUL_WISP",
}

Ids.NUMBER = {}
for i, id in ipairs(Ids.LIST) do Ids.NUMBER[id] = Ids.FIRST + i - 1 end

-- One data file per type.
Ids.TYPES = {
  "Normal", "Fire", "Water", "Electric", "Grass", "Ice", "Fighting",
  "Poison", "Ground", "Flying", "Psychic", "Bug", "Rock", "Ghost",
  "Dragon", "Dark", "Steel", "Fairy",
}

return Ids
