-- Modern move data (plan stage 2, PR 7): power, accuracy, PP and type of
-- the Gen 3 moves as the latest games have them, where they differ.
--
-- Only numbers and types: every move keeps the cart's effect.  So the moves
-- that never miss today (Whirlwind, Roar, Mean Look, Vital Throw, ...) keep
-- Gen 3's accuracy, because in Gen 3 never missing is an effect (Swift's),
-- not an accuracy value.  Charm, Sweet Kiss and Moonlight are Fairy's
-- business (src/Fairy.lua, FAIRY option).
--
-- The values: PokeAPI's moves.csv (latest generation) against the ROM's
-- (Emerald, FireRed and LeafGreen share them), 2026-12-24.  Each row is
-- [move number] = { registry id, field = { Gen 3 value, new value }, ... };
-- the Gen 3 value is there for review and for the test, which checks it
-- against the ROM.  Read when the game starts; the MOVE DATA option changes
-- it on the next start.
local MoveData = {}

MoveData.FIELDS = { "type", "power", "accuracy", "pp" }

MoveData.ROWS = {
  [14] = { "SWORDS_DANCE", pp = { 30, 20 } },
  [19] = { "FLY", power = { 70, 90 } },
  [20] = { "BIND", accuracy = { 75, 85 } },
  [22] = { "VINE_WHIP", power = { 35, 45 }, pp = { 10, 25 } },
  [26] = { "JUMP_KICK", power = { 70, 100 }, pp = { 25, 10 } },
  [33] = { "TACKLE", power = { 35, 40 }, accuracy = { 95, 100 } },
  [35] = { "WRAP", accuracy = { 85, 90 } },
  [37] = { "THRASH", power = { 90, 120 }, pp = { 20, 10 } },
  [42] = { "PIN_MISSILE", power = { 14, 25 }, accuracy = { 85, 95 } },
  [50] = { "DISABLE", accuracy = { 55, 100 } },
  [53] = { "FLAMETHROWER", power = { 95, 90 } },
  [56] = { "HYDRO_PUMP", power = { 120, 110 } },
  [57] = { "SURF", power = { 95, 90 } },
  [58] = { "ICE_BEAM", power = { 95, 90 } },
  [59] = { "BLIZZARD", power = { 120, 110 } },
  [66] = { "SUBMISSION", pp = { 25, 20 } },
  [71] = { "ABSORB", pp = { 20, 25 } },
  [72] = { "MEGA_DRAIN", pp = { 10, 15 } },
  [74] = { "GROWTH", pp = { 40, 20 } },
  [80] = { "PETAL_DANCE", power = { 70, 120 }, pp = { 20, 10 } },
  [83] = { "FIRE_SPIN", power = { 15, 35 }, accuracy = { 70, 85 } },
  [85] = { "THUNDERBOLT", power = { 95, 90 } },
  [86] = { "THUNDER_WAVE", accuracy = { 100, 90 } },
  [87] = { "THUNDER", power = { 120, 110 } },
  [91] = { "DIG", power = { 60, 80 } },
  [92] = { "TOXIC", accuracy = { 85, 90 } },
  [105] = { "RECOVER", pp = { 20, 5 } },
  [107] = { "MINIMIZE", pp = { 20, 10 } },
  [112] = { "BARRIER", pp = { 30, 20 } },
  [122] = { "LICK", power = { 20, 30 } },
  [123] = { "SMOG", power = { 20, 30 } },
  [126] = { "FIRE_BLAST", power = { 120, 110 } },
  [128] = { "CLAMP", accuracy = { 75, 85 }, pp = { 10, 15 } },
  [130] = { "SKULL_BASH", power = { 100, 130 }, pp = { 15, 10 } },
  [135] = { "SOFTBOILED", pp = { 10, 5 } },
  [136] = { "HI_JUMP_KICK", power = { 85, 130 }, pp = { 20, 10 } },
  [137] = { "GLARE", accuracy = { 75, 100 } },
  [139] = { "POISON_GAS", accuracy = { 55, 90 } },
  [141] = { "LEECH_LIFE", power = { 20, 80 }, pp = { 15, 10 } },
  [145] = { "BUBBLE", power = { 20, 40 } },
  [148] = { "FLASH", accuracy = { 70, 100 } },
  [149] = { "PSYWAVE", accuracy = { 80, 100 } },
  [151] = { "ACID_ARMOR", pp = { 40, 20 } },
  [152] = { "CRABHAMMER", power = { 90, 100 }, accuracy = { 85, 90 } },
  [156] = { "REST", pp = { 10, 5 } },
  [168] = { "THIEF", power = { 40, 60 }, pp = { 10, 25 } },
  [173] = { "SNORE", power = { 40, 50 } },
  [174] = { "CURSE", type = { "CURSE_TYPE", "GHOST" } },
  [178] = { "COTTON_SPORE", accuracy = { 85, 100 } },
  [184] = { "SCARY_FACE", accuracy = { 90, 100 } },
  [192] = { "ZAP_CANNON", power = { 100, 120 } },
  [198] = { "BONE_RUSH", accuracy = { 80, 90 } },
  [200] = { "OUTRAGE", power = { 90, 120 }, pp = { 15, 10 } },
  [202] = { "GIGA_DRAIN", power = { 60, 75 }, pp = { 5, 10 } },
  [207] = { "SWAGGER", accuracy = { 90, 85 } },
  [208] = { "MILK_DRINK", pp = { 10, 5 } },
  [210] = { "FURY_CUTTER", power = { 10, 40 } },
  [229] = { "RAPID_SPIN", power = { 20, 50 } },
  [248] = { "FUTURE_SIGHT", power = { 80, 120 }, accuracy = { 90, 100 }, pp = { 15, 10 } },
  [249] = { "ROCK_SMASH", power = { 20, 40 } },
  [250] = { "WHIRLPOOL", power = { 15, 35 }, accuracy = { 70, 85 } },
  [253] = { "UPROAR", power = { 50, 90 } },
  [254] = { "STOCKPILE", pp = { 10, 20 } },
  [257] = { "HEAT_WAVE", power = { 100, 95 } },
  [261] = { "WILL_O_WISP", accuracy = { 75, 85 } },
  [265] = { "SMELLINGSALT", power = { 60, 70 } },
  [282] = { "KNOCK_OFF", power = { 20, 65 } },
  [291] = { "DIVE", power = { 60, 80 } },
  [295] = { "LUSTER_PURGE", power = { 70, 95 } },
  [296] = { "MIST_BALL", power = { 70, 95 } },
  [303] = { "SLACK_OFF", pp = { 10, 5 } },
  [309] = { "METEOR_MASH", power = { 100, 90 }, accuracy = { 85, 90 } },
  [314] = { "AIR_CUTTER", power = { 55, 60 } },
  [315] = { "OVERHEAT", power = { 140, 130 } },
  [317] = { "ROCK_TOMB", power = { 50, 60 }, accuracy = { 80, 95 }, pp = { 10, 15 } },
  [326] = { "EXTRASENSORY", pp = { 30, 20 } },
  [328] = { "SAND_TOMB", power = { 15, 35 }, accuracy = { 70, 85 } },
  [330] = { "MUDDY_WATER", power = { 95, 90 } },
  [331] = { "BULLET_SEED", power = { 10, 25 } },
  [333] = { "ICICLE_SPEAR", power = { 10, 25 } },
  [343] = { "COVET", power = { 40, 60 }, pp = { 40, 25 } },
  [348] = { "LEAF_BLADE", power = { 70, 90 } },
  [350] = { "ROCK_BLAST", accuracy = { 80, 90 } },
  [353] = { "DOOM_DESIRE", power = { 120, 140 }, accuracy = { 85, 100 } },}

-- Writes the new values into `content` (mod.content).  A move whose ROM
-- value is not the expected Gen 3 one is left alone (another mod or a hack
-- changed it first) and reported; so is a move the game lacks.
function MoveData.apply(content)
  local skipped = {}
  local nums = {}
  for n in pairs(MoveData.ROWS) do nums[#nums + 1] = n end
  table.sort(nums)
  for _, n in ipairs(nums) do
    local row = MoveData.ROWS[n]
    local id = row[1]
    local current = content.moves:get(id)
    if current == nil then
      skipped[#skipped + 1] = id
    else
      local patch, same = {}, true
      for _, field in ipairs(MoveData.FIELDS) do
        local change = row[field]
        if change then
          if current[field] ~= change[1] then same = false end
          patch[field] = change[2]
        end
      end
      if same then content.moves:patch(id, patch)
      else skipped[#skipped + 1] = id end
    end
  end
  return skipped
end

return MoveData
