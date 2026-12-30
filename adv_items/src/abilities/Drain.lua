-- Storm Drain in a double battle: a Water move aimed at one Pokemon goes to
-- its holder instead, wherever it stands (docs/dev/abilities-plan.md).
-- What the water does to it is a rule of Absorb.lua.
local Drain = {}

local TAG = "adv_items.drain"
local WATER, SELECTED, RANDOM = 11, 0, 4

local function draws(env, st, ad, id)
  local battler = env.State.battler(st, id)
  return battler and not ad:isFainted(battler) and env.ability(battler, ad) == "STORM_DRAIN" and battler
end

-- The first in the turn's order, or nil: nobody, or the target itself.
local function drawer(env, st, ad, userId, targetId)
  if draws(env, st, ad, targetId) then return nil end
  local best, order
  for id = 0, 3 do
    local place = id ~= userId and draws(env, st, ad, id) and env.Engine.turnOrderNum(st, id)
    if place and (not order or place < order) then best, order = id, place end
  end
  return best
end

local function redirects(env, st, ad, user, moveId)
  local move, side = env.Moves.get(moveId), ad:foeSide(user)
  local aim = tonumber(move.target) or 0
  return st.double and tonumber(move.type) == WATER and (aim == SELECTED or aim == RANDOM)
    and not (side and (side.expFollowMe or side.expFollowMeId))
end

-- env = { Abilities, Engine, Moves, State, Patch, ability(battler, adapter) }
function Drain.install(env)
  env.Patch.wrap(env.Engine, "resolveTarget", TAG, function(original, st, ad, user, moveId, ...)
    local target = original(st, ad, user, moveId, ...)
    local to = redirects(env, st, ad, user, moveId) and drawer(env, st, ad, env.State.idOf(user), target)
    if not to then return target end
    ad.advDrew = env.State.battler(st, to)
    return to
  end)
  env.Patch.wrap(env.Engine, "lightningRodTook", TAG, function(original, M)
    local drew = M.adapter.advDrew
    M.adapter.advDrew = nil
    if not drew or drew ~= M.target then return original(M) end
    M:attackString()
    M:sayId("STRINGID_PKMNSXTOOKATTACK", { def = drew, defAbility = env.Abilities.id("STORM_DRAIN") })
    return true
  end)
end

return Drain
