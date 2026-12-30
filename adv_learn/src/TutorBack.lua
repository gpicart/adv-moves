-- Thinking twice at a tutor's: B among the moves to forget, or saying no to
-- the lesson, goes back to choosing a Pokemon instead of ending the talk.
-- For the games' own tutors and those of other mods alike: they all use the
-- party menu's "move_tutor".
local TutorBack = {}

local TAG = "adv_learn.tutorback"

-- Whether a tutor's lesson is on, and it was the player who chose whose:
-- Cape Brink's tutor teaches the first of the party and nobody else.
local function isChoosing(env)
  return env.PartyMenu.open and env.PartyMenu._tutor ~= nil and not env.isGiven
end

local function choosePokemon(env)
  env.LearnMove.reset()
  env.PartyMenu.mode = "move_tutor"
end

-- The lesson's own answers, except those that would close the menu.
local function withReturn(env, opts)
  local own = {}
  for key, value in pairs(opts) do own[key] = value end
  function own.askForget(names, answer, about)
    opts.askForget(names, function(index)
      if index == nil then return choosePokemon(env) end
      answer(index)
    end, about)
  end
  function own.onDone(learned)
    if not learned then return choosePokemon(env) end
    opts.onDone(learned)
  end
  return own
end

-- env = { Patch, PartyMenu, LearnMove }
function TutorBack.install(env)
  env.Patch.wrap(env.PartyMenu, "show", TAG, function(original, party, overlay, opts)
    env.isGiven = opts ~= nil and opts.autoSlot ~= nil
    return original(party, overlay, opts)
  end)
  env.Patch.wrap(env.LearnMove, "begin", TAG, function(original, opts)
    return original(isChoosing(env) and withReturn(env, opts) or opts)
  end)
end

return TutorBack
