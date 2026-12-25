-- Another nature for a Pokemon.  In Gen 3 the nature is the personality
-- number modulo 25, and that number also decides the gender, the ability,
-- whether it is shiny, Unown's letter and what Wurmple becomes: so another
-- number is looked for that changes nothing else.  Spinda's spots are the
-- whole number, and do change.
local bit = require("bit")
local Natures = {}

local COUNT, WORD, HALF, BYTE = 25, 4294967296, 65536, 256
local SHINY_STEPS = 8  -- shininess does not look at the last three bits

local function unsigned(n) return n % WORD end

-- Both halves turned by the same bits, and the upper one by three bits
-- more: whether it is shiny depends on what is different between them.
local function turned(personality, low, high, last)
  local both = high * BYTE + low
  return unsigned(bit.bxor(personality, both, bit.lshift(bit.bxor(both, last), 16)))
end

-- What Wurmple becomes goes by the upper half.
local function cocoon(personality) return math.floor(personality / HALF) % 10 > 4 end

-- `same(personality)`: whether everything else is as it was.  Tries first
-- the numbers that keep the lowest byte (gender and ability), then the rest;
-- the lowest bit, the ability's, always stays.
function Natures.find(personality, nature, same)
  personality = unsigned(tonumber(personality) or 0)
  for low = 0, BYTE - 1, 2 do
    for last = 0, SHINY_STEPS - 1 do
      for high = 0, BYTE - 1 do
        local number = turned(personality, low, high, last)
        if number % COUNT == nature and number ~= 0 and same(number) then return number end
      end
    end
  end
end

-- What a number makes of a Pokemon, by the engine's own functions.
local function traits(Pokemon, mon, personality)
  local species, copy = Pokemon.speciesOf(mon), {}
  for key, value in pairs(mon) do copy[key] = value end
  copy.personality, copy.isShiny = personality, nil
  return { Pokemon.gender(species, personality), Pokemon.abilityId(species, personality),
    Pokemon.isShiny(copy), Pokemon.picSpecies(species, personality), cocoon(personality) }
end

-- Whether the two numbers make the same Pokemon but for its nature.  The
-- cocoon only matters to a Wurmple.
local function asker(Pokemon, mon)
  local before = traits(Pokemon, mon, unsigned(tonumber(mon.personality) or 0))
  local wurmple = Pokemon.name(Pokemon.speciesOf(mon)) == "WURMPLE"
  return function(personality)
    local after = traits(Pokemon, mon, personality)
    for i = 1, wurmple and #before or #before - 1 do
      if before[i] ~= after[i] then return false end
    end
    return true
  end
end

-- Gives it the nature; false when no number will do.
function Natures.change(Pokemon, Stats, mon, nature)
  local number = Natures.find(mon.personality, nature, asker(Pokemon, mon))
  if not number then return false end
  Stats.rework(Pokemon, mon, function()
    mon.personality = number
    if mon.nature ~= nil then mon.nature = nature end
  end)
  return true
end

return Natures
