-- Driver: the games' own move tutors in the tutors' clothes
-- (tools/driver.sh).
--   VERSION=emerald|firered|leafgreen tools/driver.sh adv_movesets/tests/drivers/old_tutors.lua
-- With A Tale Across the Sea as an extra mod, Kanto's and Hoenn's.  Goes to
-- each one and looks at the picture they are drawn with; a picture of each
-- in POKEPORT_SHOT_DIR.  WANT=<n>: how many there must be.  Prints
-- PASS/FAIL lines.
local U = require("tests.drivers.util")

local version, dir = os.getenv("ADV_DRIVER_VERSION") or "?", os.getenv("POKEPORT_SHOT_DIR")
local WANT = tonumber(os.getenv("WANT")) or (version == "emerald" and 12 or 16)
local fails, checks, E = 0, 0, {}
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
end

local function load(game)
  E.Runtime, E.Objects = require("src.core.game3.runtime"), require("src.core.game3.objects")
  E.Warp, E.Space = require("src.core.game3.warp"), require("src.core.game3.scripting.space")
  E.Ow, E.Tutors = require("src.core.game3.ow_sprites"), game.mods.exports.adv_movesets.Tutors
  E.Old = require("mods.adv_movesets.src.OldTutors")
end

local function go(game, map, x, y)
  for _ = 1, 300 do if not E.Warp.isBusy() then break end U.wait(1) end
  E.Warp.request(E.Runtime._mod, game, map, x, y, "up", {})
  for _ = 1, 400 do
    U.wait(1)
    if E.Objects._mapId == map and not E.Warp.isBusy() then break end
  end
  U.wait(40)
end

-- The one whose template is at a place: who wanders is not there any more.
local function whoIsFrom(map, x, y)
  for i, def in ipairs(E.Space.bundle.events[map].objects) do
    if def.x == x and def.y == y then return E.Objects.find(def.localId or i) end
  end
end

local function visit(game, map, at)
  go(game, map, at[1], at[2] + 2)
  local who = whoIsFrom(map, at[1], at[2])
  local name = ("%s %d,%d"):format(map, at[1], at[2])
  check(who and who.graphicsId == E.Tutors.GRAPHICS, name .. " wears " .. tostring(who and who.graphicsId))
  check(E.Ow.objectPaletteKey(E.Tutors.GRAPHICS) == E.Tutors.OWNER, name .. ": in our colours")
  if dir then U.still(game, ("%s/old_%s_%s_%d.png"):format(dir, version, map, at[1])) end
end

return function(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  load(game)
  local maps, count = {}, 0
  for map in pairs(E.Space.bundle.events) do
    if E.Old.at(map) then maps[#maps + 1] = map end
  end
  table.sort(maps)
  for _, map in ipairs(maps) do
    for _, at in ipairs(E.Old.at(map)) do
      visit(game, map, at)
      count = count + 1
    end
  end
  check(count == WANT, count .. " tutors")
  print(("%d/%d checks passed"):format(checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
