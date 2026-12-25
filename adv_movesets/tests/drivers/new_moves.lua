-- Driver: the new moves in a real Gen 3 battle (tools/driver.sh).
--   VERSION=emerald|ruby|sapphire|firered|leafgreen tools/driver.sh adv_movesets/tests/drivers/new_moves.lua
-- For every move of src/newmoves/: its number, name, row, description and
-- contest data as the engine answers them, its animation built, one use in
-- battle, and its own checks (tests/newmoves/<Type>.lua).  One type or
-- move only: ADV_ONLY=Fairy, ADV_ONLY=PLAY_ROUGH.
--
-- A type's file returns { MOVE_ID = function(t) ... }, with:
--   t.use(id, opts)   both battlers reset (999 HP, every stat 100, stages 0, no
--                     status), then the move through the engine.  opts: hp (the
--                     target's), userHp, chance and accuracy (this once),
--                     by = "them" (the foe uses it), keep = true (no
--                     reset).  Sets t.damage, t.lines (the texts).
--   t.me, t.them      the battlers; t.st the battle; t.ad its adapter
--   t.stage(who, stat), t.status(who), t.hp(who), t.fainted(who)
--   t.types(who, type1, type2)  the engine's type numbers (t.TYPE.WATER)
--   t.check(ok, what)
-- Both start with an ability that does nothing; set who.ability for more.
local U = require("tests.drivers.util")
local ROOT = os.getenv("ADV_MODS_ROOT") or "."
local ONLY = os.getenv("ADV_ONLY") or ""
local version = os.getenv("ADV_DRIVER_VERSION") or "?"

local ILLUMINATE = 35  -- an ability that does nothing in battle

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

local function startBattle(game)
  local Party = require("src.core.game3.party")
  local Trainers = require("src.core.game3.scripting.trainers")
  local Bridge = require("src.core.game3.battle_bridge")
  Party.giveMon(assert(require("src.core.game3.runtime").getSession()), 143, 60)  -- Snorlax
  local foe
  for id = 1, 50 do
    foe = Trainers.foeFromId(id)
    if foe and foe.party and #foe.party > 0 then break end
  end
  assert(Bridge.start(nil, game, foe, { headless = true, autoFight = false, fade = false }))
  local Battle = require("src.core.game3.battle")
  return Battle.getState(), Battle._adapter
end

-- The state a battler starts every use from.
local function reset(ad, who, hp)
  for _, key in ipairs({ "expProtected", "semiInvulnerable", "expRecharge", "expLockedMove", "_faintAnnounced",
    "expUnableToMove", "flinched", "confusionTurns" }) do who[key] = nil end
  who.stages = { attack = 0, defense = 0, speed = 0, spAtk = 0, spDef = 0, accuracy = 0, evasion = 0 }
  ad:clearStatus(who)
  who.mon.maxHp = 999
  for _, stat in ipairs({ "attack", "defense", "speed", "spAtk", "spDef" }) do who.mon[stat] = 100 end
  ad:setHp(who, hp or 999)
end

local function newBench(st, ad)
  local Engine = require("src.core.game3.battle.engine")
  local Moves = require("src.core.game3.battle.moves")
  local t = { st = st, ad = ad, me = st.player, them = st.enemy, TYPE = require("src.core.game3.battle.types").ID }
  -- Moves.get answers a new row each time: this once, with other odds.
  local function withOdds(opts, fn)
    local get = Moves.get
    Moves.get = function(...)
      local row = get(...)
      row.secondaryChance = opts.chance == 0 and -1 or opts.chance or row.secondaryChance  -- the roll is 0 to 99 <= it
      if opts.accuracy then row.accuracy = opts.accuracy elseif not opts.roll then row.accuracy = 100 end
      return row
    end
    local ok, err = pcall(fn)
    Moves.get = get
    if not ok then error(err, 0) end
  end
  function t.use(id, opts)
    opts = opts or {}
    local user, target = t.me, t.them
    if opts.by == "them" then user, target = target, user end
    if not opts.keep then reset(ad, user, opts.userHp); reset(ad, target, opts.hp) end
    local before = ad:hp(target)
    t.lines = {}
    -- "Accuracy 0" is a certain miss: the roll is 1 to 100.
    withOdds(opts, function()
      Engine.resolveMove(user, target, Moves.numForName(id), nil, ad, st, t.lines)
    end)
    t.damage = before - ad:hp(target)
    return t.damage
  end
  function t.stage(who, stat) return who.stages[stat] or 0 end
  function t.status(who) return ad:status(who) end
  function t.hp(who) return ad:hp(who) end
  function t.fainted(who) return ad:isFainted(who) end
  function t.types(who, a, b) who.type1, who.type2 = a, b or a end
  -- Before a move's checks: no ability in the way, and no turn left over
  -- from another move's (a plan, who has moved).
  function t.plain()
    t.me.ability, t.them.ability = ILLUMINATE, ILLUMINATE
    t.me.expMovedThisTurn, t.them.expMovedThisTurn, st.turnActions = nil, nil, nil
  end
  return t
end

-- What the engine, the screens and Advance Split (`category`) answer about a
-- move.
local function checkFacts(category, rec)
  local Moves = require("src.core.game3.battle.moves")
  local Pokemon = require("src.core.game3.pokemon")
  local Summary = require("src.core.game3.summary_data")
  local Profile = require("src.core.game3.profile")
  local row = Moves.get(rec.number)
  local function want(ok, what) check(ok, rec.id .. ": " .. what) end
  want(Moves.numForName(rec.id) == rec.number, "number " .. rec.number)
  want(Pokemon.moveName(rec.number) == rec.name, "name " .. tostring(Pokemon.moveName(rec.number)))
  want(row.power == rec.power and row.pp == rec.pp and row.accuracy == rec.accuracy, "power, accuracy, PP")
  want(Pokemon.battleMove(rec.number) ~= nil, "the screens' row")
  want(row.category == rec.category and category(rec.number) == rec.category, "category")
  want(row.priority == (rec.priority or 0) and row.target ~= nil and row.flags ~= nil, "priority, target, flags")
  want(Moves.numForName(rec.standIn) and Moves.numForName(rec.standIn) <= 354, "stand-in " .. rec.standIn)
  want(#Summary.moveDescription(rec.number, rec.name) > 10, "description")
  if Profile.active().family == "rse" then
    local own = require("src.ui.game3.rse.scene_kit").loadLua("data/generated/gba/pokemon/contest_moves.lua")
    want(own and own.moves[rec.number] and require("src.core.game3.rse.contest").data().moves[rec.number],
      "contest data")
  end
end

local function checkAnimation(rec)
  local Anim = require("src.core.game3.battle.anim")
  local plain, own = Anim.scriptForMove(999), Anim.scriptForMove(rec.number)
  check(own ~= plain and type(own) == "table" and #own > 2, rec.id .. ": animation built")
end

-- One use of every move: an attack takes HP.
local function checkUse(t, rec)
  t.types(t.them, t.TYPE.WATER)
  if rec.type == "WATER" then t.types(t.them, t.TYPE.NORMAL) end
  t.use(rec.id)
  if rec.effect == "SEMI_INVULNERABLE" then t.use(rec.id, { keep = true }) end  -- its second turn
  check(table.concat(t.lines, " "):find(rec.name, 1, true), rec.id .. ": its name in the battle text")
  t.ad:sayText("STRINGID_PKMNMOVEISDISABLED", { active = t.me, currentMove = rec.number })
  if rec.power > 0 then check(t.damage > 0, rec.id .. ": takes HP") end
end

local function run(game)
  boot(game)
  local exports = game.mods and game.mods.exports and game.mods.exports.adv_movesets
  if not check(exports and exports.NewMoves, "adv_movesets loaded with NEW MOVES") then return end
  local st, ad = startBattle(game)
  local t, moves = newBench(st, ad), 0
  local Ids = assert(loadfile(ROOT .. "/adv_movesets/src/newmoves/Ids.lua"))()
  for _, typeName in ipairs(Ids.TYPES) do
    local own = assert(loadfile(ROOT .. "/adv_movesets/tests/newmoves/" .. typeName .. ".lua"))()
    for id, rec in pairs(exports.NewMoves.records) do
      if rec.type == typeName:upper() and (ONLY == "" or ONLY == typeName or ONLY == id) then
        moves = moves + 1
        t.check = function(ok, what) return check(ok, id .. ": " .. what) end
        checkFacts(game.mods.exports.adv_split.category, rec)
        checkAnimation(rec)
        t.plain()
        checkUse(t, rec)
        if check(own[id], id .. ": no checks in tests/newmoves/" .. typeName .. ".lua") then
          t.plain()
          local ok, err = pcall(own[id], t)
          check(ok, id .. ": " .. tostring(err))
        end
      end
    end
  end
  check(moves > 0, "moves to check")
  print(("ADV %s: %d new moves"):format(version, moves))
end

return function(game)
  local ok, err = pcall(run, game)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
