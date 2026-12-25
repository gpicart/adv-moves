-- Roost's other half: until the end of the turn the user is on the
-- ground, so its Flying type is gone (a pure Flying one is Normal).  The
-- healing is Recover's.
local Roost = {}

-- The only type of a Flying Pokemon on the ground; nil if it has no
-- Flying.  The engine keeps a single type as type1, with type2 nil.
function Roost.grounded(type1, type2, TYPE)
  if type1 ~= TYPE.FLYING and type2 ~= TYPE.FLYING then return nil end
  local other = type1 == TYPE.FLYING and type2 or type1
  return other == TYPE.FLYING and TYPE.NORMAL or other
end

function Roost.land(user, TYPE)
  local only = not user.advRoost and Roost.grounded(user.type1, user.type2, TYPE)
  if not only then return end
  user.advRoost = { type1 = user.type1, type2 = user.type2, only = only }
  user.type1, user.type2 = only, nil
end

-- Back in the air, unless something else changed its type meanwhile.
function Roost.takeOff(battler)
  local was = battler.advRoost
  battler.advRoost = nil
  if was and battler.type1 == was.only and battler.type2 == nil then
    battler.type1, battler.type2 = was.type1, was.type2
  end
end

-- Native Recover has no word for "it worked", but it plays the move's
-- animation only then.
function Roost.install(env, load)
  local TYPE = require("src.core.game3.battle.types").ID
  local ROOST = load("newmoves.Ids").NUMBER.ROOST
  env.Patch.wrap(require("src.core.game3.battle.engine"), "moveEndBookkeeping", "adv_movesets.ROOST",
    function(original, M, ...)
      original(M, ...)
      if M.mnum == ROOST and (M.animTurn or 0) > 0 then Roost.land(M.user, TYPE) end
    end)
  env.Patch.wrap(require("src.core.game3.battle.residuals"), "collectEvents", "adv_movesets.ROOST",
    function(original, adapter, ...)
      for _, battler in ipairs(adapter and adapter:activeBattlers() or {}) do Roost.takeOff(battler) end
      return original(adapter, ...)
    end)
end

return Roost
