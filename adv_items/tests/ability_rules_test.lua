-- The hidden abilities of coming in and leaving, and the ones that bend a
-- rule (src/abilities/EntryRules, BerryRules, MagicGuard, BendRules) on
-- stand-in engine modules.  Real battles are the driver's job
-- (tests/drivers/ability_rules.lua, ability_doubles.lua).
package.path = "./?.lua;" .. package.path
local folder = "adv_items.src.abilities."
local Traits = require(folder .. "MoveTraits")
local Entry = require(folder .. "EntryRules")
local Berries = require(folder .. "BerryRules")
local Guard = require(folder .. "MagicGuard")
local Bend = require(folder .. "BendRules")
local Patch = require("adv_items.src.shared.Patch")
local t = require("shared.tests.kit").new()
local function same(got, want, msg)
  t.check(got == want, ("%s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local GROWL, TACKLE, SURF = 45, 33, 57
local ROWS = {
  [GROWL] = { numId = GROWL, power = 0, type = 0, flags = 4 },
  [TACKLE] = { numId = TACKLE, power = 40, type = 0, effect = 0 },
  [SURF] = { numId = SURF, power = 95, type = 11, effect = 0 },
}

local function newAdapter(w)
  local ad = { _st = w.st, said = {} }
  ad.isFainted = function(_, b) return b.hp <= 0 end
  ad.maxHp = function() return 90 end
  ad.applyHpLoss = function(_, b, n) b.hp = b.hp - n return n end
  ad.ownSide = function(_, b) return w.sides[b.side] end
  ad.say = function(self, text) self.said[#self.said + 1] = text end
  ad.sayText = ad.say
  ad.prepareFaintStep = function() end
  return ad
end

local function engineSide(w)
  w.Abilities = { id = function(key) return key end, switchIn = function() return "engine" end,
    switchOut = function() return "engine" end, onDamage = function() return "engine" end }
  w.Adapter = { new = function() return newAdapter(w) end }
  w.Damage = { base = function(a, d) return 10 + a.stages.attack - d.stages.defense end,
    calc = function() return 100, {} end }
  w.Engine = { forEachTarget = function(M, body) return body(M) end,
    switchInEffects = function(_, _, _, opts) return opts.spikes end }
  w.HeldItems = { HOLD = { ATTACK_UP = 15, SP_DEFENSE_UP = 19, CRITICAL_UP = 20, RANDOM_STAT_UP = 21 },
    of = function(b) return b.effect, 4, 1 end }
  w.Hit = { run = function(M) M.adapter:applyHpLoss(M.user, 7) end }
  w.Secondary = { set = function() return "engine" end }
  w.Status = { tickChip = function() return "engine" end }
  w.Turns = { collectEvents = function(fn) return fn() end }
  w.Special = { transform = function(ctx)
    ctx.user.transformed, ctx.user.ability = true, ctx.target.ability
  end }
end

local function world()
  local w = { Patch = Patch, st = {}, sides = { me = {}, foe = {} },
    Effect = { HIDDEN_POWER = 135, BRICK_BREAK = 186 }, OHKO = 38 }
  w.ability = function(b) return b.ability end
  w.battlers = function(st) return { st[0], st[1], st[2], st[3] } end
  w.name = function(_, b) return b.side end
  w.show = function() end
  w.itemName = function() return "ITEM" end
  w.isBerry = function() return true end
  w.adapter = function() return w.ad end
  w.Types = { name = tostring, typeCalc = function(kind) return nil, nil, kind == 11 and 2 or 1 end }
  w.Moves = { get = function(n) return ROWS[n] end }
  w.State = { idOf = function(b) return b.id end, battler = function(st, id) return st[id] end,
    isPresent = function(st, id) return st[id] ~= nil end, PARTNER = function(id) return (id + 2) % 4 end,
    isFainted = function(b) return b.hp <= 0 end, heal = function(b, n) b.hp = b.hp + n end }
  engineSide(w)
  for _, module in ipairs({ Entry, Berries, Guard, Bend }) do module.install(w) end
  w.ad = w.Adapter.new()
  for id = 0, 1 do
    w.st[id] = { id = id, side = id == 0 and "me" or "foe", hp = 30, stages = { attack = 0, defense = 0 },
      type1 = 3, mon = { moves = { TACKLE } } }
  end
  return w, w.st[0], w.st[1]
end

local function testEntry()
  local w, me, foe = world()
  me.ability = "FRISK"
  same(w.Abilities.switchIn(w.ad, me), false, "Frisk, nothing to find")
  foe.item = 7
  same(w.Abilities.switchIn(w.ad, me), true, "Frisk")
  me.ability = "ANTICIPATION"
  same(w.Abilities.switchIn(w.ad, me), false, "Anticipation, nothing to fear")
  foe.mon.moves[2] = SURF
  same(w.Abilities.switchIn(w.ad, me), true, "Anticipation")
  me.ability = "IMPOSTER"
  w.Abilities.switchIn(w.ad, me)
  t.check(me.transformed, "Imposter")
  me.ability = "REGENERATOR"
  w.Abilities.switchOut(w.ad, me)
  w.Abilities.switchOut(w.ad, me)
  same(me.hp, 60, "Regenerator, once")
end

local function testBerries()
  local w, me, foe = world()
  me.effect = 15
  same(select(2, w.HeldItems.of(me, "residual", w.st)), 4, "a Berry at a quarter")
  me.ability = "GLUTTONY"
  same(select(2, w.HeldItems.of(me, "residual", w.st)), 2, "Gluttony, at half")
  foe.ability = "UNNERVE"
  same(w.HeldItems.of(me, "residual", w.st), 0, "Unnerve")
  same(w.HeldItems.of(me, "damage", w.st), 15, "only when it would be eaten")
end

local function testGuard()
  local w, me, foe = world()
  me.ability, foe.ability = "MAGIC_GUARD", "ROUGH_SKIN"
  w.Hit.run({ user = me, target = foe, adapter = w.ad, mnum = 26 })
  same(me.hp, 30, "a crash")
  w.Hit.run({ user = me, target = foe, adapter = w.ad, mnum = 165 })
  same(me.hp, 23, "Struggle")
  same(w.Secondary.set({ user = me, adapter = w.ad, mnum = 36 }, "RECOIL_25"), false, "a recoil")
  same(w.Abilities.onDamage({ user = me, target = foe, adapter = w.ad }), false, "Rough Skin")
  same(w.Engine.switchInEffects(w.st, w.ad, me, { spikes = true }), false, "Spikes")
  same(#w.Status.tickChip(me, w.ad), 0, "a poison")
  me.expSeeded = true
  w.Turns.collectEvents(function()
    w.ad:prepareFaintStep(me, "leech_seed")
    same(me.expSeeded, nil, "Leech Seed is not there for its step")
  end)
  same(me.expSeeded, true, "and is back after it")
end

local function testUnaware()
  local w, me, foe = world()
  me.stages.attack, foe.stages.defense = 6, 2
  same(w.Damage.base(me, foe, {}), 14, "the stages count")
  foe.ability = "UNAWARE"
  same(w.Damage.base(me, foe, {}), 8, "Unaware, the one hit")
  me.ability, foe.ability = "UNAWARE", nil
  same(w.Damage.base(me, foe, {}), 16, "Unaware, the one that hits")
  same(foe.stages.defense, 2, "as they were")
end

-- What the move finds in its way.
local function testInfiltrator()
  local w, me, foe = world()
  me.ability, foe.substituteHP, w.sides.foe.expReflectTurns = "INFILTRATOR", 20, 3
  local M = { user = me, target = foe, adapter = w.ad, move = ROWS[TACKLE], opts = {} }
  w.Engine.forEachTarget(M, function()
    t.check(not foe.substituteHP and not w.sides.foe.expReflectTurns, "Infiltrator finds nothing in its way")
  end)
  t.check(foe.substituteHP == 20 and w.sides.foe.expReflectTurns == 3, "and leaves it up")
end

local function testProteanAndBounce()
  local w, me, foe = world()
  me.ability, foe.ability = "PROTEAN", "MAGIC_BOUNCE"
  local M = setmetatable({ user = me, target = foe, adapter = w.ad, move = ROWS[GROWL], opts = {} },
    { __index = { attackString = function() end, sayId = function() end } })
  w.Engine.forEachTarget(M, function() t.check(foe.expMagicCoat, "Magic Bounce waits for Growl") end)
  same(me.type1, 0, "Protean")
  same(foe.expMagicCoat, nil, "Magic Bounce does not stay")
  same(M.move, ROWS[GROWL], "and the move is the move")
  me.advProtean, me.type1 = nil, 3
  M.move = { numId = 118, effect = 83, type = 0 }
  w.Engine.forEachTarget(M, function() end)
  same(me.type1, 3, "Protean waits for the move Metronome uses")
  t.check(Traits.seenByCoat({ numId = 191 }) and not Traits.seenByCoat({ numId = 144 }), "Spikes, not Transform")
end

local function testFriend()
  local w, me, foe = world()
  w.st[3] = { id = 3, side = "foe", hp = 5, ability = "FRIEND_GUARD" }
  same(w.Damage.calc(me, foe, {}, { adapter = w.ad }), 100, "Friend Guard, a single battle")
  w.st.double = true
  same(w.Damage.calc(me, foe, {}, { adapter = w.ad }), 75, "Friend Guard")
end

for _, test in ipairs({ testEntry, testBerries, testGuard, testUnaware, testInfiltrator, testProteanAndBounce,
  testFriend }) do test() end
t.finish()
