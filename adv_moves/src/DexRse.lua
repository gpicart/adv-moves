-- The moves page in Emerald, Ruby and Sapphire's Pokedex.
-- Emerald's info screen has a bar of tabs, AREA CRY SIZE CANCEL: MOVES is
-- one more, before CANCEL, so the page can be seen from there.  Ruby and
-- Sapphire's bar is already full (PAGE is the fifth), so there START opens
-- the page and a small plate says so.  Only for owned species, as SIZE.
local DexRse = {}

DexRse.SIZE, DexRse.CANCEL = 2, 3  -- Emerald's s.selectedScreen

-- The cart's tabs: 48 px wide, one every 56 px from x = 12.  Five fit when
-- each loses 2 px of plain colour on both sides.
DexRse.TAB = { x = 12, step = 56, w = 48, h = 16, trim = 2, edge = 4 }
DexRse.BAR = { x = 6, step = 46 }
DexRse.INK = {
  [false] = { fg = { 0, 0, 0, 1 }, shadow = { 8 / 255, 90 / 255, 132 / 255, 1 } },
  [true] = { fg = { 0, 0, 0, 1 }, shadow = { 49 / 255, 140 / 255, 1, 1 } },
}

DexRse.TITLES = { fg = { 1, 1, 1, 1 }, shadow = { 0.25, 0.3, 0.25, 1 } }
DexRse.FOOTER = "{DPAD_UPDOWN}SCROLL {B_BUTTON}BACK"
DexRse.PLATE = { x = 4, y = 76, w = 74, h = 13, text = "{START_BUTTON}MOVES" }

-- Columns {source x, width, target x} that copy tab `i` (0-3) of the
-- cart's bar to place `at` (0-4) of the new one.
function DexRse.tabCuts(i, at)
  local T = DexRse.TAB
  local from, to = T.x + i * T.step, DexRse.BAR.x + at * DexRse.BAR.step
  local inner = T.w - 2 * (T.edge + T.trim)
  return {
    { from, T.edge, to },
    { from + T.edge + T.trim, inner, to + T.edge },
    { from + T.w - T.edge, T.edge, to + T.edge + inner },
  }
end

-- What left, right and A do around the MOVES tab: the new `tab` and
-- whether the cart handles the key too.  `nil` when it is not ours.
function DexRse.move(tab, selected, key)
  if tab then
    if key == "right" then return false, true end   -- SIZE -> CANCEL is the cart's own step
    if key == "left" then return false, false end
  elseif key == "right" and selected == DexRse.SIZE then
    return true, false
  elseif key == "left" and selected == DexRse.CANCEL then
    return true, true
  end
  return nil
end

local function paletteName(s)
  if s.isSearchResults then return "searchResults" end
  return s.nationalEnabled and "national" or "hoenn"
end

-- The cart's four tabs, all lit or all unlit (palette 2 or 4).
local function cartBar(env, s, lit)
  local map = env.Gfx.map("select_main")
  local bank = (lit and 2 or 4) * 4096
  for i = 1, 28 do
    map[i] = map[i] % 4096 + bank
    map[i + 32] = map[i + 32] % 4096 + bank
  end
  return env.Gfx.renderMap(map, "menu", env.Gfx.bgPalette(paletteName(s)))
end

local function copy(G, img, cut, stretch)
  local quad = G.newQuad(cut[1], 0, cut[2], DexRse.TAB.h, img:getDimensions())
  G.draw(img, quad, cut[3], 0, 0, stretch or 1, 1)
end

-- An empty tab: a tab's two ends and one plain column stretched between.
local function drawMovesTab(env, G, img, at, lit)
  local cuts = DexRse.tabCuts(1, at)
  copy(G, img, cuts[1])
  copy(G, img, { cuts[1][1] + DexRse.TAB.edge, 1, cuts[2][3] }, cuts[2][2])
  copy(G, img, cuts[3])
  local font, opts = env.font(), { colors = DexRse.INK[lit] }
  local width = cuts[3][3] + cuts[3][2] - cuts[1][3]
  font.draw("MOVES", cuts[1][3] + math.floor((width - font.measure("MOVES", opts)) / 2), 1, opts)
end

-- The five-tab bar as one image; `lit` is the place (0-4) of the tab on.
local function buildBar(env, s, lit)
  local G = env.graphics()
  local images = { [true] = cartBar(env, s, true), [false] = cartBar(env, s, false) }
  local w, h = images[false]:getDimensions()
  local canvas = G.newCanvas(w, h)
  G.push("all")
  G.reset()
  G.setCanvas(canvas)
  copy(G, images[false], { 0, 1, 0 }, w)
  for at, tab in pairs({ [0] = 0, [1] = 1, [2] = 2, [4] = 3 }) do
    for _, cut in ipairs(DexRse.tabCuts(tab, at)) do copy(G, images[at == lit], cut) end
  end
  drawMovesTab(env, G, images[lit == 3], 3, lit == 3)
  G.pop()
  return canvas
end

