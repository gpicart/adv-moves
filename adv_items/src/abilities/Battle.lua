-- What the hidden abilities do in battle, in the engine's terms: a file for
-- each family of them.
local folder = (...):gsub("[^.]+$", "")
local function load(name) return require(folder .. name) end
local Items = require(folder:gsub("abilities%.$", "") .. "Items")
local function engine(name) return require("src.core.game3.battle." .. name) end

local Battle = {}

local FAMILIES = { "PowerRules", "HitRules", "Intimidate", "WeatherGuard", "SpeedRules", "AimRules", "Blocks",
  "StageRules", "HitAnswers", "Absorb", "Drain", "TurnEnd",
  "EntryRules", "BerryRules", "MagicGuard", "BendRules", "AiEyes" }

-- In the Pokedex's own unit; `mon.weight` is what a link battle sends.
local function weightOf(mon, battler)
  if mon and mon.weight then return tonumber(mon.weight) or 0 end
  local Pokemon = require("src.core.game3.pokemon")
  local species = battler and battler.species or Pokemon.speciesOf(mon)
  local entry = species and Pokemon.dexEntry(species)
  return entry and tonumber(entry.weight) or 0
end

-- Everybody in the battle, a place with nobody in it left out.
local function battlers(st)
  local State, list = engine("state"), {}
  for id = 0, 3 do list[#list + 1] = State.battler(st, id) end
  return list
end

-- The ones that need the public hooks or the battle's own words.
local function addTools(env, hooks)
  local State = env.State
  env.hooks, env.battlers = hooks, battlers
  env.show = load("AiEyes").show
  env.weather = function(ad) return env.Rules.weather.effective(ad._st, ad) end
  env.name = function(ad, battler) return State.prefixedName(ad._st, battler) end
  local isBerry = require("src.core.game3.items_data").isBerry
  env.isBerry = function(item) return isBerry(item) or (Items.BY_NUMBER[item] or ""):find("_BERRY$") ~= nil end
  env.itemName = env.Secondary.itemName
  env.adapter = function() return require("src.core.game3.battle")._adapter end
  env.plainText = require("src.core.game3.rom_text").plain
end

function Battle.install(Patch, hooks)
  local Abilities = engine("abilities")
  local env = {
    Patch = Patch, Abilities = Abilities, Engine = engine("engine"), Damage = engine("damage"),
    Types = engine("types"), Rules = engine("rules"), Hit = engine("effects.hit"),
    Secondary = engine("effects.secondary"), ChanceRs = engine("effect_chance_rs"),
    Residuals = engine("residual_handlers"), Moves = engine("moves"), State = engine("state"),
    Adapter = engine("adapter"), Special = engine("effects.special"), Effect = engine("effect_ids"),
    HeldItems = engine("held_items"), Status = engine("status"), AiVm = engine("ai_vm"), Turns = engine("residuals"),
    OHKO = engine("effect_ids").OHKO,
    ability = load("Reading").new(engine("adapter").ABILITY_BY_ID),
    genderOf = Abilities.genderOf, weightOf = weightOf,
  }
  addTools(env, hooks)
  for _, name in ipairs(FAMILIES) do load(name).install(env) end
end

return Battle
