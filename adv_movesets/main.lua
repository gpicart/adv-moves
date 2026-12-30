-- Advance Movesets: modern move data and movesets (docs/dev/moves-plan.md)
-- and new moves (docs/dev/new-moves.md) for the Gen 3 games.  One of the
-- mods of the Advance Moves pack (docs/dev/pack-plan.md); it needs none of
-- the others.
--
-- It loads after Advance Fairy, whose type the Fairy moves take, and before
-- Advance Split, which asks it for the new moves' categories.  Other mods
-- use `mod.find("adv_movesets").exports`.

-- `place` and `atStart`: src/shared/OptionsPage.lua.
local OPTIONS = {
  { key = "movedata", place = 4, atStart = true, type = "choice", label = "MOVE DATA",
    default = "modern", choices = { { "MODERN", "modern" }, { "ORIGINAL", "original" } } },
  { key = "movesets", place = 5, atStart = true, type = "choice", label = "MOVESETS",
    default = "advance", choices = { { "ADVANCE", "advance" }, { "ORIGINAL", "original" } } },
  { key = "newmoves", place = 6, atStart = true, type = "toggle", label = "NEW MOVES", default = true },
}

local function report(what, list)
  if #list > 0 then print("[adv_movesets] " .. what .. ": " .. table.concat(list, ", ")) end
end

-- MOVE DATA: modern power, accuracy, PP and type; read when the game
-- starts.  Returns whether it is on.
local function applyMoveData(mod, load)
  if mod.options:get("movedata") == "original" then return false end
  report("move data: left as they are", load("MoveData").apply(mod.content))
  return true
end

-- What the new moves need from the engine.
local function newMovesEnv(load)
  local Moves = require("src.core.game3.battle.moves")
  return {
    Patch = load("shared.Patch"),
    Fx = load("newmoves.Fx"), AnimKit = load("newmoves.AnimKit"),
    Moves = Moves,
    Pokemon = require("src.core.game3.pokemon"),
    EffectIds = require("src.core.game3.battle.effect_ids"),
    Abilities = require("src.core.game3.battle.abilities"),
    Hit = require("src.core.game3.battle.effects.hit"),
    Damage = require("src.core.game3.battle.damage"),
    ModBattle = require("src.core.game3.battle.mod_registries"),
    Anim = require("src.core.game3.battle.anim"),
    AnimTasks = require("src.core.game3.battle.anim_tasks"),
    AnimPal = require("src.core.game3.battle.anim_pal"),
    BattleText = require("src.core.game3.battle.battle_text"),
    SummaryData = require("src.core.game3.summary_data"),
    Kit = require("src.ui.game3.rse.scene_kit"),
    Contest = require("src.core.game3.rse.contest"),
    family = function() return require("src.core.game3.profile").active().family end,
    numberOf = function(name) return Moves.numForName(name) end,
  }
end

-- NEW MOVES off: the save's new moves turn back into Gen 3 ones.
local function installStandIns(load, set)
  local Moves = require("src.core.game3.battle.moves")
  local Daycare = require("src.core.game3.daycare")
  load("newmoves.StandIn").install({
    Game3 = require("src.core.Game3"),
    Patch = load("shared.Patch"),
    dayCare = function(session)
      local pair, single = Daycare.stateOf(session) or {}, Daycare.route5Of(session) or {}
      return { a = Daycare.mon(pair, 1), b = Daycare.mon(pair, 2), c = single.mon }
    end,
    standInOf = function(number)
      local rec = set.byNumber[number or -1]
      return rec and Moves.numForName(rec.standIn)
    end,
    ppOf = function(number) return Moves.get(number).pp end,
  })
end

-- NEW MOVES: the later games' moves (src/NewMoves.lua).  Always there, so
-- a save that has one works; the option says whether Pokemon learn them,
-- and off, whether the ones already known turn back.  Read when the game
-- starts.  Returns the moves, with `on`.
local function applyNewMoves(mod, load)
  local NewMoves = load("NewMoves")
  local set, env = NewMoves.collect(load), newMovesEnv(load)
  set.on = mod.options:get("newmoves") ~= false
  report("new moves: refused", NewMoves.register(mod.content, set))
  NewMoves.installRows(env, set)
  NewMoves.installReload(env, set)
  NewMoves.installTraits(env, set)
  NewMoves.installText(env, set)
  NewMoves.installContest(env, set)
  NewMoves.installAnimations(env, set)
  load("newmoves.Rules").install(env, set)
  NewMoves.installOwn(env, set, load)
  if not set.on then installStandIns(load, set) end
  return set
end

-- { move id = { species number = true } }: who a TM or a tutor teaches.
local function learnersOf(mod, load)
  return load("Machines").learners(load("TeachData"), function(name)
    local rec = mod.content.pokemon:get(name)
    return rec and rec.index
  end)
end

