-- Advance Items: held items of the later games, a second clerk who sells
-- them, four of their balls, a bag without a limit and a pocket for what
-- Pokemon hold, for the Gen 3 games (docs/dev/items-plan.md).  One of the mods of the Advance Moves pack
-- (docs/dev/pack-plan.md); it needs none of the others.
--
-- It loads after Advance Fairy, whose type decides whether the Fairy Feather
-- is on sale, and before Advance Split, whose wrappers say which move the
-- items are being asked about.

-- `place` and `atStart`: src/shared/OptionsPage.lua.
local OPTIONS = {
  { key = "itemdata", place = 7, type = "choice", label = "ITEM DATA",
    default = "modern", choices = { { "MODERN", "modern" }, { "ORIGINAL", "original" } } },
  { key = "itemshops", place = 8, atStart = true, type = "toggle", label = "ITEM SHOPS", default = true },
  { key = "bagspace", place = 9, atStart = true, type = "choice", label = "BAG SPACE",
    default = "unlimited", choices = { { "UNLIMITED", "unlimited" }, { "ORIGINAL", "original" } } },
  { key = "heldpocket", place = 10, atStart = true, type = "toggle", label = "HELD POCKET", default = true },
}

local function report(what, list)
  if #list > 0 then print("[adv_items] " .. what .. ": " .. table.concat(list, ", ")) end
end

-- A battler's name as the engine's own lines say it: "Foe GEODUDE".
local function nameOf(ad, battler)
  return require("src.core.game3.battle.state").prefixedName(ad._st, battler)
end

