-- Advance Moves: move changes for the Gen 3 games: the physical/special
-- split (docs/dev/split-plan.md), then Fairy, modern move data and
-- movesets (docs/dev/moves-plan.md), new moves (docs/dev/new-moves.md) and
-- the modern held items (docs/dev/items-plan.md).
--
-- This file loads the modules, connects each to its option and to the
-- engine, and gives other mods what they need through
-- `mod.find("adv_moves").exports`.  One function per part; `load(name)`
-- is this mod's src/<name>.lua.

local OPTIONS = {
  { key = "split", type = "toggle", label = "SPLIT", default = true },
  { key = "mark", type = "toggle", label = "CATEGORY MARK", default = true },
  { key = "fairy", type = "toggle", label = "FAIRY", default = true },
  { key = "movedata", type = "choice", label = "MOVE DATA", default = "modern",
    choices = { { "MODERN", "modern" }, { "ORIGINAL", "original" } } },
  { key = "movesets", type = "choice", label = "MOVESETS", default = "advance",
    choices = { { "ADVANCE", "advance" }, { "ORIGINAL", "original" } } },
  { key = "newmoves", type = "toggle", label = "NEW MOVES", default = true },
  { key = "tms", type = "toggle", label = "REUSABLE TMS", default = true },
  { key = "tutors", type = "toggle", label = "REUSABLE TUTORS", default = true },
  { key = "relearn", type = "toggle", label = "RELEARN", default = true },
  { key = "dexmoves", type = "toggle", label = "DEX MOVES", default = true },
  { key = "itemdata", type = "choice", label = "ITEM DATA", default = "modern",
    choices = { { "MODERN", "modern" }, { "ORIGINAL", "original" } } },
  { key = "itemshops", type = "toggle", label = "ITEM SHOPS", default = true },
  { key = "bagspace", type = "choice", label = "BAG SPACE", default = "unlimited",
    choices = { { "UNLIMITED", "unlimited" }, { "ORIGINAL", "original" } } },
}

local function report(what, list)
  if #list > 0 then print("[adv_moves] " .. what .. ": " .. table.concat(list, ", ")) end
end

-- FAIRY: the type, its matchups, species and moves, through the content
-- registries; read when the game starts.  Returns whether it is on.
local function applyFairy(mod, load)
  if mod.options:get("fairy") == false then return false end
  report("Fairy: not in this game's data", load("Fairy").apply(mod.content))
  return true
end

-- FAIRY's icon, wherever a screen shows a type as a picture.
local function installFairyIcon(load)
  local Rse, Rs = require("src.ui.game3.rse.summary_menu"), require("src.ui.game3.rs.summary_menu")
  local env = {
    Patch = load("Patch"),
    graphics = function() return love and love.graphics end,
    Badges = { require("src.ui.game3.summary_chrome"), require("src.ui.game3.pokedex_chrome") },
    Kit = require("src.ui.game3.rse.scene_kit"),
    Summaries = {
      { module = Rse, contest = function() return Rse.page() == Rse.PAGE.CONTEST_MOVES end },
      { module = Rs, contest = function() return Rs._page == 3 end },
    },
  }
  local FairyIcon = load("FairyIcon")
  FairyIcon.installBadges(env)
  FairyIcon.installSheets(env)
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
    Patch = load("Patch"), Categories = load("Categories"),
    Fx = load("newmoves.Fx"), AnimKit = load("newmoves.AnimKit"),
    Moves = Moves,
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
    Patch = load("Patch"),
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
  NewMoves.installTraits(env, set)
  NewMoves.installText(env, set)
  NewMoves.installContest(env, set)
  NewMoves.installAnimations(env, set)
  load("newmoves.Rules").install(env, set)
  NewMoves.installOwn(env, set, load)
  if not set.on then installStandIns(load, set) end
  return set
end

