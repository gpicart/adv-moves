-- A move's category as any mod of the pack asks for it: Advance Split's
-- answer when that mod is there, else Gen 3's own rule, by type.
local Category = {}

-- The engine's type ids.
Category.TYPE_ID = {
  NORMAL = 0, FIGHTING = 1, FLYING = 2, POISON = 3, GROUND = 4,
  ROCK = 5, BUG = 6, GHOST = 7, STEEL = 8, MYSTERY = 9,
  FIRE = 10, WATER = 11, GRASS = 12, ELECTRIC = 13, PSYCHIC = 14,
  ICE = 15, DRAGON = 16, DARK = 17,
}

function Category.byType(typeId)
  typeId = tonumber(typeId) or 0
  return (typeId >= 0 and typeId <= 8) and "physical" or "special"
end

-- The type rule for one of the engine's move rows.
function Category.ofRow(row)
  if (tonumber(row.power) or 0) == 0 then return "status" end
  return Category.byType(row.type)
end

-- category(move number or name): "physical", "special" or "status"; nil for
-- a move the game lacks.  `find` is mod.find, asked on every call because
-- Advance Split loads after the others; `getMove` the engine's Moves.get.
function Category.asker(find, getMove)
  return function(moveId)
    local split = find("adv_split")
    if split and split.exports.category then return split.exports.category(moveId) end
    local ok, row = pcall(getMove, moveId)
    if not ok or type(row) ~= "table" then return nil end
    return Category.ofRow(row)
  end
end

return Category
