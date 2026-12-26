-- Advance Split: each move is physical or special by itself, and the
-- battle's move box shows which, for the Gen 3 games.  One of the mods of
-- the Advance Moves pack (docs/dev/pack-plan.md); it needs none of the
-- others.
--
-- It loads after them: its battle wrappers go on last, because they say
-- which move the others are being asked about.  Other mods use
-- `mod.find("adv_split").exports`.

-- `place` and `atStart`: src/shared/OptionsPage.lua.
local OPTIONS = {
  { key = "split", place = 1, type = "toggle", label = "SPLIT", default = true },
  { key = "mark", place = 2, type = "toggle", label = "CATEGORY MARK", default = true },
}

-- An option, read on every call, so that a change counts from the next hit.
local function toggle(mod, key)
  return function() return mod.options:get(key) ~= false end
end

-- The moves the pack adds: each record knows its own category.
local function registerNewMoves(mod, Categories)
  local found = mod.find("adv_movesets")
  local set = found and found.exports.NewMoves
  for number, rec in pairs(set and set.byNumber or {}) do Categories.register(number, rec.category) end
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
    Patch = load("shared.Patch"),
    enabled = enabled,
  })
end

-- category(move number or name): "physical", "special" or "status" as the
-- battle plays it now (the type rule with SPLIT off); nil for a move the
-- game lacks.
local function newCategory(load, enabled)
  local Moves = require("src.core.game3.battle.moves")
  local Categories, Category = load("Categories"), load("shared.Category")
  return function(moveId)
    local ok, row = pcall(Moves.get, moveId)
    if not ok or type(row) ~= "table" then return nil end
    if enabled() then return Categories.of(row.numId, row.power, row.type) end
    return Category.ofRow(row)
  end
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
    Patch = load("shared.Patch"),
    graphics = function() return love and love.graphics end,
  })
end

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)
  load("shared.OptionsPage").add(mod, OPTIONS)
  local Categories, enabled = load("Categories"), toggle(mod, "split")
  local category = newCategory(load, enabled)

  registerNewMoves(mod, Categories)
  installSplit(load, enabled)
  installMark(mod, load, category)

  mod.exports = mod.exports or {}
  mod.exports.enabled = enabled
  mod.exports.category = category
  -- register(number, "physical" | "special" | "status"): a move a mod adds.
  mod.exports.register = Categories.register
  mod.exports.Categories = Categories
  mod.exports.Mark = load("Mark")
end