-- What a TM's description calls the move: its category with SPLIT on, its
-- type's with it off.  Read when the game starts.
local function categoryLabel(mod, load)
  local Categories, split = load("Categories"), mod.options:get("split") ~= false
  return function(rec)
    if split or rec.power == 0 then return rec.category end
    return Categories.byType(Categories.TYPE_ID[rec.type] or Categories.TYPE_ID.PSYCHIC)
  end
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
local function installMachines(mod, load, newMoves)
  local Machines, ItemsData = load("Machines"), require("src.core.game3.items_data")
  local set = Machines.collect(newMoves.records)
  local frlg = require("src.core.game3.profile").active().family == "frlg"
  report("TMs: refused", Machines.register(mod.content, set, {
    pocket = frlg and "TM_CASE" or "TM_HM", category = categoryLabel(mod, load),
  }))
  local env = {
    ItemsData = ItemsData,
    Pokemon = require("src.core.game3.pokemon"),
    Breeding = require("src.core.game3.breeding"),
    Kanto = require("src.ui.game3.bag_chrome"),
    Hoenn = require("src.ui.game3.rse.bag_chrome"),
    Case = require("src.ui.game3.tm_case_chrome"),
    Patch = load("Patch"),
    PSYCHIC = load("Categories").TYPE_ID.PSYCHIC,
    learners = learnersOf(mod, load),
    on = function() return newMoves.on end,
  }
  Machines.install(env, set)
  Machines.installPictures(env, set)
  return set
end

-- MOVESETS: level-up lists from the latest games, and the TM/HM, tutor
-- and egg moves they add; read when the game starts.  Returns whether they
-- are on.
local function applyMovesets(mod, load, newMoves)
  if mod.options:get("movesets") == "original" then return false end
  local Movesets = load("Movesets")
  local missing, tutors = Movesets.apply(mod.content, load("MovesetData"), function(move)
    return newMoves.numbers[move] ~= nil and not (newMoves.on and newMoves.records[move])
  end)
  report("movesets: not in this game's data", missing)
  local moveName = {}
  for id, rec in mod.content.moves:each() do
    if rec.index then moveName[rec.index] = id end
  end
  Movesets.install({
    MoveLearn = require("src.core.game3.move_learn"),
    Patch = load("Patch"),
    tutors = tutors,
    moveName = function(n) return moveName[n] end,
  })
  return true
end

-- SPLIT: the engine's battle modules (permission engine_internals): the
-- one question they all ask, and the places that know which move it is
-- about.
local function installSplit(load, enabled)
  load("Split").install({
    Types = require("src.core.game3.battle.types"),
    Damage = require("src.core.game3.battle.damage"),
    Hit = require("src.core.game3.battle.effects.hit"),
    Engine = require("src.core.game3.battle.engine"),
    Moves = require("src.core.game3.battle.moves"),
    Categories = load("Categories"),
    Patch = load("Patch"),
    enabled = enabled,
  })
end

-- category(move number or name): "physical", "special" or "status" as the
-- battle plays it now (the type rule with SPLIT off); nil for a move the
-- game lacks.
local function newCategory(Categories, enabled)
  local Moves = require("src.core.game3.battle.moves")
  return function(moveId)
    local ok, def = pcall(Moves.get, moveId)
    if not ok or type(def) ~= "table" then return nil end
    if enabled() then return Categories.of(def.numId, def.power, def.type) end
    if (tonumber(def.power) or 0) == 0 then return "status" end
    return Categories.byType(def.type)
  end
end

-- A toggle option, read on every call.
local function toggle(mod, key)
  return function() return mod.options:get(key) ~= false end
end

-- CATEGORY MARK: the mark in the battle move box, beside the type's name.
local function installMark(mod, load, category)
  local BattleUi = require("src.core.game3.battle.ui")
  load("Mark").install({
    Ui = BattleUi,
    RomText = require("src.core.game3.rom_text"),
    Types = require("src.core.game3.battle.types"),
    Chrome = require("src.ui.game3.battle_chrome"),
    font = function()
      local P = require("src.core.game3.profile").forSession(BattleUi._session)
      return require(P.font.module)
    end,
    category = category,
    on = toggle(mod, "mark"),
    Patch = load("Patch"),
    graphics = function() return love and love.graphics end,
  })
end

-- REUSABLE TMS: a TM stays in the bag after it teaches.
local function installTms(mod, load)
  load("Teaching").installTms({
    QuestLog = require("src.core.game3.quest_log_recorder"),
    Bag = require("src.core.game3.bag"),
    ItemsData = require("src.core.game3.items_data"),
    Patch = load("Patch"),
    on = toggle(mod, "tms"),
  })
end