-- The TMs of the new moves (src/Machines.lua): always there, as a save may
-- hold one; with NEW MOVES off no Pokemon can learn them.
local function installMachines(mod, load, newMoves, category)
  local Machines, ItemsData = load("Machines"), require("src.core.game3.items_data")
  local set = Machines.collect(newMoves.records)
  local frlg = require("src.core.game3.profile").active().family == "frlg"
  report("TMs: refused", Machines.register(mod.content, set, {
    pocket = frlg and "TM_CASE" or "TM_HM",
  }))
  local env = {
    ItemsData = ItemsData,
    Bag = require("src.core.game3.bag"),
    Pokemon = require("src.core.game3.pokemon"),
    Breeding = require("src.core.game3.breeding"),
    Kanto = require("src.ui.game3.bag_chrome"),
    Hoenn = require("src.ui.game3.rse.bag_chrome"),
    Case = require("src.ui.game3.tm_case_chrome"),
    Patch = load("shared.Patch"),
    PSYCHIC = load("shared.Category").TYPE_ID.PSYCHIC,
    category = category,
    typeOf = newMoves.typeOf,
    learners = learnersOf(mod, load),
    on = function() return newMoves.on end,
  }
  Machines.install(env, set)
  Machines.installDescriptions(env, set)
  Machines.installPictures(env, set)
  Machines.installPocket(env)
  Machines.installOrder(env)
  return set
end

-- MOVESETS: level-up lists from the latest games, and the TM/HM, tutor
-- and egg moves they add; read when the game starts.  Returns whether they
-- are on, and what only the player's Pokemon read of them.
local function applyMovesets(mod, load, newMoves)
  if mod.options:get("movesets") == "original" then return false end
  local Movesets = load("Movesets")
  local missing, tutors, player = Movesets.apply(mod.content, load("MovesetData"), function(move)
    return newMoves.numbers[move] ~= nil and not (newMoves.on and newMoves.records[move])
  end)
  report("movesets: not in this game's data", missing)
  local moveName = {}
  for id, rec in mod.content.moves:each() do
    if rec.index then moveName[rec.index] = id end
  end
  Movesets.install({
    MoveLearn = require("src.core.game3.move_learn"),
    Pokemon = require("src.core.game3.pokemon"),
    Patch = load("shared.Patch"),
    tutors = tutors,
    moveName = function(n) return moveName[n] end,
  })
  return true, player
end

-- The moves of a Pokemon's pre-evolutions (src/LineMoves.lua), with either
-- MOVESETS, and with ADVANCE the moves offered on evolving
-- (src/PlayerMoves.lua; `player`: from applyMovesets).  Returns the reader of
-- the full lists and the reader of the moves on evolving.
local function installLineMoves(load, player)
  local LineMoves, Pokemon = load("LineMoves"), require("src.core.game3.pokemon")
  local PlayerMoves = load("PlayerMoves")
  local own = PlayerMoves.reader(player, require("src.core.game3.battle.moves").numForName)
  PlayerMoves.install({
    Evolution = require("src.core.game3.evolution"), LearnMove = require("src.core.game3.battle.learn_move"),
    Pokemon = Pokemon, Patch = load("shared.Patch"),
  }, own)
  local reader = LineMoves.reader(Pokemon, own.late, player ~= nil)
  LineMoves.install({
    Pokemon = Pokemon, MoveLearn = require("src.core.game3.move_learn"), Patch = load("shared.Patch"),
  }, reader)
  return reader, own
end

-- The strong moves of the ones that evolve with a stone, kept for later in
-- the relearners (src/StoneMoves.lua), with MOVESETS on ADVANCE.
local function installStoneMoves(load, line)
  local Moves = require("src.core.game3.battle.moves")
  load("StoneMoves").install({
    Pokemon = require("src.core.game3.pokemon"), MoveLearn = require("src.core.game3.move_learn"),
    Patch = load("shared.Patch"), powerOf = function(move) return Moves.get(move).power end,
  }, line)
end

-- The new TMs in the marts.  Returns the clerk for other mods.
local function installTmShops(mod, load, state)
  local World = load("shared.World")
  local ItemsData, Pokemon = require("src.core.game3.items_data"), require("src.core.game3.pokemon")
  return load("TmShops").install({
    toText = require("src.core.game3.scripting.text_ir").fromAscii, bundle = World.scriptBundle,
    Marts = require("src.core.game3.marts"),
    Patch = load("shared.Patch"),
    set = state.machines,
    on = function() return state.newMoves.on end,
    badges = World.bestRegionCounter(mod.find), hasBadge = World.badgeAsker(mod.find),
    currentMap = World.currentMap,
    isTm = function(id) return ItemsData.isTm(id) end,
    powerOf = function(id)
      return tonumber(require("src.core.game3.battle.moves").get(Pokemon.moveFromTmItem(id)).power) or 0
    end,
  })
end

