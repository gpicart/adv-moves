-- What the new held items do in battle: power, defences, Speed and Life
-- Orb's cost (docs/dev/items-plan.md).  Works on the engine's modules, so
-- the trainer AI's damage estimates and speed comparisons see it too.
--
-- `env.held(battler)` names the new item a battler holds, or nil.
local HeldEffects = {}

local FAIRY = 18

-- damage x num/den.  The engine adds 2 at the end of its base damage; the
-- items act before that, and a hit never drops to nothing.
local function scale(damage, num, den)
  local inner = damage - 2
  if inner <= 0 then return damage end
  return math.max(1, math.floor(inner * num / den)) + 2
end

-- The attacker's item: { num, den } on the base damage, or nil.
local function attackRatio(item, physical, moveType)
  if item == "MUSCLE_BAND" and physical then return 11, 10 end
  if item == "WISE_GLASSES" and not physical then return 11, 10 end
  if item == "CHOICE_SPECS" and not physical then return 3, 2 end
  if item == "LIFE_ORB" then return 13, 10 end
  if item == "FAIRYFEATHER" and moveType == FAIRY then return 6, 5 end
end

-- The defender's item: whether its defence against this move is x1.5.
local function guards(env, item, physical, defender)
  if item == "ASSAULT_VEST" then return not physical end
  if item ~= "EVIOLITE" then return false end
  local mon = defender.mon or defender
  return env.canEvolve(tonumber(defender.species) or mon.species)
end

-- Damage.base(attacker, defender, move, opts).  Hurting itself in its
-- confusion is no move of the holder's, so only the defence counts there.
local function wrapBase(env)
  env.Patch.wrap(env.Damage, "base", "adv_items.items", function(original, attacker, defender, move, opts)
    local damage = original(attacker, defender, move, opts)
    local aItem, dItem = env.held(attacker), env.held(defender)
    if not aItem and not dItem then return damage end
    local moveType = tonumber(opts and opts.moveType) or tonumber(move.type) or 0
    local physical = env.isPhysical(moveType)
    if aItem and attacker ~= defender then
      local num, den = attackRatio(aItem, physical, moveType)
      if num then damage = scale(damage, num, den) end
    end
    if dItem and guards(env, dItem, physical, defender) then damage = scale(damage, 2, 3) end
    return damage
  end)
end

-- Expert Belt: known only once the matchup is, so on the final damage.
-- Fixed damage (Seismic Toss, Counter) is not raised.
local function wrapCalc(env)
  env.Patch.wrap(env.Damage, "calc", "adv_items.items", function(original, attacker, ...)
    local damage, info = original(attacker, ...)
    if damage > 0 and info and not info.fixed and not info.setDamage
        and (info.effectiveness or 1) > 1 and env.held(attacker) == "EXPERT_BELT" then
      damage = math.floor(damage * 6 / 5)
    end
    return damage, info
  end)
end

-- Raises the Speed of a Choice Scarf's holder; returns how to put it back.
local function scarfOn(env, battler)
  if env.held(battler) ~= "CHOICE_SCARF" then return nil end
  local row, key = battler.mon, "speed"
  if battler.expTransform and battler.expTransform.speed then
    row = battler.expTransform
  elseif row and not row.speed then
    key = "spe"
  end
  local speed = row and tonumber(row[key])
  if not speed then return nil end
  local raised = math.floor(speed * 3 / 2)
  local before = row[key]
  row[key] = raised
  return function() if row[key] == raised then row[key] = before end end
end

-- Runs fn(...) with the given battlers' Scarves counted, and always puts
-- the Speed back.  The engine's turn order reads the stat through a local
-- function, so the stat itself is raised, and only for as long as this.
local function newScarfScope(env)
  local running = false
  local function finish(undo, ok, ...)
    for _, f in ipairs(undo) do f() end
    running = false
    if not ok then error((...), 0) end
    return ...
  end
  return function(battlers, fn, ...)
    if running then return fn(...) end
    local undo = {}
    for _, b in ipairs(battlers) do undo[#undo + 1] = scarfOn(env, b) end
    if #undo == 0 then return fn(...) end
    running = true
    return finish(undo, pcall(fn, ...))
  end
end

local function wrapSpeed(env)
  local scoped = newScarfScope(env)
  for _, name in ipairs({ "planTurnActions", "planTurnFromActions" }) do
    env.Patch.wrap(env.Engine, name, "adv_items.scarf", function(original, st, ...)
      return scoped(env.battlers(st), original, st, ...)
    end)
  end
  env.Patch.wrap(env.Engine, "speedOf", "adv_items.scarf", function(original, battler, ...)
    return scoped({ battler }, original, battler, ...)
  end)
end

-- Life Orb costs its holder a tenth of its max HP, once per move used,
-- after the last target, when an attack landed (on a Substitute too).  Not
-- for a move Sheer Force traded the effect of.
local function lifeOrbCost(env, M)
  local ad, user = M.adapter, M.user
  if env.held(user) ~= "LIFE_ORB" or ad:hp(user) <= 0 or env.sheers(M) then return end
  ad:applyHpLoss(user, math.max(1, math.floor(ad:maxHp(user) / 10)))
  ad:sayText("STRINGID_PKMNHITWITHRECOIL", { atk = user })
  M.checkUserFaint = true
  M:tryFaintUser()
end

local function wrapTargets(env)
  env.Patch.wrap(env.Engine, "forEachTarget", "adv_items.items", function(original, M, body)
    local landed = false
    original(M, function(m)
      body(m)
      if (m.hitsLanded or 0) > 0 and m.target ~= m.user then landed = true end
    end)
    if landed then lifeOrbCost(env, M) end
  end)
end

-- env = { Damage, Engine, Patch, held(battler), isPhysical(type),
--         canEvolve(species), battlers(state), sheers(M) }
function HeldEffects.install(env)
  wrapBase(env)
  wrapCalc(env)
  wrapSpeed(env)
  wrapTargets(env)
end

return HeldEffects
