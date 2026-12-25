-- The three marks of a move's category, 16x8 each, drawn pixel by pixel
-- from the rows below (the same art as gleaming_split's Gen 2 marks): no
-- picture file, nothing from the ROM.  Physical is an orange plate with a
-- yellow burst, special a blue plate with a ring, status a grey plate with
-- two dots.
local Pixels = require((...):gsub("CategoryMark$", "Pixels"))

local CategoryMark = {}

CategoryMark.W, CategoryMark.H = 16, 8

CategoryMark.COLORS = {
  d = { 24, 24, 32 },     -- outline
  o = { 216, 88, 40 },    -- physical plate
  y = { 248, 216, 64 },   -- physical burst
  b = { 56, 96, 200 },    -- special plate
  w = { 232, 240, 255 },  -- special ring, status dots
  g = { 140, 140, 150 },  -- status plate
}

CategoryMark.MARKS = {
  physical = {
    ".dddddddddddddd.",
    "doooooyooyoooood",
    "dooooooyyooooood",
    "dooooyyyyyyooood",
    "doooooyyyyoooood",
    "dooooyoyyoyooood",
    "dooooooooooooood",
    ".dddddddddddddd.",
  },
  special = {
    ".dddddddddddddd.",
    "dbbbbbwwwwbbbbbd",
    "dbbbbwbbbbwbbbbd",
    "dbbbwbbwwbbwbbbd",
    "dbbbwbbwwbbwbbbd",
    "dbbbbwbbbbwbbbbd",
    "dbbbbbwwwwbbbbbd",
    ".dddddddddddddd.",
  },
  status = {
    ".dddddddddddddd.",
    "dggggggggggggggd",
    "dgggwwggggwwgggd",
    "dggwwwwggwwwwggd",
    "dggwwwwggwwwwggd",
    "dgggwwggggwwgggd",
    "dggggggggggggggd",
    ".dddddddddddddd.",
  },
}

-- Draws `category`'s mark with its top-left at (x, y), through `G`
-- (love.graphics).  false for no category.
function CategoryMark.draw(G, category, x, y)
  local rows = CategoryMark.MARKS[category]
  if not rows then return false end
  Pixels.draw(G, rows, CategoryMark.COLORS, x, y)
  return true
end

-- A mark's rows and colours, for another mod that draws it itself.
function CategoryMark.mark(category)
  local rows = CategoryMark.MARKS[category]
  if not rows then return nil end
  return rows, CategoryMark.COLORS
end

return CategoryMark
