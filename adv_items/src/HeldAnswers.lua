-- The held items that answer what happens to their holder
-- (docs/dev/items-2-plan.md): Air Balloon pops, Weakness Policy raises
-- Attack and Sp. Atk, and the two orbs give their status at the end of the
-- turn.  Works for both sides.
--
-- `env.held(battler)` names the new item a battler holds, or nil.
local HeldAnswers = {}

local TAG = "adv_items.answers"
local ORBS = { FLAME_ORB = "BRN", TOXIC_ORB = "TOX" }

local function pop(env, ad, holder)
  env.use(ad, holder, true)
  ad:say(env.name(ad, holder) .. "'s\nAIR BALLOON popped!")
end

-- Full in both, it is not used.
local function raise(env, ad, holder)
  local stages = holder.stages
  if (stages.attack or 0) >= 6 and (stages.spAtk or 0) >= 6 then return end
  env.use(ad, holder)
  ad:playAnim("general", "HELD_ITEM_EFFECT", holder, holder)
  ad:say(env.name(ad, holder) .. " used its\nWEAK POLICY!")
  for _, stat in ipairs({ "attack", "spAtk" }) do
    env.Secondary.changeStat(ad, holder, stat, 2, { user = true, allowPtr = true, noMsg = (stages[stat] or 0) >= 6 })
  end
end

-- What the target's item does once an attack took HP from it.
local function answer(env, M)
  local ad, holder = M.adapter, M.target
  if not holder or holder == M.user or not M.targetDamaged or M.noEffect or ad:hp(holder) <= 0 then return end
  local item = env.held(holder)
  if item == "AIR_BALLOON" then pop(env, ad, holder) end
  if item == "WEAK_POLICY" and M.advSuper == holder then raise(env, ad, holder) end
end

-- Remembers a super effective hit that a Substitute did not take.  Fixed
-- damage (Seismic Toss, Counter) has no matchup.
local function wrapHits(env)
  env.Patch.wrap(env.Hit, "dealDamage", TAG, function(original, M, damage, info)
    local dealt = original(M, damage, info)
    if info and not info.fixed and not info.setDamage and M.hitSubstitute == nil
        and dealt > 0 and (info.effectiveness or 1) > 1 then
      M.advSuper = M.target  -- in a double battle the same M goes on to the next one
    end
    return dealt
  end)
end

-- After the move; before that when the move takes the item away.
local function wrapAnswers(env)
  env.Patch.wrap(env.Abilities, "onDamage", TAG, function(original, M)
    local did = original(M)
    answer(env, M)
    return did
  end)
  env.Patch.wrap(env.Secondary, "set", TAG, function(original, M, effect, ...)
    if effect == "KNOCK_OFF" or effect == "STEAL_ITEM" then answer(env, M) end
    return original(M, effect, ...)
  end)
end

-- The status comes in the turn's last step, so it costs no HP that turn.
-- The holder is its own source: Safeguard does not stop it.
local function endOfTurn(env, ad, holder)
  local status = holder and ORBS[env.held(holder)]
  if not status or ad:isFainted(holder) or not ad:applyStatus(holder, status, holder) then return end
  ad:statusAnim(holder, status)
  ad:sayText(env.Secondary.STATUS_MSG[status], { eff = holder })
end

-- env = { Hit, Abilities, Secondary, Residuals, Patch, held(battler),
--         use(adapter, battler, gone), name(adapter, battler) }
function HeldAnswers.install(env)
  wrapHits(env)
  wrapAnswers(env)
  if HeldAnswers.installed then return end
  HeldAnswers.installed = true
  env.Residuals.register("volatiles", function(ctx) endOfTurn(env, ctx.adapter, ctx.target) end)
end

return HeldAnswers
