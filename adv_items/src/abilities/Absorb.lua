-- The hidden abilities that a whole type does nothing to, and that take
-- something from it (docs/dev/abilities-plan.md).
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")

local Absorb = {}

local TAG = "adv_items.absorb"
local WATER, GRASS = 11, 12

local function heal(env, M, ability)
  local ad, target = M.adapter, M.target
  local fill = { def = target, defAbility = env.Abilities.id(ability), currentMove = M.moveName }
  if ad:hp(target) >= ad:maxHp(target) then return ad:sayText("STRINGID_PKMNSXMADEYUSELESS", fill) end
  ad:heal(target, math.max(1, math.floor(ad:maxHp(target) / 4)))
  ad:sayText("STRINGID_PKMNRESTOREDHPUSING", fill)
end

local function raise(stat)
  return function(env, M, ability)
    if env.raise(M.adapter, M.target, ability, stat, 1) then return end
    M.adapter:sayText("STRINGID_PKMNSXMADEYINEFFECTIVE",
      { def = M.target, defAbility = env.Abilities.id(ability), currentMove = M.moveName })
  end
end

-- `status`: its status moves too.
Absorb.RULES = {
  DRY_SKIN = { type = WATER, take = heal },
  SAP_SIPPER = { type = GRASS, take = raise("attack"), status = true },
  STORM_DRAIN = { type = WATER, take = raise("spAtk"), status = true },
}

local function ruleFor(env, M)
  local target = M.target
  if not target or target == M.user or M.advAbsorbed == target then return nil end
  local ability = env.ability(target, M.adapter)
  local rule = Absorb.RULES[ability]
  if rule and tonumber(M.moveType or M.move.type) == rule.type then return rule, ability end
end

-- Once for each target: in a double battle Surf goes from one to the next.
local function drink(env, M, rule, ability)
  M:attackString()
  M.absorbChecked, M.absorbed, M.noEffect, M.anim.missed, M.advAbsorbed = true, true, true, true, M.target
  env.show(M.adapter, M.target, ability)
  rule.take(env, M, ability)
  return true
end

-- Before a status move begins, or Leech Seed goes on to say it missed.
local function wrapStatusMoves(env)
  env.Patch.wrap(env.Engine, "forEachTarget", TAG, function(original, M, body)
    return original(M, function(m)
      local rule, ability = ruleFor(env, m)
      if not rule or not rule.status or not Traits.isStatus(m.move) or m:isProtected() then return body(m) end
      drink(env, m, rule, ability)
      m:ppReduce()
      m.anim.statusOnly = true
    end)
  end)
end

-- In a double battle the engine leaves the first target's drink on the move:
-- `absorbed` hides the method of that name, so the game stops at the second
-- target, with the games' own Water Absorb and Flash Fire too.
local function wrapNextTarget(env)
  env.Patch.wrap(env.Engine, "resetTargetValues", TAG, function(original, M)
    M.absorbed, M.absorbChecked = nil, nil
    return original(M)
  end)
end

-- env = { Abilities, Engine, Patch, ability(battler, adapter), raise,
--         show(adapter, battler, ability) }
function Absorb.install(env)
  env.Patch.wrap(env.Abilities, "absorb", TAG, function(original, M)
    local rule, ability = ruleFor(env, M)
    if not rule or Traits.isStatus(M.move) then return original(M) end
    return drink(env, M, rule, ability)
  end)
  wrapStatusMoves(env)
  wrapNextTarget(env)
end

return Absorb
