-- The ADVANCE MOVES page against the engine's own OPTIONS row table and mod
-- manager (.upstream/): run from the repository's root with
-- luajit shared/tests/options_page_test.lua.
local ENGINE = os.getenv("ENGINE") or ".upstream"
package.path = "./?.lua;" .. ENGINE .. "/?.lua;" .. ENGINE .. "/?/init.lua;" .. package.path
local OptionsPage = require("shared.OptionsPage")
local Rows = require("src.ui.game3.option_rows")
local ManagerState = require("src.mods.ManagerState")
local t = require("shared.tests.kit").new()
local check = t.check

-- Not in the page's order: that is the rows' `place`.
local IDS = { "adv_learn", "adv_items", "adv_fairy", "adv_split", "adv_movesets" }

-- The list each mod defines, read from its main.lua.
local function optionsOf(id)
  local file = assert(io.open(id .. "/main.lua"))
  local text = file:read("*a")
  file:close()
  return assert(loadstring(text:match("local OPTIONS = (%b{})"):gsub("^", "return ")))()
end

OptionsPage.TURN = 1 -- whole turns
local now, written = 0, 0
local game = { options = {}, mods = { modOptions = {} }, writeOptions = function() written = written + 1 end }

local function envOf(id)
  local env = { id = id, options = optionsOf(id), started = {}, ManagerState = ManagerState }
  local defaults = {}
  for _, option in ipairs(env.options) do
    defaults[option.key], env.started[option.key] = option.default, option.default
  end
  function env.get(key)
    local stored = game.mods.modOptions[id]
    if stored and stored[key] ~= nil then return stored[key] end
    return defaults[key]
  end
  function env.clock() return now end
  return env
end

local groupsBefore, orderBefore = #Rows.GROUPS, #Rows.ORDER
local envs = {}
for i, id in ipairs(IDS) do
  envs[i] = envOf(id)
  check(OptionsPage.install(Rows, envs[i].options), id .. " in the page")
end
check(OptionsPage.install(Rows, envs[1].options), "installing twice is fine")
check(#Rows.GROUPS[#Rows.GROUPS].members == 15, "fifteen rows, none twice")
check(#Rows.GROUPS == groupsBefore + 1 and #Rows.ORDER == orderBefore + 1, "one page for all")
check(OptionsPage.install({}, envs[1].options) == false, "no engine table: nothing installed")

-- Beside the other mods' pages.
local function orderWith(...)
  local order = { ... }
  OptionsPage.install({ GROUPS = {}, ORDER = order }, envs[1].options)
  return table.concat(order, ","):gsub("group%.", "")
end
check(orderWith("group.battle", "group.x") == "battle,adv_moves,x", "after BATTLE OPTIONS")
check(orderWith("group.battle", "group.adv_challenge", "group.adv_dex", "group.adv_day", "group.x")
  == "battle,adv_challenge,adv_dex,adv_day,adv_moves,x", "after the other mods' pages")
check(orderWith("group.x") == "x,adv_moves", "none there: last")

-- The page as the engine groups it.
local function open(list)
  local rows, opened, page = { { id = "buttonMode", label = "BUTTON MODE" } }, nil, nil
  for _, env in ipairs(list) do OptionsPage.append(rows, game, env) end
  for _, row in ipairs(Rows.group(rows, function(_, members) opened = members end)) do
    if row.id == OptionsPage.GROUP_ID then page = row end
    check(not row.id:find(OptionsPage.ROW_PREFIX, 1, true), "no loose row on the top page: " .. row.id)
  end
  page.activate({})
  local byLabel, labels = {}, {}
  for i, row in ipairs(opened) do byLabel[row.label], labels[i] = row, row.label end
  return byLabel, table.concat(labels, ","), page.value()
end
local row, labels, count = open(envs)
check(count == "15 OPTIONS", "ADVANCE MOVES shows " .. count)
check(labels == "SPLIT,CATEGORY MARK,FAIRY,MOVE DATA,MOVESETS,NEW MOVES,ITEM DATA,ITEM SHOPS,BAG SPACE,HELD POCKET,"
  .. "REUSABLE TMS,REUSABLE TUTORS,RELEARN,DEX MOVES,TRAINERS", "in the page's order: " .. labels)
local _, alone, one = open({ envs[3] })
check(alone == "FAIRY" and one == "1 OPTIONS", "Advance Fairy alone: one row")

-- One value with MOD OPTIONS, written the same way.
check(row.SPLIT.value() == "ON" and row.TRAINERS.value() == "NORMAL", "the defaults show")
row.SPLIT.step(nil, 1)
row.TRAINERS.step(nil, 1)
check(row.SPLIT.value() == "OFF" and game.mods.modOptions.adv_split.split == false, "SPLIT off, for the mod")
check(game.options.modOptions.adv_learn.trainers == "cheap", "TRAINERS on CHEAP, in the options file's table")
check(written == 2, "each change is saved")

-- What is read as the game starts says so, once it is another value.
local function shown(label, after)
  now = now + after
  return row[label].value()
end
check(shown("FAIRY", 0) == "ON" and shown("FAIRY", OptionsPage.TURN) == "ON", "not changed: no notice")
row.FAIRY.step(nil, 1)
check(shown("FAIRY", 0) == "OFF", "the value chosen first")
check(shown("FAIRY", OptionsPage.TURN) == "NEXT START", "then when it counts")
check(shown("FAIRY", OptionsPage.TURN) == "OFF", "in turns")
row.FAIRY.step(nil, 1)
check(shown("FAIRY", OptionsPage.TURN) == "ON", "back as it was: no notice")
check(shown("SPLIT", OptionsPage.TURN) == "OFF", "a row that counts at once has none")
t.finish()
