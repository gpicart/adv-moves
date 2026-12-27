-- Driver: the ADVANCE MOVES page in the real OPTIONS screen (tools/driver.sh).
-- Two runs, a fresh process each:
--
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh shared/tests/drivers/options.lua
--   ADV_PHASE=2 VERSION=... tools/driver.sh shared/tests/drivers/options.lua
--
-- Phase 1 opens the page, sets SPLIT, FAIRY and BAG SPACE with the pad and
-- checks what counts at once and what waits.  Phase 2 checks that they are
-- kept and that the waiting ones count, and puts them back.  With
-- DRIVER_MODS="adv_split ..." the page has only those mods' rows (the rows
-- to change need adv_split, adv_fairy and adv_items; without them it only
-- looks).  Screenshots go to SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")
local PHASE = os.getenv("ADV_PHASE") or "1"
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local SHOTS = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local ROWS = {
  { "adv_split", "SPLIT=ON,CATEGORY MARK=ON" },
  { "adv_fairy", "FAIRY=ON" },
  { "adv_movesets", "MOVE DATA=MODERN,MOVESETS=ADVANCE,NEW MOVES=ON" },
  { "adv_items", "ITEM DATA=MODERN,ITEM SHOPS=ON,BAG SPACE=UNLIMITED,HELD POCKET=ON" },
  { "adv_learn", "REUSABLE TMS=ON,REUSABLE TUTORS=ON,RELEARN=ON,DEX MOVES=ON,TRAINERS=NORMAL" },
}
local CHANGED = { SPLIT = "OFF", FAIRY = "OFF", ["BAG SPACE"] = "ORIGINAL" }

local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. " phase " .. PHASE .. ": " .. msg)
  return cond
end
local function untilTrue(fn, limit)
  for _ = 1, limit or 1500 do
    if fn() then return true end
    U.wait(1)
  end
  return false
end
local function press(game, key) U.tap(game, key); U.wait(3) end
local function shot(game, name)
  U.wait(3)
  U.shot(game, ("%s/%s-options-%s-%s.png"):format(SHOTS, version, PHASE, name))
  U.wait(2)
end

-- The page on screen, whichever of the three OPTIONS screens the game has.
local function page()
  local rse = package.loaded["src.ui.game3.rse.option_menu"]
  local rs, frlg = package.loaded["src.ui.game3.rs.option_menu"], package.loaded["src.ui.game3.option_menu"]
  local pages = rse and rse._st and rse._st.pages or rs and rs._pages or frlg and frlg._pages
  return pages and pages[#pages]
end

local function openOptions(game)
  untilTrue(function() return game.phase == "boot" and game.boot end)
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  local Runtime = require("src.core.game3.runtime")
  check(untilTrue(function() return Runtime.getSession() and game.phase == "field" end), "field reached")
  U.wait(220)
  local session = Runtime.getSession()
  require("src.ui.game3.screens").get("option", session).show({ session = session, game = game })
  U.wait(60)
end

local function indexOf(rows, field, wanted)
  for i, row in ipairs(rows) do if row[field] == wanted then return i end end
end
local function moveTo(game, at)
  for _ = 1, 60 do
    local p = page()
    if p.index == at then return end
    press(game, p.index < at and "down" or "up")
  end
end

local function shown(game)
  local out = {}
  for i, row in ipairs(page().rows) do out[i] = row.label .. "=" .. row.value({ game = game }) end
  return table.concat(out, ",")
end

-- The page's text with every mod's defaults, or with CHANGED.
local function expected(game, changed)
  local list = {}
  for _, row in ipairs(ROWS) do if game.mods.exports[row[1]] then list[#list + 1] = row[2] end end
  local text = table.concat(list, ",")
  for label, value in pairs(changed or {}) do text = text:gsub(label .. "=%u+", label .. "=" .. value) end
  return text
end

local function openPage(game)
  local top = page()
  local at = indexOf(top.rows, "id", "group.adv_moves")
  if not check(at and at > indexOf(top.rows, "id", "group.battle"), "ADVANCE MOVES after BATTLE OPTIONS") then
    return false
  end
  check(not indexOf(top.rows, "label", "SPLIT") and not indexOf(top.rows, "label", "FAIRY"), "no loose rows")
  local count = top.rows[at].value({ game = game })
  moveTo(game, at)
  shot(game, "1-top")
  press(game, "a")
  U.wait(6)
  check(page() ~= top and count == #page().rows .. " OPTIONS", "A opens it: " .. count)
  return true
end

local function toggle(game)
  for _, label in ipairs({ "SPLIT", "FAIRY", "BAG SPACE" }) do
    moveTo(game, indexOf(page().rows, "label", label))
    press(game, "right")
    if label == "BAG SPACE" then shot(game, "3-changed") end
  end
end

local function checkWaiting(game)
  local rows = page().rows
  local fairy = rows[indexOf(rows, "label", "FAIRY")]
  -- The turns go by the real clock, not by frames.
  local function sees(text)
    local limit = love.timer.getTime() + 6
    while fairy.value({ game = game }) ~= text do
      if love.timer.getTime() > limit then return false end
      U.wait(1)
    end
    return true
  end
  check(sees("NEXT START"), "FAIRY says NEXT START")
  moveTo(game, indexOf(rows, "label", "FAIRY"))
  sees("OFF")
  sees("NEXT START")
  shot(game, "4-next-start")
  check(sees("OFF"), "and OFF, in turns")
end

local function run(game)
  openOptions(game)
  if not openPage(game) then return end
  local E = game.mods.exports
  local all = E.adv_split and E.adv_fairy and E.adv_items
  local text = shown(game)
  check(text == expected(game, PHASE == "2" and CHANGED), "values: " .. text)
  shot(game, "2-page")
  if not all then return end
  if PHASE == "2" then
    check(not E.adv_fairy.fairy() and not E.adv_split.enabled(), "FAIRY and SPLIT are off in this run")
    toggle(game)
    return
  end
  toggle(game)
  check(not E.adv_split.enabled(), "SPLIT is off at once")
  check(E.adv_fairy.fairy(), "FAIRY waits")
  checkWaiting(game)
  press(game, "b")
  press(game, "b")
  U.wait(30)
end

return function(game)
  local ok, err = xpcall(function() run(game) end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("%s phase %s: %d/%d checks passed"):format(version, PHASE, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
