-- What the hidden abilities do at the end of the turn
-- (docs/dev/abilities-plan.md).  A rule answers true when it did something.
local TurnEnd = {}

-- The engine's word for each status (its Shed Skin says the same).
local STATUS_WORD = {
  PSN = "gText_Poison", TOX = "gText_Poison", SLP = "gText_Sleep", PAR = "gText_Paralysis",
  BRN = "gText_Burn", FRZ = "gText_Ice",
}
local STATS = { "attack", "defense", "speed", "spAtk", "spDef" }

local function part(ad, battler, share) return math.max(1, math.floor(ad:maxHp(battler) / share)) end

local function heals(env, ad, battler, ability, share)
  if ad:hp(battler) >= ad:maxHp(battler) then return false end
  ad:sayText("STRINGID_PKMNSXRESTOREDHPALITTLE2", { atk = battler, atkAbility = env.Abilities.id(ability) })
  ad:heal(battler, part(ad, battler, share))
  return true
end

local function hurts(env, ad, battler, ability)
  ad:say(("%s is hurt\nby its %s!"):format(env.name(ad, battler), (ability:gsub("_", " "))))
  ad:applyHpLoss(battler, part(ad, battler, 8))
  return true
end

-- One of the stats that `can` be moved, at random, or nil.
local function pick(ad, can)
  local fit = {}
  for _, stat in ipairs(STATS) do if can(stat) then fit[#fit + 1] = stat end end
  return #fit > 0 and fit[ad:roll(1, #fit)] or nil
end

local function cure(ad, battler)
  ad:clearStatus(battler)
  battler.expNightmare = nil
end

TurnEnd.RULES = {
  SOLAR_POWER = function(env, ad, battler)
    return env.weather(ad) == "SUN" and hurts(env, ad, battler, "SOLAR_POWER")
  end,
  ICE_BODY = function(env, ad, battler)
    return env.weather(ad) == "HAIL" and heals(env, ad, battler, "ICE_BODY", 16)
  end,
  DRY_SKIN = function(env, ad, battler)
    local weather = env.weather(ad)
    if weather == "RAIN" then return heals(env, ad, battler, "DRY_SKIN", 8) end
    return weather == "SUN" and hurts(env, ad, battler, "DRY_SKIN")
  end,
  HYDRATION = function(env, ad, battler)
    local status = ad:status(battler)
    if not status or env.weather(ad) ~= "RAIN" then return false end
    cure(ad, battler)
    ad:sayText("STRINGID_PKMNSXCUREDYPROBLEM", { scrActive = battler, scrActiveAbility = env.Abilities.id("HYDRATION"),
      buff1 = env.plainText(STATUS_WORD[status]) })
    return true
  end,
  MOODY = function(env, ad, battler)
    local stages = battler.stages
    local up = pick(ad, function(stat) return (stages[stat] or 0) < 6 end)
    local down = pick(ad, function(stat) return stat ~= up and (stages[stat] or 0) > -6 end)
    local how = { user = true, certain = true, allowPtr = true }
    if up then env.Secondary.changeStat(ad, battler, up, 2, how) end
    if down then env.Secondary.changeStat(ad, battler, down, -1, how) end
    return true
  end,
  -- Its own Berry, once eaten: a stolen or knocked off one is gone.
  HARVEST = function(env, ad, battler)
    local berry = tonumber(battler.expUsedHeldItem) or 0
    if (tonumber(battler.item) or 0) ~= 0 or berry == 0 or not env.isBerry(berry) then return false end
    if env.weather(ad) ~= "SUN" and ad:roll(0, 1) ~= 0 then return false end
    battler.item, battler.expUsedHeldItem = berry, nil
    env.Secondary.persistItem(battler, berry)
    ad:say(("%s harvested\nits %s!"):format(env.name(ad, battler), env.itemName(berry)))
    return true
  end,
  HEALER = function(env, ad, battler)
    local st = ad._st
    local partner = st.double and env.State.battler(st, env.State.PARTNER(env.State.idOf(battler)))
    if not partner or ad:isFainted(partner) or not ad:status(partner) or ad:roll(0, 9) > 2 then return false end
    cure(ad, partner)
    ad:say(("%s's HEALER\ncured %s!"):format(env.name(ad, battler), env.name(ad, partner)))
    return true
  end,
}

-- env = { Abilities, Secondary, State, Patch, ability(battler, adapter),
--         weather(adapter), name(adapter, battler), isBerry(item),
--         itemName(item), plainText(id) }
function TurnEnd.install(env)
  env.Patch.wrap(env.Abilities, "endTurn", "adv_items.turnend", function(original, ad, battler)
    local rule = battler and TurnEnd.RULES[env.ability(battler, ad)]
    if not rule then return original(ad, battler) end
    return ad:hp(battler) > 0 and rule(env, ad, battler) or false
  end)
end

return TurnEnd