-- What the first tutor's walk to the player asks of the engine.
local function addWalking(env)
  local Player, Collision = require("src.core.game3.player"), require("src.core.game3.collision")
  local Flags, Objects = require("src.core.game3.scripting.flags"), env.Objects
  local NAMES = { [0x10] = "down", [0x11] = "up", [0x12] = "left", [0x13] = "right" }
  function env.player() return { x = Player.cellX, y = Player.cellY } end
  -- On the mat of a door out: not from upstairs, nor continuing a save.
  function env.atDoor()
    return Collision.arrowWarpDir(Collision.behavior(Player.cellX, Player.cellY)) == "down"
  end
  function env.isFree(tutor, from, to, way)
    return not Objects.playerBlocks(to.x, to.y, tutor.currentElevation)
      and Collision.canEnter(nil, to.x, to.y, { fromX = from.x, fromY = from.y, dir = NAMES[way.byte],
        surfing = false, elevation = tutor.currentElevation }) == true
  end
  function env.walk(tutor, bytes, done) Objects.applyMovement(tutor.localId, bytes, done) end
  function env.setResult(ctx, value) Flags.setVar(env.Space.getStore(), ctx, 0x800D, value) end
end

-- The tutors of the new moves.  With NEW MOVES off nobody is there.  Returns
-- the moves, and the tutor for other mods.
local function installNewTutors(mod, load, newMoves)
  local Tutors, Patch, World = load("Tutors"), load("shared.Patch"), load("shared.World")
  local set = Tutors.collect(newMoves.records)
  local look = Tutors.LOOK[require("src.core.game3.profile").active().family == "frlg" and "frlg" or "rse"]
  Tutors.installMoves({
    MoveLearn = require("src.core.game3.move_learn"), Patch = Patch,
    learners = learnersOf(mod, load), on = function() return newMoves.on end,
  }, set)
  if not newMoves.on then return set, { isOn = function() return false end } end
  local env = {
    Objects = require("src.core.game3.objects"),
    OwSprites = require("src.core.game3.ow_sprites"),
    Space = require("src.core.game3.scripting.space"),
    Natives = require("src.core.game3.scripting.natives"),
    Choice = require("src.ui.game3.choice"),
    PartyMenu = require("src.ui.game3.party_menu"),
    Patch = Patch, look = look,
    toText = require("src.core.game3.scripting.text_ir").fromAscii,
    bundle = World.scriptBundle, badges = World.badgeCounter(mod.find), currentMap = World.currentMap,
    session = function() return require("src.core.game3.runtime").getSession() end,
    closeMessage = function() require("src.ui.game3.message").close() end,
    story = {
      met = function() return mod.save:get("tutormet") == true end,
      meet = function() mod.save:set("tutormet", true) end,
    },
  }
  addWalking(env)
  Tutors.installLook(env, look)
  return set, Tutors.install(env, set, mod.events)
end

-- What other mods read.  With MOVESETS on, the new lists are the engine's
-- own once the game starts, so mods ask the engine (Pokemon.learnset,
-- movesAtLevel, canLearnTmIndex, eggMoves, MoveLearn.canLearnTutorMove).
local function publish(mod, load, state)
  local exports = mod.exports or {}
  mod.exports = exports
  exports.MoveData = load("MoveData")
  exports.modernMoves = function() return state.moveData end
  exports.Movesets = load("Movesets")
  exports.movesets = function() return state.movesets end
  -- What the player's Pokemon of a species can learn by level, its
  -- pre-evolutions' moves too: { { level, move number }, ... } by level.
  -- Pokemon.learnset stays the species' own list.
  exports.lineMoves = state.line.rows
  -- The moves a species is offered on evolving into it, at any level: a list
  -- of move numbers, empty with MOVESETS on ORIGINAL.
  exports.evolutionMoves = state.evolving.evolution
  -- The new moves: records[id], byNumber[number]; whether Pokemon learn them.
  exports.NewMoves = state.newMoves
  exports.newMoves = function() return state.newMoves.on end
  -- The new TMs: [item number] = { tm, id, move, badge }.  Who learns one:
  -- Pokemon.canLearnTmItem(species, item number).
  exports.machines = state.machines
  -- The new tutor moves: [number] = { id, move, tutor, badges }.  Who
  -- learns one: MoveLearn.canLearnTutorMove(species, number).
  exports.tutorMoves = state.tutorMoves
  exports.Tutors = load("Tutors")
  -- For a mod with a place of its own for them (TmShops.elsewhere,
  -- Tutors.elsewhere): isOn(), missing(), script().
  exports.tmClerk, exports.tutor = state.tmClerk, state.tutor
end

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)
  load("shared.OptionsPage").add(mod, OPTIONS)

  local category = load("shared.Category").asker(mod.find, require("src.core.game3.battle.moves").get)
  local state = {}
  state.moveData = applyMoveData(mod, load)
  state.newMoves = applyNewMoves(mod, load)
  local player
  state.movesets, player = applyMovesets(mod, load, state.newMoves)
  state.line, state.evolving = installLineMoves(load, player)
  if state.movesets then installStoneMoves(load, state.line) end
  state.machines = installMachines(mod, load, state.newMoves, category)
  state.tmClerk = installTmShops(mod, load, state)
  state.tutorMoves, state.tutor = installNewTutors(mod, load, state.newMoves)
  publish(mod, load, state)
end
