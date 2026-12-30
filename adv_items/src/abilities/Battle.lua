-- What the hidden abilities do in battle, in the engine's terms: a file for
-- each family of them.
local folder = (...):gsub("[^.]+$", "")
local function load(name) return require(folder .. name) end
local function engine(name) return require("src.core.game3.battle." .. name) end

local Battle = {}

-- In the Pokedex's own unit; `mon.weight` is what a link battle sends.
local function weightOf(mon, battler)
  if mon and mon.weight then return tonumber(mon.weight) or 0 end
  local Pokemon = require("src.core.game3.pokemon")
  local species = battler and battler.species or Pokemon.speciesOf(mon)
  local entry = species and Pokemon.dexEntry(species)
  return entry and tonumber(entry.weight) or 0
end

function Battle.install(Patch)
  local Abilities = engine("abilities")
  local env = {
    Patch = Patch, Abilities = Abilities, Engine = engine("engine"), Damage = engine("damage"),
    Types = engine("types"), Rules = engine("rules"), Hit = engine("effects.hit"),
    Secondary = engine("effects.secondary"), ChanceRs = engine("effect_chance_rs"),
    Residuals = engine("residual_handlers"),
    ability = load("Reading").new(engine("adapter").ABILITY_BY_ID),
    genderOf = Abilities.genderOf, weightOf = weightOf,
  }
  for _, name in ipairs({ "PowerRules", "HitRules", "Intimidate", "WeatherGuard" }) do load(name).install(env) end
end

return Battle
