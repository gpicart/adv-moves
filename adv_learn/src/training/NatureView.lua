-- Draws the table of the natures (NatureTable.lua) with the brush `ui`
-- (Paint.lua).
local NatureView = {}

local LEFT, TOP, WIDE, HIGH = 36, 33, 40, 15
local MARKED, QUIET, PLAIN = { 226, 231, 243 }, { 140, 146, 166 }, { 72, 78, 100 }
local ORDER = { "ATK", "DEF", "SPE", "SPA", "SPD" }  -- as the game counts them
local STATS = {
  { "ATK", "attack" }, { "DEF", "defense" }, { "SPA", "spAtk" }, { "SPD", "spDef" }, { "SPE", "speed" },
}

local function centred(ui, text, x, y, rgb) ui.text(text, x - math.floor(ui.width(text, true) / 2), y, rgb, true) end

local function drawCell(ui, screen, nature)
  local row, column = math.floor(nature / 5), nature % 5
  local x, y, on = LEFT + column * WIDE, TOP + row * HIGH, nature == screen.nature
  if on then
    ui.frame(ui.GOLD, ui.CREAM, x, y, WIDE, HIGH)
  else
    local crossed = row == math.floor(screen.nature / 5) or column == screen.nature % 5
    ui.box(crossed and MARKED or ui.CARD, x + 1, y + 1, WIDE - 2, HIGH - 2, 2)
  end
  if nature == screen.was then ui.box(ui.GREEN, x + 3, y + HIGH - 3, WIDE - 6, 1) end
  centred(ui, screen.shown.names[nature], x + WIDE / 2, y, on and ui.INK or row == column and QUIET or PLAIN)
end

local function drawTable(ui, screen)
  for i, name in ipairs(ORDER) do
    centred(ui, "-" .. name, LEFT + (i - 1) * WIDE + WIDE / 2, 19, ui.BLUE)
    ui.text("+" .. name, 4, TOP + (i - 1) * HIGH, ui.RED, true)
  end
  for nature = 0, 24 do drawCell(ui, screen, nature) end
end

local function drawArrow(ui, x, y)
  ui.box(ui.ORANGE, x, y + 3, 7, 2)
  for i = 0, 3 do ui.box(ui.ORANGE, x + 7 + i, y + i, 1, 8 - 2 * i) end
end

-- Under the table: the Pokemon, from what to what, and its stats.
local function drawPokemon(ui, screen)
  local names = screen.shown.names
  ui.box(ui.LINE, 4, 111, 232, 1)
  ui.monIcon(screen.mon, 1, 111)
  ui.text(screen.shown.name, 36, 112, ui.INK)
  local wide = ui.width(names[screen.was], true)
  ui.text(names[screen.was], 118, 113, ui.GREEN, true)
  if screen.nature ~= screen.was then
    drawArrow(ui, 123 + wide, 117)
    ui.text(names[screen.nature], 139 + wide, 113, ui.INK, true)
  end
  for i, row in ipairs(STATS) do
    local x, stat, was = 34 + (i - 1) * 41, screen.after[row[2]], screen.before[row[2]]
    ui.text(row[1], x, 130, ui.GREY, true)
    ui.textTo(x + 36, tostring(stat), 130, stat > was and ui.GREEN or stat < was and ui.ORANGE or ui.INK)
  end
end

function NatureView.draw(ui, screen)
  ui:head(screen.shown.title, screen.shown.price)
  drawTable(ui, screen)
  drawPokemon(ui, screen)
  ui:keys({ { 6, "{DPAD_ANY} CHOOSE" }, { 142, "{A_BUTTON} DONE", true }, { 196, "{B_BUTTON} BACK" } })
  if screen.question.cost then screen.question:draw(ui, 108) end
  love.graphics.setColor(1, 1, 1, 1)
end

return NatureView
