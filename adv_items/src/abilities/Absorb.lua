-- The hidden abilities that a whole type does nothing to, and that take
-- something from it (docs/dev/abilities-plan.md).
local Absorb = {}

local WATER = 11

local function heal(env, M, ability)
  local ad, target = M.adapter, M.target
  local fill = { def = target, defAbility = env.Abilities.id(ability), currentMove = M.moveName }
  if ad:hp(target) >= ad:maxHp(target) then return ad:sayText("STRINGID_PKMNSXMADEYUSELESS", fill) end
  ad:heal(target, math.max(1, math.floor(ad:maxHp(target) / 4)))
  ad:sayText("STRINGID_PKMNRESTOREDHPUSING", fill)
end

Absorb.RULES = {
  DRY_SKIN = { type = WATER, take = heal },
}

local function ruleFor(env, M)
  local target = M.target
  if M.absorbChecked or not target or target == M.user then return nil end
  local ability = env.ability(target, M.adapter)
  local rule = Absorb.RULES[ability]
  local moveType = tonumber(M.moveType or M.move.type)
  if rule and moveType == rule.type and (tonumber(M.move.power) or 0) ~= 0 then return rule, ability end
end

-- env = { Abilities, Patch, ability(battler, adapter) }
function Absorb.install(env)
  env.Patch.wrap(env.Abilities, "absorb", "adv_items.absorb", function(original, M)
    local rule, ability = ruleFor(env, M)
    if not rule then return original(M) end
    M:attackString()
    M.absorbChecked, M.absorbed, M.noEffect, M.anim.missed = true, true, true, true
    rule.take(env, M, ability)
    return true
  end)
end

return Absorb
