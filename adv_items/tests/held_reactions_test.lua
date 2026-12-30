-- The Choice lock, Assault Vest, Focus Sash and Rocky Helmet
-- (src/HeldReactions.lua) on stand-in engine modules.  Real battles are the
-- driver's job (tests/drivers/item_reactions.lua).
package.path = "./?.lua;" .. package.path
local HeldReactions = require("adv_items.src.HeldReactions")
local Spent = require("adv_items.src.Spent")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

-- Items are their own names here; moves 100 and up are status moves.
local function world()
  local w = { said = {} }
  w.Commands = { selectionError = function(_, slot) return w.native and w.native[slot] end }
  w.Engine = { moveLimitations = function() return {} end }
  w.HeldItems = { rollFocusBand = function() return false end, focusBandMessage = function() end }
  w.AdjustRs = { adjust = function(M, target)
    local bands = M._rsAdjustmentBands
    if w.HeldItems.rollFocusBand(w.ad, target) then bands[target] = true end
    return bands[target]
  end }
  w.Secondary = { persistItem = function(b, item) b.mon.item = item end }
  w.State = { makeBattler = function(mon) return { mon = mon, item = mon.item } end,
    partyMon = function(b) return b.mon end }
  w.Abilities = { onDamage = function() return false end }
  w.ad = { hp = function(_, b) return b.hp end, maxHp = function() return 60 end,
    ownSide = function() return w.side end, abilityOf = function(_, b) return b.ability end,
    applyHpLoss = function(_, b, n) b.hp = b.hp - n end,
    say = function(_, text) w.said[#w.said + 1] = text end }
  w.side = {}
  local env = { Patch = Patch, held = function(b) return b.item end, name = function() return "X" end,
    isStatus = function(mv) return mv >= 100 end, moveNumber = tonumber, moveName = tostring,
    text = function(_, fill) return "only " .. fill.currentMove end, menuBattler = function(st) return st.me end }
  for k, v in pairs(w) do env[k] = env[k] or v end
  env.use = Spent.install(env)
  HeldReactions.install(env)
  return w
end

local function testLock()
  local hook
  HeldReactions.installLock({ wrap = function(_, _, fn) hook = fn end })
  local function ask(item, trigger)
    return (hook(function() return "NATIVE" end, { item = item, trigger = trigger }))
  end
  same(ask("CHOICE_SPECS", "check"), "HELD_CHOICE_BAND", "Specs lock")
  same(ask("CHOICE_SCARF", "check"), "HELD_CHOICE_BAND", "the Scarf locks")
  same(ask("CHOICE_SPECS", "damage"), "NATIVE", "without Choice Band's Attack")
  same(ask("LEFTOVERS", "check"), "NATIVE", "other items answer for themselves")
end

local function testMenu()
  local w = world()
  local me = { item = "CHOICE_SCARF", mon = { moves = { 1, 2, 100 }, pp = { 5, 5, 5 } } }
  local function err(slot) return w.Commands.selectionError({ me = me }, slot) end
  same(err(2), nil, "free before the first move")
  me.choicedMove = 1
  same(err(2), "only 1", "locked")
  same(err(1), nil, "into its own move")
  w.native = { "no PP", "no PP" }
  me.mon.pp[2] = 0
  same(err(2), "no PP", "no PP says so first")
  w.native = nil
  me.item, me.choicedMove = "ASSAULT_VEST", nil
  same(err(1), nil, "the Vest allows an attack")
  same(err(3), "The ASSAULT VEST prevents\nstatus moves!", "and no status move")
  same(err(4), nil, "an empty slot")
  same(w.Engine.moveLimitations(me)[3], true, "the AI is told too")
  same(w.Engine.moveLimitations(me)[1], nil, "about that one only")
end

local function testSash()
  local w = world()
  local mon = { item = "FOCUS_SASH" }
  local b = w.State.makeBattler(mon)
  b.hp = 59
  same(w.HeldItems.rollFocusBand(w.ad, b), false, "nothing below full HP")
  b.hp = 60
  same(w.HeldItems.rollFocusBand(w.ad, b), true, "holds at full HP")
  same(b.item, "FOCUS_SASH", "asking does not use it")
  w.HeldItems.focusBandMessage(w.ad, b)
  same(b.item, 0, "used once it hung on")
  same(w.side.expUsedHeldItem, "FOCUS_SASH", "Recycle can find it")
  same(w.State.makeBattler(mon).item, 0, "still used after switching")
  same(mon.item, "FOCUS_SASH", "the party keeps it for after the battle")
  same(w.State.makeBattler({ item = "FOCUS_SASH" }).item, "FOCUS_SASH", "the next battle has it")
  w.Secondary.persistItem(b, "FOCUS_SASH")
  same(w.State.makeBattler(mon).item, "FOCUS_SASH", "Recycle makes it good again")
end

local function testSashManyHits()
  local w = world()
  local b, M = { item = "FOCUS_SASH", hp = 60, mon = {} }, { _rsAdjustmentBands = {} }
  same(w.AdjustRs.adjust(M, b), true, "Ruby and Sapphire: the first hit")
  w.HeldItems.focusBandMessage(w.ad, b)
  b.hp = 1
  same(w.AdjustRs.adjust(M, b), nil, "Ruby and Sapphire: not the second")
end

local function testHelmet()
  local w = world()
  local fainted = 0
  local function touch(extra)
    local M = { adapter = w.ad, user = { hp = 60 }, target = { item = "ROCKY_HELMET", hp = 0 },
      move = { flags = 1 }, targetDamaged = true, tryFaintUser = function() fainted = fainted + 1 end }
    for k, v in pairs(extra or {}) do M[k] = v end
    w.Abilities.onDamage(M)
    return M.user.hp
  end
  same(touch(), 50, "a sixth on contact, even from a fainted holder")
  same(#w.said + fainted, 2, "says so, and checks the attacker")
  same(touch({ move = { flags = 2 } }), 60, "no contact")
  same(touch({ targetDamaged = false }), 60, "a Substitute took it")
  same(touch({ target = { item = 0, hp = 5 } }), 60, "no helmet")
  same(touch({ move = {} }), 60, "a move without flags")
  same(touch({ user = { hp = 60, ability = "MAGIC_GUARD" } }), 60, "Magic Guard")
end

testLock()
testMenu()
testSash()
testSashManyHits()
testHelmet()
print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
