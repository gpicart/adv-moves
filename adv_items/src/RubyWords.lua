-- Ruby and Sapphire's own names for lines the engine only looks for by the
-- names of the other games.  Without them the game stops: at the end of a
-- battle won after Pay Day, and when a Pokemon eats a Berry of a flavor it
-- dislikes (Figy, Wiki, Mago, Aguav and Iapapa).
local RubyWords = {}

local NAMES = { STRINGID_PLAYERPICKEDUPMONEY = "BattleText_PickedUpYen" }
for flavor = 0, 4 do
  NAMES[("gPokeblockWasTooXStringTable[%d]"):format(flavor)] = ("gUnknown_08400F78[%d]"):format(flavor)
end

-- env = { RomText (rom_text.lua), Patch }
function RubyWords.install(env)
  env.Patch.wrap(env.RomText, "ir", "adv_items.ruby", function(original, key)
    local other = NAMES[key]
    if other and not env.RomText.has(key) and env.RomText.has(other) then key = other end
    return original(key)
  end)
end

return RubyWords
