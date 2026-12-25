-- The split (src/Split.lua) on the engine's own Gen 3 battle modules, taken
-- from the pinned checkout (.upstream): the real damage formula with a
-- lopsided attacker (Attack 200, Sp. Atk 20) so the stat used shows in the
-- number, the real hit record Counter and Mirror Coat read, and the option.
package.path = "./?.lua;" .. (os.getenv("ENGINE") or ".upstream") .. "/?.lua;" .. package.path
local Types = require("src.core.game3.battle.types")
local Damage = require("src.core.game3.battle.damage")
local Hit = require("src.core.game3.battle.effects.hit")
local Engine = require("src.core.game3.battle.engine")
local Categories = require("adv_split.src.Categories")
local Split = require("adv_split.src.Split")
local Patch = require("adv_split.src.shared.Patch")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local on = true
-- Moves.get needs the ROM; a stand-in that knows the moves used here.
local ROWS = {
  [247] = { id = "SHADOW_BALL", numId = 247, power = 80, type = 7, effect = 0, category = "physical" },
  [242] = { id = "CRUNCH", numId = 242, power = 80, type = 17, effect = 0, category = "special" },
  [89] = { id = "EARTHQUAKE", numId = 89, power = 100, type = 4, effect = 0, category = "physical" },
  [53] = { id = "FLAMETHROWER", numId = 53, power = 95, type = 10, effect = 0, category = "special" },
}
local Moves = {
  get = function(id)
    local r = ROWS[tonumber(id) or 0]
    if not r then error("no row") end
    local c = {}; for k, v in pairs(r) do c[k] = v end
    return c
  end,
  numForName = function(name)
    for n, r in pairs(ROWS) do if r.id == name then return n end end
  end,
}
local engineIsPhysical = Types.isPhysical
-- The move's whole run, as the engine's resolveMove would do it: a probe
-- put in first, so the mod's scope wraps it.
local seen
Engine.resolveMove = function(_, _, moveId)
  seen = Types.isPhysical(ROWS[moveId].type)
  if moveId == 89 then error("boom") end
end
Split.install({
  Types = Types, Damage = Damage, Hit = Hit, Engine = Engine, Moves = Moves,
  Categories = Categories, Patch = Patch, enabled = function() return on end,
})

local function mon(attack, spAtk)
  return { level = 50, attack = attack, defense = 100, spAtk = spAtk, spDef = 100, hp = 150, maxHp = 150,
    speed = 50 }
end
local function battler(m, side) return { mon = m, side = side, stages = {}, type1 = 0, type2 = 0 } end
local strong = battler(mon(200, 20), "player")   -- hits hard with Attack only
local target = battler(mon(100, 100), "enemy")

local function base(num, opts)
  return Damage.base(strong, target, ROWS[num], opts or {})
end

-- Which stat answers.
local shadowSplit, crunchSplit, eqSplit, flameSplit = base(247), base(242), base(89), base(53)
on = false
local shadowType, crunchType, eqType, flameType = base(247), base(242), base(89), base(53)
on = true
check(shadowSplit < shadowType, ("Shadow Ball uses Sp. Atk with the split (%d < %d)"):format(shadowSplit, shadowType))
check(crunchSplit > crunchType, ("Crunch uses Attack with the split (%d > %d)"):format(crunchSplit, crunchType))
check(eqSplit == eqType, "Earthquake is untouched")
check(flameSplit == flameType, "Flamethrower is untouched")
check(shadowSplit <= flameSplit, "Shadow Ball sits with the special moves")

-- Reflect and Light Screen follow the move.
local noScreen = base(242)
check(base(242, { reflect = true }) < noScreen, "Reflect halves Crunch")
check(base(242, { lightScreen = true }) == noScreen, "Light Screen leaves Crunch alone")
check(base(247, { lightScreen = true }) < base(247), "Light Screen halves Shadow Ball")
check(base(247, { reflect = true }) == base(247), "Reflect leaves Shadow Ball alone")

-- Burn halves physical moves only: Crunch now, Shadow Ball no more.
strong.status = "BRN"
local crunchBurnt, shadowBurnt = base(242), base(247)
strong.status = nil
check(crunchBurnt < crunchSplit, ("burn halves Crunch (%d < %d)"):format(crunchBurnt, crunchSplit))
check(shadowBurnt == shadowSplit, "burn leaves Shadow Ball")

-- Stages: +2 Attack helps Crunch, not Shadow Ball.
strong.stages.attack = 2
check(base(242) > crunchSplit, "+2 Attack raises Crunch")
check(base(247) == shadowSplit, "+2 Attack leaves Shadow Ball")
strong.stages.attack = 0

-- Confusion's self-hit (a stand-in move without a number) keeps the type rule.
local confused = Damage.base(strong, strong, { power = 40, type = 0, effect = 0 }, {})
on = false
check(confused == Damage.base(strong, strong, { power = 40, type = 0, effect = 0 }, {}), "self-hit unchanged")
on = true

-- Outside any move the engine answers by type, as before.
check(Types.isPhysical(7) == engineIsPhysical(7) and Types.isPhysical(17) == engineIsPhysical(17),
  "no move, no change")

-- The hit record: Counter reads lastPhysicalDamageTaken, Mirror Coat
-- lastSpecialDamageTaken.  dealDamage needs only a little of a battle.
local function hit(num, info)
  local victim = { side = "enemy", id = 1 }
  local ad = {
    hpOf = 100,
    hp = function(self) return self.hpOf end,
    applyHpLoss = function(self, _, n) self.hpOf = self.hpOf - n end,
    maxHp = function() return 100 end,
    sayText = function() end, playAnim = function() end,
  }
  local M = { adapter = ad, user = { side = "player", id = 0 }, target = victim, move = ROWS[num],
    anim = { hits = {} }, st = {} }
  victim.substituteHP = info and info.substitute
  Hit.dealDamage(M, 30, info)
  return victim, M
end
local v = hit(242)
check(v.lastPhysicalDamageTaken == 30 and v.lastSpecialDamageTaken == nil, "Crunch is a physical hit: Counter")
v = hit(247)
check(v.lastSpecialDamageTaken == 30 and v.lastPhysicalDamageTaken == nil, "Shadow Ball is a special hit: Mirror Coat")
v = hit(242, { physical = false })
check(v.lastPhysicalDamageTaken == 30, "a type answer worked out before the call is replaced")

-- A frozen target thaws with M.specialHit and a Fire move (the engine's own
-- check): a physical hit counts too, one a Substitute took does not.
local function thaws(...) return select(2, hit(...)).specialHit == true end
check(thaws(242) and thaws(247), "a hit of either category can thaw")
check(not thaws(242, { substitute = 50 }), "not through a Substitute")

on = false
v = hit(242)
check(v.lastSpecialDamageTaken == 30, "SPLIT off: Crunch is special again")
on = true

-- A scope opened by a move covers what runs inside it (Hustle, the OHKO
-- record), and closes even when the inside fails.
Engine.resolveMove(strong, target, 242)
check(seen == true, "inside Crunch's run, physical")
Engine.resolveMove(strong, target, 247)
check(seen == false, "inside Shadow Ball's run, special")
check(not pcall(Engine.resolveMove, strong, target, 89), "a failing move still fails")
check(Split.depth() == 0, "and leaves no scope open")
check(Split.answer(ROWS[247]) == "special" and Split.answer(ROWS[89]) == false, "answers")
check(Split.depth() == 0, "no scope left open")

print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
