-- The ADVANCE MOVES page of the game's OPTIONS screen, one for all the mods
-- of the pack: each adds its rows to it, and they show in the same order
-- whichever are installed and whichever loads first.
--
-- The rows are the ones of MODS > MOD OPTIONS, built by the engine's own
-- manager from what the mod gave `mod.options:define`: one value, two places
-- to change it.  A row of that list also says here
--   place    where it goes on the page, among those of every mod
--   atStart  true when the mod reads it only as the game starts
--
-- They go in through the `ui.options.rows` hook.  The Gen 3 OPTIONS screens
-- gather rows into pages from one table, src/ui/game3/option_rows.lua
-- `GROUPS` (and `ORDER` for where a page's row sits); no hook adds a page,
-- so the first mod to load adds the entry there (permission engine_internals).
local OptionsPage = {}

OptionsPage.GROUP_ID = "group.adv_moves"
OptionsPage.LABEL = "ADVANCE MOVES"
-- The page's row sits after BATTLE OPTIONS and the pages of gpicart's other
-- mods that are there, whichever loads first.
OptionsPage.AFTER = {
  ["group.battle"] = true, ["group.adv_challenge"] = true, ["group.adv_dex"] = true, ["group.adv_day"] = true,
}
OptionsPage.ROW_PREFIX = "adv_moves."
-- An `atStart` row whose value is not the one the game started with shows
-- this in turns with the value: both do not fit beside the label.
OptionsPage.NOTICE = "NEXT START"
OptionsPage.TURN = 1.2 -- seconds each

function OptionsPage.rowId(key)
  return OptionsPage.ROW_PREFIX .. key
end

-- Where the page's row goes in ORDER: after the last of AFTER, else last.
local function placeIn(order)
  local at = #order + 1
  for i, id in ipairs(order) do
    if OptionsPage.AFTER[id] then at = i + 1 end
  end
  return at
end

-- The page's entry in the engine's table, made the first time.
local function pageOf(Rows)
  for _, group in ipairs(Rows.GROUPS) do
    if group.id == OptionsPage.GROUP_ID then return group end
  end
  local page = { id = OptionsPage.GROUP_ID, label = OptionsPage.LABEL, members = {} }
  Rows.GROUPS[#Rows.GROUPS + 1] = page
  table.insert(Rows.ORDER, placeIn(Rows.ORDER), OptionsPage.GROUP_ID)
  return page
end

-- Puts the mod's rows in the page.  `Rows` is the engine module.  Returns
-- true when they are there.
function OptionsPage.install(Rows, options)
  if type(Rows) ~= "table" or type(Rows.GROUPS) ~= "table" or type(Rows.ORDER) ~= "table" then
    return false
  end
  local members, there = pageOf(Rows).members, {}
  for _, id in ipairs(members) do there[id] = true end
  for _, option in ipairs(options) do
    local id = OptionsPage.rowId(option.key)
    if not there[id] then members[#members + 1] = id end
  end
  return true
end

-- Before the first row of the page that goes after it, else last.
local function insert(rows, row)
  for i, other in ipairs(rows) do
    if other.advMovesPlace and other.advMovesPlace > row.advMovesPlace then return table.insert(rows, i, row) end
  end
  rows[#rows + 1] = row
end

-- The engine's manager, writing to the options of the game being played as
-- its MODS screen does.
local function managerOf(ManagerState, game)
  local view = setmetatable({ save = { options = game.options } }, { __index = game })
  return setmetatable({ game = view }, { __index = ManagerState })
end

-- Adds to `row` the notice of an option read only as the game starts.
-- `pending()` says whether its value is another one now; `clock()` is in
-- seconds.  The value just chosen shows first.
local function addNotice(row, pending, clock)
  local value, step, since = row.value, row.step, 0
  function row.value(...)
    local turn = math.floor((clock() - since) / OptionsPage.TURN) % 2
    if turn == 1 and pending() then return OptionsPage.NOTICE end
    return value(...)
  end
  function row.step(...)
    since = clock()
    return step(...)
  end
end

-- The mod's rows, put in the list the hook is given.  `env`: `id`, the mod;
-- `options`, its list; `get(key)`, a value now; `started`, the values the
-- game started with; `ManagerState`, the engine's; `clock`.
function OptionsPage.append(rows, game, env)
  local built = {}
  for _, row in ipairs(managerOf(env.ManagerState, game):buildOptionRows({ id = env.id }, env.options)) do
    built[row.id] = row
  end
  for _, option in ipairs(env.options) do
    local key, row = option.key, built[option.key]
    row.id, row.advMovesPlace = OptionsPage.rowId(key), option.place
    if option.atStart then
      addNotice(row, function() return env.get(key) ~= env.started[key] end, env.clock)
    end
    insert(rows, row)
  end
  return rows
end

-- Both, for `mod`, once it has defined `options`.
function OptionsPage.add(mod, options)
  OptionsPage.install(require("src.ui.game3.option_rows"), options)
  local env = {
    id = mod.id, options = options, started = {},
    get = function(key) return mod.options:get(key) end,
    clock = function() return love.timer.getTime() end,
  }
  for _, option in ipairs(options) do env.started[option.key] = env.get(option.key) end
  mod.hooks:wrap("ui.options.rows", function(next, game, rows)
    rows = next(game, rows)
    if type(rows) ~= "table" or type(game) ~= "table" then return rows end
    env.ManagerState = require("src.mods.ManagerState")
    return OptionsPage.append(rows, game, env)
  end)
end

return OptionsPage
