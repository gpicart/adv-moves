-- Advance Learning: TMs and tutors that teach again, RELEARN in the party
-- menu, a moves page in the Pokedex and the people who change EVs, IVs and
-- natures, for the Gen 3 games.  One of the mods of the Advance Moves pack (docs/dev/pack-plan.md); it needs none of
-- the others.

-- `place` and `atStart`: src/shared/OptionsPage.lua.
local OPTIONS = {
  { key = "tms", place = 11, type = "toggle", label = "REUSABLE TMS", default = true },
  { key = "tutors", place = 12, type = "toggle", label = "REUSABLE TUTORS", default = true },
  { key = "relearn", place = 13, type = "toggle", label = "RELEARN", default = true },
  { key = "dexmoves", place = 14, type = "toggle", label = "DEX MOVES", default = true },
  { key = "trainers", place = 15, type = "choice", label = "TRAINERS",
    default = "normal", choices = { { "NORMAL", "normal" }, { "CHEAP", "cheap" }, { "OFF", "off" } } },
}

-- A toggle option, read on every call.
local function toggle(mod, key)
  return function() return mod.options:get(key) ~= false end
end

-- REUSABLE TMS: a TM stays in the bag after it teaches.
local function installTms(mod, load)
  load("Teaching").installTms({
    QuestLog = require("src.core.game3.quest_log_recorder"),
    Bag = require("src.core.game3.bag"),
    ItemsData = require("src.core.game3.items_data"),
    Patch = load("shared.Patch"),
    on = toggle(mod, "tms"),
  })
end

-- REUSABLE TMS in the shops and the Game Corners: one of each TM.
local function installOneTm(mod, load)
  local OneTm, Flags = load("OneTm"), require("src.core.game3.scripting.flags")
  local Space = require("src.core.game3.scripting.space")
  local env = {
    ItemsData = require("src.core.game3.items_data"),
    Bag = require("src.core.game3.bag"),
    ShopMenu = require("src.ui.game3.shop_menu"),
    Natives = require("src.core.game3.scripting.natives"),
    Patch = load("shared.Patch"),
    on = toggle(mod, "tms"),
    session = require("src.core.game3.runtime").getSession,
    stored = function(session) return require("src.core.game3.storage").ensure(session).items or {} end,
    sound = function() require("src.core.game3.audio").playSe(require("src.core.game3.se_ids").SE_SELECT) end,
    getVar = function(ctx, var) return Flags.getVar(Space.getStore(), ctx, var) end,
    setVar = function(ctx, var, value) Flags.setVar(Space.getStore(), ctx, var, value) end,
    bundle = load("shared.World").scriptBundle,
    toText = require("src.core.game3.scripting.text_ir").fromAscii,
  }
  OneTm.installShops(env)
  mod.events:on("map.entered", OneTm.installPrizes(env))
  return function(id) return OneTm.isOwned(env, id) end
end

-- flags(): the tutors' flags of the game being played, or of all its regions,
-- read once each.
local function tutorFlags(mod, load)
  local Teaching, World = load("Teaching"), load("shared.World")
  local Constants = require("src.core.game3.constants")
  local Profile = require("src.core.game3.profile")
  local byGame = {}
  local function ofRegions(regions)
    local out = {}
    for _, region in ipairs(regions) do
      local names = Constants.of(region.game).flags.byName
      for id in pairs(Teaching.tutorFlags(names, region.flag)) do out[id] = true end
    end
    return out
  end
  return function()
    local id = Profile.active().id
    if byGame[id] then return byGame[id] end
    local regions = World.regions(mod.find)
    byGame[id] = #regions > 0 and ofRegions(regions) or Teaching.tutorFlags(Constants.of(id).flags.byName)
    return byGame[id]
  end
end

-- REUSABLE TUTORS: the flag of a tutor that already taught reads unset.
local function installTutors(mod, load)
  load("Teaching").installTutors({
    Flags = require("src.core.game3.scripting.flags"),
    Patch = load("shared.Patch"),
    on = toggle(mod, "tutors"),
    flags = tutorFlags(mod, load),
  })
end

-- B in a tutor's lesson goes back to choosing a Pokemon.
local function installTutorBack(load)
  load("TutorBack").install({
    Patch = load("shared.Patch"),
    PartyMenu = require("src.ui.game3.party_menu"),
    LearnMove = require("src.core.game3.battle.learn_move"),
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
      local screen = Teaching.SCREEN[id]
      Teaching.openRelearner({ Patch = load("shared.Patch"), Screen = require(screen),
        Base = require(Teaching.BASE[id] or screen) }, mon, session)
    end,
  }
  mod.hooks:wrap("ui.party.submenu", function(next, game, rows, mon, ctx)
    return Teaching.relearnRows(env, next(game, rows, mon, ctx), ctx)
  end)
end

-- A species' level-up moves for the page: with Advance Movesets, its
-- pre-evolutions' too, as its Pokemon learn them.
local function lineMoves(mod, Pokemon)
  return function(species)
    local movesets = mod.find("adv_movesets")
    local full = movesets and movesets.exports and movesets.exports.lineMoves
    return (full or Pokemon.learnset)(species)
  end
end

-- What both Pokedexes need for the moves page.
local function movesPageEnv(mod, load, category)
  local Pokemon = require("src.core.game3.pokemon")
  local function graphics() return love and love.graphics end
  return {
    MovesPage = load("MovesPage"),
    Patch = load("shared.Patch"),
    on = toggle(mod, "dexmoves"),
    learnset = lineMoves(mod, Pokemon),
    moveName = Pokemon.moveName,
    speciesName = Pokemon.name,
    move = require("src.core.game3.battle.moves").get,
    typeName = require("src.core.game3.battle.types").name,
    category = category,
    drawMark = function(cat, x, y) return load("shared.CategoryMark").draw(graphics(), cat, x, y) end,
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

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)
  load("shared.OptionsPage").add(mod, OPTIONS)
  local category = load("shared.Category").asker(mod.find, require("src.core.game3.battle.moves").get)

  installTms(mod, load)
  local ownsTm = installOneTm(mod, load)
  installTutors(mod, load)
  installTutorBack(load)
  installRelearn(mod, load)
  local dexes = { installDexFrlg(mod, load, category), installDexRse(mod, load, category) }

  mod.exports = mod.exports or {}
  -- Whether an item is a TM the player needs no other of.
  mod.exports.ownsTm = ownsTm
  mod.exports.training = load("training.Training").install(mod)
  -- The family's three services in one person, for a mod with a place of its
  -- own for them (src/training/Coach.lua): isOn(), missing(mapId), script().
  mod.exports.coach = mod.exports.training.coach
  -- The Pokedex's moves page if it is open, else nil.
  mod.exports.movesPage = function() return dexes[1].page or dexes[2].page end
end
