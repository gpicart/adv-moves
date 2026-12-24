-- What the new moves' rules use to act in battle: thin names over the
-- engine's own functions, so abilities, Mist, Substitute and the texts
-- behave as with the game's moves.  `M` is the engine's move in progress
-- (M.user, M.target, M.st, M.adapter, M.move).
local Fx = {}

local function secondary() return require("src.core.game3.battle.effects.secondary") end

-- Raises or lowers a stage ("attack", "defense", "speed", "spAtk",
-- "spDef", "accuracy", "evasion") with its animation and text.
-- A user's own drop cannot be stopped by Mist, Clear Body...
function Fx.stage(M, who, stat, delta)
  return secondary().changeStat(M.adapter, who, stat, delta,
    { allowPtr = true, user = who == M.user, certain = who == M.user })
end

-- A second added effect on the target, `percent` of the time ("FLINCH",
-- "BURN", "FREEZE", "PARALYSIS", "POISON", "CONFUSION", "SPD_MINUS_1"...:
-- the names of the engine's effects/secondary.lua).  Shield Dust and
-- Serene Grace count.
function Fx.chance(M, effect, percent)
  local before = M.move.secondaryChance
  M.move.secondaryChance = percent
  local landed = secondary().withChance(M, effect, false, false)
  M.move.secondaryChance = before
  return landed
end

-- The user gets back num/den of the damage it did (Liquid Ooze hurts it).
function Fx.drain(M, num, den)
  local ad, user, target = M.adapter, M.user, M.target
  local amount = math.max(1, math.floor((M.hpDealt or 0) * num / den))
  if ad:abilityOf(target) == "LIQUID_OOZE" then
    ad:applyHpLoss(user, amount)
    ad:sayText("STRINGID_ITSUCKEDLIQUIDOOZE")
    M:tryFaintUser()
    return
  end
  ad:heal(user, amount)
  ad:sayText("STRINGID_PKMNENERGYDRAINED", { def = target })
end

-- The move fails before anything happens: "But it failed!".
function Fx.fail(M)
  M:attackString()
  M:ppReduce()
  M.failed = true
  M.anim.missed = true
  M.adapter:sayFail()
end

-- A stand-in for a battler in the damage formula (a rule's `battlers`):
-- `mon` fields (attack, defense, spAtk, spDef) and stages read from the
-- tables given, everything else from the battler.
function Fx.view(battler, mon, stages)
  local own = battler.mon or battler
  return setmetatable({
    mon = setmetatable(mon or {}, { __index = own }),
    stages = setmetatable(stages or {}, { __index = battler.stages or {} }),
  }, { __index = battler })
end

return Fx
