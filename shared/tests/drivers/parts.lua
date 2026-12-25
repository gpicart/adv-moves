-- Driver: any set of the pack's mods in a real Gen 3 game, and what each
-- does without the others (docs/dev/pack-plan.md, "Each one alone").
--   DRIVER_MODS="adv_split adv_moves" VERSION=emerald tools/driver.sh shared/tests/drivers/parts.lua
-- It reads which mods are in and expects accordingly.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local CRUNCH, CHARM, FAIRY = 242, 204, 18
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
  local wanted = " " .. (os.getenv("DRIVER_MODS") or "adv_fairy adv_moves adv_split") .. " "
  for _, id in ipairs({ "adv_fairy", "adv_moves", "adv_split" }) do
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
  local rec = mods.adv_moves.NewMoves.records[id]
  local moveType = rec.type == "FAIRY" and not mods.adv_fairy and "NORMAL" or rec.type
  local want = own
  if not mods.adv_split then
    want = require("src.core.game3.battle.types").isPhysical(Moves.get(rec.number).type) and "physical" or "special"
  end
  check(Moves.get(rec.number).category == want, id .. " plays as " .. tostring(Moves.get(rec.number).category))
  check(mods.adv_moves.category(rec.number) == want, id .. "'s category is " .. want)
  for item, tm in pairs(mods.adv_moves.machines) do
    if tm.id == id then
      local text = ItemsData.description(item)
      check(text:find("\n" .. moveType .. " ", 1, true) and text:find(want:upper(), 1, true),
        "its TM says " .. text:gsub("\n", " / "))
    end
  end
end

-- What the second clerk sells: Fairy Feather only with the type.
local function checkClerk(mods)
  local Shops, feather = mods.adv_moves.Shops, false
  for _, item in ipairs(require("src.core.game3.marts").itemsFor(Shops.KEY)) do feather = feather or item == 710 end
  check(feather == (mods.adv_fairy ~= nil), "Fairy Feather is " .. (feather and "" or "not ") .. "on sale")
end

return function(game)
  boot(game)
  local ok, err = pcall(function()
    local mods = present(game)
    checkGame(mods)
    if not mods.adv_moves then return end
    checkNewMove(mods, "PLAY_ROUGH", "physical")
    checkNewMove(mods, "DAZZLING_GLEAM", "special")
    checkNewMove(mods, "NIGHT_SLASH", "physical")
    checkNewMove(mods, "FLASH_CANNON", "special")
    checkClerk(mods)
  end)
  if not ok then check(false, "error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
