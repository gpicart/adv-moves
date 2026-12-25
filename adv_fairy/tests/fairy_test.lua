-- The Fairy data (src/Fairy.lua) written into stand-in registries: the
-- type, every matchup once, the Gen 6 Steel rows removed, the species and
-- moves patched, and what a game lacks reported.  The real chart is the
-- driver's job (tests/drivers/fairy.lua).
package.path = "./?.lua;" .. package.path
local Fairy = require("adv_fairy.src.Fairy")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local function registry(seed)
  local r = { rows = {}, log = {} }
  for k, v in pairs(seed or {}) do r.rows[k] = v end
  function r:get(id) return self.rows[id] end
  function r:register(id, v) self.log[#self.log + 1] = { "register", id }; self.rows[id] = v end
  function r:patch(id, v)
    self.log[#self.log + 1] = { "patch", id }
    for k, x in pairs(v) do self.rows[id][k] = x end
  end
  function r:remove(id) self.log[#self.log + 1] = { "remove", id }; self.rows[id] = nil end
  return r
end

local species = {}
for name in pairs(Fairy.SPECIES) do species[name] = { types = { "NORMAL" } } end
species.MAWILE = nil  -- a game without one of them
species.GENGAR = { types = { "GHOST", "POISON" } }
local content = {
  type_chart = registry({ ["GHOST>STEEL"] = { multiplier = 5 }, ["DARK>STEEL"] = { multiplier = 5 },
    ["FIRE>GRASS"] = { multiplier = 20 } }),
  pokemon = registry(species),
  moves = registry({ CHARM = { type = "NORMAL" }, SWEET_KISS = { type = "NORMAL" },
    MOONLIGHT = { type = "NORMAL" }, TACKLE = { type = "NORMAL" } }),
}

local missing = Fairy.apply(content)
check(#missing == 1 and missing[1] == "MAWILE", "only the absent species is reported")
local tc = content.type_chart
check(tc.log[1][1] == "register" and tc.log[1][2] == "FAIRY", "the type goes in before its matchups")
check(tc:get("FAIRY").index == 18 and tc:get("FAIRY").name == "FAIRY", "FAIRY at index 18")
check(tc:get("GHOST>STEEL") == nil and tc:get("DARK>STEEL") == nil, "Gen 6: Steel rows removed")
check(tc:get("FIRE>GRASS").multiplier == 20, "other rows kept")
local seen = {}
for _, row in ipairs(Fairy.MATCHUPS) do
  check(not seen[row[1]], "one row per matchup: " .. row[1])
  seen[row[1]] = true
  check(row[2] == 0 or row[2] == 5 or row[2] == 20, row[1] .. " uses the engine's scale")
  check(row[1]:find("FAIRY", 1, true) ~= nil, row[1] .. " involves Fairy")
  check(tc:get(row[1]).multiplier == row[2], row[1] .. " registered")
end
check(#Fairy.MATCHUPS == 12, "12 Fairy matchups")
check(content.pokemon:get("CLEFAIRY").types[1] == "FAIRY", "Clefairy patched")
check(content.pokemon:get("AZUMARILL").types[2] == "FAIRY", "Azumarill Water/Fairy")
check(content.pokemon:get("GENGAR").types[1] == "GHOST", "Gengar untouched")
for _, n in ipairs(Fairy.MOVES) do check(content.moves:get(n).type == "FAIRY", n .. " is Fairy") end
check(content.moves:get("TACKLE").type == "NORMAL", "Tackle untouched")
local n = 0
for _, t in pairs(Fairy.SPECIES) do
  n = n + 1
  local has = false
  for _, x in ipairs(t) do if x == "FAIRY" then has = true end end
  check(has and #t <= 2, "every listed species is part Fairy")
end
check(n == 18, "18 species")

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
