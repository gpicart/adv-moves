-- Driver: a save made by the single Advance Moves of before 0.2.0, continued
-- with the pack's mods (docs/dev/pack-plan.md, "From today's adv_moves").
-- Two runs on the same DRIVER_IDENTITY (tools/driver.sh):
--
--   ADV_PHASE=1 DRIVER_MODS=none tools/driver.sh shared/tests/drivers/old_save.lua <old adv_moves folder>
--   ADV_PHASE=2 tools/driver.sh shared/tests/drivers/old_save.lua
--
-- 1 saves new moves in the party, a box and the Day-Care, every new TM and
-- held item in the bag, and one held; 2 finds it all.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local MOVES = { 357, 33, 368, 429 }  -- the first and last new moves among them
local FIRST_ITEM, LAST_ITEM, FIRST_TM, LAST_TM, HELD = 700, 710, 751, 799, 708
local version, phase = os.getenv("ADV_DRIVER_VERSION") or "?", os.getenv("ADV_PHASE") or "1"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. " " .. phase .. ": " .. msg)
end

local function boot(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction(phase == "1" and { action = "new_game", name = "ADV" } or { action = "continue" })
  U.wait(240)
  return require("src.core.game3.runtime").getSession()
end

-- { number } of every new item and TM.
local function things()
  local list = {}
  for id = FIRST_ITEM, LAST_ITEM do list[#list + 1] = id end
  for id = FIRST_TM, LAST_TM do list[#list + 1] = id end
  return list
end

local function teach(mon)
  local Pokemon = require("src.core.game3.pokemon")
  mon.moves, mon.pp, mon.maxPp = {}, {}, {}
  for i, id in ipairs(MOVES) do mon.moves[i], mon.pp[i], mon.maxPp[i] = id, Pokemon.movePp(id), Pokemon.movePp(id) end
  mon.item, mon.heldItem = HELD, HELD
end

local function make(game, session)
  local Party, Bag = require("src.core.game3.party"), require("src.core.game3.bag")
  local Storage, Daycare = require("src.core.game3.storage"), require("src.core.game3.daycare")
  check(game.mods.exports.adv_moves and game.mods.exports.adv_moves.NewMoves, "the single mod is the one in")
  session.party = {}
  for i = 1, 3 do
    Party.giveMon(session, 143, 60)
    teach(session.party[i])
  end
  if Storage.ensure then Storage.ensure(session) end
  session.storage.boxes[1].mons[1] = table.remove(session.party)
  Daycare.setMon(Daycare.stateOf(session), 1, table.remove(session.party))
  local added = 0
  for _, id in ipairs(things()) do if Bag.add(session.bag, id, 1) then added = added + 1 end end
  check(added == #things(), added .. " new things in the bag")
  check(game:saveGame() ~= false, "saved")
end

local function checkMon(where, mon)
  local Pokemon, same = require("src.core.game3.pokemon"), mon ~= nil
  for i, id in ipairs(MOVES) do same = same and Pokemon.moveIdAt(mon, i) == id end
  check(same, where .. ": its four moves")
  check(mon and (mon.heldItem or mon.item) == HELD, where .. ": its Focus Sash")
end

local function continue(game, session)
  local Bag, Daycare = require("src.core.game3.bag"), require("src.core.game3.daycare")
  local ItemsData = require("src.core.game3.items_data")
  check(game.mods.exports.adv_movesets and game.mods.exports.adv_items, "the pack's mods are the ones in")
  checkMon("party", session.party[1])
  local boxed
  for _, mon in pairs(session.storage.boxes[1].mons) do boxed = boxed or mon end
  checkMon("box", boxed)
  checkMon("Day-Care", Daycare.mon(Daycare.stateOf(session), 1))
  local lost, unnamed = {}, 0
  for _, id in ipairs(things()) do
    if not Bag.has(session.bag, id, 1) then lost[#lost + 1] = id end
    if ItemsData.displayName(id) == tostring(id) then unnamed = unnamed + 1 end
  end
  check(#lost == 0, #things() .. " new things in the bag, lost: " .. table.concat(lost, " "))
  check(unnamed == 0, "each with its name")
end

return function(game)
  local session = boot(game)
  local ok, err = pcall(phase == "1" and make or continue, game, session)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("%s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
