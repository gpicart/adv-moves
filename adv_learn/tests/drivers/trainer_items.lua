-- Driver: EV TRAINER, IV TRAINER and NATURE TEA in a real Gen 3 game
-- (tools/driver.sh).
--   VERSION=emerald|firered|... tools/driver.sh adv_learn/tests/drivers/trainer_items.lua
-- Nobody before the League; after it the family brings the three items to the
-- first center, once, and in their own center stays by the wall; each item by
-- the buttons from the bag, and one with SELECT; without money, an Egg, OFF
-- and CHEAP.  With A Tale Across the Sea's folder as an extra mod, its
-- regions' Leagues, Johto's too where it is open.  Pictures in
-- POKEPORT_SHOT_DIR.  Prints PASS/FAIL lines.
local U = require("tests.drivers.util")

local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR")
local PREFIX = { emerald = "EM_", firered = "FR_", leafgreen = "LG_", ruby = "RU_", sapphire = "SA_" }
local KANTO = version == "firered" or version == "leafgreen"
local fails, checks, E, G = 0, 0, {}, nil
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end
local function shot(name) if dir then U.still(G, ("%s/%s_items_%s.png"):format(dir, version, name)) end end

local function load()
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Flags, E.Bag = require("src.core.game3.scripting.flags"), require("src.core.game3.bag")
  E.Message, E.BagMenu = require("src.ui.game3.message"), require("src.ui.game3.bag_menu")
  E.PartyMenu, E.Stack = require("src.ui.game3.party_menu"), require("src.ui.game3.stack")
  E.Party, E.Pokemon = require("src.core.game3.party"), require("src.core.game3.pokemon")
  E.version = require("src.core.game3.profile").active().id
  E.training, E.sea = G.mods.exports.adv_learn.training, G.mods.exports.adv_across_the_sea
end

local function session() return E.Runtime.getSession() end
local function busy() return E.Space.getVm():isRunning() end
local function onScreen() return E.Stack.has("adv_learn.training") end
local function has(number) return E.Bag.has(session().bag, number) end

local function waitFor(done, limit)
  for _ = 1, limit or 400 do
    if done() then return true end
    U.wait(1)
  end
  return done()
end

-- A center by its place, with the game's letters or another region's.
local function mapOf(place, prefix)
  if prefix then return prefix .. place end
  if E.Space.bundle.events[PREFIX[version] .. place] then return PREFIX[version] .. place end
  for map in pairs(E.Space.bundle.events) do
    if map:sub(4) == place then return map end
  end
end

local function go(map, x, y, facing)
  waitFor(function() return not E.Warp.isBusy() end)
  E.Warp.request(E.Runtime._mod, G, map, x, y, facing or "up", {})
  waitFor(function() return E.Objects._mapId == map and not E.Warp.isBusy() end, 600)
  U.wait(30)
end

