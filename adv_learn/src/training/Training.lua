-- TRAINERS (docs/dev/training-plan.md): MR. EV, his grandson MR. IV and his
-- wife MRS. NATURE, who change what a Pokemon was born or trained with, in
-- the engine's terms.
local folder = (...):gsub("[^.]+$", "")
local shared = folder:gsub("training%.$", "shared.")
local function load(name) return require(folder .. name) end

local Training = {}

local LAYER = "adv_learn.training"  -- our screen
local KANTO = { firered = true, leafgreen = true }
local PLAIN_FONT = { ruby = true, sapphire = true }

local function engine()
  return {
    Audio = require("src.core.game3.audio"), Flags = require("src.core.game3.scripting.flags"),
    Font = require("src.ui.game3.frlg_font"), Natives = require("src.core.game3.scripting.natives"),
    Objects = require("src.core.game3.objects"), OwSprites = require("src.core.game3.ow_sprites"),
    ItemsData = require("src.core.game3.items_data"),
    Pokemon = require("src.core.game3.pokemon"), Runtime = require("src.core.game3.runtime"),
    Sounds = require("src.core.game3.se_ids"), Space = require("src.core.game3.scripting.space"),
    Stack = require("src.ui.game3.stack"), Summary = require("src.core.game3.summary_data"),
    TextIR = require("src.core.game3.scripting.text_ir"),
  }
end

local function version() return require("src.core.GameVersion").get() end

-- Whether the player has just come in by the door: its mat is the bottom
-- row of a Pokemon Center.
local function atDoor()
  local Player = require("src.core.game3.player")
  return Player.cellX == 7 and (tonumber(Player.cellY) or 0) >= 7
end

-- Where they were met and where they have said that they took the boat:
-- "here" in a game of one region.
local function newStory(mod)
  local World, story = require(shared .. "World"), {}
  local function here()
    return load("Places").regionId(World, mod.find, World.currentMap()) or "here"
  end
  function story.met() return mod.save:get("familymet") ~= nil end
  function story.meet() mod.save:set("familymet", here()) end
  function story.given() mod.save:set("familygift", true) end
  function story.forget()
    mod.save:set("familygift", nil)
    mod.save:set("familymet", nil)
    mod.save:set("familyboat", nil)
  end
  function story.greet()
    local place, met = here(), mod.save:get("familymet")
    if not met or met == "here" or place == met or mod.save:get("familyboat") then return false end
    mod.save:set("familyboat", true)
    return true
  end
  return story
end

-- The badges of the map's region.
local function badgesOf(mod)
  local World = require(shared .. "World")
  return function(mapId) return load("Places").badges(World, mod.find, mapId) end
end

local function isOn(mod)
  return function() return mod.options:get("trainers") ~= "off" end
end

local function newPeople(mod, parts, story)
  local World = require(shared .. "World")
  return load("People").new({
    Objects = parts.Objects, OwSprites = parts.OwSprites, Space = parts.Space, Patch = require(shared .. "Patch"),
    kind = KANTO[version()] and "frlg" or "rse",
    bundle = World.scriptBundle, badges = badgesOf(mod), atDoor = atDoor,
    on = isOn(mod), met = story.met, isGiftDue = load("Carrying").giftAsker(mod, parts), items = load("Items").ROWS,
    toText = parts.TextIR.fromAscii,
  }, load("Family"), load("Meeting"), load("Gift"))
end

-- What the screens ask of the engine.
local function screenEnv(parts)
  local Stats, Natures, Pokemon = load("Stats"), load("Natures"), parts.Pokemon
  local function calc(mon, ivs, evs, personality)
    return Pokemon.calcStats(Pokemon.speciesOf(mon), mon.level, ivs, evs, personality)
  end
  return {
    calc = function(mon, field, values)
      return calc(mon, field == "ivs" and values or mon.ivs, field == "evs" and values or mon.evs, mon.personality)
    end,
    apply = function(mon, field, values)
      Stats.rework(Pokemon, mon, function() mon[field] = Stats.copy(values) end)
    end,
    calcNature = function(mon, nature) return calc(mon, mon.ivs, mon.evs, nature) end,
    changeNature = function(mon, nature) return Natures.change(Pokemon, Stats, mon, nature) end,
    sound = function(name) parts.Audio.playSe(parts.Sounds.resolve(name)) end,
    close = function() parts.Stack.pop(LAYER) end,
  }
