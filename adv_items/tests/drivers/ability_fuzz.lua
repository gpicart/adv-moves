-- Driver: whole battles at random with the later abilities on both sides, in
-- a real Gen 3 game (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_items/tests/drivers/ability_fuzz.lua
-- Any Pokemon, moves and held item, single and double battles by turns: no
-- error, no battle that hangs, nothing out of its limits when a turn ends,
-- and no line broken or too wide for the box.  FUZZ_SECONDS (45), FUZZ_SEED
-- (1), FUZZ_POOL=old for the games' own abilities only or passing for more
-- of Skill Swap, Transform and the like, FUZZ_DOUBLES=1 for double
-- battles alone, FUZZ_LINES a file for what was said.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local SECONDS = tonumber(os.getenv("FUZZ_SECONDS")) or 45
local SEED = tonumber(os.getenv("FUZZ_SEED")) or 1
local OLD = os.getenv("FUZZ_POOL") == "old"
local DOUBLES = os.getenv("FUZZ_DOUBLES") == "1"
-- Skill Swap, Role Play, Transform, Baton Pass, Magic Coat, Snatch, Mimic,
-- Metronome, Mirror Move, Substitute, Roar and Whirlwind.
local PASSING = { 285, 272, 144, 226, 277, 289, 102, 118, 119, 164, 46, 18 }
local MAX_TURNS, MAX_STEPS = 60, 30000
local STATS = { "attack", "defense", "speed", "spAtk", "spDef", "accuracy", "evasion" }

local E, pool, moves, items = {}, {}, {}, {}
local faults, seen, lines, used = {}, 0, {}, {}

local function fault(what, detail)
  seen = seen + 1
  local row = faults[what] or { count = 0, detail = detail }
  row.count = row.count + 1
  faults[what] = row
end

local function load(game)
  E.Battle, E.Ui = require("src.core.game3.battle"), require("src.core.game3.battle.ui")
  E.State, E.Commands = require("src.core.game3.battle.state"), require("src.core.game3.battle.commands")
  E.Moves, E.Party = require("src.core.game3.battle.moves"), require("src.core.game3.party")
  E.PartyView, E.Pokemon = require("src.core.game3.battle.party_view"), require("src.core.game3.pokemon")
  E.session = assert(require("src.core.game3.runtime").getSession())
  E.Font = require("src.ui.game3.frlg_font")
  E.names = require("src.core.game3.battle.adapter").ABILITY_BY_ID
  local exports = assert(game.mods.exports.adv_items, "adv_items did not load")
  for id = 1, 76 do pool[#pool + 1] = id end
  if not OLD then
    for _ = 1, 3 do for id = 1001, 1062 do pool[#pool + 1] = id end end  -- three out of four
  end
  for id = 1, 450 do
    local ok, move = pcall(E.Moves.get, id)
    if ok and move and tonumber(move.numId) == id and id ~= 165 then moves[#moves + 1] = id end
  end
  for id = 133, 225 do if id < 176 or id > 178 then items[#items + 1] = id end end
  for _, row in ipairs(exports.Items.ROWS) do items[#items + 1] = row[2] end
end

-- The ability by the Pokemon's own number, so that a copy of it has it too.
local function giveAbilities()
  local make = E.State.makeBattler
  E.State.makeBattler = function(mon, ...)
    local battler = make(mon, ...)
    if battler and battler.mon then
      battler.ability = pool[(tonumber(battler.mon.personality) or 0) % #pool + 1]
      used[battler.ability] = (used[battler.ability] or 0) + 1
    end
    return battler
  end
end

-- FUZZ_POOL=passing: half of the moves pass an ability on, or a move back,
-- or take a Pokemon away.
local function anyMove()
  if os.getenv("FUZZ_POOL") == "passing" and math.random(2) == 1 then return PASSING[math.random(#PASSING)] end
  return moves[math.random(#moves)]
end

local function team(size)
  E.session.party = {}
  while #E.session.party < size do
    local species = math.random(1, 411)
    if species < 252 or species > 276 then
      E.Party.giveMon(E.session, species, math.random(40, 60))
      local mon = E.session.party[#E.session.party]
      mon.personality = math.random(0, 2 ^ 31 - 1)
      for slot = 1, 4 do mon.moves[slot], mon.pp[slot] = anyMove(), 20 end
      mon.item = math.random(10) <= 7 and items[math.random(#items)] or 0
    end
  end
  return (E.PartyView.fromSession(E.session.party, nil))
end

local function who(battler)
  return tostring(E.names[tonumber(battler.ability)] or battler.ability)
end

-- What has to hold whenever a turn begins.
local function limits(st)
  for _, mon in ipairs(st.playerParty) do
    if (tonumber(mon.ability) or 0) > 1000 then fault("a later ability written on a Pokemon", mon.ability) end
  end
  for id = 0, st.double and 3 or 1 do
    local b = E.State.battler(st, id)
    if b and b.mon then
      local hp, top = tonumber(b.mon.hp), tonumber(b.mon.maxHp)
      if not hp or hp < 0 or hp > top or hp % 1 ~= 0 then
        fault("HP out of its limits", who(b) .. " " .. tostring(hp))
      end
      if getmetatable(b.stages) then fault("stages left as Unaware's", who(b)) end
      for _, stat in ipairs(STATS) do
        local stage = b.stages[stat] or 0
        if stage < -6 or stage > 6 or stage % 1 ~= 0 then fault("a stage out of its limits", who(b) .. " " .. stat) end
      end
    end
  end
end

local function command(st)
  local id = st.double and E.Battle._dblSel and E.Battle._dblSel.active or 0
  if math.random(100) <= 12 then
    local slot = math.random(#st.playerParty)
    if not E.Commands.switchError(st, slot, false, id) then
      return { kind = "switch", user = "player", battler = id, slot = slot }
    end
  end
  local target = st.double and ({ 1, 3, (id + 2) % 4 })[math.random(3)] or nil
  if target and not E.State.isPresent(st, target) then target = E.State.isPresent(st, 1) and 1 or 3 end
  for _ = 1, 12 do
    local slot = math.random(4)
    if E.Commands.moveUsable(st, slot, id) then return E.Commands.playerAction(st, 1, slot, id, target) end
  end
  return E.Commands.playerAction(st, 1, 1, id, target)
end

local function listen()
  local log = E.Ui.log() or {}
  for _, row in ipairs(log) do
    local text = type(row) == "table" and row.text or row
    if type(text) == "string" then lines[text] = true end
  end
end

local function describe(st)
  local out = {}
  for id = 0, st and st.double and 3 or 1 do
    local b = st and E.State.battler(st, id)
    if b then out[#out + 1] = who(b) .. " used " .. tostring(b.lastMoveId or b.lastMove) end
  end
  return table.concat(out, ", ")
end

local function play(double)
  local mine, theirs = team(double and 4 or 3), team(double and 4 or 3)
  E.Ui.reset({ headless = true })
  local ok, why = E.Battle.start({ headless = true, autoFight = false, playerParty = mine, session = E.session,
    foe = { party = theirs, doubleBattle = double }, trainerId = 1, double = double or nil, aiFlags = 7,
    trainerName = "ADV", trainerClass = 1, trainerClassName = "ADV", playerGender = 1 })
  if not ok then return fault("a battle did not start", tostring(why)) end
  local turns = 0
  for _ = 1, MAX_STEPS do
    if not E.Battle.isActive() then return turns end
    E.Battle.update(0, nil)
    local st = E.Battle.getState()
    if E.Battle._phase == "command" and st and not st.over and not E.Ui._pendingCommand then
      limits(st)
      turns = turns + 1
      if turns > MAX_TURNS * (double and 2 or 1) then return turns end
      E.Ui._pendingCommand = command(st)
    end
  end
  fault("a battle hung", tostring(E.Battle._phase) .. ": " .. describe(E.Battle.getState()))
  return turns
end

local function battles()
  local started, count, turns = os.time(), 0, 0
  while os.time() - started < SECONDS do
    local seed = SEED * 100003 + count
    math.randomseed(seed)
    require("src.core.game3.rng").SeedRng(seed % 65536)
    local ok, got = xpcall(function() return play(DOUBLES or count % 3 == 2) end, debug.traceback)
    listen()
    if ok then turns = turns + (got or 0)
    else
      local where = got:gsub("\n.*", "")
      fault("error: " .. where, describe(E.Battle.getState()) .. " seed " .. seed .. "\n" .. got)
    end
    if E.Battle.isActive() then pcall(E.Battle.abort) end
    count = count + 1
  end
  return count, turns
end

-- The battle's box is 27 tiles wide.
local WIDTH = 216

local function tooWide(text)
  for line in (text:gsub("\\[pl]", "\n") .. "\n"):gmatch("(.-)\n") do
    local width = E.Font.measure(line)
    if width > WIDTH then return width .. " px: " .. line end
  end
end

local function badLines()
  local file = os.getenv("FUZZ_LINES") and io.open(os.getenv("FUZZ_LINES"), "w")
  for text in pairs(lines) do
    if text:find("%%s") or text:find("nil") or text:find("table:") or text:find("STRINGID") or text:find("[{}]") then
      fault("a broken line", text)
    end
    local wide = tooWide(text)
    if wide then fault("a line too wide", wide) end
    if file then file:write(text:gsub("\n", "\\n"), "\n") end
  end
  if file then file:close() end
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  load(game)
  giveAbilities()
  local count, turns = battles()
  badLines()
  local out = 0
  for _ in pairs(used) do out = out + 1 end
  for what, row in pairs(faults) do print(("FAIL %s: %dx %s\n     %s"):format(version, row.count, what, row.detail)) end
  print(("ADV %s fuzz: %d battles, %d turns, %d abilities, %d faults, checks passed: %s"):format(version, count, turns,
    out, seen, tostring(seen == 0)))
  love.event.quit(seen == 0 and 0 or 1)
end
