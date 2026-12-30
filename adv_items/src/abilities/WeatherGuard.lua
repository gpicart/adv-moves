-- The hidden abilities a sandstorm or hail does not hurt.  The engine only
-- spares Sand Veil, and in hail the Ice type: for that step of the turn's
-- end, whoever has one of ours answers as if it were so.
local finish = require((...):gsub("[^.]+$", "") .. "Reading").finish

local WeatherGuard = {}

local ICE = 15

WeatherGuard.SAND = { SAND_FORCE = true, SAND_RUSH = true, OVERCOAT = true, MAGIC_GUARD = true }
WeatherGuard.HAIL = { SNOW_CLOAK = true, ICE_BODY = true, OVERCOAT = true, MAGIC_GUARD = true }

-- env = { Residuals (residual_handlers.lua), Rules, Patch }
function WeatherGuard.install(env)
  env.Patch.wrap(env.Residuals, "tickWeather", "adv_items.weather", function(original, ad)
    local kind = env.Rules.weather.kind(ad._st.weather)
    local safe = WeatherGuard[kind]
    if not safe then return original(ad) end
    local abilityOf, hasType = ad.abilityOf, ad.hasType
    ad.abilityOf = function(self, battler)
      local ability = abilityOf(self, battler)
      return kind == "SAND" and safe[ability] and "SAND_VEIL" or ability
    end
    ad.hasType = function(self, battler, typeId)
      return kind == "HAIL" and typeId == ICE and safe[abilityOf(self, battler)] or hasType(self, battler, typeId)
    end
    return finish(function() ad.abilityOf, ad.hasType = abilityOf, hasType end, pcall(original, ad))
  end)
end

return WeatherGuard
