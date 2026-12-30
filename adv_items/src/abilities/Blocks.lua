-- The hidden abilities that stop a status move before it does anything:
-- Overcoat and the powders, Leaf Guard and a status in sunshine, and a foe of
-- the Dark type in front of Prankster (docs/dev/abilities-plan.md).
local folder = (...):gsub("[^.]+$", "")
local Traits = require(folder .. "MoveTraits")

local Blocks = {}

local TAG = "adv_items.blocks"
local DARK = 17

local function leafy(env, ad, battler)
  return env.ability(battler, ad) == "LEAF_GUARD" and env.weather(ad) == "SUN"
end

-- Telepathy: its partner's attacks do not reach it.
local function safeFromFriend(env, ad, user, target)
  if target == user or target.side ~= user.side or env.ability(target, ad) ~= "TELEPATHY" then return nil end
  return env.name(ad, target) .. "'s TELEPATHY\nkeeps it out of the way!"
end

-- The line for a move that is stopped, or nil: the text and what fills it.
local function stops(env, M)
  local ad, user, target, move = M.adapter, M.user, M.target, M.move
  if not target then return nil end
  if not Traits.isStatus(move) then return safeFromFriend(env, ad, user, target) end
  if target == user or not Traits.aimed(move) then
    if Traits.rests(move) and leafy(env, ad, user) then return "fail" end
    return nil
  end
  local theirs = env.ability(target, ad)
  if (theirs == "OVERCOAT" and Traits.powder(move)) or (Traits.givesStatus(move) and leafy(env, ad, target)) then
    env.show(ad, target, theirs)
    return "STRINGID_PKMNSXBLOCKSY",
      { def = target, defAbility = env.Abilities.id(theirs), currentMove = M.moveName }
  end
  if target.side ~= user.side and env.ability(user, ad) == "PRANKSTER" and ad:hasType(target, DARK) then
    return "STRINGID_ITDOESNTAFFECT", { def = target }
  end
end

local function stopped(M, text, fill)
  M:attackString()
  M:ppReduce()
  if text == "fail" then M.adapter:sayFail()
  elseif fill then M.adapter:sayText(text, fill)
  else M.adapter:say(text) end
  M.anim.statusOnly, M.anim.missed, M.noEffect = true, true, true
end

-- Leaf Guard against what gives a status by the way: a hit's added effect,
-- an ability on contact, a held orb.  Effect Spore is a powder too.
local function wrapStatuses(env)
  env.Patch.wrap(env.Adapter, "new", TAG, function(original, ...)
    local ad = original(...)
    env.Patch.wrap(ad, "canApplyStatus", TAG, function(own, self, battler, ...)
      if battler and leafy(env, self, battler) then return false, "ability" end
      return own(self, battler, ...)
    end)
    return ad
  end)
  env.Patch.wrap(env.Abilities, "applyStatus", TAG, function(original, ad, holder, victim, ...)
    if victim and leafy(env, ad, victim) then return false end
    local spores = holder and env.ability(holder, ad) == "EFFECT_SPORE"
    if spores and victim and env.ability(victim, ad) == "OVERCOAT" then return false end
    return original(ad, holder, victim, ...)
  end)
end

-- env = { Engine, Adapter, Abilities, Patch, weather(adapter),
--         ability(battler, adapter), name(adapter, battler),
--         show(adapter, battler, ability) }
function Blocks.install(env)
  env.Patch.wrap(env.Engine, "forEachTarget", TAG, function(original, M, body)
    return original(M, function(m)
      local text, fill = stops(env, m)
      if text then return stopped(m, text, fill) end
      return body(m)
    end)
  end)
  wrapStatuses(env)
end

return Blocks