local function family(map)
  local list = {}
  for _, def in ipairs(E.Objects.runtimeByMap[map] or {}) do
    if def.owner == E.training.People.OWNER then list[#list + 1] = E.Objects._byId[def.localId] end
  end
  return list
end

local function option(value)
  local options = G.options
  options.modOptions = options.modOptions or {}
  options.modOptions.adv_learn = options.modOptions.adv_learn or {}
  options.modOptions.adv_learn.trainers = value
  G.mods.modOptions.adv_learn = options.modOptions.adv_learn
end

-- The League of the game, or of one of the sea's regions.
local function league(id, on)
  local store = E.Space.getStore()
  if id == "johto" then
    local johto = require("mods.adv_across_the_sea.src.Johto")
    return E.Flags.setFlag(store, nil, johto.flags + johto.story.flags.CHAMPION, on)
  end
  for _, region in ipairs(E.sea and E.sea.regions() or {}) do
    if region.id == id then return E.Flags.setFlag(store, nil, region.flag("FLAG_SYS_GAME_CLEAR"), on) end
  end
  E.Flags.setFlag(store, nil, E.Flags.forVersion(E.version).IDS.FLAG_SYS_GAME_CLEAR, on)
end

local function badges(n)
  for i = 1, 8 do E.Flags.setBadge(E.Space.getStore(), i, i <= n) end
end

-- Through the whole scene; a picture of each box when `name` is given.
local function listen(name)
  local seen, boxes = nil, 0
  for _ = 1, 900 do
    U.wait(6)
    if not busy() then break end
    if E.Message.isWaiting() then
      if seen ~= E.Message._pages then
        seen, boxes = E.Message._pages, boxes + 1
        if name then shot(name .. boxes) end
      end
      U.tap(G, "a")
    end
  end
  U.wait(30)
  return boxes
end

local function empty()
  for number = 800, 802 do
    if has(number) then E.Bag.remove(session().bag, number, 1) end
  end
  E.training.forget()
end

local function gift(map, name)
  go(map, 7, 8)
  check(busy() and #family(map) == 3, map .. ": the family is at the door")
  listen(name)
  check(not busy() and has(800) and has(801) and has(802), "and gives the three items")
end

local function checkGift()
  local first, other = mapOf(KANTO and "PEWTER_CITY_POKEMON_CENTER_1F" or "RUSTBORO_CITY_POKEMON_CENTER_1F"),
    mapOf(KANTO and "VIRIDIAN_CITY_POKEMON_CENTER_1F" or "OLDALE_TOWN_POKEMON_CENTER_1F")
  local own = mapOf(KANTO and "CELADON_CITY_POKEMON_CENTER_1F" or "MAUVILLE_CITY_POKEMON_CENTER_1F")
  badges(8)
  go(other, 7, 8)
  listen()  -- the first tutor of Advance Movesets, who comes up once a save
  go(first, 7, 8)
  check(not busy() and #family(first) == 0, "nobody before the League")
  league("hoenn", true)
  option("off")
  go(other, 7, 8)
  check(not busy() and #family(other) == 0, "nor with TRAINERS on OFF")
  option("normal")
  gift(first, "gift")
  check(#family(first) == 0, "then they are gone")
  shot("after")
  go(other, 7, 8)
  check(not busy(), "only once")
  empty()
  E.Bag.add(session().bag, 801, 1)
  gift(own)
  check(E.Bag.get(session().bag, 801) == 1, "not a second one of what the player had")
  local people = family(own)
  check(#people == 3 and people[1].cellY == E.training.Family.TOP and people[1].facing == "left",
    "in their own center they stay by the wall")
end

local function checkSea()
  if not E.sea then return end
  league("hoenn", false)
  local places = { kanto = "FR_PEWTER_CITY_POKEMON_CENTER_1F" }
  if E.sea.tests and E.sea.tests.hasJohto then places.johto = "JO_VIOLET_CENTER" end
  for id, map in pairs(places) do
    empty()
    go("EM_OLDALE_TOWN_POKEMON_CENTER_1F", 7, 8)
    check(not busy(), "no League, nobody")
    league(id, true)
    gift(map, id)
    league(id, false)
  end
end

local function openBag(number)
  E.BagMenu.show(session().bag, { session = session(), pocket = "KEY_ITEMS" })
  U.wait(60)
  for _ = 1, 12 do U.tap(G, "up") U.wait(6) end  -- the bag remembers its row
  for _ = 1, 12 do
    local row = E.BagMenu.list("KEY_ITEMS")[E.BagMenu.cursor]
    if row and require("src.core.game3.items_data").toNumericId(row.id) == number then break end
    U.tap(G, "down")
    U.wait(8)
  end
end

local function closeAll()
  for _ = 1, 40 do
    if not E.Stack.busy() and not E.Message.isOpen() then break end
    U.tap(G, "b")
    U.wait(10)
  end
end

local function useInBag(number, slot)
  openBag(number)
  local first = number == 800 and not E.seen
  if first then shot("bag") end
  U.tap(G, "a")
  U.wait(20)
  if first then shot("submenu") end
  U.tap(G, "a")
  U.wait(60)
  if not E.PartyMenu.isOpen() then return end
  if first then shot("party") end
  E.seen = true
  for _ = 2, slot do U.tap(G, "down") U.wait(10) end
  U.tap(G, "a")
  waitFor(onScreen, 120)
  U.wait(10)
end

local function press(...)
  for _, button in ipairs({ ... }) do U.tap(G, button) U.wait(6) end
end

local function newParty()
  session().party = {}
  E.Party.giveMon(session(), KANTO and 6 or 285, 50)
  E.Party.giveEgg(session(), 25)
  local mon = session().party[1]
  mon.evs = { hp = 62, atk = 48, def = 30, spa = 12, spd = 20, spe = 71 }
  mon.ivs = { hp = 14, atk = 23, def = 9, spa = 31, spd = 6, spe = 27 }
  E.Pokemon.applyStats(mon)
  return mon
end

-- The visit is paid, the bag says so and is still there.
local function paid(name, cost)
  U.wait(30)
  check(not onScreen() and session().money == 9000 - cost, ("%s: it costs %d"):format(name, 9000 - session().money))
  check(E.BagMenu.isOpen() and E.BagMenu.mode == "message", "and says it in the bag")
  shot(name .. "_done")
  U.tap(G, "a")
  U.wait(20)
  check(E.BagMenu.isOpen() and E.BagMenu.mode == "list", "which goes on")
  closeAll()
  session().money = 9000
end

local function checkItems()
  local mon = newParty()
  session().money = 9000
  useInBag(800, 1)
  check(onScreen(), "EV TRAINER: the screen opens")
  shot("ev")
  press("select", "a", "a")
  check(mon.evs.hp == 0, "the effort is moved")
  paid("ev", 500)
  useInBag(801, 1)
  press("select", "a", "a")
  check(mon.ivs.hp == 31, "IV TRAINER: the talent is changed")
  paid("iv", 1000)
  local nature = E.Pokemon.natureId(mon.personality)
  useInBag(802, 1)
  press("right", "a", "a")
  check(E.Pokemon.natureId(mon.personality) ~= nature, "NATURE TEA: another nature")
  paid("nature", 500)
  check(has(800) and has(801) and has(802), "none is used up")
  option("cheap")
  useInBag(801, 1)
  press("select", "down", "select", "a", "a")
  paid("cheap", 100)
  option("normal")
end

local function refused(name, slot)
  useInBag(800, slot or 1)
  U.wait(30)
  check(not onScreen() and session().party[1].evs.hp == 0 and E.BagMenu.mode == "message",
    name .. ": refused, and says why")
  shot(name)
  closeAll()
end

local function checkRefusals()
  refused("egg", 2)
  session().money = 99
  refused("poor")
  session().money = 9000
  option("off")
  refused("off")
  option("normal")
  useInBag(800, 1)
  press("b")
  waitFor(E.PartyMenu.isOpen, 120)
  U.wait(30)
  check(not onScreen() and E.PartyMenu.isOpen() and E.PartyMenu.cursor == 1, "B goes back to choosing a Pokemon")
  shot("back")
  press("b")
  U.wait(20)
  check(not E.PartyMenu.isOpen() and session().money == 9000 and E.BagMenu.isOpen(), "going back is free")
  closeAll()
end

-- On the map, with the button; and the bag lets the player choose it.
local function checkSelect()
  openBag(800)
  press("a")
  U.wait(20)
  local listed = false
  for _, action in ipairs(E.BagMenu.ACTIONS or {}) do
    listed = listed or action == "REGISTER" or action == "SET"
  end
  check(listed, "the bag offers to put it on SELECT")
  closeAll()
  session().registeredItem = 800
  U.wait(30)
  U.tap(G, "select")
  U.wait(60)
  check(E.PartyMenu.isOpen(), "SELECT opens the party")
  U.tap(G, "a")
  waitFor(onScreen, 120)
  U.wait(10)
  press("down", "select", "a", "a")
  U.wait(60)
  check(not onScreen() and session().money == 8500 and E.Message.isOpen(),
    "and does the same, with its words on the map")
  U.wait(90)
  shot("select")
  closeAll()
  check(not E.Stack.busy() and not busy() and not E.Message.isOpen(), "the player is free")
end

return function(game)
  G = game
  waitFor(function() return game.phase == "boot" and game.boot end, 900)
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  load()
  waitFor(function() return E.Space.getVm() and E.Objects._mapId end, 900)
  local ok, err = xpcall(function()
    option("normal")
    checkGift()
    checkItems()
    checkRefusals()
    checkSelect()
    checkSea()
  end, debug.traceback)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("trainer items %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
