-- The hidden abilities that make their holder harder to hit: Tangled Feet,
-- Snow Cloak and Wonder Skin (docs/dev/abilities-plan.md).
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")
local finish = require(folder .. "Reading").finish

local AimRules = {}

-- On the chance the engine worked out, with its stages.
AimRules.CHANCE = {
  TANGLED_FEET = function(_, target) if (target.confusionTurns or 0) > 0 then return 1, 2 end end,
  SNOW_CLOAK = function(env, _, ad) if env.weather(ad) == "HAIL" then return 4, 5 end end,
}

AimRules.WONDER_SKIN = 50  -- a status move's accuracy, at most

local function wonders(env, M)
  return M.target ~= M.user and Traits.isStatus(M.move) and (tonumber(M.move.accuracy) or 0) > AimRules.WONDER_SKIN
    and env.ability(M.target, M.adapter) == "WONDER_SKIN"
end

-- env = { Engine, Patch, hooks, weather(adapter), ability(battler, adapter) }
function AimRules.install(env)
  local moving  -- the move in progress: the hook below is given copies
  env.Patch.wrap(env.Engine, "forEachTarget", "adv_items.aim", function(original, M, body)
    local before, own = moving, M.accOverride
    moving = M
    return finish(function() moving = before end, pcall(original, M, function(m)
      m.accOverride = wonders(env, m) and AimRules.WONDER_SKIN or own
      return body(m)
    end))
  end)
  env.hooks:wrap("battle.accuracy", function(next, c)
    local target = moving and moving.target
    local rule = target and AimRules.CHANCE[env.ability(target, moving.adapter)]
    local num, den
    if rule then num, den = rule(env, target, moving.adapter) end
    if num then c.accuracy = math.floor(c.accuracy * num / den) end
    return next(c)
  end)
end

return AimRules
