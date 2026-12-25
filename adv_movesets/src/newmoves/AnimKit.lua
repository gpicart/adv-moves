-- Animations for the new moves, made from the game's own: a script is the
-- list of steps the engine's animation player runs (loadspritegfx,
-- createsprite, playsewithpan, delay...), read from the ROM's pack while
-- the game runs, so nothing of the game is stored here.
--
-- A record's `anim` is a native move's name, or function(kit) giving a
-- script.  Colours: kit.rgb(r, g, b), each 0 to 31.
local AnimKit = {}

local PAINT_TASK = "AdvMovesPaint"
local WHO = { background = 1, user = 2, target = 4, all = 7 }

local function copy(value)
  if type(value) ~= "table" then return value end
  local out = {}
  for k, v in pairs(value) do out[k] = copy(v) end
  return out
end

-- The steps of a script in one list, jumps followed: "goto", and the two
-- versions some moves take turns with (Comet Punch's left and right;
-- `turn` 1 for the second).  labels: the pack's own.  Any other jump
-- depends on the battle, so it stays and the script cannot be joined.
local function flatten(script, labels, turn)
  local out, i, guard = {}, 1, 0
  while script[i] and guard < 4096 do
    guard = guard + 1
    local op = script[i]
    local label = op.op == "goto" and (op.label or op.target)
      or op.op == "choosetwoturnanim" and (turn == 1 and op.label2 or op.label1)
    if label and labels[label] then
      script, i = labels[label], 1
    else
      if op.op ~= "jumpifcontest" then out[#out + 1] = copy(op) end
      i = i + 1
      if op.op == "end" then break end
    end
  end
  return out
end

local function jumps(script)
  for _, op in ipairs(script) do
    if op.op == "goto" or op.op == "choosetwoturnanim" or tostring(op.op):find("^jump") then return true end
  end
  return false
end

local function withoutEnd(script)
  local out = {}
  for _, op in ipairs(script) do
    if op.op == "end" then break end
    out[#out + 1] = op
  end
  return out
end

local Kit = {}

function Kit.rgb(r, g, b) return r + g * 32 + b * 1024 end

-- Scripts one after another, each waiting for the one before.
function Kit.join(...)
  local out = {}
  for _, script in ipairs({ ... }) do
    assert(not jumps(script), "an animation with jumps cannot be joined")
    for _, op in ipairs(withoutEnd(script)) do out[#out + 1] = op end
    out[#out + 1] = { op = "waitforvisualfinish" }
  end
  out[#out + 1] = { op = "end" }
  return out
end

-- The script with its sprites in another colour, by sprite sheet:
-- colors = { IMPACT = kit.rgb(31, 16, 24) }.  Dark stays dark and light
-- stays light; the step goes right after the sheet's palette is loaded.
function Kit.paint(script, colors)
  local out = {}
  for _, op in ipairs(script) do
    out[#out + 1] = op
    if op.op == "loadspritegfx" and colors[op.tag] then
      out[#out + 1] = { op = "createvisualtask", task = PAINT_TASK, priority = 2, args = { op.tag, colors[op.tag] } }
    end
  end
  return out
end

-- A flash of colour on "target", "user", "background" or "all".
function Kit.flash(color, opts)
  opts = opts or {}
  return {
    { op = "createsprite", template = "gComplexPaletteBlendSpriteTemplate", callback = "ComplexPaletteBlend",
      noGfx = true, animBattler = "attacker", subpriority = 2, w = 8, h = 8,
      args = { WHO[opts.on or "target"], opts.speed or 5, opts.times or 1, color, opts.strength or 10, 0, 0 } },
    { op = "waitforvisualfinish" },
    { op = "end" },
  }
end

-- One blow on the target: its fist or foot, the splat under it and a sound
-- (by name: the numbers are not the same in FireRed and LeafGreen).
local PART = { fist = 0, kick = 1, stomp = 2, left = 3, right = 4 }
local function blow(out, hit, big)
  out[#out + 1] = { op = "createsprite", template = "gFistFootSpriteTemplate", callback = "BasicFistOrFoot",
    tag = "HANDS_AND_FEET", animBattler = "target", subpriority = 4, w = 32, h = 32,
    args = { hit.x, hit.y, big and 16 or 8, 1, assert(PART[hit.part], "no such part") } }
  out[#out + 1] = { op = "createsprite", template = "gBasicHitSplatSpriteTemplate", callback = "HitSplatBasic",
    tag = "IMPACT", animBattler = "target", subpriority = 3, w = 32, h = 32,
    args = { hit.x, hit.y, 1, big and 0 or 2 } }
  out[#out + 1] = { op = "playsewithpan", se = big and "SE_M_MEGA_KICK2" or "SE_M_COMET_PUNCH", pan = 63 }
end

-- `who` ("user" or "target") shakes sideways, `size` pixels, `times` times.
function Kit.shake(who, size, times)
  return { op = "createvisualtask", task = "ShakeMon", priority = 2,
    args = { who == "user" and 0 or 1, size, 0, times, 1 } }
end

-- The user steps forward for `frames` frames, `speed` pixels in each, and back.
function Kit.lunge(frames, speed)
  return { op = "createsprite", template = "gHorizontalLungeSpriteTemplate", callback = "DoHorizontalLunge",
    noGfx = true, animBattler = "attacker", subpriority = 2, w = 8, h = 8, args = { frames, speed } }
end

-- The user steps in and lands hits = { { x =, y =, part = }, ... } from the
-- target's middle, one every `gap` frames (5); the last one is the big one,
-- with a flash of colour `flash` if given.
-- Parts: "fist", "kick", "stomp", "left" and "right" (open hands).
function Kit.flurry(hits, opts)
  local gap = opts and opts.gap or 5
  local out = {
    { op = "loadspritegfx", tag = "IMPACT" }, { op = "loadspritegfx", tag = "HANDS_AND_FEET" },
    { op = "monbg", battler = "target" }, { op = "setalpha", eva = 12, evb = 8 },
    Kit.lunge(4, 4), { op = "delay", frames = 4 }, Kit.shake("target", 3, math.floor((#hits - 1) * gap / 2)),
  }
  for i = 1, #hits - 1 do
    blow(out, hits[i])
    out[#out + 1] = { op = "delay", frames = gap }
  end
  local close = { { op = "waitforvisualfinish" }, Kit.lunge(5, 5), { op = "delay", frames = 5 } }
  if opts and opts.flash then close[#close + 1] = Kit.flash(opts.flash, { speed = 2 })[1] end
  blow(close, hits[#hits], true)
  for _, op in ipairs({ Kit.shake("target", 6, 12), { op = "waitforvisualfinish" },
    { op = "clearmonbg", battler = "target" }, { op = "blendoff" }, { op = "end" } }) do close[#close + 1] = op end
  for _, op in ipairs(close) do out[#out + 1] = op end
  return out
end

-- The script drawing sheet `to` where it drew `from` (sheets with frames
-- of the same size).
function Kit.swap(script, from, to)
  local out = copy(script)
  for _, op in ipairs(out) do
    if op.tag == from then op.tag, op.tag_idx = to, nil end
  end
  return out
end

-- Single steps, for kit.script.  A sound comes from `where`: "user",
-- "target" (if absent) or "both" (the middle).
local PAN = { user = -64, target = 63, both = 0 }

function Kit.task(name, args, priority)
  return { op = "createvisualtask", task = name, priority = priority or 2, args = args or {} }
end

-- A sound goes by name ("SE_M_GUST"): the numbers differ between games.
function Kit.sound(name, where) return { op = "playsewithpan", se = name, pan = PAN[where or "target"] } end
function Kit.delay(frames) return { op = "delay", frames = frames } end
function Kit.wait() return { op = "waitforvisualfinish" } end

-- Steps over one of the battle's own backgrounds (the `bg` of a native
-- script's fadetobg), moving by slide = { x, y } a frame if given.
function Kit.background(bg, steps, slide)
  local move = slide and { Kit.task("StartSlidingBg", { slide[1], slide[2], 0, -1 }, 5) } or {}
  return { { op = "fadetobg", bg = bg }, { op = "waitbgfadeout" }, move, { op = "waitbgfadein" },
    steps, Kit.wait(), { op = "restorebg" }, { op = "waitbgfadeout" },
    { op = "setarg", argId = 7, value = -1 }, { op = "waitbgfadein" } }  -- the -1 stops the slide
end

-- The first sprite of `template` ("FallingFeather" for
-- gFallingFeatherSpriteTemplate) in a script, its calls and both halves of
-- a two-turn move included.
local function findSprite(script, template, labels, seen)
  for _, op in ipairs(script) do
    if op.op == "createsprite" and op.template == "g" .. template .. "SpriteTemplate" then return op end
    for _, name in ipairs({ "label", "label1", "label2" }) do
      local called = labels[op[name] or false]
      if called and not seen[called] then
        seen[called] = true
        local found = findSprite(called, template, labels, seen)
        if found then return found end
      end
    end
  end
end

-- A maker of steps like that sprite: maker(args, opts), args as the native
-- ones if nil.  opts: on = "user" or "target", tag = another sheet, sub =
-- its subpriority (0 to 63, higher is nearer the front; 64 + n is n
-- layers behind that Pokemon).
local ON = { user = "attacker", target = "target" }
local function partOf(script, template, labels)
  local native = assert(findSprite(script, template, labels, {}), "no sprite " .. template)
  return function(args, opts)
    local op = copy(native)
    opts = opts or {}
    op.args = args or op.args
    op.animBattler = ON[opts.on] or op.animBattler
    op.subpriority = opts.sub or op.subpriority
    if opts.tag then op.tag, op.tag_idx = opts.tag, nil end
    return op
  end
end

-- Steps, lists of steps inside, in one flat list.
local function spread(steps, out)
  for _, step in ipairs(steps) do
    if step.op then out[#out + 1] = step else spread(step, out) end
  end
  return out
end

-- A script of its own from steps (and lists of them): first loads the
-- sheets they draw, painted with opts.colors (as kit.paint), and ends once
-- all is drawn.  opts.behind = "user" or "target": that Pokemon goes to
-- the background's layer meanwhile, so sprites can be see-through.
function Kit.script(steps, opts)
  opts = opts or {}
  local body, loaded, out = spread(steps, {}), {}, {}
  for _, op in ipairs(body) do
    if op.op == "createsprite" and op.tag and not op.noGfx and not loaded[op.tag] then
      loaded[op.tag] = true
      out[#out + 1] = { op = "loadspritegfx", tag = op.tag }
    end
  end
  out = Kit.paint(out, opts.colors or {})
  local behind = opts.behind
  if behind then
    out[#out + 1] = { op = "monbg", battler = behind == "user" and "attacker" or "target" }
    out[#out + 1] = { op = "setalpha", eva = 12, evb = 8 }
  end
  for _, op in ipairs(body) do out[#out + 1] = op end
  out[#out + 1] = Kit.wait()
  if behind then
    out[#out + 1] = { op = "clearmonbg", battler = behind == "user" and "attacker" or "target" }
    out[#out + 1] = { op = "blendoff" }
  end
  out[#out + 1] = { op = "end" }
  return out
end

-- The engine jumps to labels of the pack's, so a script to jump to goes in
-- there, under a name of its own.
local named = 0
local function nameScript(labels, script)
  named = named + 1
  local label = "adv_movesets:" .. named
  labels[label] = script
  return label
end

-- One script for each hit of a move that hits several times (Triple Axel).
local function byTurn(labels, ...)
  local out = {}
  for i, script in ipairs({ ... }) do
    out[i] = { op = "jumpifmoveturn", turn = i - 1, label = nameScript(labels, script) }
  end
  out[#out + 1] = { op = "end" }
  return out
end

-- One script for when the player's Pokemon uses the move and one for when
-- the foe's does (Wave Crash: Surf's wave is not the same from there).
local function bySide(labels, player, foe)
  local out = { Kit.task("GetAttackerSide"),  -- leaves the side in argument 7
    { op = "jumpargeq", argId = 7, value = 1, label = nameScript(labels, foe) } }
  for _, op in ipairs(player) do out[#out + 1] = op end
  return out
end

-- build(anim, native, labels): a record's `anim` as a script.
-- native(name) gives a native move's script; both from the ROM's pack.
-- A name is played whole, as the game plays it; kit.of(name, turn) gives
-- its steps to work with, and kit.part(name, template) one of its sprites;
-- kit.byTurn(first, second, ...) plays a script of its own for each hit,
-- and kit.bySide(player, foe) one for each side.
function AnimKit.build(anim, native, labels)
  local function script(name) return assert(native(name), "no animation of " .. tostring(name)) end
  if type(anim) ~= "function" then return script(anim) end
  return anim(setmetatable({
    of = function(name, turn) return flatten(script(name), labels or {}, turn) end,
    part = function(name, template) return partOf(script(name), template, labels or {}) end,
    byTurn = function(...) return byTurn(labels, ...) end,
    bySide = function(player, foe) return bySide(labels, player, foe) end,
  }, { __index = Kit }))
end

-- One palette colour in the shades of `color`: black, the colour itself
-- at the middle, white.  Both are the GBA's 15-bit colours.
function AnimKit.shade(old, color)
  local function parts(c) return c % 32, math.floor(c / 32) % 32, math.floor(c / 1024) % 32 end
  local r, g, b = parts(old)
  local light = (math.max(r, g, b) + math.min(r, g, b)) / 62
  local function mix(channel)
    if light <= 0.5 then return math.floor(channel * light * 2 + 0.5) end
    return math.floor(channel + (31 - channel) * (light * 2 - 1) + 0.5)
  end
  r, g, b = parts(color)
  return Kit.rgb(mix(r), mix(g), mix(b))
end

-- The paint step, as a task of the engine's animation player: it changes
-- the sheet's palette, which the engine loads again on the next use.
function AnimKit.install(AnimTasks, AnimPal)
  AnimTasks.REGISTRY[PAINT_TASK] = function(task)
    local tag, color = task.data[0], task.data[1]
    local old, new = AnimPal.unfadedOf(tag), {}
    for i = 1, 15 do new[i - 1] = AnimKit.shade(old and old[i] or 0, color) end
    if old then AnimPal.load(tag, new, 1, 15) end
    AnimTasks.destroy(task)
  end
end

return AnimKit
