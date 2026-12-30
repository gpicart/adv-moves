-- Driver: the new moves' animations, drawn (tools/driver.sh).
--   ADV_ONLY=PLAY_ROUGH VERSION=emerald DRIVER_SPEED=1 tools/driver.sh adv_movesets/tests/drivers/new_moves_anim.lua
-- A wild battle; each new move (or only ADV_ONLY's, or a type's: Fairy)
-- and each of the games' own drawn anew (Redrawn.lua)
-- plays its animation once from the player's Pokemon, a picture every
-- ADV_STEP frames (2): SHOT_DIR/<version>_anim_<MOVE>_<n>.png.
-- ADV_FOE=1 plays them from the foe's side.  ADV_DOUBLE=1 plays them in a
-- double battle, from the partner at the back to the foe across the field.
-- tools/anim_gif.py joins them into one GIF per move.  Checks that
-- the animation ends by itself.
local U = require("tests.drivers.util")
local version = os.getenv("ADV_DRIVER_VERSION") or "?"
local dir = os.getenv("POKEPORT_SHOT_DIR") or "/tmp"
local ONLY, STEP = os.getenv("ADV_ONLY") or "", tonumber(os.getenv("ADV_STEP")) or 2
local MAX_FRAMES = 900

local fails, checks = 0, 0
local function check(cond, msg)
  checks = checks + 1
  if not cond then fails = fails + 1 end
  print((cond and "PASS " or "FAIL ") .. version .. ": " .. msg)
  return cond
end

local DOUBLE = os.getenv("ADV_DOUBLE") ~= nil

local function openBattle(game)
  local Runtime, Party = require("src.core.game3.runtime"), require("src.core.game3.party")
  local Battle, Ui = require("src.core.game3.battle"), require("src.core.game3.battle.ui")
  local Bridge = require("src.core.game3.battle_bridge")
  Party.giveMon(Runtime.getSession(), 143, 60)
  if DOUBLE then
    Party.giveMon(Runtime.getSession(), 6, 60)
    local foe = require("src.core.game3.scripting.trainers").foeFromId(32)
    foe.party = { { species = 143, level = 60 }, { species = 65, level = 60 } }
    Bridge.start(Runtime._mod, game, foe, { double = true })
  else
    Bridge.startWild(Runtime._mod, game, { species = 143, level = 60 }, {})
  end
  for f = 1, 6000 do
    if Battle.isActive() and Battle._phase == "command" and Ui._mode == "menu" then return true end
    if f % 14 == 0 and Ui.dialogPending and Ui.dialogPending() then U.tap(game, "a") else U.wait(1) end
  end
  return false
end

-- A move that hits several times plays once per hit, as in battle.
local HITS = { TRIPLE_KICK = 3, DOUBLE_HIT = 2 }
local FOE = os.getenv("ADV_FOE") ~= nil  -- the foe's Pokemon uses it
-- The places on the field: 0 and 2 the player's, 1 and 3 the foe's.
local OURS, THEIRS = DOUBLE and 2 or 0, DOUBLE and 3 or 1

local function play(game, rec)
  local Anim = require("src.core.game3.battle.anim")
  local ended, frame, shot = false, 0, 0
  for hit = 1, HITS[rec.effect] or 1 do
    ended = false
    Anim.launchMove(rec.number, { attackerSide = FOE and "enemy" or "player", targetSide = FOE and "player" or "enemy",
      attackerId = FOE and THEIRS or OURS, targetId = FOE and OURS or THEIRS,
      damage = 50, power = rec.power, turn = hit - 1, onEnd = function() ended = true end })
    while Anim.busy() and frame < MAX_FRAMES do
      if frame % STEP == 0 then
        shot = shot + 1
        U.still(game, ("%s/%s_anim_%s_%03d.png"):format(dir, version, rec.id, shot))
      end
      U.wait(1)
      frame = frame + 1
    end
  end
  check(ended or not Anim.busy(), ("%s: ends after %d frames, %d pictures"):format(rec.id, frame, shot))
  U.wait(20)
end

local function run(game)
  for _ = 1, 900 do
    if game.phase == "boot" and game.boot then break end
    U.wait(1)
  end
  game:_handleBootAction({ action = "new_game", name = "ADV" })
  U.wait(240)
  local set = game.mods.exports.adv_movesets.NewMoves
  if not check(openBattle(game), "battle open") then return end
  for number, rec in pairs(set.redrawn) do
    if ONLY == "" or ONLY == rec.id then play(game, { id = rec.id, number = number, power = 100 }) end
  end
  for number = 355, 430 do
    local rec = set.byNumber[number]
    if rec and (ONLY == "" or ONLY == rec.id or ONLY:upper() == rec.type) then play(game, rec) end
  end
end

return function(game)
  local ok, err = pcall(run, game)
  if not ok then check(false, "driver error: " .. tostring(err)) end
  print(("ADV %s: %d/%d checks passed"):format(version, checks - fails, checks))
  love.event.quit(fails == 0 and 0 or 1)
end
