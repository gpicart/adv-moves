-- The Berries that weaken a type (src/HeldBerries.lua) on stand-in engine
-- modules.  Real battles are the driver's job
-- (tests/drivers/item_berries.lua).
package.path = "./?.lua;" .. package.path
local HeldBerries = require("adv_items.src.HeldBerries")
local Items = require("adv_items.src.Items")
local Patch = require("adv_items.src.shared.Patch")

local failures, checks = 0, 0
local function same(got, want, msg)
  checks = checks + 1
  if got == want then return end
  failures = failures + 1
  print(("FAIL %s: %s, expected %s"):format(msg, tostring(got), tostring(want)))
end

local NORMAL, FIRE, WATER = 0, 10, 11

-- An engine whose moves always do 101 before the Berry; `hits` times.
local function world()
  local w = { said = {}, info = {} }
  w.Damage = { calc = function() return 101, { moveType = w.info.moveType, effectiveness = w.info.effectiveness,
    fixed = w.info.fixed, setDamage = w.info.setDamage } end }
  w.Hit = { dealDamage = function(M, damage) M.dealt = (M.dealt or 0) + damage; return damage end }
  w.Hit.run = function(M)
    if M.fails then error("engine error") end
    for _ = 1, M.hits or 1 do
      local damage, info = w.Damage.calc()
      if not M.misses then w.Hit.dealDamage(M, damage, info) end
    end
  end
  HeldBerries.install({ Damage = w.Damage, Hit = w.Hit, Patch = Patch, NORMAL = NORMAL,
    berryOf = { [NORMAL] = "CHILAN_BERRY", [FIRE] = "OCCA_BERRY", [WATER] = "PASSHO_BERRY" },
    held = function(b) return b.item end, name = function() return "X" end,
    use = function(_, b) b.item = nil end })
  w.ad = { say = function(_, text) w.said[#w.said + 1] = text end }
  return w
end

-- The damage of one move, and whether the Berry is still there.
local function strike(w, item, moveType, effectiveness, extra)
  local M = { adapter = w.ad, target = { item = item }, mnum = 1 }
  for k, v in pairs(extra or {}) do M[k] = v end
  w.info = { moveType = moveType, effectiveness = effectiveness, fixed = M.fixed, setDamage = M.setDamage }
  w.Hit.run(M)
  return M.dealt, M.target.item ~= nil
end

local function testHalves()
  local w = world()
  local dealt, kept = strike(w, "OCCA_BERRY", FIRE, 2)
  same(dealt, 50, "Occa, a super effective Fire hit")
  same(kept, false, "is used up")
  same(w.said[1], "The OCCA BERRY weakened\nthe damage to X!", "says so")
  same((strike(w, "OCCA_BERRY", FIRE, 1)), 101, "a neutral one")
  same((strike(w, "OCCA_BERRY", WATER, 2)), 101, "another type")
  same((strike(w, "CHILAN_BERRY", NORMAL, 1)), 50, "Chilan, a neutral Normal hit")
  same((strike(w, "OCCA_BERRY", FIRE, 2, { hits = 3 })), 252, "only the first of three")
end

local function testKept()
  local w = world()
  for what, extra in pairs({ fixed = { fixed = true }, Counter = { setDamage = true }, Struggle = { mnum = 165 },
    ["a Substitute"] = { target = { item = "CHILAN_BERRY", substituteHP = 5 } } }) do
    local dealt, kept = strike(w, "CHILAN_BERRY", NORMAL, 1, extra)
    same(dealt, 101, what)
    same(kept, true, what .. " leaves it")
  end
  local _, kept = strike(w, "OCCA_BERRY", FIRE, 2, { misses = true })
  same(kept, true, "a miss leaves it")
end

-- The AI asks the same function when nothing is striking.
local function testSecret()
  local w = world()
  w.info = { moveType = FIRE, effectiveness = 2 }
  same((w.Damage.calc()), 101, "the AI does not count it")
  pcall(strike, w, "OCCA_BERRY", FIRE, 2, { fails = true })
  same((w.Damage.calc()), 101, "nor after a move that broke")
end

local function testTable()
  local types = {}
  for i, row in ipairs(Items.BERRIES) do
    types[row[2]] = true
    same(Items.BY_NUMBER[722 + i], row[1] .. "_BERRY", row[1] .. "'s number")
  end
  local count = 0
  for _ in pairs(types) do count = count + 1 end
  same(count, 18, "one for each type")
end

testHalves()
testKept()
testSecret()
testTable()
print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)
