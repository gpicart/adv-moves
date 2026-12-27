-- Bug Bite's Berry: the user takes the target's and eats it at once, so
-- it works whatever the user's HP and whether or not it holds something.
-- Sticky Hold and a Substitute keep it; a Berry of no use is lost all the
-- same.  The Berry's own effect and text are the engine's.
local BugBite = {}

local FIRST_BERRY, LAST_BERRY = 133, 174  -- Cheri to Starf; no one can take an Enigma Berry
local FIRST_OF_OURS, LAST_OF_OURS = 723, 740  -- Advance Items' own, which do nothing for the user

function BugBite.isBerry(item)
  return item >= FIRST_BERRY and item <= LAST_BERRY or item >= FIRST_OF_OURS and item <= LAST_OF_OURS
end

-- The adapter, except that whoever eats seems to be at 1 HP: a Berry for a
-- pinch works then.  Healing goes to the real one, which knows the HP.
local function hungry(ad, eater)
  return setmetatable({ hp = function(_, b)
    local hp = ad:hp(b)
    return b == eater and hp > 0 and 1 or hp
  end }, { __index = function(_, key)
    local value = ad[key]
    if type(value) ~= "function" then return value end
    return function(_, ...) return value(ad, ...) end
  end })
end

-- A healing Berry does nothing at full HP.
local function isOfUse(M, berry)
  local HeldItems = require("src.core.game3.battle.held_items")
  local HOLD, effect = HeldItems.HOLD, HeldItems.effectOf(berry)
  local heals = effect == HOLD.RESTORE_HP or (effect >= HOLD.CONFUSE_SPICY and effect <= HOLD.CONFUSE_SOUR)
  return not heals or M.adapter:hp(M.user) < M.adapter:maxHp(M.user)
end

-- The engine eats what a Pokemon holds and forgets its item: the user's
-- own is put aside meanwhile.
local function eat(M, berry)
  local HeldItems = require("src.core.game3.battle.held_items")
  local Secondary = require("src.core.game3.battle.effects.secondary")
  local user, side = M.user, M.adapter:ownSide(M.user)
  local item, used, sideUsed = user.item, user.expUsedHeldItem, side and side.expUsedHeldItem
  user.item = berry
  if isOfUse(M, berry) then HeldItems.normal(hungry(M.adapter, user), user, true) end
  user.item, user.expUsedHeldItem = item, used
  if side then side.expUsedHeldItem = sideUsed end
  Secondary.persistItem(user, item)
end

function BugBite.after(M)
  local ad, target = M.adapter, M.target
  local berry = tonumber(target.item) or 0
  if M.hitSubstitute == target or not BugBite.isBerry(berry) then return end
  if ad:abilityOf(target) == "STICKY_HOLD" then
    ad:sayText("STRINGID_PKMNSXMADEYINEFFECTIVE", { def = target, currentMove = M.mnum,
      defAbility = require("src.core.game3.battle.effects._helpers").abilityId("STICKY_HOLD") })
    return
  end
  target.item = 0
  require("src.core.game3.battle.effects.secondary").persistItem(target, 0)
  ad:sayText("STRINGID_PKMNSTOLEITEM", { atk = M.user, def = target, lastItem = berry })
  eat(M, berry)
end

return BugBite
