-- The moves page in FireRed and LeafGreen's Pokedex: a third data page.
-- Page 2's bottom line says how to get there: where the cart writes
-- "CANCEL" on A it says "MOVES", and "Page 2/ 2" counts the new one.
-- Only for caught species, as the rest of their data.
local DexFrlg = {}

DexFrlg.TITLES = { fg = { 0, 0, 0, 1 }, shadow = { 230 / 255, 222 / 255, 197 / 255, 1 } }
DexFrlg.FOOTER = "{DPAD_UPDOWN}SCROLL {A_BUTTON}CANCEL {B_BUTTON}PREVIOUS DATA"

-- "[A]CANCEL [B]PREVIOUS DATA" -> "[A]MOVES [B]PREVIOUS DATA".
function DexFrlg.controls(text)
  return (tostring(text):gsub("CANCEL", "MOVES", 1))
end

-- "Page 1/ 2" -> "Page 1/ 3"; any other header stays.
function DexFrlg.pageLabel(text)
  if type(text) ~= "string" then return text end
  return (text:gsub("(%d/ )2$", "%13"))
end

-- The species on the data screen if it has a moves page, else nil.
local function species(env)
  local Dex = env.Pokedex
  if Dex.screen ~= "data" or not env.on() then return nil end
  local sp = Dex._regSpecies or Dex.selectedSpecies
  return sp and env.caught(Dex._dex, sp) and sp or nil
end

local function look(env)
  return {
    titles = DexFrlg.TITLES,
    background = function(G, page)
      local C = env.Chrome
      C.drawPaperBg()
      C.drawBars()
      G.setColor(0.77, 0.71, 0.55, 1)
      G.rectangle("fill", 5, 31, 230, 111, 3, 3)
      G.setColor(1, 1, 1, 1)
      G.rectangle("fill", 7, 33, 226, 107, 2, 2)
      C.drawHeader(page.title, 8, 2)
      if env.Pokedex.subScreenPrev == "category_grid" then
        C.drawHeader(DexFrlg.pageLabel(env.pageText() .. " 3/ 2"), 176, 2)
      end
      C.drawControlInfo(DexFrlg.FOOTER, 236, 146)
    end,
  }
end

-- Keys on the open page.  A leaves for the list, as it does on the cart's
-- last page; B goes back to page 2.
local function pageInput(env, state, original, input)
  if input:wasPressed("a") then
    state.page = nil
    return original(input)
  end
  local delta = env.MovesPage.delta(function(key) return input:wasPressed(key) end)
  if input:wasPressed("b") then
    state.page = nil
    env.sound("SE_SELECT")
  elseif env.MovesPage.scroll(state.page, delta) then
    env.sound("SE_SELECT")
  end
end

local function wrapInput(env, state)
  env.Patch.wrap(env.Pokedex, "handleInput", "adv_learn.dex", function(original, input, ...)
    if not input then return original(input, ...) end
    local sp = species(env)
    if not sp then state.page = nil end
    if state.page then return pageInput(env, state, original, input) end
    if sp and env.Pokedex.dataPage == 2 and input:wasPressed("a") then
      state.page = env.MovesPage.open(env, sp)
      return env.sound("SE_SELECT")
    end
    return original(input, ...)
  end)
end

local function wrapDraw(env, state)
  local dress = look(env)
  env.Patch.wrap(env.Pokedex, "draw", "adv_learn.dex", function(original, ...)
    local sp = env.Pokedex.open and species(env)
    if sp and state.page then return env.MovesPage.draw(env, dress, state.page) end
    state.hint = sp ~= nil and sp ~= false
    local ok, err = pcall(original, ...)
    state.hint = false
    if not ok then error(err, 0) end
  end)
end

-- While the cart draws a caught species' data pages, its two texts change.
local function wrapHints(env, state)
  env.Patch.wrap(env.Chrome, "drawControlInfo", "adv_learn.dex", function(original, text, ...)
    if state.hint and env.Pokedex.dataPage == 2 then text = DexFrlg.controls(text) end
    return original(text, ...)
  end)
  env.Patch.wrap(env.Chrome, "drawHeader", "adv_learn.dex", function(original, text, ...)
    if state.hint then text = DexFrlg.pageLabel(text) end
    return original(text, ...)
  end)
end

-- `env`: what MovesPage takes, plus Pokedex (ui.game3.pokedex), Chrome
-- (pokedex_chrome), MovesPage, Patch, on(), caught(dex, species),
-- sound(name), pageText() -> the cart's word for "Page".
function DexFrlg.install(env)
  local state = {}
  wrapInput(env, state)
  wrapDraw(env, state)
  wrapHints(env, state)
  return state
end

return DexFrlg
