-- The FAIRY type icon.  The game's sheets end at DARK: FireRed/LeafGreen's
-- summary falls back to NORMAL and its Pokedex stops with an error, and in
-- Emerald, Ruby and Sapphire the next picture is the contest's COOL.
--
-- The icon is drawn here, from the letters below on a pink plate, in the
-- two sizes the games use (gpicart saw the mock, 2026-12-24).  Nothing is
-- taken from the ROM.
local FairyIcon = {}

FairyIcon.TYPE = 18
FairyIcon.W = 32

FairyIcon.LETTERS = {
  { "####", "#...", "#...", "###.", "#...", "#...", "#..." },
  { ".##.", "#..#", "#..#", "####", "#..#", "#..#", "#..#" },
  { "###", ".#.", ".#.", ".#.", ".#.", ".#.", "###" },
  { "###.", "#..#", "#..#", "###.", "#.#.", "#..#", "#..#" },
  { "#.#", "#.#", "#.#", ".#.", ".#.", ".#.", ".#." },
}

local MAIN, LIGHT, DARK = { 231, 123, 173 }, { 255, 189, 214 }, { 165, 66, 115 }

-- "frlg": a flat 32x12 plate.  "rse": a 32x16 frame, the plate with a lit
-- top edge and a dark bottom one.  `text` is the letters' top row.
FairyIcon.STYLES = {
  frlg = { h = 12, top = 1, bottom = 12, text = 3,
    colors = { m = MAIN, l = MAIN, d = MAIN, w = { 255, 255, 255 }, s = { 66, 66, 66 } } },
  rse = { h = 16, top = 2, bottom = 15, text = 5,
    colors = { m = MAIN, l = LIGHT, d = DARK, w = { 255, 255, 255 }, s = { 132, 123, 115 } } },
}

-- The plate as a grid of letters, its corners rounded by one pixel.
local function plate(style)
  local grid = {}
  for y = 1, style.h do
    grid[y] = {}
    local edge = y == style.top and "l" or y == style.bottom and "d"
    for x = 1, FairyIcon.W do
      local inside = y >= style.top and y <= style.bottom
      local corner = edge and (x == 1 or x == FairyIcon.W)
      grid[y][x] = inside and not corner and (edge or "m") or "."
    end
  end
  return grid
end

-- One letter in white with its shadow to the right and below.
local function stamp(grid, letter, x0, y0)
  for y, line in ipairs(letter) do
    for x = 1, #line do
      if line:sub(x, x) == "#" then
        for _, d in ipairs({ { 0, 1 }, { 1, 0 }, { 1, 1 } }) do
          local gy, gx = y0 + y - 1 + d[1], x0 + x - 1 + d[2]
          if grid[gy][gx] ~= "w" then grid[gy][gx] = "s" end
        end
        grid[y0 + y - 1][x0 + x - 1] = "w"
      end
    end
  end
end

-- The icon as rows of letters for Pixels.draw.
function FairyIcon.rows(name)
  local style = FairyIcon.STYLES[name]
  local grid, width = plate(style), 0
  for _, letter in ipairs(FairyIcon.LETTERS) do width = width + #letter[1] + 1 end
  local x = math.floor((FairyIcon.W - width) / 2) + 1
  for _, letter in ipairs(FairyIcon.LETTERS) do
    stamp(grid, letter, x, style.text)
    x = x + #letter[1] + 1
  end
  local rows = {}
  for y, line in ipairs(grid) do rows[y] = table.concat(line) end
  return rows
end

local function drawer(env, name)
  local rows, colors = FairyIcon.rows(name), FairyIcon.STYLES[name].colors
  return function(x, y) env.Pixels.draw(env.graphics(), rows, colors, x, y) end
end

-- FireRed/LeafGreen: both screens' badge functions take the type.
-- `env`: Badges (modules with drawTypeBadge), Pixels, Patch, graphics().
function FairyIcon.installBadges(env)
  local draw = drawer(env, "frlg")
  for _, chrome in ipairs(env.Badges) do
    env.Patch.wrap(chrome, "drawTypeBadge", "adv_moves.fairy", function(original, id, x, y, ...)
      if id == "FAIRY" or tonumber(id) == FairyIcon.TYPE then return draw(x, y) end
      return original(id, x, y, ...)
    end)
  end
end

-- A copy of the type sheet with FAIRY where the contest's first icon was.
local function fairySheet(env, sheet, draw)
  local G, h = env.graphics(), FairyIcon.STYLES.rse.h
  local top = FairyIcon.TYPE * h
  local canvas = G.newCanvas(sheet:getDimensions())
  canvas:setFilter("nearest", "nearest")
  G.push("all")
  G.reset()
  G.setCanvas(canvas)
  G.draw(sheet, 0, 0)
  G.setScissor(0, top, FairyIcon.W, h)
  G.clear(0, 0, 0, 0)
  draw(0, top)
  G.pop()
  return canvas
end

-- Emerald, Ruby and Sapphire: one sheet holds the types and, from 18 on,
-- the contest categories.  Away from the contest page the summary gets the
-- copy instead.  `env`: Kit (rse.scene_kit), Summaries ({ module,
-- contest() }), Pixels, Patch, graphics().
function FairyIcon.installSheets(env)
  local draw, sheets, active = drawer(env, "rse"), {}, false
  for _, summary in ipairs(env.Summaries) do
    env.Patch.wrap(summary.module, "draw", "adv_moves.fairy", function(original, ...)
      active = not summary.contest()
      local ok, err = pcall(original, ...)
      active = false
      if not ok then error(err, 0) end
    end)
  end
  env.Patch.wrap(env.Kit, "image", "adv_moves.fairy", function(original, path, ...)
    local sheet = original(path, ...)
    if not (active and sheet and tostring(path):find("move_types%.png$")) then return sheet end
    sheets[sheet] = sheets[sheet] or fairySheet(env, sheet, draw)
    return sheets[sheet]
  end)
end

return FairyIcon
