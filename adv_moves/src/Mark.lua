-- The player sees each move's category: a 16x8 mark in the battle move box,
-- where the game writes "TYPE/", beside the type's name (gpicart's pick,
-- 2026-12-24).
--
-- The three marks are drawn here pixel by pixel, from the rows below (the
-- same art as gleaming_split's Gen 2 marks): no picture file, nothing from
-- the ROM.  Physical is an orange plate with a yellow burst, special a blue
-- plate with a ring, status a grey plate with two dots.
--
-- How it gets there: while the battle screen draws its move box, the label
-- "TYPE/" (gText_MoveInterfaceType) is handed back as a blank of the same
-- width, so the type's name stays where the game puts it, and the mark is
-- drawn in that blank.  Ruby and Sapphire print no label: there the name
-- moves right by a mark's width and the mark goes before it.
local Mark = {}

Mark.W, Mark.H = 16, 8
Mark.LABEL = "gText_MoveInterfaceType"

Mark.COLORS = {
  d = { 24, 24, 32 },     -- outline
  o = { 216, 88, 40 },    -- physical plate
  y = { 248, 216, 64 },   -- physical burst
  b = { 56, 96, 200 },    -- special plate
  w = { 232, 240, 255 },  -- special ring, status dots
  g = { 140, 140, 150 },  -- status plate
}

Mark.MARKS = {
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

-- Where the label's text starts, in the 240x160 frame, per battle layout
-- ("frlg", "emerald", "rs"), and how far below a text line's origin the
-- mark's top goes so it sits on the letters' middle.
Mark.FRLG = { x = 168, y = 138 }
Mark.RS = { x = 184, y = 136 }
Mark.DY = 3
Mark.GAP = 2  -- Ruby/Sapphire: blank between the mark and the name

-- GBA text: advance the pen by `px` pixels (EXT_CTRL_CODE_CLEAR).
function Mark.blank(px)
  px = math.max(0, math.min(255, math.floor(px + 0.5)))
  return string.char(0xFC, 0x11, px)
end

-- Draws `category`'s mark with its top-left at (x, y), through `G`
-- (love.graphics): one 1x1 rectangle per pixel.  false for no category.
function Mark.draw(G, category, x, y)
  local rows = Mark.MARKS[category]
  if not rows then return false end
  local r0, g0, b0, a0 = G.getColor()
  for row, line in ipairs(rows) do
    for col = 1, #line do
      local c = Mark.COLORS[line:sub(col, col)]
      if c then
        G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
        G.rectangle("fill", x + col - 1, y + row - 1, 1, 1)
      end
    end
  end
  G.setColor(r0, g0, b0, a0)
  return true
end

-- A mark's rows and colours, for another mod that draws it itself.
function Mark.mark(category)
  local rows = Mark.MARKS[category]
  if not rows then return nil end
  return rows, Mark.COLORS
end

-- The move under the cursor of the open move box, or nil: only while the
-- box lists moves (not while swapping two of them).
function Mark.cursorMove(Ui)
  if Ui._mode ~= "moves" and Ui._mode ~= "target" then return nil end
  if Ui._swap then return nil end
  local ab = Ui.activeBattlerObject and Ui.activeBattlerObject()
  local mon = ab and ab.mon
  local mv = mon and mon.moves and mon.moves[Ui._moveIndex]
  if mv == nil or mv == 0 or mv == "" then return nil end
  return mv
end

-- Where the label starts and how wide it is, in this game's move box.
local function labelBox(env, text)
  local F, Chrome = env.font(), env.Chrome
  if Chrome.layout() ~= "emerald" then
    return Mark.FRLG.x, Mark.FRLG.y, F.measure(text, { small = true })
  end
  -- The left edge is the column where the PP line above starts (gpicart,
  -- 2026-12-24).
  local x = Chrome.textOrigin(Chrome.WIN.PP)
  local _, y = Chrome.textOrigin(Chrome.WIN.MOVE_TYPE)
  return x, y, F.measure(text, { font = "narrow" })
end

-- While the battle screen draws, state.now = { category, layout } of the
-- move under the cursor; whoever draws the mark takes it, once per frame.
local function wrapDraw(env, state)
  local function finish(ok, ...)
    state.now = nil
    if not ok then error((...), 0) end
    return ...
  end
  env.Patch.wrap(env.Ui, "draw", "adv_moves.mark", function(original, ...)
    state.now = nil
    local mv = Mark.cursorMove(env.Ui)
    local cat = mv and env.category(mv)
    if cat and env.graphics() then
      state.now = { category = cat, layout = env.Chrome.layout() }
    end
    return finish(pcall(original, ...))
  end)
end

-- FireRed/LeafGreen and Emerald: "TYPE/" becomes a blank of its width, and
-- the mark is drawn in the blank.
local function wrapLabel(env, state)
  env.Patch.wrap(env.RomText, "plain", "adv_moves.mark", function(original, key, ...)
    local text = original(key, ...)
    local now = state.now
    if not now or key ~= Mark.LABEL or now.layout == "rs" then return text end
    state.now = nil
    if type(text) ~= "string" then return text end
    local x, y, w = labelBox(env, text)
    Mark.draw(env.graphics(), now.category, x, y + Mark.DY)
    return Mark.blank(math.max(w or 0, Mark.W))
  end)
end

-- Ruby/Sapphire: no label; the name moves right and the mark goes first.
local function wrapTypeName(env, state)
  env.Patch.wrap(env.Types, "name", "adv_moves.mark", function(original, ...)
    local name = original(...)
    local now = state.now
    if not now or now.layout ~= "rs" then return name end
    state.now = nil
    Mark.draw(env.graphics(), now.category, Mark.RS.x, Mark.RS.y + Mark.DY)
    return Mark.blank(Mark.W + Mark.GAP) .. tostring(name or "")
  end)
end

-- env: Ui (battle ui), RomText, Types, Chrome (battle_chrome), font()
-- (the battle's text module, for measuring), category(move) -> category or
-- nil, Patch, graphics() -> love.graphics or nil.
function Mark.install(env)
  local state = {}
  wrapDraw(env, state)
  wrapLabel(env, state)
  wrapTypeName(env, state)
end

return Mark
