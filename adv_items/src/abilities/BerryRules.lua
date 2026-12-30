-- The hidden abilities about eating Berries: Unnerve and Gluttony
-- (docs/dev/abilities-plan.md).  The engine asks for a held item's effect
-- with the reason it is asking; "residual" is when it would be eaten.
local BerryRules = {}

local TAG = "adv_items.eating"

-- Until install: nobody has the ability.
function BerryRules.nervous() return false end

-- Whether a foe of the battler keeps it from eating.
local function nervous(env)
  return function(battler, st)
    st = st or (env.adapter() or {})._st
    if not st or not battler then return false end
    for _, other in ipairs(env.battlers(st)) do
      if other.side ~= battler.side and not env.State.isFainted(other) and env.ability(other) == "UNNERVE" then
        return true
      end
    end
    return false
  end
end

-- env = { HeldItems, State, Patch, ability(battler), battlers(state),
--         isBerry(item), adapter() }; answers nervous(battler, state).
function BerryRules.install(env)
  BerryRules.nervous = nervous(env)
  local HOLD = env.HeldItems.HOLD
  local function pinch(effect)
    return effect >= HOLD.ATTACK_UP and effect <= HOLD.SP_DEFENSE_UP or effect == HOLD.CRITICAL_UP
      or effect == HOLD.RANDOM_STAT_UP
  end
  env.Patch.wrap(env.HeldItems, "of", TAG, function(original, battler, reason, st)
    local effect, share, item, changed = original(battler, reason, st)
    if reason ~= "residual" or not battler or effect == 0 or not env.isBerry(item) then
      return effect, share, item, changed
    end
    if BerryRules.nervous(battler, st) then return 0, 0, item, changed end
    if pinch(effect) and env.ability(battler) == "GLUTTONY" then share = math.min(share, 2) end
    return effect, share, item, changed
  end)
end

return BerryRules
