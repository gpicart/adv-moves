-- Driver: any set of the pack's mods in a real Gen 3 game, and what each
-- does without the others (docs/dev/pack-plan.md, "Each one alone").
--   DRIVER_MODS="adv_split adv_movesets" VERSION=emerald tools/driver.sh shared/tests/drivers/parts.lua
-- It reads which mods are in and expects accordingly.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local IDS = { "adv_fairy", "adv_items", "adv_learn", "adv_movesets", "adv_split" }
local CRUNCH, CHARM, FAIRY = 242, 204, 18
local FAIRY_FEATHER, FOCUS_PUNCH_TM, HEX_TM = 710, 289, 763
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function boot(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(220)
end

-- The mods' exports by id, nil for one that is not in.
local function present(game)
  local list = {}
  check((game.mods.exports.adv_moves or {}).NewMoves == nil, "nothing of its own in the pack")
  local wanted = " " .. (os.getenv("DRIVER_MODS") or table.concat(IDS, " ")) .. " "
  for _, id in ipairs(IDS) do
    list[id] = game.mods.exports[id]
    check((list[id] ~= nil) == (wanted:find(" " .. id .. " ", 1, true) ~= nil),
      id .. (list[id] and " is in" or " is not in"))
  end
  return list
end

local function checkGame(mods)
  local Moves = require("src.core.game3.battle.moves")
  local Types = require("src.core.game3.battle.types")
  check(Moves.get(CRUNCH).category == (mods.adv_split and "physical" or "special"),
    "Crunch is " .. Moves.get(CRUNCH).category)
  check((Moves.get(CHARM).type == FAIRY) == (mods.adv_fairy ~= nil),
    "Charm's type is " .. tostring(Types.name(Moves.get(CHARM).type)))
end

-- A new move's category and type, wherever they are said.
local function checkNewMove(mods, id, own)
  local Moves, ItemsData = require("src.core.game3.battle.moves"), require("src.core.game3.items_data")
  local rec = mods.adv_movesets.NewMoves.records[id]
  local moveType = rec.type == "FAIRY" and not mods.adv_fairy and "NORMAL" or rec.type
  local want = own
  if not mods.adv_split then
    want = require("src.core.game3.battle.types").isPhysical(Moves.get(rec.number).type) and "physical" or "special"
  end
  check(Moves.get(rec.number).category == want, id .. " plays as " .. tostring(Moves.get(rec.number).category))
  if mods.adv_split then check(mods.adv_split.category(rec.number) == want, id .. "'s category is " .. want) end
  for item, tm in pairs(mods.adv_movesets.machines) do
    if tm.id == id then
      local text = ItemsData.description(item)
      check(text:find("\n" .. moveType .. " ", 1, true) and text:find(want:upper(), 1, true),
        "its TM says " .. text:gsub("\n", " / "))
    end
  end
end

-- The second clerk's TYPE ITEMS: Fairy Feather only with the type.
local function checkClerk(mods)
  local feather, count = false, 0
  for _, item in ipairs(require("src.core.game3.marts").itemsFor("adv_items:clerk:2")) do
    feather, count = feather or item == FAIRY_FEATHER, count + 1
  end
  check(count >= 17, "the second clerk sells " .. count .. " type items")
  check(feather == (mods.adv_fairy ~= nil), "Fairy Feather is " .. (feather and "" or "not ") .. "on sale")
end

-- The bag's places: without a limit, or the game's and one for each new TM.
local function checkBag(mods)
  local sizes = require("src.core.game3.items_data").CAPACITY
  check((sizes.ITEMS >= 9999) == (mods.adv_items ~= nil), "places for items: " .. sizes.ITEMS)
  local roomy = mods.adv_items ~= nil or mods.adv_movesets ~= nil
  check((sizes.TM_CASE >= 100) == roomy, "places for TMs: " .. sizes.TM_CASE)
end

-- A TM after it teaches, as the engine does it: the log, then the bag.
local function checkTm(mods)
  local Bag, session = require("src.core.game3.bag"), require("src.core.game3.runtime").getSession()
  local tm = mods.adv_movesets and HEX_TM or FOCUS_PUNCH_TM
  check(Bag.add(session.bag, tm, 1), "a TM in the bag")
  require("src.core.game3.quest_log_recorder").event(session, "MonLearnedMoveFromTM", {})
  Bag.remove(session.bag, tm, 1)
  check((Bag.has(session.bag, tm) and true or false) == (mods.adv_learn ~= nil),
    "after teaching it is " .. (Bag.has(session.bag, tm) and "still there" or "used up"))
end

return function(game)
  boot(game)
  local ok, err = pcall(function()
    local mods = present(game)
    checkGame(mods)
    checkBag(mods)
    checkTm(mods)
    if mods.adv_items then checkClerk(mods) end
    if not mods.adv_movesets then return end
    checkNewMove(mods, "PLAY_ROUGH", "physical")
    checkNewMove(mods, "DAZZLING_GLEAM", "special")
    checkNewMove(mods, "NIGHT_SLASH", "physical")
    checkNewMove(mods, "FLASH_CANNON", "special")
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
