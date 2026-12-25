-- Draws the screen of the six bars (Trainer.lua) with the brush `ui`
-- (Paint.lua).
local Stats = require((...):gsub("[^.]+$", "") .. "Stats")

local TrainerView = {}

local LEFT, WIDE = 6, 68      -- the Pokemon's column
local TOP, HIGH = 32, 19      -- the six rows
local VALUE, STAT = 203, 230  -- where the numbers end

local function colourOf(ui, nature, key)
  local up, down = Stats.ofNature(nature)
  return key == up and ui.RED or key == down and ui.BLUE or ui.INK
end

local function drawPokemon(ui, screen)
  ui.frame(ui.EDGE, ui.CARD, LEFT, 24, WIDE, WIDE)
  ui.portrait(screen.mon, LEFT + 2, 26)
  ui.text(screen.shown.name, LEFT, 92, ui.INK)
  ui.text(("Lv%d  %s"):format(screen.mon.level, screen.shown.names[screen.shown.natureId]), LEFT, 106, ui.GREY, true)
  ui.box(ui.LINE, LEFT, 120, WIDE, 1)
  screen.rules.aside(ui, screen.values, LEFT, 121, WIDE)
end

local function drawRow(ui, screen, i, row)
  local y, value = TOP + (i - 1) * HIGH, screen.values[row.key]
  if i == screen.cursor then ui.frame(ui.GOLD, ui.CREAM, 80, y, 156, 18) end
  ui.text(row.label, 85, y + 2, colourOf(ui, screen.shown.natureId, row.key), true)
  local most = screen.rules.MOST
  ui.bar(128, y + 6, 52, value / most, value >= most and ui.GOLD or ui.GREEN)
  ui.textTo(VALUE, tostring(value), y + 2, ui.INK)
  local stat, was = screen.after[row.stat], screen.before[row.stat]
  ui.textTo(STAT, tostring(stat), y + 2, stat > was and ui.GREEN or stat < was and ui.ORANGE or ui.INK)
end

function TrainerView.draw(ui, screen)
  ui:head(screen.shown.title, screen.shown.price)
  drawPokemon(ui, screen)
  ui.textTo(VALUE, screen.rules.heading, 19, ui.GREY)
  ui.textTo(STAT, "STAT", 19, ui.GREY)
  for i, row in ipairs(Stats.ROWS) do drawRow(ui, screen, i, row) end
  ui:keys({ { LEFT, "{DPAD_LEFTRIGHT} CHANGE" },
    { 78, "SELECT " .. screen.rules.jump(screen.values, Stats.ROWS[screen.cursor].key) },
    { 142, "{A_BUTTON} DONE", true }, { 196, "{B_BUTTON} BACK" } })
  if screen.question.cost then screen.question:draw(ui, 142) end
  love.graphics.setColor(1, 1, 1, 1)
end

return TrainerView