end

local function push(parts, ui, screen, View)
  parts.Stack.push(LAYER, {
    draw = function() View.draw(ui, screen) end,
    handleInput = function(input) screen:handleInput(input) end,
  }, { hideBelow = true, fullscreen = true })
end

-- Opens a person's screen on a Pokemon.
local function opener(parts)
  local env, Pokemon = screenEnv(parts), parts.Pokemon
  local ui = load("Paint").new(parts.Font, Pokemon, function() return PLAIN_FONT[version()] == true end)
  local titles = { ev = "MR. EV", iv = "MR. IV", nature = "MRS. NATURE" }
  local rules = { ev = load("Effort"), iv = load("Talent") }
  return function(row, mon, offer, done)
    local species = Pokemon.name(Pokemon.speciesOf(mon))
    local shown = {
      title = titles[row.id], price = offer.label, bill = offer.bill, money = offer.money,
      name = Pokemon.displayName(mon), names = parts.Summary.NATURES, natureId = Pokemon.natureId(mon.personality),
      note = species == "SPINDA" and load("Family").SPOTS or nil,
    }
    if rules[row.id] then
      return push(parts, ui, load("Trainer").new(env, rules[row.id], mon, shown, done), load("TrainerView"))
    end
    push(parts, ui, load("NatureTable").new(env, mon, shown, done), load("NatureView"))
  end
end

-- HALF PRICES of Advance Across the Sea, where it is installed.
local function discounted(mod, price)
  local sea = mod.find("adv_across_the_sea")
  local ask = sea and sea.exports and sea.exports.price
  return ask and ask(price) or price
end

-- The party menu's cursor on a Pokemon, as it was when they were chosen.
local function point(session, mon)
  local PartyMenu = require("src.ui.game3.party_menu")
  for slot, other in ipairs(session.party) do
    if other == mon and PartyMenu.open then PartyMenu.cursor = slot end
  end
end

local function newVisits(mod, parts, story)
  return load("Visits").new({
    Natives = parts.Natives, isEgg = parts.Pokemon.isEgg, session = parts.Runtime.getSession,
    setVar = function(ctx, var, value) parts.Flags.setVar(parts.Space.getStore(), ctx, var, value) end,
    cheap = function() return mod.options:get("trainers") == "cheap" end,
    discounted = function(price) return discounted(mod, price) end,
    open = opener(parts), point = function(mon) point(parts.Runtime.getSession(), mon) end, greet = story.greet,
  }, load("Family"))
end

-- The calls that end the two scenes.
local function installEndings(parts, story, people)
  local function here() return require(shared .. "World").currentMap() end
  parts.Natives.ALLOW["native:" .. load("Meeting").NATIVE] = function()
    story.meet()
    people:settle(here())
    return false
  end
  parts.Natives.ALLOW["native:" .. load("Gift").NATIVE] = function()
    if not story.met() then story.meet() end
    story.given()
    people:leave(here())
    return false
  end
end

-- The three in one, for other mods.
local function newCoach(mod, parts, visits)
  local Family = load("Family")
  return load("Coach").install({
    Visits = load("Visits"), visits = visits, rows = Family.ROWS, needed = Family.BADGES, on = isOn(mod),
    Natives = parts.Natives, Multichoice = require("src.core.game3.scripting.multichoice"),
    toText = parts.TextIR.fromAscii, bundle = require(shared .. "World").scriptBundle, badges = badgesOf(mod),
  })
end

function Training.install(mod)
  local parts, People = engine(), load("People")
  local story = newStory(mod)
  local people, visits = newPeople(mod, parts, story), newVisits(mod, parts, story)
  people:installLooks()
  visits:install()
  load("Carrying").install(mod, parts, visits, isOn(mod))
  installEndings(parts, story, people)

  local function enter(event)
    local bundle = parts.Space.bundle
    if not (event and bundle) then return end
    visits:write(bundle, parts.TextIR.fromAscii, People.key)
    people:enter(event.mapId)
  end
  mod.events:on("map.entered", enter)
  mod.events:on("map.reloaded", enter)
  return { Family = load("Family"), People = People, Natures = load("Natures"), Stats = load("Stats"),
    Talent = load("Talent"), Items = load("Items"), Gift = load("Gift"), forget = story.forget,
    coach = newCoach(mod, parts, visits) }
end

return Training