-- REUSABLE TUTORS: the flag of a tutor that already taught reads unset.
local function installTutors(mod, load)
  local Teaching = load("Teaching")
  local Constants = require("src.core.game3.constants")
  local Profile = require("src.core.game3.profile")
  local byGame = {}
  Teaching.installTutors({
    Flags = require("src.core.game3.scripting.flags"),
    Patch = load("Patch"),
    on = toggle(mod, "tutors"),
    flags = function()
      local id = Profile.active().id
      byGame[id] = byGame[id] or Teaching.tutorFlags(Constants.of(id).flags.byName)
      return byGame[id]
    end,
  })
end

-- RELEARN: the game's own move relearner from the party menu.
local function installRelearn(mod, load)
  local Teaching = load("Teaching")
  local env = {
    MoveLearn = require("src.core.game3.move_learn"),
    on = toggle(mod, "relearn"),
    current = function()
      local PartyMenu = require("src.ui.game3.party_menu")
      return PartyMenu._party and PartyMenu._party[PartyMenu.cursor]
    end,
    open = function(mon)
      local session = require("src.core.game3.runtime").getSession()
      local id = require("src.core.game3.profile").active().id
      require(Teaching.SCREEN[id]).show(mon, { session = session })
    end,
  }
  mod.hooks:wrap("ui.party.submenu", function(next, game, rows, mon, ctx)
    return Teaching.relearnRows(env, next(game, rows, mon, ctx), ctx)
  end)
end

