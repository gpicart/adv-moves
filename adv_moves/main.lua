-- Advance Moves: move changes for the Gen 3 games: the physical/special
-- split (docs/dev/split-plan.md), then Fairy, modern move data and
-- movesets (docs/dev/moves-plan.md).
--
-- This file loads the modules and gives other mods what they need through
-- `mod.find("adv_moves").exports`.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Categories = require(src .. "Categories")
  local Split = require(src .. "Split")

  -- SPLIT: on by default, read on every call, so turning it off works on
  -- the next hit.
  mod.options:define({
    { key = "split", type = "toggle", label = "SPLIT", default = true },
    { key = "fairy", type = "toggle", label = "FAIRY", default = true },
    { key = "movedata", type = "choice", label = "MOVE DATA", default = "modern",
      choices = { { "MODERN", "modern" }, { "ORIGINAL", "original" } } },
    { key = "movesets", type = "choice", label = "MOVESETS", default = "advance",
      choices = { { "ADVANCE", "advance" }, { "ORIGINAL", "original" } } },
  })
  local function enabled() return mod.options:get("split") ~= false end

  -- FAIRY: the type, its matchups, species and moves, through the content
  -- registries; read when the game starts.
  local Fairy = require(src .. "Fairy")
  local fairyOn = mod.options:get("fairy") ~= false
  if fairyOn then
    local missing = Fairy.apply(mod.content)
    if #missing > 0 then
      print("[adv_moves] Fairy: not in this game's data: " .. table.concat(missing, ", "))
    end
  end

  -- MOVE DATA: modern power, accuracy, PP and type; read when the game
  -- starts.
  local MoveData = require(src .. "MoveData")
  local modernMoves = mod.options:get("movedata") ~= "original"
  if modernMoves then
    local skipped = MoveData.apply(mod.content)
    if #skipped > 0 then
      print("[adv_moves] move data: left as they are: " .. table.concat(skipped, ", "))
    end
  end

  -- MOVESETS: level-up lists from the latest games, and the TM/HM, tutor
  -- and egg moves they add; read when the game starts.
  local Movesets = require(src .. "Movesets")
  local movesetsOn = mod.options:get("movesets") ~= "original"
  if movesetsOn then
    local missing, tutors = Movesets.apply(mod.content, require(src .. "MovesetData"))
    if #missing > 0 then
      print("[adv_moves] movesets: not in this game's data: " .. table.concat(missing, ", "))
    end
    local moveName = {}
    for id, rec in mod.content.moves:each() do
      if rec.index then moveName[rec.index] = id end
    end
    Movesets.install({
      MoveLearn = require("src.core.game3.move_learn"),
      Patch = require(src .. "Patch"),
      tutors = tutors,
      moveName = function(n) return moveName[n] end,
    })
  end

  -- The engine's battle modules (permission engine_internals): the one
  -- question they all ask, and the places that know which move it is about.
  Split.install({
    Types = require("src.core.game3.battle.types"),
    Damage = require("src.core.game3.battle.damage"),
    Hit = require("src.core.game3.battle.effects.hit"),
    Engine = require("src.core.game3.battle.engine"),
    Moves = require("src.core.game3.battle.moves"),
    Categories = Categories,
    Patch = require(src .. "Patch"),
    enabled = enabled,
  })

  -- The engine's move row (power and type) for a number or a name.
  local function row(moveId)
    local Moves = require("src.core.game3.battle.moves")
    local ok, def = pcall(Moves.get, moveId)
    if ok and type(def) == "table" then return def end
    return nil
  end

  -- The category mark in the battle move box, beside the type's name.
  local Mark = require(src .. "Mark")
  local function category(moveId)
    local def = row(moveId)
    if not def then return nil end
    if not enabled() then
      if (tonumber(def.power) or 0) == 0 then return "status" end
      return Categories.byType(def.type)
    end
    return Categories.of(def.numId, def.power, def.type)
  end
  local BattleUi = require("src.core.game3.battle.ui")
  Mark.install({
    Ui = BattleUi,
    RomText = require("src.core.game3.rom_text"),
    Types = require("src.core.game3.battle.types"),
    Chrome = require("src.ui.game3.battle_chrome"),
    font = function()
      local P = require("src.core.game3.profile").forSession(BattleUi._session)
      return require(P.font.module)
    end,
    category = category,
    Patch = require(src .. "Patch"),
    graphics = function() return love and love.graphics end,
  })

  local exports = mod.exports or {}
  mod.exports = exports
  exports.enabled = enabled
  exports.Categories = Categories
  exports.register = Categories.register
  -- "physical", "special" or "status"; nil for a move the game lacks.
  exports.category = category
  exports.Mark = Mark
  exports.Fairy = Fairy
  exports.fairy = function() return fairyOn end
  exports.MoveData = MoveData
  exports.modernMoves = function() return modernMoves end
  -- The new lists are the engine's own once the game starts, so other mods
  -- ask the engine (Pokemon.learnset, movesAtLevel, canLearnTmIndex,
  -- eggMoves, MoveLearn.canLearnTutorMove); these say whether they are on
  -- and give the data itself.
  exports.Movesets = Movesets
  exports.movesets = function() return movesetsOn end
end
