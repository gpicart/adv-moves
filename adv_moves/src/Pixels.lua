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

return Pixels
