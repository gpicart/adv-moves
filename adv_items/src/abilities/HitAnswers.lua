-- The hidden abilities that answer a hit, on either side of it
-- (docs/dev/abilities-plan.md).  They act where the engine's own do (Rough
-- Skin, Static): after the move, if it took HP from its target.
local HitAnswers = {}

local TAG = "adv_items.answers.abilities"
local BUG, GHOST, DARK = 6, 7, 17
local SCARY = { [BUG] = true, [GHOST] = true, [DARK] = true }
local STRUGGLE = 165

local function contact(M) return (tonumber(M.move.flags) or 0) % 2 == 1 end
local function typeOf(M) return tonumber(M.moveType or M.move.type) end
local function alive(M, battler) return M.adapter:hp(battler) > 0 end
local function itemOf(battler) return tonumber(battler.item) or 0 end

local function anyWith(ad, ability)
  for _, battler in ipairs(ad:activeBattlers()) do
    if ad:abilityOf(battler) == ability then return true end
  end
  return false
end

-- Four turns, the one it happens in counted.
local function disable(M, user)
  local number = tonumber(M.opts.calledBy or M.mnum)
  if not alive(M, user) or user.expDisabledMove or number == STRUGGLE then return end
  local known = false
  for slot = 1, 4 do known = known or (user.mon.moves and tonumber(user.mon.moves[slot]) == number) end
  if not known or M.adapter:roll(0, 9) > 2 then return end
  user.expDisabledMove, user.expDisableTurns, user.disabled = number, 4, true
  M.adapter:sayText("STRINGID_PKMNMOVEWASDISABLED",
    { def = user, buff1 = require("src.core.game3.pokemon").moveName(number) })
end

-- The engine's own theft, with the two sides turned round: its rules on
-- mail, Sticky Hold and who may take the player's.
local function pick(env, M, holder)
  if not contact(M) or not alive(M, holder) or itemOf(holder) ~= 0 or itemOf(M.user) == 0 then return end
  if env.sheers(M) then return end
  env.Secondary.set({ adapter = M.adapter, st = M.st, opts = M.opts, move = M.move, mnum = M.mnum, user = holder,
    target = M.user }, "STEAL_ITEM", false, true, false)
end

-- The one hit, by its ability: (env, M, itself).
HitAnswers.HIT = {
  RATTLED = function(env, M, holder)
    if SCARY[typeOf(M)] and alive(M, holder) then env.raise(M.adapter, holder, "RATTLED", "speed", 1) end
  end,
  JUSTIFIED = function(env, M, holder)
    if typeOf(M) == DARK and alive(M, holder) then env.raise(M.adapter, holder, "JUSTIFIED", "attack", 1) end
  end,
  WEAK_ARMOR = function(env, M, holder)
    if M.specialHit or not alive(M, holder) then return end
    if (holder.stages.defense or 0) > -6 then
      env.Secondary.changeStat(M.adapter, holder, "defense", -1, { user = true, certain = true, allowPtr = true })
    end
    env.raise(M.adapter, holder, "WEAK_ARMOR", "speed", 2)
  end,
  ANGER_POINT = function(env, M, holder)
    local low = 6 - (holder.stages.attack or 0)
    if M.advCritical ~= holder or not alive(M, holder) or low <= 0 then return end
    env.Secondary.changeStat(M.adapter, holder, "attack", low,
      { user = true, certain = true, allowPtr = true, noMsg = true })
    M.adapter:say(("%s's ANGER POINT\nmaxed its %s!"):format(env.name(M.adapter, holder),
      env.Secondary.statName("attack")))
  end,
  AFTERMATH = function(env, M, holder)
    local ad, user = M.adapter, M.user
    if alive(M, holder) or not alive(M, user) or not contact(M) or anyWith(ad, "DAMP") then return end
    ad:applyHpLoss(user, math.max(1, math.floor(ad:maxHp(user) / 4)))
    ad:sayText("STRINGID_PKMNHURTSWITH", { def = holder, defAbility = env.Abilities.id("AFTERMATH"), atk = user })
    M:tryFaintUser()
  end,
  CURSED_BODY = function(_, M) disable(M, M.user) end,
  PICKPOCKET = pick,
}

-- The one that hits, by its ability.  The last foe to faint ends the
-- battle, and Moxie says nothing then.
HitAnswers.HITTING = {
  POISON_TOUCH = function(env, M, target)
    if not contact(M) or not alive(M, target) or M.adapter:roll(0, 9) > 2 then return end
    if M.adapter:abilityOf(target) == "SHIELD_DUST" then return end
    env.Abilities.applyStatus(M.adapter, M.user, target, "PSN", false, M)
    env.Abilities.synchronize(M, target, M.user)
  end,
  MOXIE = function(env, M, target)
    if alive(M, target) or not alive(M, M.user) or M.advMoxie == target then return end
    M.advMoxie = target
    if not env.Engine.hasLivingMons(M.adapter:partyMons(target)) then return end
    env.raise(M.adapter, M.user, "MOXIE", "attack", 1)
  end,
}

local function answer(env, M)
  local ad, user, target = M.adapter, M.user, M.target
  if not target or target == user or M.noEffect or not M.targetDamaged then return end
  local theirs, own = HitAnswers.HIT[ad:abilityOf(target)], HitAnswers.HITTING[ad:abilityOf(user)]
  if theirs then theirs(env, M, target) end
  if own then own(env, M, target) end
end

-- env = { Abilities, Engine, Hit, Secondary, Patch, raise, sheers(M),
--         name(adapter, battler) }
function HitAnswers.install(env)
  env.Patch.wrap(env.Hit, "dealDamage", TAG, function(original, M, damage, info)
    local dealt = original(M, damage, info)
    if info and info.critical and not M.hitSubstitute then M.advCritical = M.target end
    return dealt
  end)
  env.Patch.wrap(env.Abilities, "onDamage", TAG, function(original, M)
    local did = original(M)
    answer(env, M)
    return did
  end)
end

return HitAnswers
