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

-- env: Ui (battle ui), RomText, Types, Chrome (battle_chrome), font()
-- (the battle's text module, for measuring), category(move) -> category or
-- nil, Patch, graphics() -> love.graphics or nil.
function Mark.install(env)
  local Ui, Chrome = env.Ui, env.Chrome
  local now  -- { category, layout } while the move box draws

  local function finish(ok, ...)
    now = nil
    if not ok then error((...), 0) end
    return ...
  end

  env.Patch.wrap(Ui, "draw", "adv_moves.mark", function(original, ...)
    now = nil
    local mv = Mark.cursorMove(Ui)
    local cat = mv and env.category(mv)
    if cat and env.graphics() then
      now = { category = cat, layout = Chrome.layout() }
    end
    return finish(pcall(original, ...))
  end)

  -- FireRed/LeafGreen and Emerald: "TYPE/" becomes a blank of its width,
  -- and the mark is drawn in the blank, its left edge on the column where
  -- the PP line above starts (gpicart, 2026-12-24).
  env.Patch.wrap(env.RomText, "plain", "adv_moves.mark", function(original, key, ...)
    local text = original(key, ...)
    if not now or key ~= Mark.LABEL or now.layout == "rs" then return text end
    local cat = now.category
    now = nil  -- once per frame
    local x, y, w
    if cat and type(text) == "string" then
      local F = env.font()
      if Chrome.layout() == "emerald" then
        local _
        x = Chrome.textOrigin(Chrome.WIN.PP)
        _, y = Chrome.textOrigin(Chrome.WIN.MOVE_TYPE)
        w = F.measure(text, { font = "narrow" })
      else
        x, y = Mark.FRLG.x, Mark.FRLG.y
        w = F.measure(text, { small = true })
      end
      w = math.max(w or 0, Mark.W)
      Mark.draw(env.graphics(), cat, x, y + Mark.DY)
      return Mark.blank(w)
    end
    return text
  end)

  -- Ruby/Sapphire: no label; the name moves right and the mark goes first.
  env.Patch.wrap(env.Types, "name", "adv_moves.mark", function(original, ...)
    local name = original(...)
    if not now or now.layout ~= "rs" then return name end
    local cat = now.category
    now = nil
    Mark.draw(env.graphics(), cat, Mark.RS.x, Mark.RS.y + Mark.DY)
    return Mark.blank(Mark.W + Mark.GAP) .. tostring(name or "")
  end)
end

return Mark
