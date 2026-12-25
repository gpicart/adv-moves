-- The screen of the 25 natures: the stat that rises by the row, the one that
-- falls by the column.
local folder = (...):gsub("[^.]+$", "")
local Question = require(folder .. "Question")

local NatureTable = {}
NatureTable.__index = NatureTable

local SIDE = 5

-- env = { calcNature(mon, nature), changeNature(mon, nature), sound(name),
--         close() }
-- shown = { title, price, name, natureId, bill(count), money(), note }
-- done(cost, stuck) is called once: the cost, or nil when nothing changed,
-- and `stuck` when nothing could.
function NatureTable.new(env, mon, shown, done)
  local self = setmetatable({ env = env, mon = mon, shown = shown, done = done,
    was = shown.natureId, nature = shown.natureId }, NatureTable)
  self.question = Question.new(env, shown.money, shown.note)
  self.before = env.calcNature(mon, self.was)
  self.after = self.before
  return self
end

function NatureTable:move(down, right)
  local row, column = math.floor(self.nature / SIDE), self.nature % SIDE
  self.nature = (row + down) % SIDE * SIDE + (column + right) % SIDE
  self.after = self.env.calcNature(self.mon, self.nature)
end

function NatureTable:pay()
  local cost = self.question.cost
  self.env.close()
  if self.env.changeNature(self.mon, self.nature) then return self.done(cost) end
  self.done(nil, true)
end

local WAYS = { up = { -1, 0 }, down = { 1, 0 }, left = { 0, -1 }, right = { 0, 1 } }

function NatureTable:handleInput(input)
  if self.question.cost then
    if self.question:handleInput(input) then self:pay() end
    return
  end
  for button, way in pairs(WAYS) do
    if input:wasPressed(button) then
      self:move(way[1], way[2])
      return self.env.sound("SE_SELECT")
    end
  end
  local accept = input:wasPressed("a")
  if not accept and not input:wasPressed("b") then return end
  self.env.sound("SE_SELECT")
  if accept and self.nature ~= self.was then return self.question:ask(self.shown.bill(1)) end
  self.env.close()
  self.done(nil)
end

return NatureTable
