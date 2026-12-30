-- The hidden abilities that answer a change of stat stages: Contrary,
-- Defiant, Big Pecks and Steadfast (docs/dev/abilities-plan.md); and how
-- any other one raises a stat of its own.
local StageRules = {}

local TAG = "adv_items.stages"

-- "X's MOXIE raised its ATTACK!", if there is room for it.
local function raiser(env)
  return function(ad, battler, ability, stat, amount)
    if (battler.stages[stat] or 0) >= 6 then return false end
    env.Secondary.changeStat(ad, battler, stat, amount, { user = true, certain = true, allowPtr = true, noMsg = true })
    ad:say(("%s's %s\n%s its %s!"):format(env.name(ad, battler), ability:gsub("_", " "),
      amount > 1 and "sharply raised" or "raised", env.Secondary.statName(stat)))
    return true
  end
end

-- The same change the other way.  What was its own doing nothing stops.
local function turned(flags)
  local out = {}
  for key, value in pairs(flags or {}) do out[key] = value end
  if out.user then out.certain = true end
  return out
end

local function pecks(env, ad, battler, flags)
  if flags.allowPtr then
    env.show(ad, battler, "BIG_PECKS")
    ad:sayText("STRINGID_PKMNSXPREVENTSYLOSS", { scrActive = battler,
      scrActiveAbility = env.Abilities.id("BIG_PECKS"), buff1 = env.Secondary.statName("defense") })
  end
  return "blocked"
end

-- `lowersIt`: whether a foe of the battler is the one moving.
local function change(env, original, lowersIt, ad, battler, stat, delta, flags)
  local ability = battler and env.ability(battler, ad)
  if ability == "CONTRARY" then
    env.show(ad, battler, ability)
    return original(ad, battler, stat, -delta, turned(flags))
  end
  local by = flags or {}
  local cut = delta < 0 and not by.user and not by.certain
  if ability == "BIG_PECKS" and cut and stat == "defense" then return pecks(env, ad, battler, by) end
  local did = original(ad, battler, stat, delta, flags)
  if ability == "DEFIANT" and cut and did == "worked" and lowersIt(battler) then
    env.show(ad, battler, ability)
    env.raise(ad, battler, "DEFIANT", "attack", 2)
  end
  return did
end

local function wrapChanges(env)
  local moving  -- a move sent back changes its user half way
  env.Patch.wrap(env.Engine, "forEachTarget", TAG, function(original, M, body)
    local before = moving
    moving = M
    local ok, err = pcall(original, M, body)
    moving = before
    if not ok then error(err, 0) end
  end)
  local function lowersIt(battler) return not moving or moving.user.side ~= battler.side end
  env.Patch.wrap(env.Secondary, "changeStat", TAG, function(original, ...)
    return change(env, original, lowersIt, ...)
  end)
  env.Patch.wrap(env.Secondary, "multiStatAnim", TAG, function(original, ad, battler, stats, delta, opts)
    if env.ability(battler, ad) == "CONTRARY" then delta = -delta end
    return original(ad, battler, stats, delta, opts)
  end)
end

-- The engine takes the flinch off as it says so, and then ends the move in
-- its short way: a flinch there before and gone by then is one that it felt.
local function wrapFlinch(env)
  env.Patch.wrap(env.Engine, "resolveMove", TAG, function(original, user, ...)
    if type(user) == "table" then user.advFlinched = user.flinched end
    return original(user, ...)
  end)
  env.Patch.wrap(env.Engine, "moveEndLite", TAG, function(original, M)
    local user, ad = M.user, M.adapter
    if user.advFlinched and not user.flinched and env.ability(user, ad) == "STEADFAST" then
      env.raise(ad, user, "STEADFAST", "speed", 1)
    end
    user.advFlinched = nil
    return original(M)
  end)
end

-- env = { Abilities, Engine, Secondary, Patch, ability(battler, adapter),
--         name(adapter, battler), show(adapter, battler, ability) }; adds env.raise(adapter, battler,
--         ability, stat, amount).
function StageRules.install(env)
  env.raise = raiser(env)
  wrapChanges(env)
  wrapFlinch(env)
end

return StageRules
