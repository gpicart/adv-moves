-- The moves page in Emerald, Ruby and Sapphire's Pokedex.
-- The info screen has a bar of tabs: AREA CRY SIZE CANCEL in Emerald, PAGE
-- AREA CRY SIZE in Ruby and Sapphire.  MOVES is one more, after SIZE, so
-- the page can be seen from there (gpicart, 2026-12-24); START opens it
-- too.  Only for owned species, as SIZE.
local Pixels = require((...):gsub("DexRse$", "shared.Pixels"))

local DexRse = {}

DexRse.EDGE = 4  -- columns of a tab's end, kept as they are

-- MOVES in the shape of Ruby and Sapphire's own tab letters, which no font
-- of the game has at this width.  (Emerald's are its normal font.)
DexRse.LETTERS = {
  { "#...#", "##.##", "#.#.#", "#.#.#", "#...#", "#...#", "#...#", "#...#", "#...#" },
  { ".##.", "#..#", "#..#", "#..#", "#..#", "#..#", "#..#", "#..#", ".##." },
  { "#...#", "#...#", "#...#", "#...#", "#...#", ".#.#.", ".#.#.", ".#.#.", "..#.." },
  { "####", "#...", "#...", "#...", "###.", "#...", "#...", "#...", "####" },
  { ".##.", "#..#", "#...", "#...", ".##.", "...#", "...#", "#..#", ".##." },
}

-- The cart's tabs are `w` px wide, one every `step` px from `x`, `tiles`
-- wide in its tile map.  Five fit from `to` on, one every `pitch`, when
-- each loses `trim` px of plain colour on both sides.  `place[i]`: where
-- the cart's tab i goes; `moves`: where MOVES goes, after tab `before`.
-- `blank`: a tab with a plain column beside its edge.  From `keep` on the
-- bar stays as it is.
DexRse.BARS = {
  emerald = { x = 12, step = 56, w = 48, tiles = 28, trim = 2, to = 6, pitch = 46,
    place = { [0] = 0, [1] = 1, [2] = 2, [3] = 4 }, moves = 3, before = 2, blank = 1,
    ink = {
      [false] = { fg = { 0, 0, 0, 1 }, shadow = { 8 / 255, 90 / 255, 132 / 255, 1 } },
      [true] = { fg = { 0, 0, 0, 1 }, shadow = { 49 / 255, 140 / 255, 1, 1 } },
    } },
  rs = { x = 12, step = 40, w = 32, tiles = 20, trim = 0, to = 8, pitch = 34, keep = 176,
    place = { [0] = 0, [1] = 1, [2] = 2, [3] = 3 }, moves = 4, before = 3, blank = 2,
    letters = DexRse.LETTERS,
    ink = {
      [false] = { fg = { 0, 0, 0, 1 }, shadow = { 58 / 255, 107 / 255, 0, 1 } },
      [true] = { fg = { 0, 0, 0, 1 }, shadow = { 123 / 255, 173 / 255, 0, 1 } },
    } },
}

DexRse.TITLES = { fg = { 1, 1, 1, 1 }, shadow = { 0.25, 0.3, 0.25, 1 } }

-- Columns {source x, width, target x} that copy the cart's tab `i` to
-- place `at` of the new bar.
function DexRse.tabCuts(bar, i, at)
  local from, to = bar.x + i * bar.step, bar.to + at * bar.pitch
  local E = DexRse.EDGE
  local inner = bar.w - 2 * (E + bar.trim)
  return {
    { from, E, to },
    { from + E + bar.trim, inner, to + E },
    { from + bar.w - E, E, to + E + inner },
  }
end

-- What left and right do around the MOVES tab: whether it is on after the
-- key, and whether the cart handles the key too.  nil when it is not ours.
function DexRse.move(bar, tab, selected, key)
  local last = bar.place[bar.before + 1] == nil  -- nothing after MOVES
  if tab then
    if key == "right" then return last, not last end
    if key == "left" then return false, false end
  elseif key == "right" and selected == bar.before then
    return true, false
  elseif key == "left" and selected > bar.before then
    return true, true
  end
  return nil
end

local function paletteName(s)
  if s.isSearchResults then return "searchResults" end
  return s.nationalEnabled and "national" or "hoenn"
end

-- The cart's four tabs, all lit or all unlit (palette 2 or 4).
local function cartBar(env, s, bar, lit)
  local map = env.Gfx.map("select_main")
  local bank = (lit and 2 or 4) * 4096
  for i = 1, bar.tiles do
    map[i] = map[i] % 4096 + bank
    map[i + 32] = map[i + 32] % 4096 + bank
  end
  return env.Gfx.renderMap(map, "menu", env.Gfx.bgPalette(paletteName(s)))
end

local function copy(G, img, cut, stretch)
  local w, h = img:getDimensions()
  G.draw(img, G.newQuad(cut[1], 0, cut[2], h, w, h), cut[3], 0, 0, stretch or 1, 1)
end

-- "MOVES" in the middle of a tab `width` wide at `x`.
local function drawWord(env, G, bar, ink, x, width)
  if not bar.letters then
    local font, opts = env.font(), { colors = ink }
    return font.draw("MOVES", x + math.floor((width - font.measure("MOVES", opts) + 1) / 2), 1, opts)
  end
  local w = Pixels.width(bar.letters)
  local grid = Pixels.grid(w, #bar.letters[1] + 1)
  Pixels.stamp(grid, bar.letters, 1, 1)
  local function rgb(c) return { c[1] * 255, c[2] * 255, c[3] * 255 } end
  Pixels.draw(G, Pixels.rows(grid), { w = rgb(ink.fg), s = rgb(ink.shadow) }, x + math.floor((width - w + 1) / 2), 4)
end

-- An empty tab, a tab's two ends and one plain column stretched between,
-- with the word on it.
local function drawMovesTab(env, G, bar, img, lit)
  local cuts = DexRse.tabCuts(bar, bar.blank, bar.moves)
  copy(G, img, cuts[1])
  copy(G, img, { cuts[1][1] + DexRse.EDGE, 1, cuts[2][3] }, cuts[2][2])
  copy(G, img, cuts[3])
  drawWord(env, G, bar, bar.ink[lit], cuts[1][3], cuts[3][3] + cuts[3][2] - cuts[1][3])
end

-- The five-tab bar as one image; `lit` is the place (0-4) of the tab on.
local function buildBar(env, s, bar, lit)
  local G = env.graphics()
  local images = { [true] = cartBar(env, s, bar, true), [false] = cartBar(env, s, bar, false) }
  local w, h = images[false]:getDimensions()
  local canvas = G.newCanvas(w, h)
  G.push("all")
  G.reset()
  G.setCanvas(canvas)
  copy(G, images[false], { 0, 1, 0 }, w)
  if bar.keep then copy(G, images[false], { bar.keep, w - bar.keep, bar.keep }) end
  for i, at in pairs(bar.place) do
    for _, cut in ipairs(DexRse.tabCuts(bar, i, at)) do copy(G, images[at == lit], cut) end
  end
  drawMovesTab(env, G, bar, images[lit == bar.moves], lit == bar.moves)
  G.pop()
  return canvas
end

local function currentBar(env) return DexRse.BARS[env.isRs() and "rs" or "emerald"] end

-- Puts the five-tab bar in place of the cart's, wherever the cart drew it.
local function showBar(env, state, s)
  local layer = s.bg and s.bg[1]
  if s.page ~= env.Pokedex.PAGE.INFO or not layer or layer.key ~= "select" then return end
  local bar = currentBar(env)
  local lit = state.tab and bar.moves or bar.place[s.selectedScreen]
  local key = paletteName(s) .. lit
  state.bars[key] = state.bars[key] or buildBar(env, s, bar, lit)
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

-- Left or right, from the pad or, in Ruby and Sapphire's LR mode, L and R.
local function sideKey(env, s, new)
  local lr = env.isRs() and env.lr(s.session, new)
  if new.left or lr and new.l then return "left" end
  if new.right or lr and new.r then return "right" end
end

-- The tab's keys; whether the cart must not see this input.
local function tabInput(env, state, s, new)
  if new.up or new.down or new.b then return false end
  if new.a then
    if state.tab then openPage(env, state, s) end
    return state.tab
  end
  local tab, pass = DexRse.move(currentBar(env), state.tab, s.selectedScreen, sideKey(env, s, new))
  if tab == nil then return false end
  if not pass and tab ~= state.tab then env.sound("SE_DEX_PAGE") end
  state.tab = tab
  return not pass
end

local function wrapInput(env, state)
  env.Patch.wrap(env.Pokedex.tasks, "infoInput", "adv_learn.dex", function(original, s, inp, ...)
    if not env.on() then return original(s, inp, ...) end
    if state.page then return pageInput(env, state, inp) end
    local new = inp.new or {}
    if new.start then return openPage(env, state, s) end
    if not tabInput(env, state, s, new) then
      original(s, inp, ...)
      if s.fn == "exitInfo" then state.tab = false end
    end
    showBar(env, state, s)
  end)
  env.Patch.wrap(env.Pokedex.tasks, "loadInfo", "adv_learn.dex", function(original, s, ...)
    state.page = nil
    original(s, ...)
    if env.on() then showBar(env, state, s) end
  end)
end

-- Each Pokedex's stripes; Ruby and Sapphire's small letters sit 4 px lower
-- and have no button pictures.
DexRse.LOOKS = {
  emerald = { titles = DexRse.TITLES, smallDy = 0, footer = "{DPAD_UPDOWN}SCROLL {B_BUTTON}BACK",
    stripes = { { 41, 206, 82 }, { 24, 132, 49 } } },
  rs = { titles = DexRse.TITLES, smallDy = -4, footer = "UP/DOWN: SCROLL   B: BACK",
    stripes = { { 49, 82, 214 }, { 16, 41, 173 } } },
}

local function drawBackground(env, look, G, page)
  local font = env.font()
  for y = 0, 159, 2 do
    local c = look.stripes[y % 4 == 0 and 1 or 2]
    G.setColor(c[1] / 255, c[2] / 255, c[3] / 255, 1)
    G.rectangle("fill", 0, y, 240, 2)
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
  font.draw(look.footer, 232 - font.measure(look.footer, opts), 146 + look.smallDy, opts)
end

local function wrapDraw(env, state)
  for _, look in pairs(DexRse.LOOKS) do
    look.background = function(G, page) drawBackground(env, look, G, page) end
  end
  env.Patch.wrap(env.Pokedex, "draw", "adv_learn.dex", function(original, s, ...)
    if s and state.page and s.fn == "infoInput" then
      return env.MovesPage.draw(env, DexRse.LOOKS[env.isRs() and "rs" or "emerald"], state.page)
    end
    return original(s, ...)
  end)
end

-- `env`: what MovesPage takes, plus Pokedex (ui.game3.rse.pokedex), Gfx
-- (rse.pokedex_gfx), MovesPage, Patch, on(), isRs(),
-- lr(session, keys) (Ruby/Sapphire's L and R mode), sound(name).
function DexRse.install(env)
  local state = { tab = false, bars = {} }
  wrapInput(env, state)
  wrapDraw(env, state)
  return state
end

return DexRse
