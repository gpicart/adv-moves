-- Hidden abilities, and the two items that change a Pokemon's
-- (docs/dev/abilities-plan.md), in the engine's terms.
local folder = (...):gsub("[^.]+$", "")
local shared = folder:gsub("abilities%.$", "shared.")
local function load(name) return require(folder .. name) end

local Install = {}

local function party()
  local session = require("src.core.game3.runtime").getSession()
  return session and session.party or {}
end

local function installShowing(slot, Patch)
  load("Showing").install({
    slot = slot, party = party, Patch = Patch,
    State = require("src.core.game3.battle.state"),
    Summary = require("src.ui.game3.summary_menu"),
    EmeraldSummary = require("src.ui.game3.rse.summary_menu"),
    RubySummary = require("src.ui.game3.rs.summary_menu"),
    Encounters = require("src.core.game3.encounters"),
    Daycare = require("src.core.game3.daycare"),
    AmbientCry = require("src.core.game3.ambient_cry"),
    MatchCall = require("src.core.game3.rse.match_call"),
  })
end

local function installItems(content, slot, Patch)
  local Items, Pokemon = load("Items"), require("src.core.game3.pokemon")
  local Bag, Runtime = require("src.core.game3.bag"), require("src.core.game3.runtime")
  local PartyMenu = require("src.ui.game3.party_menu")
  local env = {
    slot = slot, menu = PartyMenu, party = party, nameOf = Pokemon.displayMonName, abilityName = Pokemon.abilityName,
    has = function(number) return Bag.has(Runtime.getSession().bag, number) end,
    spend = function(number) Bag.remove(Runtime.getSession().bag, number, 1) end,
    sound = function() require("src.core.game3.audio").playFanfare("MUS_LEVEL_UP") end,
    open = load("Picker").install({
      PartyMenu = PartyMenu, ItemsData = require("src.core.game3.items_data"),
      Evolution = require("src.core.game3.evolution"), Patch = Patch, session = Runtime.getSession,
      able = function(row, mon) return slot[row.gives](slot, mon) ~= nil end,
    }),
  }
  return Items.register(content, function(row) return Items.use(env, row) end)
end

-- Returns what other mods may ask, and the items the game refused.
function Install.install(content, hooks)
  local Adapter, Pokemon = require("src.core.game3.battle.adapter"), require("src.core.game3.pokemon")
  local SummaryData, Patch = require("src.core.game3.summary_data"), require(shared .. "Patch")
  load("Names").install({ Adapter = Adapter, Pokemon = Pokemon, SummaryData = SummaryData, Patch = Patch })
  local slot = load("Slot").new({
    hidden = load("Hidden"), second = load("Second"), abilityById = Adapter.ABILITY_BY_ID,
    abilities = Pokemon.abilities, speciesOf = Pokemon.speciesOf,
  })
  installShowing(slot, Patch)
  load("Battle").install(Patch, hooks)
  load("TrainerRows").install({
    Battle = require("src.core.game3.battle"), State = require("src.core.game3.battle.state"), Patch = Patch,
  })
  return {
    slot = slot,
    -- The ability a Pokemon has out, by the number Pokemon.abilityName and
    -- SummaryData.abilityDescription take; nil if the game has none for it.
    of = function(mon) return slot:of(mon) end,
    -- For the teams of trainers: the later abilities a species can have, by
    -- name ("SHEER_FORCE"), and giving one to a row of a team, before the
    -- battle.  `species` is the number inside the games.
    later = function(species) return slot:laterOf(species) end,
    give = function(row, species, name) return slot:give(row, species, name) end,
  }, installItems(content, slot, Patch)
end

return Install
