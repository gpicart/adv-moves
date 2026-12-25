-- Our own sprite movements (src/newmoves/Flight.lua, TrickRoomWalls.lua) on
-- stand-ins for the engine's player.
package.path = "./?.lua;" .. package.path

local failures, checks = 0, 0
local function check(ok, msg)
  checks = checks + 1
  if not ok then failures = failures + 1; print("FAIL " .. msg) end
end

local callbacks, released = {}, nil
package.loaded["src.core.game3.battle.anim_callbacks"] = callbacks
package.loaded["src.core.game3.battle.anim_sprites"] = { release = function(sprite) released = sprite end }
package.loaded["src.core.game3.battle.ui"] = { battlerPic = function(id) return { image = "picture " .. id } end }
local Flight = require("adv_movesets.src.newmoves.Flight")
local Walls = require("adv_movesets.src.newmoves.TrickRoomWalls")
Flight.install()
Walls.install()

-- The player's side attacks unless `foe`; user at 72,80 and target at 176,40.
local function vm(foe)
  local at = { [0] = { 72, 80 }, [1] = { 176, 40 } }
  return {
    attackerSide = function() return foe and "enemy" or "player" end,
    attackerId = function() return foe and 1 or 0 end,
    targetId = function() return foe and 0 or 1 end,
    battlerCenter = function(_, id) return at[id][1], at[id][2] end,
  }
end

-- The sprite after `frames` frames of `path`.
local function fly(path, frames, foe)
  local op = Flight.step("RED_BALL", 32, 32, path)
  local sprite = { _op = op, _vm = vm(foe), _baseH = 32 }
  released = nil
  for _ = 1, frames do callbacks[op.callback](sprite) end
  return sprite
end

local path = { frames = 10, from = { "ahead", 20, -10 }, to = { "target", 0, 0 }, size = { 1, 2 }, cells = { 0, 3 } }
local s = fly(path, 1)
check(s.x == 92 and s.y == 70 and s.scaleX == 1 and s.quadY == 0, "starts ahead of the user")
s = fly(path, 11)
check(s.x == 176 and s.y == 40 and s.scaleY == 2 and s.quadY == 96 and not released, "ends on the target")
check(fly(path, 12) == released, "is freed after its frames")
s = fly(path, 1, true)
check(s.x == 156 and s.y == 50, "ahead of the foe is the other way")

path.late = 3
check(fly(path, 3).visible == false and fly(path, 4).visible == true, "waits unseen")
s = fly({ frames = 4, from = { "target", 0, 0 }, orbit = { 40, 30, 0, 0, 0 } }, 1)
check(s.x == 216 and s.y == 40, "goes round the target")
s = fly({ frames = 4, mon = "target", flat = 0.5, from = { "target", 0, 0 } }, 1)
check(s.monImage == "picture 1" and s.scaleX == 1 and s.scaleY == 0.5, "a Pokemon's shadow, lying flat")

local closed, tilt = Walls.at(0)
check(closed == 0 and tilt == 0, "the walls start at the edges")
check(Walls.at(Walls.CLOSE) == 1, "they close in")
check(select(2, Walls.at(Walls.CLOSE + Walls.ROCK / 4)) == 1, "the room rocks")
check(Walls.at(Walls.CLOSE + Walls.ROCK + Walls.OPEN) == nil, "they are gone in the end")
check(Walls.corners(0, 0)[1][1] == 0 and Walls.corners(1, 0)[1][1] == 54, "the back wall's corners")

print(("flight_test: %d/%d checks passed"):format(checks - failures, checks))
os.exit(failures == 0 and 0 or 1)
