-- Which moves are physical, special or status by the move itself (the rule
-- of the fourth generation on), for the 354 moves of the Gen 3 games.
--
-- Written by hand, from what the later games say about each move; nothing
-- here is read from a ROM.  The Gen 3 games decide by the move's TYPE
-- (types 0 to 8, Normal to Steel, are physical; the engine's
-- src/core/game3/battle/types.lua), so only the damaging moves where the two
-- rules disagree are listed in DIFFERENT, with the move's type next to it: a
-- test fails on an entry that agrees with its type.  Every other damaging
-- move keeps the category its type gives, and a move with no power is
-- "status", as the engine says.
--
-- Moves are keyed by their number, the same in all five games (1 Pound to
-- 354 Psycho Boost); the name in the comment is only for the reader.  The
-- engine names moves by the ROM's own text, which this file never relies on.
local Categories = {}

Categories.COUNT = 354

-- The Gen 3 rule: the type's category, by the engine's type ids.
Categories.TYPE_ID = {
  NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4,
  ROCK = 5, BUG = 6, GHOST = 7, STEEL = 8, MYSTERY = 9,
  FIRE = 10, WATER = 11, GRASS = 12, ELECTRIC = 13, PSYCHIC = 14,
  ICE = 15, DRAGON = 16, DARK = 17,
}

function Categories.byType(typeId)
  typeId = tonumber(typeId) or 0
  return (typeId >= 0 and typeId <= 8) and "physical" or "special"
end

-- The damaging moves whose own category is not their type's.
-- [number] = { category, type }
Categories.DIFFERENT = {
  -- Physical types, special moves.
  [13] = { "special", "NORMAL" },  -- Razor Wind
  [16] = { "special", "FLYING" },  -- Gust
  [49] = { "special", "NORMAL" },  -- Sonic Boom
  [51] = { "special", "POISON" },  -- Acid
  [63] = { "special", "NORMAL" },  -- Hyper Beam
  [101] = { "special", "GHOST" },  -- Night Shade
  [123] = { "special", "POISON" },  -- Smog
  [124] = { "special", "POISON" },  -- Sludge
  [129] = { "special", "NORMAL" },  -- Swift
  [161] = { "special", "NORMAL" },  -- Tri Attack
  [173] = { "special", "NORMAL" },  -- Snore
  [177] = { "special", "FLYING" },  -- Aeroblast
  [188] = { "special", "POISON" },  -- Sludge Bomb
  [189] = { "special", "GROUND" },  -- Mud Slap
  [237] = { "special", "NORMAL" },  -- Hidden Power
  [246] = { "special", "ROCK" },  -- Ancient Power
  [247] = { "special", "GHOST" },  -- Shadow Ball
  [253] = { "special", "NORMAL" },  -- Uproar
  [255] = { "special", "NORMAL" },  -- Spit Up
  [304] = { "special", "NORMAL" },  -- Hyper Voice
  [311] = { "special", "NORMAL" },  -- Weather Ball
  [314] = { "special", "FLYING" },  -- Air Cutter
  [318] = { "special", "BUG" },  -- Silver Wind
  [324] = { "special", "BUG" },  -- Signal Beam
  [341] = { "special", "GROUND" },  -- Mud Shot
  [353] = { "special", "STEEL" },  -- Doom Desire
  -- Special types, physical moves.
  [7] = { "physical", "FIRE" },  -- Fire Punch
  [8] = { "physical", "ICE" },  -- Ice Punch
  [9] = { "physical", "ELECTRIC" },  -- Thunder Punch
  [22] = { "physical", "GRASS" },  -- Vine Whip
  [44] = { "physical", "DARK" },  -- Bite
  [75] = { "physical", "GRASS" },  -- Razor Leaf
  [127] = { "physical", "WATER" },  -- Waterfall
  [128] = { "physical", "WATER" },  -- Clamp
  [152] = { "physical", "WATER" },  -- Crabhammer
  [168] = { "physical", "DARK" },  -- Thief
  [172] = { "physical", "FIRE" },  -- Flame Wheel
  [185] = { "physical", "DARK" },  -- Feint Attack
  [200] = { "physical", "DRAGON" },  -- Outrage
  [209] = { "physical", "ELECTRIC" },  -- Spark
  [221] = { "physical", "FIRE" },  -- Sacred Fire
  [228] = { "physical", "DARK" },  -- Pursuit
  [242] = { "physical", "DARK" },  -- Crunch
  [251] = { "physical", "DARK" },  -- Beat Up
  [282] = { "physical", "DARK" },  -- Knock Off
  [291] = { "physical", "WATER" },  -- Dive
  [299] = { "physical", "FIRE" },  -- Blaze Kick
  [301] = { "physical", "ICE" },  -- Ice Ball
  [302] = { "physical", "GRASS" },  -- Needle Arm
  [331] = { "physical", "GRASS" },  -- Bullet Seed
  [333] = { "physical", "ICE" },  -- Icicle Spear
  [337] = { "physical", "DRAGON" },  -- Dragon Claw
  [344] = { "physical", "ELECTRIC" },  -- Volt Tackle
  [348] = { "physical", "GRASS" },  -- Leaf Blade
}

-- Moves another mod adds, or changes: register(number, category).
local registered = {}

function Categories.register(moveNum, category)
  assert(type(moveNum) == "number", "move number")
  assert(category == "physical" or category == "special" or category == "status",
    "category must be physical, special or status")
  registered[moveNum] = category
end

-- The move's own category.  `power` and `typeId` are the move's, as the
-- engine has them (a move with no power is status); without them a move
-- outside the table answers nil, and the caller keeps the engine's answer.
function Categories.of(moveNum, power, typeId)
  moveNum = tonumber(moveNum)
  if not moveNum then return nil end
  local own = registered[moveNum]
  if own then return own end
  if power ~= nil and (tonumber(power) or 0) == 0 then return "status" end
  local row = Categories.DIFFERENT[moveNum]
  if row then return row[1] end
  if typeId == nil then return nil end
  return Categories.byType(typeId)
end

return Categories
