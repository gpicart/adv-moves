-- Advance Fairy: the Fairy type for the Gen 3 games, with its matchups,
-- species, moves and icon.  One of the mods of the Advance Moves pack
-- (docs/dev/pack-plan.md); it needs none of the others.
--
-- It loads before them, so that they find the type in the game's chart.

-- `place` and `atStart`: src/shared/OptionsPage.lua.
local OPTIONS = {
  { key = "fairy", place = 3, atStart = true, type = "toggle", label = "FAIRY", default = true },
}

-- The type, its matchups, species and moves, through the content
-- registries.
local function applyFairy(mod, load)
  local missing = load("Fairy").apply(mod.content)
  if #missing > 0 then print("[adv_fairy] not in this game's data: " .. table.concat(missing, ", ")) end
end

-- The icon, wherever a screen shows a type as a picture.
local function installIcon(load)
  local Rse, Rs = require("src.ui.game3.rse.summary_menu"), require("src.ui.game3.rs.summary_menu")
  local env = {
    Patch = load("shared.Patch"),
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

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)
  load("shared.OptionsPage").add(mod, OPTIONS)
  -- Read when the game starts.
  local on = mod.options:get("fairy") ~= false
  if on then
    applyFairy(mod, load)
    installIcon(load)
  end

  mod.exports = mod.exports or {}
  mod.exports.fairy = function() return on end
  mod.exports.Fairy = load("Fairy")
end
