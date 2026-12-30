-- The hidden abilities that answer a hit or a change of stat stages
-- (src/abilities/StageRules, HitAnswers, Drain) on stand-in engine modules.
-- Real battles are the driver's job (tests/drivers/ability_answers.lua).
package.path = "./?.lua;" .. package.path
local folder = "adv_items.src.abilities."
local Stages = require(folder .. "StageRules")
local Answers = require(folder .. "HitAnswers")
local Drain = require(folder .. "Drain")
local Patch = require("adv_items.src.shared.Patch")
local t = require("shared.tests.kit").new()
local function same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local DARK, WATER = 17, 11
local CONTACT = 1

local function newAdapter(w)
  local ad = { said = {} }
  ad.roll = function() return w.dice or 0 end
  ad.abilityOf = function(_, b) return b.ability end
  ad.hp = function(_, b) return b.hp end
  ad.maxHp = function() return 100 end
  ad.isFainted = function(_, b) return b.hp <= 0 end
  ad.applyHpLoss = function(_, b, n) b.hp = b.hp - n end
  ad.activeBattlers = function() return w.all end
  ad.partyMons = function() return w.left end
  ad.foeSide = function() return w.side end
  ad.say = function(self, text) self.said[#self.said + 1] = text end
  ad.sayText = ad.say
  return ad
end

local function world()
  local w = { Patch = Patch, all = {}, left = { true }, side = {} }
  w.ability = function(b) return b.ability end
  w.name = function(_, b) return b.name end
  w.show = function() end
  w.sheers = function() return false end
  w.Abilities = { id = function(key) return key end, onDamage = function() return "engine" end,
    applyStatus = function(_, _, victim, status) victim.status = status end, synchronize = function() end }
  w.Secondary = {
    statName = function(stat) return stat:upper() end,
    multiStatAnim = function(_, _, _, delta) return delta end,
    set = function(M, effect) w.stole = { M.user, M.target, effect } end,
    changeStat = function(_, b, stat, delta)
      b.stages[stat] = (b.stages[stat] or 0) + delta
      return "worked"
    end,
  }
  w.Engine = {
    forEachTarget = function(M, body) return body(M) end, moveEndLite = function() end,
    resolveMove = function(user) user.flinched = nil end, hasLivingMons = function(party) return #party > 0 end,
    resolveTarget = function(_, _, _, _, id) return id end, lightningRodTook = function() return false end,
    turnOrderNum = function(_, id) return id end,
  }
  w.Hit = { dealDamage = function(_, damage) return damage end }
  w.Moves = { get = function(move) return move end }
  w.State = { battler = function(st, id) return st[id] end, idOf = function(b) return b.id end }
  w.ad = newAdapter(w)
  for _, module in ipairs({ Stages, Answers, Drain }) do module.install(w) end
  return w
end

local function mon(ability, side)
  return { ability = ability, side = side, name = side, hp = 50, stages = {}, mon = { moves = { 33 } } }
end

local function testStages()
  local w = world()
  local function lower(ability, flags, mover)
    local b = mon(ability, "foe")
    w.Engine.forEachTarget({ user = mon(nil, mover or "me") }, function()
      w.Secondary.changeStat(w.ad, b, "defense", -1, flags or {})
    end)
    return b.stages
  end
  same(lower("CONTRARY").defense, 1, "Contrary")
  same(lower("BIG_PECKS").defense, nil, "Big Pecks")
  same(lower("BIG_PECKS", { user = true }).defense, -1, "Big Pecks, its own doing")
  same(lower("DEFIANT").attack, 2, "Defiant")
  same(lower("DEFIANT", nil, "foe").attack, nil, "Defiant, its partner's doing")
  same(lower("DEFIANT", { user = true }).attack, nil, "Defiant, its own doing")
  same(w.Secondary.multiStatAnim(w.ad, mon("CONTRARY"), {}, -1), 1, "Contrary's picture")
end

local function testFlinch()
  local w = world()
  local user = mon("STEADFAST", "me")
  user.flinched = true
  w.Engine.resolveMove(user)
  w.Engine.moveEndLite({ user = user, adapter = w.ad })
  same(user.stages.speed, 1, "Steadfast")
  w.Engine.resolveMove(user)
  w.Engine.moveEndLite({ user = user, adapter = w.ad })
  same(user.stages.speed, 1, "Steadfast, no flinch")
end

-- One hit on a Pokemon with `ability`; `more` goes over the move.
local function hit(w, ability, more)
  local user, target = mon(more.own, "me"), mon(ability, "foe")
  target.hp = more.left or 50
  user.item, w.all = more.item, { user, target, more.other }
  local M = { adapter = w.ad, user = user, target = target, targetDamaged = true, mnum = 33, opts = {},
    specialHit = more.special, move = { type = more.type or 0, flags = more.flags or CONTACT },
    tryFaintUser = function() end }
  w.Hit.dealDamage(M, 5, { critical = more.critical })
  w.Abilities.onDamage(M)
  return target, user
end

local function testHit()
  local w = world()
  same(hit(w, "RATTLED", { type = DARK }).stages.speed, 1, "Rattled")
  same(hit(w, "RATTLED", {}).stages.speed, nil, "Rattled, a Normal move")
  same(hit(w, "JUSTIFIED", { type = DARK }).stages.attack, 1, "Justified")
  same(hit(w, "WEAK_ARMOR", {}).stages.speed, 2, "Weak Armor")
  same(hit(w, "WEAK_ARMOR", { special = true }).stages.speed, nil, "Weak Armor, a special move")
  same(hit(w, "ANGER_POINT", { critical = true }).stages.attack, 6, "Anger Point")
  same(hit(w, "ANGER_POINT", {}).stages.attack, nil, "Anger Point, an ordinary hit")
  same(select(2, hit(w, "AFTERMATH", { left = 0 })).hp, 25, "Aftermath")
  same(select(2, hit(w, "AFTERMATH", { left = 0, flags = 0 })).hp, 50, "Aftermath, no contact")
  same(select(2, hit(w, "AFTERMATH", { left = 0, other = mon("DAMP") })).hp, 50, "Aftermath and Damp")
  local holder, thief = hit(w, "PICKPOCKET", { item = 7 })
  t.check(w.stole and w.stole[1] == holder and w.stole[2] == thief, "Pickpocket steals from the attacker")
  w.dice = 9
  same(select(2, hit(w, "CURSED_BODY", {})).expDisabledMove, nil, "Cursed Body, seven times in ten")
end

local function testHitting()
  local w = world()
  same(hit(w, nil, { own = "POISON_TOUCH" }).status, "PSN", "Poison Touch")
  same(hit(w, "SHIELD_DUST", { own = "POISON_TOUCH" }).status, nil, "Poison Touch and Shield Dust")
  same(select(2, hit(w, nil, { own = "MOXIE", left = 0 })).stages.attack, 1, "Moxie")
  same(select(2, hit(w, nil, { own = "MOXIE" })).stages.attack, nil, "Moxie, nobody fainted")
  w.left = {}
  same(select(2, hit(w, nil, { own = "MOXIE", left = 0 })).stages.attack, nil, "Moxie, the last foe")
end

local function testDrain()
  local w = world()
  local st = { double = true }
  for id = 0, 3 do st[id] = mon(nil, id % 2 == 0 and "me" or "foe"); st[id].id = id end
  local function target(move) return w.Engine.resolveTarget(st, w.ad, st[0], move, 1) end
  local gun = { type = WATER, target = 0 }
  same(target(gun), 1, "nobody draws it")
  st[3].ability = "STORM_DRAIN"
  same(target(gun), 3, "Storm Drain does")
  same(target({ type = WATER, target = 8 }), 1, "not a move on both")
  same(target({ type = DARK, target = 0 }), 1, "nor any other type")
  w.side.expFollowMeId = 1
  same(target(gun), 1, "Follow Me goes first")
end

for _, test in ipairs({ testStages, testFlinch, testHit, testHitting, testDrain }) do test() end
t.finish()