-- The numbers of the held items: power, defences, Speed, Life Orb's cost.
local function installHeldEffects(load, held)
  local State = require("src.core.game3.battle.state")
  local Pokemon = require("src.core.game3.pokemon")
  load("HeldEffects").install({
    Damage = require("src.core.game3.battle.damage"),
    Engine = require("src.core.game3.battle.engine"),
    Patch = load("Patch"),
    held = held,
    isPhysical = function(t) return require("src.core.game3.battle.types").isPhysical(t) end,
    canEvolve = function(species) return #Pokemon.evolutions(species) > 0 end,
    battlers = function(st)
      local list = {}
      for id = 0, 3 do list[#list + 1] = State.battler(st, id) end
      return list
    end,
  })
end

-- The Choice lock, Assault Vest's ban, Focus Sash and Rocky Helmet.
local function installHeldReactions(load, held)
  local Moves = require("src.core.game3.battle.moves")
  local State = require("src.core.game3.battle.state")
  load("HeldReactions").install({
    Commands = require("src.core.game3.battle.commands"),
    Engine = require("src.core.game3.battle.engine"),
    AdjustRs = require("src.core.game3.battle.damage_adjustment_rs"),
    HeldItems = require("src.core.game3.battle.held_items"),
    Secondary = require("src.core.game3.battle.effects.secondary"),
    Abilities = require("src.core.game3.battle.abilities"),
    State = State,
    Patch = load("Patch"),
    held = held,
    isStatus = function(mv) return (tonumber(Moves.get(mv).power) or 0) == 0 end,
    moveNumber = function(mv) return tonumber(mv) or (mv and Moves.numForName(mv)) end,
    moveName = Moves.displayName,
    text = function(id, fill) return require("src.core.game3.battle.battle_text").get(id, fill) end,
    menuBattler = function(st, id) return State.battler(st, id or 0) end,
  })
end

-- The modern held items: their records, always (a save may hold one), and
-- what they do in battle.  Installed before the split, whose wrappers say
-- which move is being asked about.
local function installItems(mod, load)
  local Items = load("Items")
  report("held items: refused", Items.register(mod.content))
  local function held(b) return b and Items.BY_NUMBER[tonumber(b.item)] end
  installHeldEffects(load, held)
  load("HeldReactions").installLock(mod.hooks)
  installHeldReactions(load, held)
end
-- ITEM DATA: today's numbers for Sitrus Berry and the type items.
local function installItemData(mod, load)
  load("ItemData").install(mod.hooks, function() return mod.options:get("itemdata") ~= "original" end)
end

-- The save's flags and the engine's own badge list: a badge's flag is not
-- the same in Hoenn's games as in Kanto's.
local function badgeFlags()
  return require("src.core.game3.scripting.flags"), require("src.core.game3.scripting.space").getStore()
end

-- Whether the player has the game's badge `n` (1 to 8).
local function hasBadge(n)
  local Flags, store = badgeFlags()
  return store ~= nil and Flags.hasBadge(store, n) == true
end

-- How many of the game's eight badges the player has.
local function badgeCount()
  local Flags, store = badgeFlags()
  return store and Flags.countBadges(store) or 0
end

local function currentMap() return require("src.core.game3.objects")._mapId end
local function scriptBundle() return require("src.core.game3.scripting.space").bundle end

-- ITEM SHOPS: the second clerk and the old items' prices; read when the
-- game starts.
local function installShops(mod, load, fairy)
  if mod.options:get("itemshops") == false then return end
  local Shops, ours = load("Shops"), {}
  for _, row in ipairs(load("Items").ROWS) do ours[#ours + 1] = row[2] end
  report("item shops: not in this game's data", Shops.setPrices(mod.content))
  Shops.install({
    Marts = require("src.core.game3.marts"),
    Objects = require("src.core.game3.objects"),
    Patch = load("Patch"),
    CELL = 16,
    bundle = scriptBundle,
    badges = badgeCount,
    playerAt = function(x, y)
      local Player = require("src.core.game3.player")
      return Player.cellX == x and Player.cellY == y
    end,
    stock = Shops.stock(ours, fairy),
  }, mod.events)
end

-- The new TMs in the marts; after installShops, whose list it leaves alone.
local function installTmShops(load, state)
  local ItemsData, Pokemon = require("src.core.game3.items_data"), require("src.core.game3.pokemon")
  load("TmShops").install({
    Marts = require("src.core.game3.marts"),
    Patch = load("Patch"),
    set = state.machines,
    skip = load("Shops").KEY,
    on = function() return state.newMoves.on end,
    badges = badgeCount, hasBadge = hasBadge, currentMap = currentMap,
    isTm = function(id) return ItemsData.isTm(id) end,
    powerOf = function(id)
      return tonumber(require("src.core.game3.battle.moves").get(Pokemon.moveFromTmItem(id)).power) or 0
    end,
  })
end

-- The tutors of the new moves.  With NEW MOVES off nobody is there.
local function installNewTutors(mod, load, newMoves)
  local Tutors, Patch = load("Tutors"), load("Patch")
  local set = Tutors.collect(newMoves.records)
  local look = Tutors.LOOK[require("src.core.game3.profile").active().family == "frlg" and "frlg" or "rse"]
  Tutors.installMoves({
    MoveLearn = require("src.core.game3.move_learn"), Patch = Patch,
    learners = learnersOf(mod, load), on = function() return newMoves.on end,
  }, set)
  if not newMoves.on then return set end
  local env = {
    Objects = require("src.core.game3.objects"),
    OwSprites = require("src.core.game3.ow_sprites"),
    Space = require("src.core.game3.scripting.space"),
    Natives = require("src.core.game3.scripting.natives"),
    Choice = require("src.ui.game3.choice"),
    PartyMenu = require("src.ui.game3.party_menu"),
    Patch = Patch, look = look,
    toText = require("src.core.game3.scripting.text_ir").fromAscii,
    bundle = scriptBundle, badges = badgeCount, currentMap = currentMap,
    session = function() return require("src.core.game3.runtime").getSession() end,
    closeMessage = function() require("src.ui.game3.message").close() end,
  }
  Tutors.installLook(env, look)
  Tutors.install(env, set, mod.events)
  return set
end

-- BAG SPACE: pockets without a limit; read when the game starts.
local function installBagSpace(mod, load)
  local BagSpace, ItemsData = load("BagSpace"), require("src.core.game3.items_data")
  if mod.options:get("bagspace") == "original" then
    BagSpace.installTms(ItemsData, load("Patch"), #load("Machines").ROWS)
  else
    BagSpace.install(ItemsData, load("Patch"))
  end
end

-- The new items' pictures.
local function installItemIcons(load)
  local Icons, ItemsData = load("Icons"), require("src.core.game3.items_data")
  local env = {
    Patch = load("Patch"), art = load("IconArt"), byNumber = load("Items").BY_NUMBER,
    love = function() return love end,
    toNumber = function(id) return ItemsData.toNumericId(id) or tonumber(id) end,
  }
  Icons.installKanto(env, require("src.ui.game3.bag_chrome"))
  Icons.installHoenn(env, require("src.ui.game3.rse.bag_chrome"))
end

-- What both Pokedexes need for the moves page.
local function movesPageEnv(mod, load, category)
  local Pokemon = require("src.core.game3.pokemon")
  local function graphics() return love and love.graphics end
  return {
    MovesPage = load("MovesPage"),
    Patch = load("Patch"),
    on = toggle(mod, "dexmoves"),
    learnset = Pokemon.learnset,
    moveName = Pokemon.moveName,
    speciesName = Pokemon.name,
    move = require("src.core.game3.battle.moves").get,
    typeName = require("src.core.game3.battle.types").name,
    category = category,
    drawMark = function(cat, x, y) return load("Mark").draw(graphics(), cat, x, y) end,
    font = function() return require(require("src.core.game3.profile").active().font.module) end,
    graphics = graphics,
    sound = function(name)
      pcall(function() require("src.core.game3.audio").playSe(require("src.core.game3.se_ids")[name]) end)
    end,
  }
end

-- DEX MOVES: the moves page in FireRed/LeafGreen's Pokedex.
local function installDexFrlg(mod, load, category)
  local env = movesPageEnv(mod, load, category)
  env.Pokedex = require("src.ui.game3.pokedex")
  env.Chrome = require("src.ui.game3.pokedex_chrome")
  env.caught = require("src.core.game3.dex").isCaught
  env.pageText = function() return require("src.core.game3.rom_text").plain("gText_Page") end
  return load("DexFrlg").install(env)
end

-- DEX MOVES: the same page in Emerald, Ruby and Sapphire's.
local function installDexRse(mod, load, category)
  local env = movesPageEnv(mod, load, category)
  env.Pokedex = require("src.ui.game3.rse.pokedex")
  env.Gfx = require("src.ui.game3.rse.pokedex_gfx")
  env.lr = require("src.ui.game3.rs.pokedex_policy").lr
  env.isRs = function() return env.Gfx.manifest().assetLayout == "rs" end
  return load("DexRse").install(env)
end

-- What other mods read.  With MOVESETS on, the new lists are the engine's
-- own once the game starts, so mods ask the engine (Pokemon.learnset,
-- movesAtLevel, canLearnTmIndex, eggMoves, MoveLearn.canLearnTutorMove).
local function publish(mod, load, state)
  local exports = mod.exports or {}
  mod.exports = exports
  local Categories = load("Categories")
  exports.enabled = state.enabled
  exports.category = state.category
  exports.Categories = Categories
  exports.register = Categories.register
  exports.Mark = load("Mark")
  exports.Fairy = load("Fairy")
  exports.fairy = function() return state.fairy end
  exports.MoveData = load("MoveData")
  exports.modernMoves = function() return state.moveData end
  exports.Movesets = load("Movesets")
  exports.Items = load("Items")
  exports.Shops = load("Shops")
  -- The Pokedex's moves page if it is open, else nil.
  exports.movesPage = function() return state.dexes[1].page or state.dexes[2].page end
  exports.movesets = function() return state.movesets end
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
end

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)
  -- Read on every call, so turning SPLIT off works on the next hit.
  local function enabled() return mod.options:get("split") ~= false end

  local state = { enabled = enabled, category = newCategory(load("Categories"), enabled) }
  state.fairy = applyFairy(mod, load)
  state.moveData = applyMoveData(mod, load)
  state.newMoves = applyNewMoves(mod, load)
  state.movesets = applyMovesets(mod, load, state.newMoves)
  state.machines = installMachines(mod, load, state.newMoves)
  if state.fairy then installFairyIcon(load) end
  installItems(mod, load)
  installItemData(mod, load)
  installShops(mod, load, state.fairy)
  installTmShops(load, state)
  state.tutorMoves = installNewTutors(mod, load, state.newMoves)
  installItemIcons(load)
  installBagSpace(mod, load)
  installSplit(load, enabled)
  installMark(mod, load, state.category)
  installTms(mod, load)
  installTutors(mod, load)
  installRelearn(mod, load)
  state.dexes = { installDexFrlg(mod, load, state.category), installDexRse(mod, load, state.category) }
  publish(mod, load, state)
end