-- The numbers of the held items: power, defences, Speed, Life Orb's cost.
local function installHeldEffects(load, held)
  local State = require("src.core.game3.battle.state")
  local Pokemon = require("src.core.game3.pokemon")
  load("HeldEffects").install({
    Damage = require("src.core.game3.battle.damage"),
    Engine = require("src.core.game3.battle.engine"),
    Patch = load("shared.Patch"),
    held = held,
    isPhysical = function(t) return require("src.core.game3.battle.types").isPhysical(t) end,
    sheers = load("abilities.HitRules").sheers,
    canEvolve = function(species) return #Pokemon.evolutions(species) > 0 end,
    battlers = function(st)
      local list = {}
      for id = 0, 3 do list[#list + 1] = State.battler(st, id) end
      return list
    end,
  })
end

-- The Choice lock, Assault Vest's ban, Focus Sash and Rocky Helmet.
local function installHeldReactions(load, held, use)
  local Moves = require("src.core.game3.battle.moves")
  local State = require("src.core.game3.battle.state")
  load("HeldReactions").install({
    Commands = require("src.core.game3.battle.commands"),
    Engine = require("src.core.game3.battle.engine"),
    AdjustRs = require("src.core.game3.battle.damage_adjustment_rs"),
    HeldItems = require("src.core.game3.battle.held_items"),
    Abilities = require("src.core.game3.battle.abilities"),
    Patch = load("shared.Patch"),
    held = held,
    use = use,
    name = nameOf,
    isStatus = function(mv) return (tonumber(Moves.get(mv).power) or 0) == 0 end,
    moveNumber = function(mv) return tonumber(mv) or (mv and Moves.numForName(mv)) end,
    moveName = Moves.displayName,
    text = function(id, fill) return require("src.core.game3.battle.battle_text").get(id, fill) end,
    menuBattler = function(st, id) return State.battler(st, id or 0) end,
  })
end

-- The weather rocks, Light Clay, Big Root, Wide Lens and Power Herb.
local function installHeldQuiet(mod, load, held, use)
  load("HeldQuiet").install({
    Engine = require("src.core.game3.battle.engine"),
    Effects = require("src.core.game3.battle.effects"),
    EffectCtx = require("src.core.game3.battle.effect_ctx"),
    Capabilities = require("src.core.game3.battle.capabilities"),
    Hit = require("src.core.game3.battle.effects.hit"),
    State = require("src.core.game3.battle.state"),
    Secondary = require("src.core.game3.battle.effects.secondary"),
    Patch = load("shared.Patch"),
    held = held,
    use = use,
    name = nameOf,
    adapter = function() return require("src.core.game3.battle")._adapter end,
  }, mod.hooks)
end

-- Air Balloon, Weakness Policy, Flame Orb and Toxic Orb.
local function installHeldAnswers(load, held, use)
  local Moves = require("src.core.game3.battle.moves")
  local env = {
    Engine = require("src.core.game3.battle.engine"),
    Damage = require("src.core.game3.battle.damage"),
    Types = require("src.core.game3.battle.types"),
    AiCmds = require("src.core.game3.battle.ai_cmds"),
    Adapter = require("src.core.game3.battle.adapter"),
    Hit = require("src.core.game3.battle.effects.hit"),
    Secondary = require("src.core.game3.battle.effects.secondary"),
    Residuals = require("src.core.game3.battle.residuals"),
    Effects = require("src.core.game3.battle.effects"),
    OHKO = require("src.core.game3.battle.effect_ids").OHKO,
    Abilities = require("src.core.game3.battle.abilities"),
    Patch = load("shared.Patch"),
    held = held,
    use = use,
    name = nameOf,
    move = Moves.get,
  }
  load("HeldAir").install(env)
  load("HeldAnswers").install(env)
end

-- The eighteen Berries that weaken a type.
local function installHeldBerries(load, held, use)
  local BerryRules = load("abilities.BerryRules")
  local ID, berryOf = require("src.core.game3.battle.types").ID, {}
  for name, id in pairs(load("Items").BERRY_OF) do berryOf[name == "FAIRY" and 18 or ID[name]] = id end
  load("HeldBerries").install({
    Damage = require("src.core.game3.battle.damage"),
    Hit = require("src.core.game3.battle.effects.hit"),
    Patch = load("shared.Patch"),
    NORMAL = ID.NORMAL,
    berryOf = berryOf,
    held = function(battler) return not BerryRules.nervous(battler) and held(battler) or nil end,
    use = use,
    name = nameOf,
  })
end

-- The modern held items: their records, always (a save may hold one), and
-- what they do in battle.
local function installItems(mod, load)
  local Items = load("Items")
  report("held items: refused", Items.register(mod.content))
  local function held(b) return b and Items.BY_NUMBER[tonumber(b.item)] end
  installHeldEffects(load, held)
  load("HeldReactions").installLock(mod.hooks)
  local use = load("Spent").install({
    State = require("src.core.game3.battle.state"),
    Secondary = require("src.core.game3.battle.effects.secondary"),
    Patch = load("shared.Patch"),
  })
  installHeldReactions(load, held, use)
  installHeldQuiet(mod, load, held, use)
  installHeldAnswers(load, held, use)
  installHeldBerries(load, held, use)
end

-- What the balls ask about where and when the battle is.  Advance Day's
-- night; without that mod, by the clock of the games that have one.
local function ballWorld(mod, isNightAt)
  local Rtc = require("src.core.game3.rtc")
  local world = {}
  function world.mapType()
    local map = require("src.core.game3.map").currentDef()
    return map and tonumber(map.mapType)
  end
  function world.isNight(session)
    local day = mod.find("adv_day")
    local ask = day and day.exports and day.exports.isNight
    if ask then return ask() == true end
    return Rtc.enabled(session) and isNightAt(Rtc.calcLocalTime(session).hours)
  end
  return world
end

-- The Quick, Dusk, Heal and Dream Ball: their records, always (a save may
-- hold one), what they do and how they look.
local function installBalls(mod, load)
  local Balls, Rules, Patch = load("Balls"), load("BallRules"), load("shared.Patch")
  local ItemsData = require("src.core.game3.items_data")
  local world = ballWorld(mod, Rules.isNight)
  report("balls: refused", Balls.register(mod.content))
  Rules.install({
    Catching = require("src.core.game3.battle.catching"), Patch = Patch, PLAIN = Balls.PLAIN,
    ballOf = function(item) return Balls.BY_NUMBER[ItemsData.toNumericId(item) or tonumber(item)] end,
    mapType = world.mapType, isNight = world.isNight,
    heal = function(mon) require("src.core.game3.party").healAll({ mon }) end,  -- as a nurse does
  })
  load("BallPictures").install({
    BattleUi = require("src.core.game3.battle.ui"), BallOpen = require("src.core.game3.battle.ball_open"),
    Patch = Patch, rows = Balls.ROWS, art = load("BallArt").thrown,
    love = function() return love end,
  })
end

-- ITEM DATA: today's numbers for Sitrus Berry and the type items.
local function installItemData(mod, load)
  load("ItemData").install(mod.hooks, function() return mod.options:get("itemdata") ~= "original" end)
end

-- ITEM SHOPS: the second clerk and the old items' prices; read when the
-- game starts.  Returns the clerk for other mods.
local function installShops(mod, load)
  if mod.options:get("itemshops") == false then return { isOn = function() return false end } end
  local Shops, Stock, World = load("Shops"), load("ShopStock"), load("shared.World")
  report("item shops: not in this game's data", Stock.setPrices(mod.content))
  return Shops.install({
    Marts = require("src.core.game3.marts"),
    Objects = require("src.core.game3.objects"),
    Multichoice = require("src.core.game3.scripting.multichoice"),
    OwSprites = require("src.core.game3.ow_sprites"),
    Space = require("src.core.game3.scripting.space"),
    Patch = load("shared.Patch"),
    CELL = 16,
    Stock = Stock, Script = load("ShopScript"), Look = load("ClerkLook"),
    fairy = mod.content.type_chart:get("FAIRY") ~= nil,
    toText = require("src.core.game3.scripting.text_ir").fromAscii,
    bundle = World.scriptBundle,
    badges = World.bestRegionCounter(mod.find),
    isChampion = World.championAsker(mod.find),
    playerAt = function(x, y)
      local Player = require("src.core.game3.player")
      return Player.cellX == x and Player.cellY == y
    end,
  }, mod.events)
end

-- BAG SPACE: pockets without a limit; read when the game starts.
local function installBagSpace(mod, load)
  if mod.options:get("bagspace") == "original" then return end
  load("BagSpace").install(require("src.core.game3.items_data"), load("shared.Patch"))
end

-- HELD POCKET: a pocket for what Pokemon hold; read when the game starts.
local function installHeldPocket(mod, load)
  if mod.options:get("heldpocket") == false then return end
  local HeldPocket, ours = load("HeldPocket"), load("Items").BY_NUMBER
  local ItemsData, Profile = require("src.core.game3.items_data"), require("src.core.game3.profile")
  HeldPocket.install({
    ItemsData = ItemsData,
    BagMenu = require("src.ui.game3.bag_menu"),
    BagChrome = require("src.ui.game3.bag_chrome"),
    HoennBag = require("src.ui.game3.rse.bag_menu"),
    TeachyTv = require("src.ui.game3.teachy_tv"),
    Ruby = load("HeldPocketRuby"),
    RubyBag = require("src.ui.game3.rs.bag_menu"),
    SceneKit = require("src.ui.game3.rse.scene_kit"),
    Bag = require("src.core.game3.bag"),
    love = function() return love end,
    Patch = load("shared.Patch"),
    isHeld = function(id) return HeldPocket.isHeld(ItemsData.toNumericId(id) or tonumber(id), ours) end,
    gameOf = function(version) return Profile.of(version).id end,
    sessionGame = Profile.sessionVersion,
  })
end

-- Hidden abilities, and the two items that change a Pokemon's
-- (docs/dev/abilities-plan.md): always, a save may hold one or the other.
-- Returns what other mods may ask.
local function installAbilities(mod, load)
  local abilities, refused = load("abilities.Install").install(mod.content, mod.hooks)
  report("ability items: refused", refused)
  return abilities
end

-- The pictures of some new items: `art`, by id; `byNumber`, those ids.
local function installIcons(load, tag, art, byNumber)
  local Icons, ItemsData = load("shared.Icons"), require("src.core.game3.items_data")
  local env = {
    Patch = load("shared.Patch"), tag = tag, art = art, byNumber = byNumber,
    love = function() return love end,
    toNumber = function(id) return ItemsData.toNumericId(id) or tonumber(id) end,
  }
  Icons.installKanto(env, require("src.ui.game3.bag_chrome"))
  Icons.installHoenn(env, require("src.ui.game3.rse.bag_chrome"))
end

return function(mod)
  local src = mod.path:gsub("[/\\]", ".") .. ".src."
  local function load(name) return require(src .. name) end
  mod.options:define(OPTIONS)
  load("shared.OptionsPage").add(mod, OPTIONS)

  load("RubyWords").install({ RomText = require("src.core.game3.rom_text"), Patch = load("shared.Patch") })
  installItems(mod, load)
  installBalls(mod, load)
  installItemData(mod, load)
  local clerk = installShops(mod, load)
  installIcons(load, "adv_items.icons", load("IconArt"), load("Items").BY_NUMBER)
  installIcons(load, "adv_items.ball_icons", load("BallArt").bag, load("Balls").BY_NUMBER)
  local abilities = installAbilities(mod, load)
  installIcons(load, "adv_items.ability_icons", load("abilities.ItemArt"), load("abilities.Items").BY_NUMBER)
  installBagSpace(mod, load)
  installHeldPocket(mod, load)

  mod.exports = mod.exports or {}
  mod.exports.Items = load("Items")
  mod.exports.Balls = load("Balls")
  mod.exports.Shops = load("Shops")
  mod.exports.ShopStock = load("ShopStock")
  -- The second clerk, for a mod with a place of its own for them
  -- (Shops.elsewhere): isOn(), missing(), script().
  mod.exports.clerk = clerk
  -- Hidden abilities, for a mod with a summary of its own:
  -- of(mon) is the number of the ability a Pokemon has out.
  mod.exports.abilities = abilities
end
