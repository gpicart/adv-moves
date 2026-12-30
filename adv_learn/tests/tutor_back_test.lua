-- B in a tutor's lesson (src/TutorBack.lua) on stand-in engine modules.  The
-- real menus are the driver's job (tests/drivers/teaching.lua).
package.path = "./?.lua;" .. package.path
local t = require("shared.tests.kit").new()
local TutorBack = require("adv_learn.src.TutorBack")
local Patch = require("adv_learn.src.shared.Patch")

-- A party menu, and a lesson whose questions the test answers by hand.
local function newWorld()
  local w = { resets = 0, done = {} }
  local PartyMenu, LearnMove = {}, {}
  function PartyMenu.show(_, _, opts)
    PartyMenu.open, PartyMenu.mode, PartyMenu._tutor = true, opts.mode, opts.tutor
  end
  function LearnMove.begin(opts) w.lesson = opts end
  function LearnMove.reset() w.resets = w.resets + 1 end
  TutorBack.install({ Patch = Patch, PartyMenu = PartyMenu, LearnMove = LearnMove })
  function w.teach(opts)
    PartyMenu.show({}, nil, opts)
    PartyMenu.mode = "yesno"
    LearnMove.begin({
      askForget = function(_, answer) answer(w.index) end,
      onDone = function(learned) w.done[#w.done + 1] = learned end,
    })
  end
  -- What the lesson hears after the list of moves.
  function w.forget(index)
    w.index, w.heard = index, "nothing"
    w.lesson.askForget({}, function(answer) w.heard = answer end)
    return w.heard
  end
  w.PartyMenu = PartyMenu
  return w
end

local function testTutor()
  local w = newWorld()
  w.teach({ mode = "move_tutor", tutor = 101 })
  t.check(w.forget(2) == 2, "a move chosen is forgotten")
  t.check(w.PartyMenu.mode == "yesno", "and the lesson goes on")
  t.check(w.forget(nil) == "nothing", "B: the lesson asks nothing more")
  t.check(w.PartyMenu.mode == "move_tutor" and w.resets == 1, "and a Pokemon is chosen again")
  w.teach({ mode = "move_tutor", tutor = 101 })
  w.lesson.onDone(false)
  t.check(w.PartyMenu.mode == "move_tutor" and #w.done == 0, "not learned: the menu stays")
  w.lesson.onDone(true)
  t.check(w.done[1] == true, "learned: the menu closes as always")
end

local function testOthers()
  local w = newWorld()
  w.teach({ mode = "move_tutor", tutor = 15, autoSlot = 1 })
  t.check(w.forget(nil) == nil, "a tutor who chose the Pokemon themselves: as in the game")
  w.teach({ mode = "use" })
  t.check(w.forget(nil) == nil, "a TM: as in the game")
  w.lesson.onDone(false)
  t.check(w.done[1] == false, "and it ends")
end

testTutor()
testOthers()
t.finish()
