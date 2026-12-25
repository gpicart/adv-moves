-- Advance Training: people who change what a Pokemon was trained with, for
-- the Gen 3 games (docs/dev/training-plan.md).  One of the mods of the
-- Advance Moves pack; it needs none of the others.

local OPTIONS = {
  { key = "trainers", type = "choice", label = "TRAINERS", default = "normal",
    choices = { { "NORMAL", "normal" }, { "CHEAP", "cheap" }, { "OFF", "off" } } },
}
local KANTO = { firered = true, leafgreen = true }
local PLAIN_FONT = { ruby = true, sapphire = true }

local function engine()
  return {
    Audio = require("src.core.game3.audio"), Flags = require("src.core.game3.scripting.flags"),
    Font = require("src.ui.game3.frlg_font"), Natives = require("src.core.game3.scripting.natives"),
    Objects = require("src.core.game3.objects"), OwSprites = require("src.core.game3.ow_sprites"),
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

local function newPeople(mod, load, parts)
  local World = load("shared.World")
  return load("People").new({
    Objects = parts.Objects, OwSprites = parts.OwSprites, Space = parts.Space, Patch = load("shared.Patch"),
    kind = KANTO[version()] and "frlg" or "rse",
    bundle = World.scriptBundle, badges = World.badgeCount, atDoor = atDoor,
    on = function() return mod.options:get("trainers") ~= "off" end,
    met = function() return mod.save:get("met", false) end,
    toText = parts.TextIR.fromAscii,
  }, load("Family"), load("Meeting"))
end

-- What the screens ask of the engine.
local function screenEnv(load, parts)
  local Stats, Pokemon = load("Stats"), parts.Pokemon
  return {
    calc = function(mon, field, values)
      local ivs, evs = field == "ivs" and values or mon.ivs, field == "evs" and values or mon.evs
      return Pokemon.calcStats(Pokemon.speciesOf(mon), mon.level, ivs, evs, mon.personality)
    end,
    apply = function(mon, field, values)
      Stats.rework(Pokemon, mon, function() mon[field] = Stats.copy(values) end)
    end,
    sound = function(name) parts.Audio.playSe(parts.Sounds.resolve(name)) end,
    close = function() parts.Stack.pop("adv_training") end,
  }
end

-- Opens the screen of the bars on a Pokemon.
local function opener(load, parts, cost)
  local Trainer, View = load("Trainer"), load("TrainerView")
  local env = screenEnv(load, parts)
  local ui = load("Paint").new(parts.Font, parts.Pokemon, function() return PLAIN_FONT[version()] == true end)
  local screens = { ev = { title = "MR. EV", rules = load("Effort") } }
  return function(id, mon, done)
    local nature = parts.Pokemon.natureId(mon.personality)
    local screen = Trainer.new(env, screens[id].rules, mon, {
      title = screens[id].title, cost = cost(id), price = "¥" .. cost(id), natureId = nature,
      nature = parts.Summary.NATURES[nature], name = parts.Pokemon.displayName(mon),
    }, done)
    parts.Stack.push("adv_training", {
      draw = function() View.draw(ui, screen) end,
      handleInput = function(input) screen:handleInput(input) end,
    }, { hideBelow = true, fullscreen = true })
  end
end

local function newVisits(mod, load, parts)
  local Family = load("Family")
  local visits
  local function cost(id)
    for _, row in ipairs(Family.ROWS) do
      if row.id == id then return visits:price(row) end
    end
  end
  visits = load("Visits").new({
    Natives = parts.Natives, isEgg = parts.Pokemon.isEgg, session = parts.Runtime.getSession,
    setVar = function(ctx, var, value) parts.Flags.setVar(parts.Space.getStore(), ctx, var, value) end,
    cheap = function() return mod.options:get("trainers") == "cheap" end,
    open = opener(load, parts, cost),
  }, Family)
  return visits
end

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)

  local parts, People, Meeting = engine(), load("People"), load("Meeting")
  local people, visits = newPeople(mod, load, parts), newVisits(mod, load, parts)
  people:installLooks()
  visits:install()
  parts.Natives.ALLOW["native:" .. Meeting.NATIVE] = function()
    mod.save:set("met", true)
    people:settle(load("shared.World").currentMap())
    return false
  end

  local function enter(event)
    local bundle = parts.Space.bundle
    if not (event and bundle) then return end
    visits:write(bundle, parts.TextIR.fromAscii, People.key)
    people:enter(event.mapId)
  end
  mod.events:on("map.entered", enter)
  mod.events:on("map.reloaded", enter)

  mod.exports = mod.exports or {}
  mod.exports.Family, mod.exports.People, mod.exports.Visits = load("Family"), People, load("Visits")
end
