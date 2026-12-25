-- "Pay so much?": the last thing a screen asks, and the only thing that
-- costs money.
local Question = {}
Question.__index = Question

local YES, NO = 1, 2

-- env = { sound(name) }; money(), what the player has; note, a line more to
-- say, or nil.
function Question.new(env, money, note)
  return setmetatable({ env = env, money = money, note = note }, Question)
end

function Question:ask(cost)
  self.cost, self.short, self.cursor = cost, self.money() < cost, YES
end

function Question:close()
  self.cost = nil
  self.env.sound("SE_SELECT")
end

-- Answers true when the player pays.
function Question:handleInput(input)
  if self.short then
    if input:wasPressed("a") or input:wasPressed("b") then self:close() end
  elseif input:wasPressed("up") or input:wasPressed("down") then
    self.cursor = YES + NO - self.cursor
    self.env.sound("SE_SELECT")
  elseif input:wasPressed("b") or input:wasPressed("a") and self.cursor == NO then
    self:close()
  elseif input:wasPressed("a") then
    self.env.sound("SE_SHOP")
    return true
  end
  return false
end

-- `bottom`: where the box ends, so that it leaves in sight what is paid for.
function Question:draw(ui, bottom)
  local lines = { "Pay ¥" .. self.cost .. "?" }
  if self.short then lines = { "It costs ¥" .. self.cost .. ".", "Not enough money!" } end
  if self.note and not self.short then table.insert(lines, 1, self.note) end
  local high = 8 + 13 * #lines + (self.short and 0 or 28)
  local y = bottom - high
  ui.frame(ui.DARK, ui.WHITE, 110, y, 124, high)
  for i, line in ipairs(lines) do ui.text(line, 118, y + 3 + 13 * (i - 1), ui.INK, #lines > 1) end
  if self.short then return end
  for i, word in ipairs({ "YES", "NO" }) do
    local row = bottom - 46 + 14 * i
    if self.cursor == i then ui.frame(ui.GOLD, ui.CREAM, 115, row, 114, 14) end
    ui.text(word, 122, row, ui.INK, true)
  end
end

return Question