local function litPlace(state, s)
  if state.tab then return 3 end
  return s.selectedScreen == DexRse.CANCEL and 4 or s.selectedScreen
end

-- Puts the five-tab bar in place of the cart's, wherever the cart drew it.
local function showBar(env, state, s)
  local layer = s.bg and s.bg[1]
  if s.page ~= env.Pokedex.PAGE.INFO or not layer or layer.key ~= "select" then return end
  local lit = litPlace(state, s)
  local key = paletteName(s) .. lit
  state.bars[key] = state.bars[key] or buildBar(env, s, lit)
  layer.img = state.bars[key]
end

local function openPage(env, state, s)
  if not s.info.owned then return env.sound("SE_FAILURE") end
  state.page = env.MovesPage.open(env, env.Pokedex.speciesOf(s.info.dexNum))
  env.sound("SE_PIN")
end

local function pageInput(env, state, inp)
  local new, rep = inp.new or {}, inp.rep or inp.new or {}
  if new.b or new.a or new.start then
    state.page = nil
    return env.sound("SE_PC_OFF")
  end
  local delta = env.MovesPage.delta(function(key) return rep[key] end)
  if env.MovesPage.scroll(state.page, delta) then env.sound("SE_DEX_SCROLL") end
end

-- The tab's keys; whether the cart must not see this input.
local function tabInput(env, state, s, new)
  if new.up or new.down or new.b then return false end
  if new.a then
    if state.tab then openPage(env, state, s) end
    return state.tab
  end
  local tab, pass = DexRse.move(state.tab, s.selectedScreen, new.left and "left" or new.right and "right")
  if tab == nil then return false end
  state.tab = tab
  if not pass then env.sound("SE_DEX_PAGE") end
  return not pass
end

local function wrapInput(env, state)
  env.Patch.wrap(env.Pokedex.tasks, "infoInput", "adv_moves.dex", function(original, s, inp, ...)
    if not env.on() then return original(s, inp, ...) end
    if state.page then return pageInput(env, state, inp) end
    local new = inp.new or {}
    if new.start then return openPage(env, state, s) end
    if env.isRs() then return original(s, inp, ...) end
    if not tabInput(env, state, s, new) then
      original(s, inp, ...)
      if s.fn == "exitInfo" then state.tab = false end
    end
    showBar(env, state, s)
  end)
  env.Patch.wrap(env.Pokedex.tasks, "loadInfo", "adv_moves.dex", function(original, s, ...)
    state.page = nil
    original(s, ...)
    if env.on() and not env.isRs() then showBar(env, state, s) end
  end)
end

local function look(env)
  return {
    titles = DexRse.TITLES,
    background = function(G, page)
      local font = env.font()
      for y = 0, 159, 4 do
        G.setColor(41 / 255, 206 / 255, 82 / 255, 1)
        G.rectangle("fill", 0, y, 240, 2)
        G.setColor(24 / 255, 132 / 255, 49 / 255, 1)
        G.rectangle("fill", 0, y + 2, 240, 2)
      end
      G.setColor(41 / 255, 58 / 255, 107 / 255, 1)
      G.rectangle("fill", 0, 0, 240, 17)
      G.rectangle("fill", 0, 145, 240, 15)
      G.setColor(0.29, 0.29, 0.35, 1)
      G.rectangle("fill", 5, 31, 230, 113, 3, 3)
      G.setColor(1, 1, 1, 1)
      G.rectangle("fill", 7, 33, 226, 109, 2, 2)
      font.draw(page.title, 8, 1, { colors = DexRse.TITLES })
      local opts = { small = true, colors = DexRse.TITLES }
      font.draw(DexRse.FOOTER, 232 - font.measure(DexRse.FOOTER, opts), 146, opts)
    end,
  }
end

local function drawPlate(env)
  local G, P = env.graphics(), DexRse.PLATE
  G.push("all")
  G.setColor(41 / 255, 58 / 255, 107 / 255, 1)
  G.rectangle("fill", P.x, P.y, P.w, P.h, 2, 2)
  G.setColor(1, 1, 1, 1)
  env.font().draw(P.text, P.x + 4, P.y, { small = true, colors = DexRse.TITLES })
  G.pop()
end

local function wrapDraw(env, state)
  local dress = look(env)
  env.Patch.wrap(env.Pokedex, "draw", "adv_moves.dex", function(original, s, ...)
    if s and state.page and s.fn == "infoInput" then
      return env.MovesPage.draw(env, dress, state.page)
    end
    original(s, ...)
    if s and s.fn == "infoInput" and env.isRs() and env.on() and s.info.owned then drawPlate(env) end
  end)
end

-- `env`: what MovesPage takes, plus Pokedex (ui.game3.rse.pokedex), Gfx
-- (rse.pokedex_gfx), MovesPage, Patch, on(), isRs(), sound(name).
function DexRse.install(env)
  local state = { tab = false, bars = {} }
  wrapInput(env, state)
  wrapDraw(env, state)
  return state
end

return DexRse
