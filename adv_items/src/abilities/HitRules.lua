-- The hidden abilities that change what a move does as it lands: Sheer
-- Force's lost effects, Skill Link's five hits, and Scrappy's Ghosts
-- (docs/dev/abilities-plan.md).
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")
local finish = require(folder .. "Reading").finish

local HitRules = {}

local TAG = "adv_items.hits"

-- Whether the user of this move trades its added effect for power.
function HitRules.sheers(M)
  return M.adapter:abilityOf(M.user) == "SHEER_FORCE" and Traits.added(M.move)
end

-- Ruby and Sapphire roll the chance at a place of their own, and go on
-- rolling it for a move that adds nothing.
local function wrapAddedEffects(env)
  env.Patch.wrap(env.Secondary, "withChance", TAG, function(original, M, ...)
    if HitRules.sheers(M) then return false end
    return original(M, ...)
  end)
  env.Patch.wrap(env.ChanceRs, "finish", TAG, function(original, M, descriptor, noEffect)
    if HitRules.sheers(M) then noEffect = true end
    return original(M, descriptor, noEffect)
  end)
end

-- The engine counts the hits with two rolls of 0 to 3: 2 or 3 on the first
-- one means "roll again", and 3 on the second is five hits.
local function alwaysFive(original, M)
  local ad, roll, left = M.adapter, M.adapter.roll, 2
  ad.roll = function(self, low, high)
    local got = roll(self, low, high)
    if left == 0 or low ~= 0 or high ~= 3 then return got end
    left = left - 1
    return 3
  end
  return finish(function() ad.roll = roll end, pcall(original, M))
end

local function wrapHitCount(env)
  env.Patch.wrap(env.Hit, "run", TAG, function(original, M)
    if Traits.manyHits(M.move) and M.adapter:abilityOf(M.user) == "SKILL_LINK" then
      return alwaysFive(original, M)
    end
    return original(M)
  end)
end

-- Types.typeCalc(type, first, second, damage, foresight): with `foresight`,
-- Normal and Fighting hit Ghost, and nothing else changes.  It is on while a
-- Pokemon with Scrappy moves, or its damage is worked out.
local function wrapGhosts(env)
  local scrappy = false
  local function during(original, attacker, adapter, ...)
    local before = scrappy
    scrappy = env.ability(attacker, adapter) == "SCRAPPY"
    return finish(function() scrappy = before end, pcall(original, ...))
  end
  env.Patch.wrap(env.Types, "typeCalc", TAG, function(original, move, first, second, damage, foresight)
    return original(move, first, second, damage, foresight or scrappy)
  end)
  env.Patch.wrap(env.Engine, "forEachTarget", TAG, function(original, M, body)
    return during(original, M.user, M.adapter, M, body)
  end)
  env.Patch.wrap(env.Damage, "calc", TAG, function(original, attacker, defender, move, opts)
    return during(original, attacker, opts and opts.adapter, attacker, defender, move, opts)
  end)
end

-- env = { Secondary, ChanceRs, Hit, Types, Engine, Damage, Patch,
--         ability(battler, adapter) }; adds env.sheers(M).
function HitRules.install(env)
  env.sheers = HitRules.sheers
  wrapAddedEffects(env)
  wrapHitCount(env)
  wrapGhosts(env)
end

return HitRules
