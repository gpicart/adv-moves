-- Reusable TMs, reusable tutors and the RELEARN row (src/Teaching.lua) on
-- stand-in engine modules.  The real menus are the driver's job
-- (tests/drivers/teaching.lua).
package.path = "./?.lua;" .. package.path
local Teaching = require("adv_learn.src.Teaching")
local Patch = require("adv_learn.src.shared.Patch")

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local function testTms()
  local on, removed = true, {}
  local Log = { event = function() end }
  local Bag = { remove = function(_, id, qty) removed[#removed + 1] = id .. "x" .. qty; return true end }
  Teaching.installTms({ QuestLog = Log, Bag = Bag, Patch = Patch, on = function() return on end,
    ItemsData = { isTm = function(id) return id >= 289 end, isHm = function(id) return id >= 339 end } })
  Log.event(nil, "MonLearnedMoveFromTM")
  check(Bag.remove({}, 293, 1) == true and #removed == 0, "a TM that taught stays")
  Bag.remove({}, 293, 1)
  check(removed[1] == "293x1", "only the first removal is skipped")
  Log.event(nil, "MonLearnedMoveFromTM")
  Bag.remove({}, 13, 1)
  check(removed[2] == "13x1", "another item is taken")
  Log.event(nil, "MonLearnedMoveFromTM")
  Log.event(nil, "UsedItem")
  Bag.remove({}, 293, 1)
  check(removed[3] == "293x1", "another event disarms the guard")
  on = false
  Log.event(nil, "MonLearnedMoveFromTM")
  Bag.remove({}, 293, 1)
  check(removed[4] == "293x1", "option off: the TM is used up")
end

local function testTutors()
  local ids = Teaching.tutorFlags({ FLAG_TUTOR_MIMIC = 0x2CD, FLAG_MOVE_TUTOR_TAUGHT_ROLLOUT = 0x1B2,
    FLAG_LEARNED_ALL_MOVES_AT_CAPE_BRINK = 0x2E1, FLAG_MET_FRONTIER_BEAUTY_MOVE_TUTOR = 0x15A, FLAG_BADGE01 = 0x820 })
  check(ids[0x2CD] and ids[0x1B2] and ids[0x2E1], "the tutors' flags")
  check(not ids[0x15A] and not ids[0x820], "no other flag")
  local moved = Teaching.tutorFlags({ FLAG_TUTOR_MIMIC = 0x2CD },
    function(name) return name == "FLAG_TUTOR_MIMIC" and 0x22CD or nil end)
  check(moved[0x22CD] and not moved[0x2CD], "a region's flags by their number in the save")
  local on = true
  local Flags = { IDS = { MIMIC = 0x2CD }, getFlag = function() return true end }
  Teaching.installTutors({ Flags = Flags, Patch = Patch, on = function() return on end,
    flags = function() return ids end })
  check(Flags.getFlag({}, nil, 0x2CD) == false, "a tutor's flag reads unset")
  check(Flags.getFlag({}, nil, "MIMIC") == false, "by name too")
  check(Flags.getFlag({}, nil, 0x820) == true, "other flags are untouched")
  on = false
  check(Flags.getFlag({}, nil, 0x2CD) == true, "option off: the cart's answer")
end

local function testRelearn()
  local on, count, opened, own = true, 3, nil, {}
  local env = { on = function() return on end, current = function() return own end,
    open = function(mon) opened = mon end,
    MoveLearn = { countRelearnableMoves = function() return count end } }
  local function rows(n)
    local out = {}
    for i = 1, n - 1 do out[i] = { label = "R" .. i, action = "R" .. i } end
    out[n] = { label = "CANCEL", action = "CANCEL" }
    return out
  end
  local out = Teaching.relearnRows(env, rows(4), {})
  check(#out == 5 and out[4].label == "RELEARN" and out[5].action == "CANCEL", "before CANCEL")
  out[4].onSelect({})
  check(opened == own, "opens on the party's own Pokemon, not the hook's copy")
  check(#Teaching.relearnRows(env, rows(8), {}) == 9, "ninth row fits")
  check(#Teaching.relearnRows(env, rows(9), {}) == 9, "no tenth row")
  check(#Teaching.relearnRows(env, rows(4), { battle = true }) == 4, "not in battle")
  count = 0
  check(#Teaching.relearnRows(env, rows(4), {}) == 4, "nothing to remember: no row")
  count, on = 3, false
  check(#Teaching.relearnRows(env, rows(4), {}) == 4, "option off: no row")
end

-- A stand-in of the engine's relearner: B asks through giveUpPrompt.
local function testLeaving()
  local asked, finished = 0, 0
  local Base = { giveUpPrompt = function() asked = asked + 1 end }
  function Base.show(_, opts) Base._onDone = opts and opts.onDone end
  function Base.finish() finished = finished + 1; Base._onDone = nil end
  local env = { Patch = Patch, Base = Base, Screen = { show = Base.show } }
  Teaching.openRelearner(env, {}, {})
  Base.giveUpPrompt()
  check(asked == 0 and finished == 1, "RELEARN: B leaves without asking")
  Base.show({}, { onDone = function() end })
  Base.giveUpPrompt()
  check(asked == 1 and finished == 1, "a relearner in a town still asks")
  Teaching.openRelearner(env, {}, {})
  Base.giveUpPrompt()
  check(asked == 1 and finished == 2, "opened a second time, B leaves too")
end

testTms()
testTutors()
testRelearn()
testLeaving()
print(("%d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
