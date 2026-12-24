-- Draws the mod's own small pictures from rows of letters, one letter per
-- pixel, so the mod carries no picture file.
local Pixels = {}

-- `rows`: strings of equal length; `colors`: letter -> { r, g, b } in
-- 0-255.  A letter with no colour is left alone.  (x, y) is the top left;
-- `G` is love.graphics.
function Pixels.draw(G, rows, colors, x, y)
  local r0, g0, b0, a0 = G.getColor()
  for row, line in ipairs(rows) do
    for col = 1, #line do
      local c = colors[line:sub(col, col)]
      if c then
        G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
        G.rectangle("fill", x + col - 1, y + row - 1, 1, 1)
      end
    end
  end
  G.setColor(r0, g0, b0, a0)
end

-- A blank grid of `w` by `h` for Pixels.stamp.
function Pixels.grid(w, h)
  local grid = {}
  for y = 1, h do
    grid[y] = {}
    for x = 1, w do grid[y][x] = "." end
  end
  return grid
end

-- One letter ("#" on ".") as "w" with its shadow, "s", right and below.
local function stampLetter(grid, letter, x0, y0)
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

-- How wide a word is: its letters, each with a column for its shadow.
function Pixels.width(letters)
  local width = 0
  for _, letter in ipairs(letters) do width = width + #letter[1] + 1 end
  return width
end

-- Writes a word on a grid, from column `x` and row `y` on.
function Pixels.stamp(grid, letters, x, y)
  for _, letter in ipairs(letters) do
    stampLetter(grid, letter, x, y)
    x = x + #letter[1] + 1
  end
end

-- A grid as the rows Pixels.draw takes.
function Pixels.rows(grid)
  local rows = {}
  for y, line in ipairs(grid) do rows[y] = table.concat(line) end
  return rows
end

return Pixels
