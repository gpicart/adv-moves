-- The Pokedex's moves page: every move a species learns by level, with its
-- category, type, power and accuracy (gpicart's pick, 2026-12-24).  The
-- list is what its Pokemon learn as the game is now, MOVESETS on or off,
-- pre-evolutions' moves included (Advance Movesets' lineMoves).
--
-- This file is the page itself, the same in every game.  How each Pokedex
-- opens it, and says that it is there, is in DexFrlg.lua and DexRse.lua.
local MovesPage = {}

MovesPage.ROWS = 8     -- on screen at once
MovesPage.ROW_H = 13
MovesPage.TOP = 34     -- first row
MovesPage.HEAD = 18    -- column titles

-- Left edge of each column in the 240x160 frame.
MovesPage.X = { level = 14, name = 38, mark = 116, type = 138, power = 180, accuracy = 208 }

local INK = { fg = { 0, 0, 0, 1 }, shadow = { 0.82, 0.80, 0.72, 1 } }

local function number(n, least)
  n = tonumber(n) or 0
  return n >= least and ("%3d"):format(n) or " --"
end

-- The page's rows for a species, as text.  Level 1 is "--": known from the
-- start.  Power 1 is the cart's mark for damage with no fixed power.
-- `env`: learnset(species), moveName(id), move(id), typeName(id),
-- category(id).
function MovesPage.rows(env, species)
  local out = {}
  for _, entry in ipairs(env.learnset(species) or {}) do
    local level, id = entry[1] or entry.level, entry[2] or entry.move
    local def = env.move(id)
    out[#out + 1] = {
      level = number(level, 2),
      name = env.moveName(id),
      category = env.category(id),
      type = env.typeName(def.type),
      power = number(def.power, 2),
      accuracy = number(def.accuracy, 1),
    }
  end
  return out
end

-- An open page: the species' rows and the first one on screen.
function MovesPage.open(env, species)
  return { title = env.speciesName(species) .. " MOVES", rows = MovesPage.rows(env, species), first = 1 }
end

-- Rows to move for the keys pressed (`pressed(key)`): up and down one row,
-- left and right a screenful.  0 for none.
function MovesPage.delta(pressed)
  if pressed("down") then return 1 end
  if pressed("up") then return -1 end
  if pressed("right") then return MovesPage.ROWS end
  if pressed("left") then return -MovesPage.ROWS end
  return 0
end

-- Moves the list by `delta` rows; whether it moved.
function MovesPage.scroll(page, delta)
  local last = math.max(1, #page.rows - MovesPage.ROWS + 1)
  local first = math.max(1, math.min(last, page.first + delta))
  local moved = first ~= page.first
  page.first = first
  return moved
end

local function drawTitles(font, colors, dy)
  local X, y, opts = MovesPage.X, MovesPage.HEAD + dy, { small = true, colors = colors }
  font.draw("LV", X.level + 4, y, opts)
  font.draw("MOVE", X.name, y, opts)
  font.draw("TYPE", X.type, y, opts)
  font.draw("PWR", X.power - 2, y, opts)
  font.draw("ACC", X.accuracy - 2, y, opts)
end

local function drawRow(env, font, row, y, dy)
  local X, opts = MovesPage.X, { small = true, colors = INK }
  for _, key in ipairs({ "level", "name", "type", "power", "accuracy" }) do
    font.draw(row[key], X[key], y + dy, opts)
  end
  env.drawMark(row.category, X.mark, y + 3)
end

-- A small triangle on the card's edge: more rows that way (-1 up, 1 down).
local function drawArrow(G, x, y, way)
  G.setColor(0.85, 0.2, 0.2, 1)
  for i = 0, 3 do
    G.rectangle("fill", x - i, way < 0 and y + i or y + 3 - i, 2 * i + 1, 1)
  end
  G.setColor(1, 1, 1, 1)
end

local function drawArrows(G, page)
  local bottom = MovesPage.TOP + MovesPage.ROWS * MovesPage.ROW_H
  if page.first > 1 then drawArrow(G, 120, MovesPage.TOP - 4, -1) end
  if page.first + MovesPage.ROWS <= #page.rows then drawArrow(G, 120, bottom + 1, 1) end
end

-- Draws the page.  `look` is the game's own dressing: background(G, page)
-- (with the title and the buttons), `titles`, the column titles' colours,
-- and `smallDy`, how far to move small letters that sit off the line.
function MovesPage.draw(env, look, page)
  local G, font, dy = env.graphics(), env.font(), look.smallDy or 0
  G.push("all")
  G.setColor(1, 1, 1, 1)
  look.background(G, page)
  drawTitles(font, look.titles, dy)
  for i = 0, MovesPage.ROWS - 1 do
    local row = page.rows[page.first + i]
    if row then drawRow(env, font, row, MovesPage.TOP + i * MovesPage.ROW_H, dy) end
  end
  drawArrows(G, page)
  G.pop()
end

return MovesPage
