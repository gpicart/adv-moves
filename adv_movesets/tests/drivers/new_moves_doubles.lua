-- Driver: the new moves in double battles (tools/driver.sh).
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_movesets/tests/drivers/new_moves_doubles.lua
-- Each move from the four places of the field: who it hits, and that the
-- partner is left alone; then with one foe about to faint.  U-turn and Volt
-- Switch change only their user.  At the end whole double battles, played
-- by the engine with teams that know only new moves (ADV_BATTLES, 30).
-- One move only: ADV_ONLY=DISCHARGE.
local U = require("tests.drivers.util")
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local ONLY, BATTLES = os.getenv("ADV_ONLY") or "", tonumber(os.getenv("ADV_BATTLES")) or 30
local SNORLAX, ILLUMINATE, TURNS = 143, 35, 60  -- 35: an ability that does nothing
local TEAMS = { 143, 94, 6, 9, 3, 65, 130, 149, 68, 34, 142, 121 }

local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1; print("FAIL " .. version .. ": " .. msg) end
  return cond
end

local function boot(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(220)
end

-- A headless double battle; `species(i)` and `moves(i)` for 1-4 (the
-- player's) and 5-8 (the trainer's).
local function start(game, species, moves, auto)
  local Party, Trainers = require("src.core.game3.party"), require("src.core.game3.scripting.trainers")
  local session = assert(require("src.core.game3.runtime").getSession())
  local foe
  for id = 1, 50 do
    foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party > 0 then break end
  end
  session.party, foe.party = {}, {}
  for i = 1, 4 do
    Party.giveMon(session, species(i), 60)
    local own = moves(i)
    if own then
      local mon = session.party[i]
      for slot = 1, 4 do mon.moves[slot], mon.pp[slot] = own[slot], own[slot] and 40 end
    end
    foe.party[i] = { species = species(i + 4), level = 60, moves = moves(i + 4) }
  end
  assert(require("src.core.game3.battle_bridge").start(nil, game, foe,
    { headless = true, autoFight = auto or false, fade = false, double = true }))
  local Battle = require("src.core.game3.battle")
  return Battle.getState(), Battle._adapter, Battle
end

local function reset(st, ad)
  for id = 0, 3 do
    local who = st.battlers[id]
    for _, key in ipairs({ "expProtected", "semiInvulnerable", "expMustRecharge", "expLockedMove", "_faintAnnounced",
      "expUnableToMove", "flinched", "confusionTurns", "twoTurnTarget" }) do who[key] = nil end
    who.stages = { attack = 0, defense = 0, speed = 0, spAtk = 0, spDef = 0, accuracy = 0, evasion = 0 }
    who.ability, who.type1, who.type2 = ILLUMINATE, 11, 11  -- Water: every type touches it
    ad:clearStatus(who)
    who.mon.maxHp = 999
    for _, stat in ipairs({ "attack", "defense", "speed", "spAtk", "spDef" }) do who.mon[stat] = 100 end
    ad:setHp(who, 999)
  end
end

-- The places a move must reach from `user` aimed at `target`.
local function reach(rec, user, target)
  if rec.power == 0 then return {} end
  if rec.target == "both" then return { [target] = true, [(target + 2) % 4] = true } end
  if rec.target == "foesAndAlly" then
    local all = { [0] = true, true, true, true }
    all[user] = nil
    return all
  end
  return { [target] = true }
end

local function use(st, ad, rec, user, target)
  local Moves = require("src.core.game3.battle.moves")
  local get = Moves.get
  Moves.get = function(...)  -- sure to hit
    local row = get(...)
    row.accuracy = row.accuracy > 0 and 100 or 0
    return row
  end
  local lines = {}
  local ok, err = pcall(require("src.core.game3.battle.engine").resolveMove, st.battlers[user], st.battlers[target],
    rec.number, nil, ad, st, lines)
  Moves.get = get
  return check(ok, ("%s from %d to %d: %s"):format(rec.id, user, target, tostring(err))), lines
end

local PAIRS = { { 0, 1 }, { 0, 3 }, { 2, 1 }, { 2, 3 }, { 1, 0 }, { 3, 2 } }

local function checkReach(st, ad, rec)
  for _, pair in ipairs(PAIRS) do
    local user, target = pair[1], pair[2]
    reset(st, ad)
    if use(st, ad, rec, user, target) and rec.effect ~= "SEMI_INVULNERABLE" then
      local want = reach(rec, user, target)
      for id = 0, 3 do
        local hit = ad:hp(st.battlers[id]) < 999
        if id ~= user then
          check(hit == (want[id] == true), ("%s from %d to %d: place %d %s"):format(rec.id, user, target, id,
            hit and "is hit" or "is not hit"))
        end
      end
    end
  end
end

-- One foe goes down: a spread move still reaches the others.
local function checkFaint(st, ad, rec)
  if rec.power == 0 or rec.effect == "SEMI_INVULNERABLE" then return end
  reset(st, ad)
  ad:setHp(st.battlers[1], 1)
  use(st, ad, rec, 0, 1)
  check(ad:isFainted(st.battlers[1]), rec.id .. ": the foe at 1 HP faints")
  check((ad:hp(st.battlers[3]) < 999) == (reach(rec, 0, 1)[3] == true), rec.id .. ": the other foe")
end

local function onField(st)
  local list = {}
  for id = 0, 3 do list[id] = st.battlers[id].partyIndex end
  return list
end

local function checkSwitch(st, ad, rec)
  for _, pair in ipairs({ { 0, 3 }, { 2, 1 }, { 1, 2 }, { 3, 0 } }) do
    reset(st, ad)
    local before = onField(st)
    use(st, ad, rec, pair[1], pair[2])
    local after = onField(st)
    for id = 0, 3 do
      check((before[id] ~= after[id]) == (id == pair[1]), ("%s from %d: place %d had %s, has %s"):format(rec.id,
        pair[1], id, tostring(before[id]), tostring(after[id])))
    end
    check(after[0] ~= after[2] and after[1] ~= after[3], rec.id .. ": nobody is on the field twice")
  end
end

local SWITCHES = { U_TURN = true, VOLT_SWITCH = true }

local function checkMoves(game, set)
  local count = 0
  local st, ad = start(game, function() return SNORLAX end, function() end)
  check(st.double and st.battlers[3] ~= nil, "a double battle")
  for number = 355, 429 do
    local rec = set.byNumber[number]
    if rec and (ONLY == "" or ONLY == rec.id) then
      count = count + 1
      if SWITCHES[rec.id] then checkSwitch(st, ad, rec) else checkReach(st, ad, rec) end
      checkFaint(st, ad, rec)
    end
  end
  require("src.core.game3.battle_bridge").finishPending("win")
  print(("ADV %s: %d new moves in doubles"):format(version, count))
end

-- Counts the Pokemon that Toxic Spikes poison as they come in.
local function countSpikes(Engine)
  local count, original = { poisoned = 0 }, Engine.switchInEffects
  Engine.switchInEffects = function(st, ad, battler, opts)
    local before = battler and ad:status(battler)
    local result = original(st, ad, battler, opts)
    local status = battler and opts and opts.spikes and not before and ad:status(battler)
    if status == "PSN" or status == "TOX" then count.poisoned = count.poisoned + 1 end
    return result
  end
  function count.stop() Engine.switchInEffects = original end
  return count
end

-- Whole battles: move sets dealt so that every new move is known by someone.
local function playBattles(game, set)
  local numbers, used = {}, {}
  for number = 355, 429 do if set.byNumber[number] then numbers[#numbers + 1] = number end end
  local Engine, dealt = require("src.core.game3.battle.engine"), 0
  local resolve = Engine.resolveMove
  Engine.resolveMove = function(user, target, move, ...)
    used[tonumber(move) or 0] = true
    return resolve(user, target, move, ...)
  end
  local spikes = countSpikes(Engine)
  for battle = 1, BATTLES do
    local ok, err = pcall(function()
      local st, _, Battle = start(game, function(i) return TEAMS[(battle * 5 + i * 3) % #TEAMS + 1] end, function()
        local own = {}
        for slot = 1, 4 do dealt = dealt + 1; own[slot] = numbers[(dealt * 7) % #numbers + 1] end
        return own
      end, true)
      for _ = 1, TURNS * 200 do
        if not Battle.isActive() then break end
        Battle.update(1 / 60, nil)
      end
      check(not Battle.isActive(), ("battle %d ends (turn %s, phase %s)"):format(battle, tostring(st.turn),
        tostring(Battle._phase)))
      print(("ADV %s: battle %d: %s in %s turns"):format(version, battle, tostring(st.result), tostring(st.turn)))
    end)
    check(ok, ("battle %d: %s"):format(battle, tostring(err)))
  end
  Engine.resolveMove = resolve
  spikes.stop()
  check(spikes.poisoned > 0, "Toxic Spikes poisoned someone who came in")
  print(("ADV %s: poisoned by Toxic Spikes on coming in: %d"):format(version, spikes.poisoned))
  local never = {}
  for _, number in ipairs(numbers) do if not used[number] then never[#never + 1] = set.byNumber[number].id end end
  print(("ADV %s: never used in the battles: %s"):format(version, table.concat(never, " ")))
end

local function run(game)
  boot(game)
  local exports = game.mods and game.mods.exports and game.mods.exports.adv_movesets
  if not check(exports and exports.NewMoves, "adv_movesets loaded with NEW MOVES") then return end
  checkMoves(game, exports.NewMoves)
  if ONLY == "" then playBattles(game, exports.NewMoves) end
end

return function(game)
  local ok, err = pcall(run, game)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
