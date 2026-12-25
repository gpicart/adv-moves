-- The held items that limit or answer a move (docs/dev/items-plan.md): the
-- lock of the Choice items, Assault Vest's ban on status moves, Focus Sash
-- and Rocky Helmet.  Works on the engine's modules, for both sides.
--
-- `env.held(battler)` names the new item a battler holds, or nil.
local HeldReactions = {}

local LOCKS = { CHOICE_SPECS = true, CHOICE_SCARF = true }
local VEST_TEXT = "The ASSAULT VEST prevents\nstatus moves!"

-- The engine locks the holder of a Choice Band.  The new ones answer as
-- one everywhere but where the damage is worked out, so they give no
-- Attack.
function HeldReactions.installLock(hooks)
  hooks:wrap("held_item.trigger", function(next, c)
    if LOCKS[c.item] and c.trigger ~= "damage" then return "HELD_CHOICE_BAND", 0 end
    return next(c)
  end)
end

local function moveAt(battler, slot)
  local mv = battler.mon and battler.mon.moves and battler.mon.moves[slot]
  if mv == nil or mv == 0 or mv == "" then return nil end
  return mv
end

-- What the player's move menu answers when the item forbids the move in
-- `slot`, or nil.  The menu itself only knows Choice Band by its number.
local function menuError(env, battler, slot)
  local item, mv = env.held(battler), moveAt(battler, slot)
  if not item or not mv then return nil end
  if item == "ASSAULT_VEST" and env.isStatus(mv) then return VEST_TEXT end
  local locked = LOCKS[item] and env.moveNumber(battler.choicedMove)
  if locked and locked ~= env.moveNumber(mv) then
    return env.text("STRINGID_ITEMALLOWSONLYYMOVE",
      { lastItem = battler.item, currentMove = env.moveName(locked) })
  end
end

local function outOfPp(battler, slot)
  local pp = battler.mon and battler.mon.pp and tonumber(battler.mon.pp[slot])
  return pp ~= nil and pp <= 0
end

-- The player's menu, and with it Struggle once no move is left.
local function wrapMenu(env)
  env.Patch.wrap(env.Commands, "selectionError", "adv_items.items", function(original, st, slot, battlerId)
    local err = original(st, slot, battlerId)
    local battler = env.menuBattler(st, battlerId)
    if not battler or not slot or outOfPp(battler, slot) then return err end
    return menuError(env, battler, slot) or err
  end)
end

-- The AI, and a Pokemon that picks its own move.  The lock is already here,
-- through held_item.trigger.
local function wrapLimits(env)
  env.Patch.wrap(env.Engine, "moveLimitations", "adv_items.items", function(original, battler, ad)
    local bad = original(battler, ad)
    if env.held(battler) ~= "ASSAULT_VEST" then return bad end
    for slot = 1, 4 do
      local mv = moveAt(battler, slot)
      if mv and env.isStatus(mv) then bad[slot] = true end
    end
    return bad
  end)
end

-- Ruby and Sapphire let one Focus Band save its holder from every hit of a
-- move; a Sash saves it from the one.
local function wrapSashHits(env)
  env.Patch.wrap(env.AdjustRs, "adjust", "adv_items.items", function(original, M, target, ...)
    if target.advSashHeld then
      target.advSashHeld = nil
      if M._rsAdjustmentBands then M._rsAdjustmentBands[target] = nil end
    end
    return original(M, target, ...)
  end)
end

-- Focus Sash answers where the engine asks for Focus Band, and is used up
-- when the hit would have knocked the holder out: that is when the engine
-- says it hung on.
--
-- The Pokemon keeps the item in its party, and `spent` remembers that this
-- battle's copy used it: it comes back in without one, and the battle's
-- end finds the item where it was.
local function wrapSash(env)
  local spent = setmetatable({}, { __mode = "k" })
  env.Patch.wrap(env.HeldItems, "rollFocusBand", "adv_items.items", function(original, ad, target)
    if env.held(target) == "FOCUS_SASH" and ad:hp(target) == ad:maxHp(target) then
      target.expFocusBanded = true
      target.advSashHeld = true
      return true
    end
    return original(ad, target)
  end)
  env.Patch.wrap(env.HeldItems, "focusBandMessage", "adv_items.items", function(original, ad, target)
    original(ad, target)
    if env.held(target) ~= "FOCUS_SASH" then return end
    local side = ad:ownSide(target)
    target.expUsedHeldItem = target.item
    if side then side.expUsedHeldItem = target.item end
    target.item = 0
    local mon = env.State.partyMon(target)
    if mon then spent[mon] = true end
  end)
  env.Patch.wrap(env.State, "makeBattler", "adv_items.items", function(original, mon, ...)
    local battler = original(mon, ...)
    if mon and spent[mon] and env.held(battler) == "FOCUS_SASH" then battler.item = 0 end
    return battler
  end)
  -- Recycle and Trick write the party's item: a Sash that comes this way
  -- is good for another hit.
  env.Patch.wrap(env.Secondary, "persistItem", "adv_items.items", function(original, battler, item)
    local mon = env.State.partyMon(battler)
    if mon then spent[mon] = nil end
    return original(battler, item)
  end)
end

local function touched(M)
  local flags = M.move and tonumber(M.move.flags) or 0
  return flags % 2 == 1 and M.targetDamaged and not M.noEffect and M.target ~= M.user
end

-- Rocky Helmet, where the engine answers contact with Rough Skin: once per
-- move there, or once per hit in Ruby and Sapphire.
local function wrapContact(env)
  env.Patch.wrap(env.Abilities, "onDamage", "adv_items.items", function(original, M)
    local did = original(M)
    local ad, user = M.adapter, M.user
    if not M.target or not touched(M) or env.held(M.target) ~= "ROCKY_HELMET" or ad:hp(user) <= 0 then
      return did
    end
    ad:applyHpLoss(user, math.max(1, math.floor(ad:maxHp(user) / 6)))
    ad:say(ad:displayName(user) .. " was hurt\nby the ROCKY HELMET!")
    M:tryFaintUser()
    return true
  end)
end

-- env = { Commands, Engine, AdjustRs, HeldItems, Secondary, State, Abilities, Patch,
--         held(battler), isStatus(move), moveNumber(move), moveName(move),
--         text(id, fill), menuBattler(state, id) }
function HeldReactions.install(env)
  wrapMenu(env)
  wrapLimits(env)
  wrapSash(env)
  wrapSashHits(env)
  wrapContact(env)
end

return HeldReactions
