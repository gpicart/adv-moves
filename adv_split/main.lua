-- Advance Split: the physical/special split for the Gen 3 games
-- (docs/dev/split-plan.md).
--
-- This first version only carries the move table and gives other mods each
-- move's own category through `mod.find("adv_split").exports`; the battle
-- itself is untouched until the damage pull request.
return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local Categories = require(src .. "Categories")

  -- The engine's move row (power and type) for a number or a name.
  local function row(moveId)
    local Moves = require("src.core.game3.battle.moves")
    local ok, def = pcall(Moves.get, moveId)
    if ok and type(def) == "table" then return def end
    return nil
  end

  local exports = mod.exports or {}
  mod.exports = exports
  exports.Categories = Categories
  exports.register = Categories.register
  -- "physical", "special" or "status"; nil for a move the game lacks.
  exports.category = function(moveId)
    local def = row(moveId)
    if not def then return nil end
    return Categories.of(def.numId, def.power, def.type)
  end
end
