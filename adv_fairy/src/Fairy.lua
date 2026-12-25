-- The Fairy type (plan stage 2, PR 5), as in the sixth generation and
-- later: a new type, its matchups, the Gen 1-3 species and moves that became
-- Fairy, and the Gen 6 Steel change (Ghost and Dark hit Steel neutrally).
--
-- All of it goes through the public content registries on api 3: the
-- engine gives a new `type_chart` id a custom index (18 and up) and builds
-- the chart from the registry, so no engine code is patched here.  Read when
-- the game starts; the FAIRY option changes it on the next start.
local Fairy = {}

Fairy.ID = "FAIRY"
Fairy.INDEX = 18

-- The type: special (Fairy moves were special before the split; with the
-- split, each move's own category answers anyway).
Fairy.TYPE = { name = "FAIRY", category = "special", index = Fairy.INDEX }

-- Matchups as the engine writes them: 20 super effective, 5 not very,
-- 0 no effect ("ATTACKER>DEFENDER").
Fairy.MATCHUPS = {
  -- Fairy attacking
  { "FAIRY>FIGHTING", 20 }, { "FAIRY>DRAGON", 20 }, { "FAIRY>DARK", 20 },
  { "FAIRY>FIRE", 5 }, { "FAIRY>POISON", 5 }, { "FAIRY>STEEL", 5 },
  -- Fairy defending
  { "FIGHTING>FAIRY", 5 }, { "BUG>FAIRY", 5 }, { "DARK>FAIRY", 5 },
  { "POISON>FAIRY", 20 }, { "STEEL>FAIRY", 20 }, { "DRAGON>FAIRY", 0 },
}

-- Gen 6: Steel no longer resists Ghost and Dark.
Fairy.REMOVED = { "GHOST>STEEL", "DARK>STEEL" }

-- Species of Gen 1-3 whose types changed in Gen 6 (registry ids).
Fairy.SPECIES = {
  CLEFAIRY = { "FAIRY" }, CLEFABLE = { "FAIRY" }, CLEFFA = { "FAIRY" },
  JIGGLYPUFF = { "NORMAL", "FAIRY" }, WIGGLYTUFF = { "NORMAL", "FAIRY" },
  IGGLYBUFF = { "NORMAL", "FAIRY" },
  MR_MIME = { "PSYCHIC_TYPE", "FAIRY" },
  TOGEPI = { "FAIRY" }, TOGETIC = { "FAIRY", "FLYING" },
  SNUBBULL = { "FAIRY" }, GRANBULL = { "FAIRY" },
  MARILL = { "WATER", "FAIRY" }, AZUMARILL = { "WATER", "FAIRY" },
  AZURILL = { "NORMAL", "FAIRY" },
  RALTS = { "PSYCHIC_TYPE", "FAIRY" }, KIRLIA = { "PSYCHIC_TYPE", "FAIRY" },
  GARDEVOIR = { "PSYCHIC_TYPE", "FAIRY" },
  MAWILE = { "STEEL", "FAIRY" },
}

-- Moves of Gen 1-3 that became Fairy.
Fairy.MOVES = { "CHARM", "SWEET_KISS", "MOONLIGHT" }

-- Writes it all into `content` (mod.content).  Returns the list of ids it
-- could not find (a game whose data lacks one), empty when all went in.
function Fairy.apply(content)
  local missing = {}
  content.type_chart:register(Fairy.ID, Fairy.TYPE)
  for _, row in ipairs(Fairy.MATCHUPS) do
    content.type_chart:register(row[1], { multiplier = row[2] })
  end
  for _, id in ipairs(Fairy.REMOVED) do
    if content.type_chart:get(id) ~= nil then content.type_chart:remove(id)
    else missing[#missing + 1] = id end
  end
  local names = {}
  for name in pairs(Fairy.SPECIES) do names[#names + 1] = name end
  table.sort(names)
  for _, name in ipairs(names) do
    if content.pokemon:get(name) ~= nil then
      content.pokemon:patch(name, { types = Fairy.SPECIES[name] })
    else
      missing[#missing + 1] = name
    end
  end
  for _, name in ipairs(Fairy.MOVES) do
    if content.moves:get(name) ~= nil then
      content.moves:patch(name, { type = Fairy.ID })
    else
      missing[#missing + 1] = name
    end
  end
  return missing
end

return Fairy
