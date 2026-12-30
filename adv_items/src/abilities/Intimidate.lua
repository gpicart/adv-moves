-- Intimidate against a Pokemon with a hidden ability that has something to
-- say about it.  The engine asks its own abilities inside a function of its
-- own, so with one of ours in front the whole step is done here, in the
-- engine's order and words.
local Intimidate = {}

local TAG = "adv_items.intimidate"

-- They do not feel it.
local STOPS = { CLEAR_BODY = true, HYPER_CUTTER = true, WHITE_SMOKE = true, SCRAPPY = true }
-- With one of these in the battle the engine cannot do the step alone.
local OURS = { SCRAPPY = true, DEFIANT = true, CONTRARY = true, RATTLED = true }

local function anyOfOurs(ad)
  for _, battler in ipairs(ad:activeBattlers()) do
    if OURS[ad:abilityOf(battler)] then return true end
  end
  return false
end

local function misty(ad, foe)
  local side = ad:ownSide(foe)
  if not side or (side.expMistTurns or 0) <= 0 then return false end
  if not foe._statLoweredMsg then
    foe._statLoweredMsg = true
    ad:sayText("STRINGID_PKMNPROTECTEDBYMIST", { scrActive = foe })
  end
  return true
end

-- What it does about it, once its Attack went down.
local ANSWERS = { DEFIANT = { "attack", 2 }, RATTLED = { "speed", 1 } }

local function lower(env, ad, battler, foe, theirs)
  foe.stages.attack = (foe.stages.attack or 0) - 1
  ad:playAnim("general", "STATS_CHANGE", foe, foe, env.Secondary.statAnimArg("attack", -1))
  ad:sayText("STRINGID_PKMNCUTSATTACKWITH",
    { scrActive = battler, scrActiveAbility = env.Abilities.id("INTIMIDATE"), def = foe })
  local answer = ANSWERS[theirs]
  if answer then env.raise(ad, foe, theirs, answer[1], answer[2]) end
end

local function meet(env, ad, battler, foe)
  if not foe or ad:isFainted(foe) or (foe.substituteHP or 0) > 0 then return end
  local Abilities, theirs = env.Abilities, ad:abilityOf(foe)
  if STOPS[theirs] then
    ad:sayText("STRINGID_PREVENTEDFROMWORKING", { def = foe, defAbility = Abilities.id(theirs),
      scrActive = battler, buff1 = Abilities.name("INTIMIDATE") })
  elseif misty(ad, foe) then return
  elseif theirs == "CONTRARY" then
    env.Secondary.changeStat(ad, foe, "attack", -1, { allowPtr = true })
  elseif (foe.stages.attack or 0) > -6 then
    lower(env, ad, battler, foe, theirs)
  end
end

-- One Pokemon a call, as the engine's: it calls again until none is left.
local function run(env, ad)
  for _, battler in ipairs(ad:activeBattlers()) do
    if battler.expIntimidatePending and ad:abilityOf(battler) == "INTIMIDATE" then
      battler.expIntimidatePending = nil
      local double = ad._st and ad._st.double
      for _, foe in ipairs(double and ad:foesOf(battler) or { ad:foeOf(battler) }) do
        meet(env, ad, battler, foe)
      end
      return true
    end
  end
  return false
end

-- env = { Abilities, Secondary, Patch, raise }
function Intimidate.install(env)
  env.Patch.wrap(env.Abilities, "runIntimidate", TAG, function(original, ad)
    if not anyOfOurs(ad) then return original(ad) end
    return run(env, ad)
  end)
end

return Intimidate
