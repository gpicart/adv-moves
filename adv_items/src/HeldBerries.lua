-- The eighteen Berries that weaken a type (docs/dev/items-2-plan.md): each
-- halves one super effective hit of its type, Chilan any Normal one, and is
-- used up.  Works for both sides.
--
-- The AI works its choice out with the same Damage.calc as the hit: the
-- Berry only counts while a move is striking, so it is a surprise.
--
-- `env.held(battler)` names the new item a battler holds, or nil.
local HeldBerries = {}

local TAG = "adv_items.berries"
local STRUGGLE = 165

local function finish(undo, ok, ...)
  undo()
  if not ok then error((...), 0) end
  return ...
end

-- Whether the target's Berry weakens this hit.  Fixed damage has no
-- matchup, and a Substitute takes the hit before the holder would eat.
local function weakens(env, M, info)
  if info.fixed or info.setDamage or info.failed or M.noEffect or M.mnum == STRUGGLE then return false end
  if (M.target.substituteHP or 0) > 0 then return false end
  local moveType = tonumber(info.moveType)
  local berry = moveType and env.berryOf[moveType]
  if not berry or env.held(M.target) ~= berry then return false end
  return moveType == env.NORMAL or (info.effectiveness or 1) > 1
end

-- env = { Damage, Hit, Patch, NORMAL, berryOf = { type number -> Berry },
--         held(battler), use(adapter, battler), name(adapter, battler) }
function HeldBerries.install(env)
  local striking  -- the move that is hitting now
  env.Patch.wrap(env.Hit, "run", TAG, function(original, M)
    local before = striking
    striking = M
    return finish(function() striking = before end, pcall(original, M))
  end)
  env.Patch.wrap(env.Damage, "calc", TAG, function(original, ...)
    local damage, info = original(...)
    if not striking or damage <= 0 or not info or not weakens(env, striking, info) then return damage, info end
    info.advBerry = true
    return math.max(1, math.floor(damage / 2)), info
  end)
  -- Eaten when the hit lands: the damage is worked out for a miss too.
  env.Patch.wrap(env.Hit, "dealDamage", TAG, function(original, M, damage, info)
    local dealt = original(M, damage, info)
    if info and info.advBerry then
      local ad, holder = M.adapter, M.target
      local berry = env.held(holder):gsub("_", " ")
      env.use(ad, holder)
      ad:say(("The %s weakened\nthe damage to %s!"):format(berry, env.name(ad, holder)))
    end
    return dealt
  end)
end

return HeldBerries
